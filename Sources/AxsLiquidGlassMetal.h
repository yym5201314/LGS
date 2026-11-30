#pragma once

#import <Foundation/Foundation.h>
#import <Metal/Metal.h>

// Shader modules are composed from the recovered .metal sources at runtime.
// Module names are stable identifiers, not file names.
extern NSString * const AxsLiquidGlassShaderModuleGlass;   // background + displacement + highlight + tab
extern NSString * const AxsLiquidGlassShaderModuleBlur;    // portable gaussian/variable blur
extern NSString * const AxsLiquidGlassShaderModuleControlCenter;
extern NSString * const AxsLiquidGlassShaderModuleRenderBox;
extern NSString * const AxsLiquidGlassShaderModuleLockScreen;

@interface AxsLiquidGlassMetal : NSObject

+ (instancetype)axs_liquidglass_shared;

@property (nonatomic, readonly, nullable) id<MTLDevice> axs_liquidglass_device;
@property (nonatomic, readonly, nullable) id<MTLCommandQueue> axs_liquidglass_queue;
@property (nonatomic, readonly) BOOL axs_liquidglass_isAvailable;

// Compiles the module synchronously on first use; later calls return the cached library.
- (nullable id<MTLLibrary>)axs_liquidglass_libraryForModule:(NSString *)module
                                                      error:(NSError **)error;

// Compiles in the background; the completion runs on the main queue.
- (void)axs_liquidglass_prepareModule:(NSString *)module
                           completion:(void (^_Nullable)(BOOL success))completion;

- (nullable id<MTLRenderPipelineState>)axs_liquidglass_pipelineForModule:(NSString *)module
                                                         vertexFunction:(NSString *)vertex
                                                       fragmentFunction:(NSString *)fragment
                                                            pixelFormat:(MTLPixelFormat)pixelFormat
                                                                  error:(NSError **)error;

@end
