#import <UIKit/UIKit.h>
#import "AxsLiquidGlassConfig.h"
#import "AxsLiquidGlassEffects.h"
#import "AxsLiquidGlassPrivate.h"

// This dylib is also injected into UIKit hosts so that the keyboard, fluid sliders
// and switches get the same material. Every hook defers the decision to the config.

%hook UIKBInputBackdropView

- (void)didMoveToSuperview {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureKeyboard];
}

- (void)layoutSubviews {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_syncGlassForView:self];
}

%end

%hook UIKBBackdropView

- (void)didMoveToSuperview {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureKeyboard];
}

- (void)layoutSubviews {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_syncGlassForView:self];
}

%end

%hook UIInputSetHostView

- (void)didMoveToSuperview {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureKeyboard];
}

%end

%hook UIKeyboardCandidateViewStyle

- (BOOL)arrowButtonBackgroundHidden {
    if ([AxsLiquidGlassEffects.axs_liquidglass_shared
            axs_liquidglass_shouldApplyFeature:AxsLiquidGlassFeatureKeyboard]) {
        return YES;
    }
    return %orig;
}

%end

%hook UIKBRenderConfig

- (BOOL)lightKeyboard {
    if ([AxsLiquidGlassEffects.axs_liquidglass_shared
            axs_liquidglass_shouldApplyFeature:AxsLiquidGlassFeatureKeyboard] &&
        [AxsLiquidGlassConfig.axs_liquidglass_shared
            axs_liquidglass_boolForKey:AxsLiquidGlassKeyKeyboardForceDarkMode]) {
        return NO;
    }
    return %orig;
}

%end

%hook _UISliderFluidVisualElement

- (void)didMoveToWindow {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachClassifiedGlassToView:self];
}

- (void)layoutSubviews {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachClassifiedGlassToView:self];
}

%end

%hook _UISlideriOSFluidVisualElement

- (void)didMoveToWindow {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachClassifiedGlassToView:self];
}

- (void)layoutSubviews {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachClassifiedGlassToView:self];
}

%end

%hook UISlider

- (void)didMoveToWindow {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureSlider];
}

%end

%hook UISwitch

- (void)didMoveToWindow {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureSwitch];
}

%end

%hook UITabBar

- (void)didMoveToWindow {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureTabBar];
}

%end
