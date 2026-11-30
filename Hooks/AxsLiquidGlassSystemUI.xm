#import <UIKit/UIKit.h>
#import "AxsLiquidGlassEffects.h"
#import "AxsLiquidGlassPrivate.h"
#import "AxsLiquidGlassScene.h"

// Generic material hosts. The classifier in AxsLiquidGlassEffects decides which
// subsystem a blur belongs to by inspecting the view and its ancestors, so one hook
// covers dock, folders, widgets, notification center and context menus.
%hook MTMaterialView

- (void)didMoveToWindow {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachClassifiedGlassToView:self];
}

%end

%hook UIVisualEffectView

- (void)didMoveToWindow {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachClassifiedGlassToView:self];
}

%end

%hook SBFolderBackgroundView

- (void)didMoveToWindow {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureFolder];
}

%end

%hook SBHLibraryCategoryPodBackgroundView

- (void)drawRect:(CGRect)rect {
    %orig;
    if (CGRectIsEmpty(self.bounds)) {
        return;
    }
    // Adding a subview while the receiver is drawing must wait for the next run loop.
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:weakSelf
                                                                              feature:AxsLiquidGlassFeatureAppLibrary];
    });
}

%end

%hook SBElasticSliderMaterialWrapperView

- (void)_setContinuousCornerRadius:(CGFloat)radius {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureSlider
                                                                     cornerRadius:radius];
}

%end

%hook CSQuickActionsButton

- (void)layoutSubviews {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureQuickActions];
}

%end

%hook SBPasscodeNumberPadButton

- (void)didMoveToWindow {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureLockScreenPasscode];
}

%end

%hook SBCoverSheetPanelBackgroundContainerView

- (void)didMoveToWindow {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureLockScreenCover];
}

%end

%hook NCNotificationShortLookView

- (void)didMoveToWindow {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureNotificationCenter];
}

%end

%hook NCNotificationShortLookViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_syncGlassForView:self.view];
}

%end

%hook _UIContextMenuListView

- (void)didAddSubview:(UIView *)subview {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureContextMenu];
}

%end

%hook SBSystemApertureContainerView

- (void)didMoveToWindow {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureDynamicIsland];
}

%end

%hook SBSystemApertureViewController

- (void)viewDidLayoutSubviews {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_syncGlassForView:self.view];
}

%end

%hook MRUWaveformView

- (void)didMoveToWindow {
    %orig;
    [AxsLiquidGlassEffects.axs_liquidglass_shared axs_liquidglass_attachGlassToView:self
                                                                          feature:AxsLiquidGlassFeatureVolumeHUD];
}

%end

%hook SBCoverSheetPresentationManager

- (void)coverSheetSlidingViewController:(id)controller prepareForPresentationTransitionForUserGesture:(BOOL)gesture {
    %orig;
    // The wallpaper behind the sheet changed, so the shared snapshot is stale.
    [AxsLiquidGlassScene.axs_liquidglass_shared axs_liquidglass_invalidateAll];
}

%end
