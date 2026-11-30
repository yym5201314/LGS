#import "AxsLiquidGlassEffects.h"
#import <objc/runtime.h>
#import "AxsLiquidGlassConfig.h"
#import "AxsLiquidGlassMaterial.h"
#import "AxsLiquidGlassPreferences.h"
#import "AxsLiquidGlassScene.h"
#import "AxsLiquidGlassView.h"

static char AxsLiquidGlassAssociatedViewKey;

@interface AxsLiquidGlassEffects ()
@property (nonatomic, strong) NSHashTable<UIView *> *axs_liquidglass_hosts;
@end

@implementation AxsLiquidGlassEffects

+ (instancetype)axs_liquidglass_shared {
    static AxsLiquidGlassEffects *instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[self alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _axs_liquidglass_hosts = [NSHashTable weakObjectsHashTable];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(axs_liquidglass_preferencesChanged:)
                                                     name:AxsLiquidGlassPreferencesChanged
                                                   object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)axs_liquidglass_preferencesChanged:(NSNotification *)notification {
    [self axs_liquidglass_refreshAll];
}

- (BOOL)axs_liquidglass_shouldApplyFeature:(AxsLiquidGlassFeature)feature {
    AxsLiquidGlassConfig *config = AxsLiquidGlassConfig.axs_liquidglass_shared;
    if (![config axs_liquidglass_isFeatureEnabled:feature]) {
        return NO;
    }
    // The bundled panel renders its own switches and sliders; glass there would
    // obscure the values being edited.
    if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.Preferences"]) {
        return NO;
    }
    if (feature == AxsLiquidGlassFeatureDynamicIsland &&
        ![config axs_liquidglass_boolForKey:AxsLiquidGlassKeyDynamicIslandGlass]) {
        return NO;
    }
    return YES;
}

- (AxsLiquidGlassFeature)axs_liquidglass_classifyView:(UIView *)view {
    // Ordered from the most specific surface to the generic containers that host it.
    UIView *current = view;
    for (NSInteger depth = 0; current && depth < 8; depth++, current = current.superview) {
        NSString *name = NSStringFromClass(current.class);
        if (name.length == 0) {
            continue;
        }
        if ([name containsString:@"Dock"]) return AxsLiquidGlassFeatureDock;
        if ([name containsString:@"TabBar"]) return AxsLiquidGlassFeatureTabBar;
        if ([name containsString:@"Folder"]) return AxsLiquidGlassFeatureFolder;
        if ([name containsString:@"Library"]) return AxsLiquidGlassFeatureAppLibrary;
        if ([name containsString:@"Notification"]) return AxsLiquidGlassFeatureNotificationCenter;
        if ([name containsString:@"CCUI"] || [name containsString:@"ControlCenter"]) {
            return AxsLiquidGlassFeatureControlCenter;
        }
        if ([name containsString:@"ContextMenu"]) return AxsLiquidGlassFeatureContextMenu;
        if ([name containsString:@"SystemAperture"]) return AxsLiquidGlassFeatureDynamicIsland;
        if ([name containsString:@"Waveform"]) return AxsLiquidGlassFeatureVolumeHUD;
        if ([name containsString:@"CoverSheet"]) return AxsLiquidGlassFeatureLockScreenCover;
        if ([name containsString:@"Passcode"]) return AxsLiquidGlassFeatureLockScreenPasscode;
        if ([name containsString:@"Widget"] || [name containsString:@"RenderBox"]) {
            return AxsLiquidGlassFeatureWidget;
        }
        if ([name containsString:@"Keyboard"] || [name containsString:@"UIKB"] ||
            [name containsString:@"InputSet"]) {
            return AxsLiquidGlassFeatureKeyboard;
        }
        if ([name containsString:@"Slider"]) return AxsLiquidGlassFeatureSlider;
        if ([name containsString:@"Switch"]) return AxsLiquidGlassFeatureSwitch;
    }
    return (AxsLiquidGlassFeature)-1;
}

- (void)axs_liquidglass_attachClassifiedGlassToView:(UIView *)view {
    AxsLiquidGlassFeature feature = [self axs_liquidglass_classifyView:view];
    if (feature < 0) {
        return;
    }
    [self axs_liquidglass_attachGlassToView:view feature:feature];
}

- (CGFloat)axs_liquidglass_cornerRadiusForFeature:(AxsLiquidGlassFeature)feature host:(UIView *)host {
    AxsLiquidGlassConfig *config = AxsLiquidGlassConfig.axs_liquidglass_shared;
    switch (feature) {
        case AxsLiquidGlassFeatureKeyboard:
            return [config axs_liquidglass_doubleForKey:AxsLiquidGlassKeyKeyboardCornerRadius];
        case AxsLiquidGlassFeatureSwitch:
        case AxsLiquidGlassFeatureSlider:
            return CGRectGetHeight(host.bounds) * 0.5;
        case AxsLiquidGlassFeatureDynamicIsland:
            return CGRectGetHeight(host.bounds) * 0.5;
        default:
            return MAX(0.0, host.layer.cornerRadius);
    }
}

- (void)axs_liquidglass_attachGlassToView:(UIView *)view feature:(AxsLiquidGlassFeature)feature {
    [self axs_liquidglass_attachGlassToView:view feature:feature cornerRadius:-1.0];
}

- (void)axs_liquidglass_attachGlassToView:(UIView *)view
                                 feature:(AxsLiquidGlassFeature)feature
                            cornerRadius:(CGFloat)cornerRadius {
    if (!view) {
        return;
    }
    // A surface with no layout yet is retried by its own layout pass.
    if (CGRectIsEmpty(view.bounds) && view.window == nil) {
        return;
    }
    // Never decorate our own surfaces; the fallback blur is a UIVisualEffectView.
    if ([view isKindOfClass:[AxsLiquidGlassView class]] ||
        [view.superview isKindOfClass:[AxsLiquidGlassView class]]) {
        return;
    }
    if (![self axs_liquidglass_shouldApplyFeature:feature]) {
        [self axs_liquidglass_removeGlassFromView:view];
        return;
    }

    // A backdrop view nested inside an already glassified host would refract the
    // same pixels twice, so only the outermost surface of a subsystem is decorated.
    for (UIView *ancestor = view.superview; ancestor; ancestor = ancestor.superview) {
        AxsLiquidGlassView *existing = objc_getAssociatedObject(ancestor, &AxsLiquidGlassAssociatedViewKey);
        if (existing && existing.axs_liquidglass_feature == feature) {
            return;
        }
    }

    // UIVisualEffectView forwards subviews to its contentView; adding to the effect
    // view itself leaves the overlay inside the effect and visually wrong.
    UIView *container = view;
    if ([view isKindOfClass:[UIVisualEffectView class]]) {
        container = ((UIVisualEffectView *)view).contentView;
    }

    AxsLiquidGlassView *glass = objc_getAssociatedObject(view, &AxsLiquidGlassAssociatedViewKey);
    if (!glass) {
        BOOL cover = feature == AxsLiquidGlassFeatureLockScreenCover;
        glass = [[AxsLiquidGlassView alloc] axs_liquidglass_initWithFeature:feature cover:cover];
        objc_setAssociatedObject(view, &AxsLiquidGlassAssociatedViewKey, glass,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [container insertSubview:glass atIndex:0];
        [self.axs_liquidglass_hosts addObject:view];
    }
    glass.frame = container.bounds;
    glass.axs_liquidglass_cornerRadius =
        cornerRadius >= 0.0 ? cornerRadius : [self axs_liquidglass_cornerRadiusForFeature:feature host:view];
    [glass axs_liquidglass_syncWithHostView:view];
    if (cornerRadius >= 0.0) {
        glass.axs_liquidglass_cornerRadius = cornerRadius;
    }
    if (feature == AxsLiquidGlassFeatureDynamicIsland) {
        [self axs_liquidglass_applyApertureTextColorToView:view];
    }
}

- (void)axs_liquidglass_syncGlassForView:(UIView *)view {
    AxsLiquidGlassView *glass = objc_getAssociatedObject(view, &AxsLiquidGlassAssociatedViewKey);
    if (!glass) {
        return;
    }
    [glass axs_liquidglass_syncWithHostView:view];
}

- (void)axs_liquidglass_removeGlassFromView:(UIView *)view {
    AxsLiquidGlassView *glass = objc_getAssociatedObject(view, &AxsLiquidGlassAssociatedViewKey);
    if (!glass) {
        return;
    }
    [glass removeFromSuperview];
    objc_setAssociatedObject(view, &AxsLiquidGlassAssociatedViewKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self.axs_liquidglass_hosts removeObject:view];
}

- (void)axs_liquidglass_refreshAll {
    dispatch_async(dispatch_get_main_queue(), ^{
        for (UIView *host in self.axs_liquidglass_hosts.allObjects) {
            AxsLiquidGlassView *glass = objc_getAssociatedObject(host, &AxsLiquidGlassAssociatedViewKey);
            if (!glass) {
                continue;
            }
            if (![self axs_liquidglass_shouldApplyFeature:glass.axs_liquidglass_feature]) {
                [self axs_liquidglass_removeGlassFromView:host];
                continue;
            }
            [glass axs_liquidglass_syncWithHostView:host];
            [glass axs_liquidglass_reloadConfiguration];
        }
        [AxsLiquidGlassScene.axs_liquidglass_shared axs_liquidglass_invalidateAll];
    });
}

- (void)axs_liquidglass_applyApertureTextColorToView:(UIView *)view {
    if (![self axs_liquidglass_shouldApplyFeature:AxsLiquidGlassFeatureDynamicIsland]) {
        return;
    }
    AxsLiquidGlassConfig *config = AxsLiquidGlassConfig.axs_liquidglass_shared;
    NSString *mode = [config axs_liquidglass_stringForKey:AxsLiquidGlassKeyDynamicIslandTextMode];
    if (mode.length == 0 || [mode isEqualToString:@"native"]) {
        return;
    }
    BOOL dark = view.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    UIColor *color = nil;
    if ([mode isEqualToString:@"adaptive"]) {
        color = dark ? UIColor.whiteColor : UIColor.blackColor;
    } else {
        color = [AxsLiquidGlassMaterial axs_liquidglass_colorFromHexString:
                 [config axs_liquidglass_stringForKey:AxsLiquidGlassKeyDynamicIslandColor1]];
    }
    if (!color) {
        return;
    }
    [self axs_liquidglass_applyTextColor:color toView:view];
}

- (void)axs_liquidglass_applyTextColor:(UIColor *)color toView:(UIView *)view {
    if ([view isKindOfClass:[UILabel class]]) {
        ((UILabel *)view).textColor = color;
    } else if ([view isKindOfClass:[UIButton class]]) {
        [(UIButton *)view setTitleColor:color forState:UIControlStateNormal];
    }
    for (UIView *subview in view.subviews) {
        [self axs_liquidglass_applyTextColor:color toView:subview];
    }
}

@end
