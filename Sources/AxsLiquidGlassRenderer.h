#pragma once

#import <UIKit/UIKit.h>
#import "AxsLiquidGlassMaterial.h"

// Draws the glass quad into its own CAMetalLayer. A display link drives the frames
// so the surface can be paused when the host leaves the window.
@interface AxsLiquidGlassRenderer : UIView

@property (nonatomic, strong, nullable) AxsLiquidGlassMaterial *axs_liquidglass_material;
@property (nonatomic, assign) CGFloat axs_liquidglass_cornerRadius;

// Runs on the main queue once the first glass frame has been committed.
@property (nonatomic, copy, nullable) dispatch_block_t axs_liquidglass_onFirstFrame;

- (void)axs_liquidglass_configure;
- (void)axs_liquidglass_refresh;
- (void)axs_liquidglass_setActive:(BOOL)active;
- (void)axs_liquidglass_invalidate;

@end
