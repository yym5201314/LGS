#pragma once

#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, AxsLiquidGlassFeature) {
    AxsLiquidGlassFeatureDynamicIsland = 0,
    AxsLiquidGlassFeatureDock,
    AxsLiquidGlassFeatureTabBar,
    AxsLiquidGlassFeatureControlCenter,
    AxsLiquidGlassFeatureVolumeHUD,
    AxsLiquidGlassFeatureNotificationCenter,
    AxsLiquidGlassFeatureContextMenu,
    AxsLiquidGlassFeatureAppLibrary,
    AxsLiquidGlassFeatureFolder,
    AxsLiquidGlassFeatureWidget,
    AxsLiquidGlassFeatureQuickActions,
    AxsLiquidGlassFeatureKeyboard,
    AxsLiquidGlassFeatureSwitch,
    AxsLiquidGlassFeatureSlider,
    AxsLiquidGlassFeatureLockScreenPasscode,
    AxsLiquidGlassFeatureLockScreenCover,
};

extern NSString * const AxsLiquidGlassKeyEnabled;
extern NSString * const AxsLiquidGlassKeyRefractionStrength;
extern NSString * const AxsLiquidGlassKeyBlurRadius;
extern NSString * const AxsLiquidGlassKeyEdgeWidth;
extern NSString * const AxsLiquidGlassKeyOuterEdgeWidth;
extern NSString * const AxsLiquidGlassKeyMeshResolution;
extern NSString * const AxsLiquidGlassKeyCoverRefractionStrength;
extern NSString * const AxsLiquidGlassKeyCoverBlurRadius;
extern NSString * const AxsLiquidGlassKeyCoverEdgeWidth;
extern NSString * const AxsLiquidGlassKeyCoverOuterEdgeWidth;
extern NSString * const AxsLiquidGlassKeyCoverMeshResolution;
extern NSString * const AxsLiquidGlassKeyKeyboardCornerRadius;
extern NSString * const AxsLiquidGlassKeyKeyboardForceDarkMode;
extern NSString * const AxsLiquidGlassKeyControlCenterDimming;
extern NSString * const AxsLiquidGlassKeyControlCenterBlurWeight;
extern NSString * const AxsLiquidGlassKeyWidgetBlurWeight;
extern NSString * const AxsLiquidGlassKeyNotificationCenterOpacity;
extern NSString * const AxsLiquidGlassKeyNotificationCenterAdaptive;
extern NSString * const AxsLiquidGlassKeyFolderBlurWeight;
extern NSString * const AxsLiquidGlassKeyDynamicIslandGlass;
extern NSString * const AxsLiquidGlassKeyDynamicIslandGlow;
extern NSString * const AxsLiquidGlassKeyDynamicIslandTextMode;
extern NSString * const AxsLiquidGlassKeyDynamicIslandColor1;
extern NSString * const AxsLiquidGlassKeyDynamicIslandColor2;
extern NSString * const AxsLiquidGlassKeyDynamicIslandColor3;
extern NSString * const AxsLiquidGlassKeyDynamicIslandColor4;
extern NSString * const AxsLiquidGlassKeyDynamicIslandColor5;

// Returns nil for an unknown feature so callers cannot silently treat it as enabled.
NSString *axs_liquidglass_key_for_feature(AxsLiquidGlassFeature feature);

@interface AxsLiquidGlassConfig : NSObject
+ (instancetype)axs_liquidglass_shared;

- (BOOL)axs_liquidglass_isEnabled;
- (BOOL)axs_liquidglass_isFeatureEnabled:(AxsLiquidGlassFeature)feature;
- (BOOL)axs_liquidglass_boolForKey:(NSString *)key;
- (double)axs_liquidglass_doubleForKey:(NSString *)key;
- (NSString *)axs_liquidglass_stringForKey:(NSString *)key;

// Shared glass parameters; the lock-screen cover keeps its own values.
- (double)axs_liquidglass_refractionStrengthForCover:(BOOL)cover;
- (double)axs_liquidglass_blurRadiusForCover:(BOOL)cover;
- (double)axs_liquidglass_edgeWidthForCover:(BOOL)cover;
- (double)axs_liquidglass_outerEdgeWidthForCover:(BOOL)cover;
- (double)axs_liquidglass_meshResolutionForCover:(BOOL)cover;

- (void)axs_liquidglass_reload;
@end
