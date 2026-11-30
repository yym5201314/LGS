#import "AxsLiquidGlassRenderer.h"
#import <QuartzCore/QuartzCore.h>
#import <QuartzCore/CAMetalLayer.h>
#import "AxsLiquidGlassMetal.h"
#import "AxsLiquidGlassScene.h"

typedef struct {
    vector_float4 rect;
    vector_float4 screen;
} axs_liquidglass_geometry_t;

_Static_assert(sizeof(axs_liquidglass_geometry_t) == 32, "geometry must match the Metal struct");

@interface AxsLiquidGlassRenderer ()
@property (nonatomic, strong, nullable) CAMetalLayer *axs_liquidglass_metalLayer;
@property (nonatomic, strong, nullable) CADisplayLink *axs_liquidglass_displayLink;
@property (nonatomic, assign) BOOL axs_liquidglass_hasRenderedFrame;
@property (nonatomic, assign) BOOL axs_liquidglass_reportedFailure;
@end

@implementation AxsLiquidGlassRenderer

- (void)dealloc {
    [self axs_liquidglass_invalidate];
}

- (void)axs_liquidglass_configure {
    if (self.axs_liquidglass_metalLayer) {
        return;
    }
    self.userInteractionEnabled = NO;
    self.opaque = NO;
    self.backgroundColor = UIColor.clearColor;
    self.layer.masksToBounds = YES;
    AxsLiquidGlassMetal *metal = AxsLiquidGlassMetal.axs_liquidglass_shared;
    if (!metal.axs_liquidglass_isAvailable) {
        return;
    }
    CAMetalLayer *layer = [CAMetalLayer layer];
    layer.device = metal.axs_liquidglass_device;
    layer.pixelFormat = MTLPixelFormatBGRA8Unorm_srgb;
    layer.framebufferOnly = YES;
    layer.opaque = NO;
    layer.maximumDrawableCount = 3;
    layer.presentsWithTransaction = NO;
    layer.contentsScale = self.traitCollection.displayScale;
    [self.layer addSublayer:layer];
    self.axs_liquidglass_metalLayer = layer;

    CADisplayLink *link = [CADisplayLink displayLinkWithTarget:self
                                                      selector:@selector(axs_liquidglass_step:)];
    link.preferredFramesPerSecond = UIAccessibilityIsReduceMotionEnabled() ? 10 : 30;
    [link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    link.paused = YES;
    self.axs_liquidglass_displayLink = link;

    __weak typeof(self) weakSelf = self;
    [metal axs_liquidglass_prepareModule:AxsLiquidGlassShaderModuleGlass completion:^(BOOL success) {
        if (success) {
            [weakSelf axs_liquidglass_setActive:weakSelf.window != nil];
            [weakSelf axs_liquidglass_refresh];
        }
    }];
}

- (void)axs_liquidglass_invalidate {
    [self.axs_liquidglass_displayLink invalidate];
    self.axs_liquidglass_displayLink = nil;
    [self.axs_liquidglass_metalLayer removeFromSuperlayer];
    self.axs_liquidglass_metalLayer = nil;
}

- (void)axs_liquidglass_setActive:(BOOL)active {
    self.axs_liquidglass_displayLink.paused = !active;
}

- (void)axs_liquidglass_refresh {
    [AxsLiquidGlassScene.axs_liquidglass_shared axs_liquidglass_invalidateForWindow:self.window];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CAMetalLayer *layer = self.axs_liquidglass_metalLayer;
    if (!layer) {
        return;
    }
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    layer.frame = self.bounds;
    CGFloat scale = MAX(1.0, self.traitCollection.displayScale);
    layer.contentsScale = scale;
    layer.drawableSize = CGSizeMake(MAX(1.0, self.bounds.size.width * scale),
                                    MAX(1.0, self.bounds.size.height * scale));
    [CATransaction commit];
    if (self.axs_liquidglass_material && self.window) {
        [self axs_liquidglass_setActive:YES];
    }
}

- (void)axs_liquidglass_step:(CADisplayLink *)link {
    [self axs_liquidglass_drawFrame];
}

- (void)axs_liquidglass_drawFrame {
    CAMetalLayer *layer = self.axs_liquidglass_metalLayer;
    if (!layer || !self.axs_liquidglass_material || !self.window) {
        return;
    }
    CGSize windowSize = self.window.bounds.size;
    CGSize surfaceSize = self.bounds.size;
    if (windowSize.width < 1.0 || windowSize.height < 1.0 ||
        surfaceSize.width < 1.0 || surfaceSize.height < 1.0) {
        return;
    }

    AxsLiquidGlassMetal *metal = AxsLiquidGlassMetal.axs_liquidglass_shared;
    NSError *error = nil;
    id<MTLRenderPipelineState> pipeline =
        [metal axs_liquidglass_pipelineForModule:AxsLiquidGlassShaderModuleGlass
                                  vertexFunction:@"axs_liquidglass_vertex"
                                fragmentFunction:@"lg_portable_background"
                                     pixelFormat:layer.pixelFormat
                                           error:&error];
    if (!pipeline) {
        if (!self.axs_liquidglass_reportedFailure) {
            self.axs_liquidglass_reportedFailure = YES;
            NSLog(@"[LiquidGlass] glass pipeline unavailable: %@", error.localizedDescription);
        }
        return;
    }

    id<MTLTexture> source = [AxsLiquidGlassScene.axs_liquidglass_shared
                             axs_liquidglass_textureForWindow:self.window];
    if (!source) {
        return;
    }
    id<CAMetalDrawable> drawable = layer.nextDrawable;
    if (!drawable) {
        return;
    }

    CGRect frameInWindow = [self convertRect:self.bounds toView:self.window];
    axs_liquidglass_geometry_t geometry = {0};
    geometry.rect = simd_make_float4((float)frameInWindow.origin.x, (float)frameInWindow.origin.y,
                                     (float)frameInWindow.size.width, (float)frameInWindow.size.height);
    geometry.screen = simd_make_float4((float)windowSize.width, (float)windowSize.height, 0.0f, 0.0f);

    AxsLiquidGlassBackgroundSDFUniforms uniforms =
        [self.axs_liquidglass_material axs_liquidglass_uniformsForSize:surfaceSize
                                                         cornerRadius:self.axs_liquidglass_cornerRadius];
    float edr = 1.0f;

    MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor renderPassDescriptor];
    pass.colorAttachments[0].texture = drawable.texture;
    pass.colorAttachments[0].loadAction = MTLLoadActionClear;
    pass.colorAttachments[0].storeAction = MTLStoreActionStore;
    pass.colorAttachments[0].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);

    id<MTLCommandBuffer> commandBuffer = [metal.axs_liquidglass_queue commandBuffer];
    if (!commandBuffer) {
        return;
    }
    id<MTLRenderCommandEncoder> encoder = [commandBuffer renderCommandEncoderWithDescriptor:pass];
    [encoder setRenderPipelineState:pipeline];
    [encoder setVertexBytes:&geometry length:sizeof(geometry) atIndex:0];
    [encoder setFragmentBytes:&uniforms length:sizeof(uniforms) atIndex:1];
    [encoder setFragmentBytes:&edr length:sizeof(edr) atIndex:6];
    [encoder setFragmentTexture:source atIndex:3];
    [encoder drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4];
    [encoder endEncoding];
    [commandBuffer presentDrawable:drawable];
    [commandBuffer commit];

    if (!self.axs_liquidglass_hasRenderedFrame) {
        self.axs_liquidglass_hasRenderedFrame = YES;
        dispatch_block_t callback = self.axs_liquidglass_onFirstFrame;
        if (callback) {
            dispatch_async(dispatch_get_main_queue(), callback);
        }
    }
}

@end
