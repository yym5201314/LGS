#pragma once

#import <UIKit/UIKit.h>
#import "AxsLiquidGlassConfig.h"
#import "AxsLiquidGlassMaterial.h"

// A pass-through glass surface that renders the captured backdrop through the
// recovered optics shader. It never becomes first responder or swallows touches.
@interface AxsLiquidGlassView : UIView

+ (instancetype)axs_liquidglass_viewWithFeature:(AxsLiquidGlassFeature)feature cover:(BOOL)cover;

@property (nonatomic, readonly) AxsLiquidGlassFeature axs_liquidglass_feature;
@property (nonatomic, assign) CGFloat axs_liquidglass_cornerRadius;

- (void)axs_liquidglass_syncWithHostView:(UIView *)hostView;
- (void)axs_liquidglass_reloadConfiguration;

// Hides every live surface inside the window while its backdrop is snapshotted.
+ (void)axs_liquidglass_setCapturing:(BOOL)capturing forWindow:(UIWindow *)window;

@end
