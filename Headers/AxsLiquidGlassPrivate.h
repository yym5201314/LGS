#pragma once

#import <UIKit/UIKit.h>

// Hook targets recovered from the reference binary (hooks/Hooks.md). Only the classes
// and selectors the tweak actually touches are declared here; everything else is
// reached through public UIView/UIViewController API so a missing private symbol
// cannot break the build.

@interface MTMaterialView : UIView
@end

@interface SBFolderBackgroundView : UIView
@end

@interface SBHLibraryCategoryPodBackgroundView : UIView
@end

@interface SBElasticSliderMaterialWrapperView : UIView
- (void)_setContinuousCornerRadius:(CGFloat)radius;
@end

@interface CSQuickActionsButton : UIView
@end

@interface SBPasscodeNumberPadButton : UIView
@end

@interface SBCoverSheetPanelBackgroundContainerView : UIView
@end

@interface NCNotificationShortLookView : UIView
@end

@interface NCNotificationShortLookViewController : UIViewController
@end

@interface _UIContextMenuListView : UIView
@end

@interface SBSystemApertureContainerView : UIView
@end

@interface SBSystemApertureViewController : UIViewController
@end

@interface MRUWaveformView : UIView
@end

@interface CCUIContentModuleContentContainerView : UIView
@end

@interface CCUIModuleCollectionViewController : UIViewController
@end

@interface CCUIModularControlCenterOverlayViewController : UIViewController
- (void)presentAnimated:(BOOL)animated withCompletionHandler:(void (^)(void))handler;
@end

@interface CCUISteppedSliderView : UIView
@end

@interface UIKBInputBackdropView : UIView
@end

@interface UIKBBackdropView : UIView
@end

@interface UIInputSetHostView : UIView
@end

@interface _UISliderFluidVisualElement : UIView
@end

@interface _UISlideriOSFluidVisualElement : UIView
@end
