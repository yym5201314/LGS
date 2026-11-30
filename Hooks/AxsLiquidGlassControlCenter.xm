#import <UIKit/UIKit.h>
#import "AxsLiquidGlassEffects.h"
#import "AxsLiquidGlassPrivate.h"
#import "AxsLiquidGlassScene.h"

%hook CCUIContentModuleContentContainerView

- (void)didMoveToSuperview {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureControlCenter];
}

%end

%hook CCUIModuleCollectionViewController

- (void)_setupAndAddModuleViewControllerToHierarchy:(id)controller {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self.view
                                                                          feature:AxsLiquidGlassFeatureControlCenter];
}

%end

%hook CCUIModularControlCenterOverlayViewController

- (void)presentAnimated:(BOOL)animated withCompletionHandler:(void (^)(void))handler {
    %orig;
    // A newly presented overlay sits above a different backdrop.
    [AxsLiquidGlassScene.axs_liquidglass_shared axs_liquidglass_invalidateAll];
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self.view
                                                                          feature:AxsLiquidGlassFeatureControlCenter];
}

%end

%hook CCUISteppedSliderView

- (void)layoutElasticContentViews {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureSlider];
}

%end
