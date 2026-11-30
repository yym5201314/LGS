#import "AxsLiquidGlassConfig.h"
#import "AxsLiquidGlassPreferences.h"

NSString * const AxsLiquidGlassKeyEnabled = @"enabled";
NSString * const AxsLiquidGlassKeyRefractionStrength = @"glassRefractionStrength";
NSString * const AxsLiquidGlassKeyBlurRadius = @"glassBlurRadius";
NSString * const AxsLiquidGlassKeyEdgeWidth = @"glassRefractionEdgeDistance";
NSString * const AxsLiquidGlassKeyOuterEdgeWidth = @"glassRefractionOuterEdgeDistance";
NSString * const AxsLiquidGlassKeyMeshResolution = @"glassMeshCornerResolution";
NSString * const AxsLiquidGlassKeyCoverRefractionStrength = @"coverGlassRefractionStrength";
NSString * const AxsLiquidGlassKeyCoverBlurRadius = @"coverGlassBlurRadius";
NSString * const AxsLiquidGlassKeyCoverEdgeWidth = @"coverGlassRefractionEdgeDistance";
NSString * const AxsLiquidGlassKeyCoverOuterEdgeWidth = @"coverGlassRefractionOuterEdgeDistance";
NSString * const AxsLiquidGlassKeyCoverMeshResolution = @"coverGlassMeshCornerResolution";
NSString * const AxsLiquidGlassKeyKeyboardCornerRadius = @"keyboardCornerRadius";
NSString * const AxsLiquidGlassKeyKeyboardForceDarkMode = @"keyboardForceDarkMode";
NSString * const AxsLiquidGlassKeyControlCenterDimming = @"controlCenterBlackBackground";
NSString * const AxsLiquidGlassKeyControlCenterBlurWeight = @"controlCenterBackgroundWeighting";
NSString * const AxsLiquidGlassKeyWidgetBlurWeight = @"widgetHomeScreenBackgroundWeighting";
NSString * const AxsLiquidGlassKeyNotificationCenterOpacity = @"notificationCenterBackgroundOpacity";
NSString * const AxsLiquidGlassKeyNotificationCenterAdaptive = @"notificationCenterAdaptiveBackground";
NSString * const AxsLiquidGlassKeyFolderBlurWeight = @"folderBackgroundWeighting";
NSString * const AxsLiquidGlassKeyDynamicIslandGlass = @"dynamicIslandLiquidGlass";
NSString * const AxsLiquidGlassKeyDynamicIslandGlow = @"apertureGlow";
NSString * const AxsLiquidGlassKeyDynamicIslandTextMode = @"apertureTextColorMode";
NSString * const AxsLiquidGlassKeyDynamicIslandColor1 = @"apertureGradientColor1";
NSString * const AxsLiquidGlassKeyDynamicIslandColor2 = @"apertureGradientColor2";
NSString * const AxsLiquidGlassKeyDynamicIslandColor3 = @"apertureGradientColor3";
NSString * const AxsLiquidGlassKeyDynamicIslandColor4 = @"apertureGradientColor4";
NSString * const AxsLiquidGlassKeyDynamicIslandColor5 = @"apertureGradientColor5";

static NSDictionary<NSNumber *, NSString *> *axs_liquidglass_feature_keys(void) {
    static NSDictionary<NSNumber *, NSString *> *keys;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        keys = @{
            @(AxsLiquidGlassFeatureDynamicIsland) : @"dynamicIsland",
            @(AxsLiquidGlassFeatureDock) : @"dock",
            @(AxsLiquidGlassFeatureTabBar) : @"tabBar",
            @(AxsLiquidGlassFeatureControlCenter) : @"controlCenter",
            @(AxsLiquidGlassFeatureVolumeHUD) : @"volumeHUD",
            @(AxsLiquidGlassFeatureNotificationCenter) : @"notificationCenter",
            @(AxsLiquidGlassFeatureContextMenu) : @"contextMenu",
            @(AxsLiquidGlassFeatureAppLibrary) : @"appLibrary",
            @(AxsLiquidGlassFeatureFolder) : @"folder",
            @(AxsLiquidGlassFeatureWidget) : @"widget",
            @(AxsLiquidGlassFeatureQuickActions) : @"quickActions",
            @(AxsLiquidGlassFeatureKeyboard) : @"keyboard",
            @(AxsLiquidGlassFeatureSwitch) : @"switch",
            @(AxsLiquidGlassFeatureSlider) : @"slider",
            @(AxsLiquidGlassFeatureLockScreenPasscode) : @"lockScreenPasscode",
            @(AxsLiquidGlassFeatureLockScreenCover) : @"lockScreenCover",
        };
    });
    return keys;
}

// Mirrors the panel defaults so a missing key behaves like a fresh install.
static NSDictionary<NSString *, id> *axs_liquidglass_default_values(void) {
    static NSDictionary<NSString *, id> *defaults;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        defaults = @{
            AxsLiquidGlassKeyRefractionStrength : @20.0,
            AxsLiquidGlassKeyBlurRadius : @2.0,
            AxsLiquidGlassKeyEdgeWidth : @12.0,
            AxsLiquidGlassKeyOuterEdgeWidth : @2.0,
            AxsLiquidGlassKeyMeshResolution : @12.0,
            AxsLiquidGlassKeyCoverRefractionStrength : @50.0,
            AxsLiquidGlassKeyCoverBlurRadius : @0.0,
            AxsLiquidGlassKeyCoverEdgeWidth : @38.0,
            AxsLiquidGlassKeyCoverOuterEdgeWidth : @2.5,
            AxsLiquidGlassKeyCoverMeshResolution : @12.0,
            AxsLiquidGlassKeyKeyboardCornerRadius : @30.0,
            AxsLiquidGlassKeyKeyboardForceDarkMode : @NO,
            AxsLiquidGlassKeyControlCenterDimming : @NO,
            AxsLiquidGlassKeyControlCenterBlurWeight : @1.0,
            AxsLiquidGlassKeyWidgetBlurWeight : @1.0,
            AxsLiquidGlassKeyNotificationCenterOpacity : @0.25,
            AxsLiquidGlassKeyNotificationCenterAdaptive : @NO,
            AxsLiquidGlassKeyFolderBlurWeight : @1.0,
            AxsLiquidGlassKeyDynamicIslandGlass : @YES,
            AxsLiquidGlassKeyDynamicIslandGlow : @YES,
            AxsLiquidGlassKeyDynamicIslandTextMode : @"gradient",
            AxsLiquidGlassKeyDynamicIslandColor1 : @"#FAFDFF",
            AxsLiquidGlassKeyDynamicIslandColor2 : @"#B8E8FF",
            AxsLiquidGlassKeyDynamicIslandColor3 : @"#9EB3FF",
            AxsLiquidGlassKeyDynamicIslandColor4 : @"#D1ABFF",
            AxsLiquidGlassKeyDynamicIslandColor5 : @"#FFC7F0",
        };
    });
    return defaults;
}

NSString *axs_liquidglass_key_for_feature(AxsLiquidGlassFeature feature) {
    return axs_liquidglass_feature_keys()[@(feature)];
}

@interface AxsLiquidGlassConfig ()
@property (atomic, copy) NSDictionary *snapshot;
@property (nonatomic, strong) dispatch_queue_t reloadQueue;
@end

static void axs_liquidglass_preferencesDidChange(CFNotificationCenterRef center, void *observer,
                                          CFStringRef name, const void *object, CFDictionaryRef info) {
    AxsLiquidGlassConfig *config = (__bridge AxsLiquidGlassConfig *)observer;
    dispatch_async(config.reloadQueue, ^{
        [config axs_liquidglass_reload];
    });
}

@implementation AxsLiquidGlassConfig

+ (instancetype)axs_liquidglass_shared {
    static AxsLiquidGlassConfig *instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[self alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _reloadQueue = dispatch_queue_create("com.axs.liquidglass.preferences", DISPATCH_QUEUE_SERIAL);
        [self axs_liquidglass_reload];
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
            (__bridge const void *)self, axs_liquidglass_preferencesDidChange,
            (__bridge CFStringRef)AxsLiquidGlassPreferencesChanged, NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately);
        // Close the window between the first read and observer registration.
        dispatch_async(_reloadQueue, ^{ [self axs_liquidglass_reload]; });
    }
    return self;
}

- (void)axs_liquidglass_reload {
    self.snapshot = axs_liquidglass_readPreferences();
    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:AxsLiquidGlassPreferencesChanged object:self];
    });
}

- (id)axs_liquidglass_valueForKey:(NSString *)key defaultValue:(id)defaultValue {
    id value = self.snapshot[key];
    return value ?: defaultValue;
}

- (BOOL)axs_liquidglass_isEnabled {
    id value = [self axs_liquidglass_valueForKey:AxsLiquidGlassKeyEnabled defaultValue:@NO];
    return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}

- (BOOL)axs_liquidglass_isFeatureEnabled:(AxsLiquidGlassFeature)feature {
    NSString *key = axs_liquidglass_key_for_feature(feature);
    if (key.length == 0 || !self.axs_liquidglass_isEnabled) {
        return NO;
    }
    return [self axs_liquidglass_boolForKey:key];
}

- (BOOL)axs_liquidglass_boolForKey:(NSString *)key {
    if (key.length == 0) {
        return NO;
    }
    id value = [self axs_liquidglass_valueForKey:key defaultValue:axs_liquidglass_default_values()[key]];
    return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}

- (double)axs_liquidglass_doubleForKey:(NSString *)key {
    if (key.length == 0) {
        return 0.0;
    }
    id value = [self axs_liquidglass_valueForKey:key defaultValue:axs_liquidglass_default_values()[key]];
    return [value isKindOfClass:[NSNumber class]] ? [value doubleValue] : 0.0;
}

- (NSString *)axs_liquidglass_stringForKey:(NSString *)key {
    id value = [self axs_liquidglass_valueForKey:key defaultValue:axs_liquidglass_default_values()[key]];
    return [value isKindOfClass:[NSString class]] ? value : nil;
}

- (double)axs_liquidglass_refractionStrengthForCover:(BOOL)cover {
    return [self axs_liquidglass_doubleForKey:cover ? AxsLiquidGlassKeyCoverRefractionStrength
                                             : AxsLiquidGlassKeyRefractionStrength];
}

- (double)axs_liquidglass_blurRadiusForCover:(BOOL)cover {
    return [self axs_liquidglass_doubleForKey:cover ? AxsLiquidGlassKeyCoverBlurRadius
                                             : AxsLiquidGlassKeyBlurRadius];
}

- (double)axs_liquidglass_edgeWidthForCover:(BOOL)cover {
    return [self axs_liquidglass_doubleForKey:cover ? AxsLiquidGlassKeyCoverEdgeWidth
                                             : AxsLiquidGlassKeyEdgeWidth];
}

- (double)axs_liquidglass_outerEdgeWidthForCover:(BOOL)cover {
    return [self axs_liquidglass_doubleForKey:cover ? AxsLiquidGlassKeyCoverOuterEdgeWidth
                                             : AxsLiquidGlassKeyOuterEdgeWidth];
}

- (double)axs_liquidglass_meshResolutionForCover:(BOOL)cover {
    return [self axs_liquidglass_doubleForKey:cover ? AxsLiquidGlassKeyCoverMeshResolution
                                             : AxsLiquidGlassKeyMeshResolution];
}

- (void)dealloc {
    CFNotificationCenterRemoveEveryObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                            (__bridge const void *)self);
}

@end
