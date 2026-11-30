#import "AxsLiquidGlassScene.h"
#import <QuartzCore/QuartzCore.h>
#import "AxsLiquidGlassMetal.h"
#import "AxsLiquidGlassView.h"

// A snapshot older than this is replaced on the next request. The glass keeps
// sampling the cached texture in between, which keeps SpringBoard's main thread free.
static const NSTimeInterval AxsLiquidGlassSceneMaximumAge = 0.3;

@interface AxsLiquidGlassSceneFrame : NSObject
@property (nonatomic, strong) id<MTLTexture> texture;
@property (nonatomic, assign) CGSize pointSize;
@property (nonatomic, assign) NSTimeInterval timestamp;
@end

@implementation AxsLiquidGlassSceneFrame
@end

@interface AxsLiquidGlassScene ()
@property (nonatomic, strong) NSMapTable<UIWindow *, AxsLiquidGlassSceneFrame *> *frames;
@property (nonatomic, strong) NSLock *lock;
@end

@implementation AxsLiquidGlassScene

+ (instancetype)axs_liquidglass_shared {
    static AxsLiquidGlassScene *instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[self alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _frames = [NSMapTable weakToStrongObjectsMapTable];
        _lock = [[NSLock alloc] init];
    }
    return self;
}

- (void)axs_liquidglass_invalidateForWindow:(UIWindow *)window {
    if (!window) {
        return;
    }
    [self.lock lock];
    [self.frames removeObjectForKey:window];
    [self.lock unlock];
}

- (void)axs_liquidglass_invalidateAll {
    [self.lock lock];
    [self.frames removeAllObjects];
    [self.lock unlock];
}

- (nullable id<MTLTexture>)axs_liquidglass_textureForWindow:(UIWindow *)window {
    if (!window || !AxsLiquidGlassMetal.axs_liquidglass_shared.axs_liquidglass_isAvailable) {
        return nil;
    }
    if (![NSThread isMainThread]) {
        // Snapshotting must mirror the current render tree, so it stays on the main thread.
        __block id<MTLTexture> texture = nil;
        dispatch_sync(dispatch_get_main_queue(), ^{
            texture = [self axs_liquidglass_textureForWindow:window];
        });
        return texture;
    }

    [self.lock lock];
    AxsLiquidGlassSceneFrame *frame = [self.frames objectForKey:window];
    [self.lock unlock];
    NSTimeInterval now = CACurrentMediaTime();
    BOOL sizeChanged = frame && !CGSizeEqualToSize(frame.pointSize, window.bounds.size);
    if (frame.texture && !sizeChanged && (now - frame.timestamp) < AxsLiquidGlassSceneMaximumAge) {
        return frame.texture;
    }

    id<MTLTexture> texture = [self axs_liquidglass_captureWindow:window];
    if (!texture) {
        return frame.texture;
    }
    AxsLiquidGlassSceneFrame *updated = [AxsLiquidGlassSceneFrame new];
    updated.texture = texture;
    updated.pointSize = window.bounds.size;
    updated.timestamp = now;
    [self.lock lock];
    [self.frames setObject:updated forKey:window];
    [self.lock unlock];
    return texture;
}

- (nullable id<MTLTexture>)axs_liquidglass_captureWindow:(UIWindow *)window {
    CGSize pointSize = window.bounds.size;
    if (pointSize.width < 1.0 || pointSize.height < 1.0) {
        return nil;
    }
    CGFloat scale = MIN(MAX(window.screen.scale, 1.0), 2.0);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = scale;
    format.opaque = NO;
    UIGraphicsImageRenderer *renderer =
        [[UIGraphicsImageRenderer alloc] initWithSize:pointSize format:format];

    [AxsLiquidGlassView axs_liquidglass_setCapturing:YES forWindow:window];
    UIImage *image = nil;
    @try {
        image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            // afterScreenUpdates:NO renders the last committed tree, which already
            // includes the wallpaper and app content behind the glass.
            [window drawViewHierarchyInRect:window.bounds afterScreenUpdates:NO];
        }];
    } @catch (NSException *exception) {
        NSLog(@"[LiquidGlass] window snapshot failed: %@", exception.reason);
        image = nil;
    } @finally {
        [AxsLiquidGlassView axs_liquidglass_setCapturing:NO forWindow:window];
    }

    CGImageRef cgImage = image.CGImage;
    if (!cgImage) {
        return nil;
    }
    return [self axs_liquidglass_textureFromImage:cgImage];
}

- (nullable id<MTLTexture>)axs_liquidglass_textureFromImage:(CGImageRef)image {
    id<MTLDevice> device = AxsLiquidGlassMetal.axs_liquidglass_shared.axs_liquidglass_device;
    size_t width = CGImageGetWidth(image);
    size_t height = CGImageGetHeight(image);
    if (!device || width == 0 || height == 0) {
        return nil;
    }

    MTLTextureDescriptor *descriptor =
        [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm_srgb
                                                           width:width
                                                          height:height
                                                       mipmapped:YES];
    // The optics shader samples a mip level for its blur radius, so the snapshot
    // needs a real pyramid instead of a single level.
    descriptor.usage = MTLTextureUsageShaderRead | MTLTextureUsageRenderTarget;
    descriptor.storageMode = MTLStorageModeShared;
    id<MTLTexture> texture = [device newTextureWithDescriptor:descriptor];
    if (!texture) {
        return nil;
    }

    size_t bytesPerRow = width * 4;
    void *buffer = calloc(height, bytesPerRow);
    if (!buffer) {
        return nil;
    }
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(buffer, width, height, 8, bytesPerRow, colorSpace,
                                                kCGBitmapByteOrder32Little | kCGImageAlphaPremultipliedFirst);
    CGColorSpaceRelease(colorSpace);
    if (!context) {
        free(buffer);
        return nil;
    }
    CGContextDrawImage(context, CGRectMake(0, 0, width, height), image);
    CGContextRelease(context);

    [texture replaceRegion:MTLRegionMake2D(0, 0, width, height)
               mipmapLevel:0
                 withBytes:buffer
               bytesPerRow:bytesPerRow];
    free(buffer);

    AxsLiquidGlassMetal *metal = AxsLiquidGlassMetal.axs_liquidglass_shared;
    id<MTLCommandBuffer> commandBuffer = [metal.axs_liquidglass_queue commandBuffer];
    id<MTLBlitCommandEncoder> blit = [commandBuffer blitCommandEncoder];
    [blit generateMipmapsForTexture:texture];
    [blit endEncoding];
    [commandBuffer commit];
    // The first sample may happen in the same run loop turn as the upload.
    [commandBuffer waitUntilCompleted];
    return texture;
}

@end
