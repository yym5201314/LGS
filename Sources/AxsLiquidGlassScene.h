#pragma once

#import <UIKit/UIKit.h>
#import <Metal/Metal.h>

// Snapshots the content behind the glass overlays once per window and shares the
// resulting texture between every glass surface that samples it.
@interface AxsLiquidGlassScene : NSObject

+ (instancetype)axs_liquidglass_shared;

- (nullable id<MTLTexture>)axs_liquidglass_textureForWindow:(UIWindow *)window;
- (void)axs_liquidglass_invalidateForWindow:(UIWindow *)window;
- (void)axs_liquidglass_invalidateAll;

@end
