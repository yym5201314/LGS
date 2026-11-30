#import "AxsLiquidGlassView.h"
#import "AxsLiquidGlassConfig.h"
#import "AxsLiquidGlassMetal.h"
#import "AxsLiquidGlassRecipeStore.h"
#import "AxsLiquidGlassRenderer.h"
#import "AxsLiquidGlassScene.h"

static NSHashTable<AxsLiquidGlassView *> *axs_liquidglass_live_views(void) {
    static NSHashTable<AxsLiquidGlassView *> *views;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        views = [NSHashTable weakObjectsHashTable];
    });
    return views;
}

@interface AxsLiquidGlassView ()
@property (nonatomic, strong) UIVisualEffectView *axs_liquidglass_fallbackView;
@property (nonatomic, strong) AxsLiquidGlassRenderer *axs_liquidglass_renderer;
@property (nonatomic, strong) AxsLiquidGlassMaterial *axs_liquidglass_material;
@property (nonatomic, strong) CAGradientLayer *axs_liquidglass_tintLayer;
@property (nonatomic, assign, getter=axs_liquidglass_isCover) BOOL axs_liquidglass_cover;

- (void)axs_liquidglass_setupWithFeature:(AxsLiquidGlassFeature)feature cover:(BOOL)cover;
@end

@implementation AxsLiquidGlassView

+ (instancetype)axs_liquidglass_viewWithFeature:(AxsLiquidGlassFeature)feature cover:(BOOL)cover {
    AxsLiquidGlassView *view = [[self alloc] initWithFrame:CGRectZero];
    [view axs_liquidglass_setupWithFeature:feature cover:cover];
    return view;
}

- (void)axs_liquidglass_setupWithFeature:(AxsLiquidGlassFeature)feature cover:(BOOL)cover {
    _axs_liquidglass_feature = feature;
    _axs_liquidglass_cover = cover;
    // A non-interactive view never receives touches, so no hit-test override is needed.
    self.userInteractionEnabled = NO;
    self.backgroundColor = UIColor.clearColor;
    self.opaque = NO;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.layer.masksToBounds = YES;

    // The blur stays visible until the first Metal frame is committed, and permanently
    // when Metal or the shader sources are unavailable.
    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterial];
    _axs_liquidglass_fallbackView = [[UIVisualEffectView alloc] initWithEffect:blur];
    _axs_liquidglass_fallbackView.userInteractionEnabled = NO;
    _axs_liquidglass_fallbackView.autoresizingMask =
        UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self addSubview:_axs_liquidglass_fallbackView];

    if (AxsLiquidGlassMetal.axs_liquidglass_shared.axs_liquidglass_isAvailable &&
        axs_liquidglass_live_views().count < 16) {
        // Each surface owns a CAMetalLayer; beyond this budget the blurred
        // fallback keeps memory and GPU cost bounded on control-heavy screens.
        _axs_liquidglass_renderer = [[AxsLiquidGlassRenderer alloc] initWithFrame:self.bounds];
        _axs_liquidglass_renderer.autoresizingMask =
            UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        __weak typeof(self) weakSelf = self;
        _axs_liquidglass_renderer.axs_liquidglass_onFirstFrame = ^{
            [weakSelf axs_liquidglass_revealRenderer];
        };
        [self addSubview:_axs_liquidglass_renderer];
        [_axs_liquidglass_renderer axs_liquidglass_configure];
    }

    _axs_liquidglass_tintLayer = [CAGradientLayer layer];
    _axs_liquidglass_tintLayer.hidden = YES;
    _axs_liquidglass_tintLayer.startPoint = CGPointMake(0.0, 0.0);
    _axs_liquidglass_tintLayer.endPoint = CGPointMake(1.0, 1.0);
    _axs_liquidglass_tintLayer.opacity = 0.22f;
    [self.layer addSublayer:_axs_liquidglass_tintLayer];

    [axs_liquidglass_live_views() addObject:self];
    [self axs_liquidglass_reloadConfiguration];
}

- (void)dealloc {
    [axs_liquidglass_live_views() removeObject:self];
    [self.axs_liquidglass_renderer axs_liquidglass_invalidate];
}

- (void)axs_liquidglass_revealRenderer {
    self.axs_liquidglass_fallbackView.hidden = YES;
}

- (void)axs_liquidglass_reloadConfiguration {
    AxsLiquidGlassConfig *config = AxsLiquidGlassConfig.axs_liquidglass_shared;
    BOOL cover = self.axs_liquidglass_isCover;
    BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    NSDictionary *recipe = [AxsLiquidGlassRecipeStore.axs_liquidglass_shared
                            axs_liquidglass_baseTabRecipeForDarkMode:dark];
    AxsLiquidGlassMaterial *material = [AxsLiquidGlassMaterial axs_liquidglass_materialWithRecipe:recipe];
    material.axs_liquidglass_dark = dark;
    material.axs_liquidglass_refractionStrength = [config axs_liquidglass_refractionStrengthForCover:cover];
    material.axs_liquidglass_blurRadius = [config axs_liquidglass_blurRadiusForCover:cover];
    material.axs_liquidglass_edgeWidth = [config axs_liquidglass_edgeWidthForCover:cover];
    material.axs_liquidglass_outerEdgeWidth = [config axs_liquidglass_outerEdgeWidthForCover:cover];
    material.axs_liquidglass_meshResolution = [config axs_liquidglass_meshResolutionForCover:cover];
    if (self.axs_liquidglass_feature == AxsLiquidGlassFeatureNotificationCenter) {
        material.axs_liquidglass_opacity =
            [config axs_liquidglass_doubleForKey:AxsLiquidGlassKeyNotificationCenterOpacity];
        if ([config axs_liquidglass_boolForKey:AxsLiquidGlassKeyNotificationCenterAdaptive]) {
            // Adaptive background keeps notification text readable over bright wallpaper.
            material.axs_liquidglass_opacity = MAX(material.axs_liquidglass_opacity, 0.45);
        }
    } else if (self.axs_liquidglass_feature == AxsLiquidGlassFeatureControlCenter) {
        double weight = [config axs_liquidglass_doubleForKey:AxsLiquidGlassKeyControlCenterBlurWeight];
        material.axs_liquidglass_blurRadius *= MAX(0.0, weight);
    } else if (self.axs_liquidglass_feature == AxsLiquidGlassFeatureWidget) {
        double weight = [config axs_liquidglass_doubleForKey:AxsLiquidGlassKeyWidgetBlurWeight];
        material.axs_liquidglass_blurRadius *= MAX(0.0, weight);
    } else if (self.axs_liquidglass_feature == AxsLiquidGlassFeatureFolder) {
        double weight = [config axs_liquidglass_doubleForKey:AxsLiquidGlassKeyFolderBlurWeight];
        material.axs_liquidglass_blurRadius *= MAX(0.0, weight);
    }
    self.axs_liquidglass_material = material;
    [self axs_liquidglass_updateTintWithConfig:config];

    if (self.axs_liquidglass_renderer == nil) {
        // Without Metal the blurred material remains the whole effect.
        self.axs_liquidglass_fallbackView.hidden = NO;
    }
    self.axs_liquidglass_renderer.axs_liquidglass_material = material;
    [self axs_liquidglass_updateCornerRadius];
    [self.axs_liquidglass_renderer axs_liquidglass_refresh];
}

- (void)axs_liquidglass_updateTintWithConfig:(AxsLiquidGlassConfig *)config {
    if (self.axs_liquidglass_feature == AxsLiquidGlassFeatureControlCenter &&
        [config axs_liquidglass_boolForKey:AxsLiquidGlassKeyControlCenterDimming]) {
        CGColorRef black = UIColor.blackColor.CGColor;
        self.axs_liquidglass_tintLayer.colors = @[(__bridge id)black, (__bridge id)black];
        self.axs_liquidglass_tintLayer.locations = @[@0.0, @1.0];
        self.axs_liquidglass_tintLayer.opacity = 0.18f;
        self.axs_liquidglass_tintLayer.hidden = NO;
        return;
    }
    BOOL island = self.axs_liquidglass_feature == AxsLiquidGlassFeatureDynamicIsland;
    BOOL glow = [config axs_liquidglass_boolForKey:AxsLiquidGlassKeyDynamicIslandGlow];
    if (!island || !glow) {
        self.axs_liquidglass_tintLayer.hidden = YES;
        return;
    }
    NSArray<NSString *> *keys = @[
        AxsLiquidGlassKeyDynamicIslandColor1,
        AxsLiquidGlassKeyDynamicIslandColor2,
        AxsLiquidGlassKeyDynamicIslandColor3,
        AxsLiquidGlassKeyDynamicIslandColor4,
        AxsLiquidGlassKeyDynamicIslandColor5,
    ];
    NSMutableArray *colors = [NSMutableArray array];
    for (NSString *key in keys) {
        UIColor *color = [AxsLiquidGlassMaterial axs_liquidglass_colorFromHexString:
                          [config axs_liquidglass_stringForKey:key]];
        if (color) {
            [colors addObject:(__bridge id)color.CGColor];
        }
    }
    if (colors.count < 2) {
        self.axs_liquidglass_tintLayer.hidden = YES;
        return;
    }
    NSMutableArray<NSNumber *> *locations = [NSMutableArray arrayWithCapacity:colors.count];
    for (NSUInteger index = 0; index < colors.count; index++) {
        [locations addObject:@((double)index / (double)(colors.count - 1))];
    }
    self.axs_liquidglass_tintLayer.colors = colors;
    self.axs_liquidglass_tintLayer.locations = locations;
    self.axs_liquidglass_tintLayer.opacity = 0.22f;
    self.axs_liquidglass_tintLayer.hidden = NO;
}

- (void)axs_liquidglass_syncWithHostView:(UIView *)hostView {
    if (!hostView) {
        return;
    }
    // UIVisualEffectView hosts keep the surface in contentView, whose bounds are
    // the ones the glass must cover.
    UIView *reference = (self.superview && self.superview != hostView) ? self.superview : hostView;
    if (!CGRectEqualToRect(self.frame, reference.bounds)) {
        self.frame = reference.bounds;
    }
    self.axs_liquidglass_cornerRadius = MAX(0.0, hostView.layer.cornerRadius);
    [self axs_liquidglass_updateCornerRadius];
}

- (void)axs_liquidglass_updateCornerRadius {
    CGFloat radius = self.axs_liquidglass_cornerRadius;
    self.layer.cornerRadius = radius;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.axs_liquidglass_tintLayer.cornerRadius = radius;
    self.axs_liquidglass_renderer.axs_liquidglass_cornerRadius = radius;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.axs_liquidglass_fallbackView.frame = self.bounds;
    self.axs_liquidglass_renderer.frame = self.bounds;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.axs_liquidglass_tintLayer.frame = self.bounds;
    [CATransaction commit];
    [self axs_liquidglass_updateCornerRadius];
    // Layout is the cheapest point where a light/dark switch reaches the material.
    BOOL dark = self.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    if ([self.axs_liquidglass_material axs_liquidglass_isDark] != dark) {
        [self axs_liquidglass_reloadConfiguration];
    }
}

+ (void)axs_liquidglass_setCapturing:(BOOL)capturing forWindow:(UIWindow *)window {
    if (!window) {
        return;
    }
    for (AxsLiquidGlassView *view in axs_liquidglass_live_views().allObjects) {
        if (view.window != window) {
            continue;
        }
        view.hidden = capturing;
        [view.axs_liquidglass_renderer axs_liquidglass_setActive:!capturing];
    }
}

@end
