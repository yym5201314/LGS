#import "AxsLiquidGlassMetal.h"
#import "AxsLiquidGlassPaths.h"

NSString * const AxsLiquidGlassShaderModuleGlass = @"glass";
NSString * const AxsLiquidGlassShaderModuleBlur = @"blur";
NSString * const AxsLiquidGlassShaderModuleControlCenter = @"controlCenter";
NSString * const AxsLiquidGlassShaderModuleRenderBox = @"renderBox";
NSString * const AxsLiquidGlassShaderModuleLockScreen = @"lockScreen";

// Concatenation order is a shader contract: later files call helpers defined by
// earlier ones, and the recovered sources are not self-contained translation units.
static NSArray<NSString *> *axs_liquidglass_module_file_names(NSString *module) {
    static NSDictionary<NSString *, NSArray<NSString *> *> *modules;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        modules = @{
            AxsLiquidGlassShaderModuleGlass : @[
                @"NativeOptics.metal",
                @"NativeDisplacement.metal",
                @"NativeHighlightCore.metal",
                @"NativeOpticsNoBleed.metal",
                @"NativeGlass27.metal",
                @"NativeForeground27.metal",
                @"TabVertex.metal",
                @"NativeForeground27Adapter.metal",
                @"AxsLiquidGlass.vertex.metal",
            ],
            AxsLiquidGlassShaderModuleBlur : @[
                @"NativeBlur.metal",
            ],
            AxsLiquidGlassShaderModuleControlCenter : @[
                @"NativeOptics.metal",
                @"NativeDisplacement.metal",
                @"NativeHighlightCore.metal",
                @"CCHighlight27.metal",
                @"CCRenderBox27.metal",
            ],
            AxsLiquidGlassShaderModuleRenderBox : @[
                @"NativeOptics.metal",
                @"NativeRenderBoxBackground27.metal",
            ],
            AxsLiquidGlassShaderModuleLockScreen : @[
                @"GlassBackground17.metal",
            ],
        };
    });
    return modules[module];
}

static NSArray<NSNumber *> *axs_liquidglass_language_versions(void) {
    // 2.4 covers iOS 15 devices; 3.0 is only offered as a fallback where the OS has it.
    NSMutableArray<NSNumber *> *versions = [NSMutableArray arrayWithObject:@(MTLLanguageVersion2_4)];
    if (@available(iOS 16.0, *)) {
        [versions addObject:@(MTLLanguageVersion3_0)];
    }
    return versions;
}

@interface AxsLiquidGlassMetal ()
@property (nonatomic, strong) id<MTLDevice> device;
@property (nonatomic, strong) id<MTLCommandQueue> queue;
@property (nonatomic, strong) NSMutableDictionary<NSString *, id<MTLLibrary>> *libraries;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSString *> *failures;
@property (nonatomic, strong) NSMutableDictionary<NSString *, id<MTLRenderPipelineState>> *pipelines;
@property (nonatomic, strong) NSLock *lock;
@property (nonatomic, strong) dispatch_queue_t compileQueue;
@end

@implementation AxsLiquidGlassMetal

+ (instancetype)axs_liquidglass_shared {
    static AxsLiquidGlassMetal *instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[self alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _device = MTLCreateSystemDefaultDevice();
        _queue = [_device newCommandQueue];
        _libraries = [NSMutableDictionary dictionary];
        _failures = [NSMutableDictionary dictionary];
        _pipelines = [NSMutableDictionary dictionary];
        _lock = [[NSLock alloc] init];
        _compileQueue = dispatch_queue_create("com.axs.liquidglass.shaders", DISPATCH_QUEUE_SERIAL);
    }
    return self;
}

- (BOOL)axs_liquidglass_isAvailable {
    return self.device != nil && self.queue != nil;
}

- (NSString *)axs_liquidglass_sourceForModule:(NSString *)module error:(NSError **)error {
    NSArray<NSString *> *names = axs_liquidglass_module_file_names(module);
    if (names.count == 0) {
        if (error) {
            *error = [NSError errorWithDomain:@"com.axs.liquidglass" code:1 userInfo:@{
                NSLocalizedDescriptionKey : [NSString stringWithFormat:@"Unknown shader module: %@", module ?: @"(nil)"],
            }];
        }
        return nil;
    }
    NSString *directory = axs_liquidglass_metalDirectory();
    NSMutableString *source = [NSMutableString string];
    for (NSString *name in names) {
        NSString *path = [directory stringByAppendingPathComponent:name];
        NSError *readError = nil;
        NSString *body = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:&readError];
        if (body.length == 0) {
            if (error) {
                *error = readError ?: [NSError errorWithDomain:@"com.axs.liquidglass" code:2 userInfo:@{
                    NSLocalizedDescriptionKey : [NSString stringWithFormat:@"Missing shader source: %@", path],
                }];
            }
            return nil;
        }
        [source appendFormat:@"\n// ---- %@ ----\n", name];
        [source appendString:body];
        [source appendString:@"\n"];
    }
    return source;
}

- (id<MTLLibrary>)axs_liquidglass_libraryForModule:(NSString *)module
                                             error:(NSError **)error {
    if (!self.axs_liquidglass_isAvailable) {
        if (error) {
            *error = [NSError errorWithDomain:@"com.axs.liquidglass" code:3 userInfo:@{
                NSLocalizedDescriptionKey : @"Metal is unavailable in this process.",
            }];
        }
        return nil;
    }
    [self.lock lock];
    id<MTLLibrary> cached = self.libraries[module];
    NSString *previousFailure = self.failures[module];
    [self.lock unlock];
    if (cached) {
        return cached;
    }
    if (previousFailure.length > 0) {
        if (error) {
            *error = [NSError errorWithDomain:@"com.axs.liquidglass" code:4 userInfo:@{
                NSLocalizedDescriptionKey : previousFailure,
            }];
        }
        return nil;
    }

    NSError *sourceError = nil;
    NSString *source = [self axs_liquidglass_sourceForModule:module error:&sourceError];
    if (source.length == 0) {
        if (error) {
            *error = sourceError;
        }
        return nil;
    }

    NSError *lastError = nil;
    for (NSNumber *version in axs_liquidglass_language_versions()) {
        MTLCompileOptions *options = [MTLCompileOptions new];
        options.languageVersion = (MTLLanguageVersion)version.unsignedIntegerValue;
        options.fastMathEnabled = YES;
        NSError *compileError = nil;
        id<MTLLibrary> library = [self.device newLibraryWithSource:source options:options error:&compileError];
        if (library) {
            [self.lock lock];
            self.libraries[module] = library;
            [self.lock unlock];
            return library;
        }
        lastError = compileError;
    }

    NSString *message = lastError.localizedDescription ?: @"Shader compilation failed.";
    [self.lock lock];
    self.failures[module] = message;
    [self.lock unlock];
    if (error) {
        *error = lastError;
    }
    return nil;
}

- (void)axs_liquidglass_prepareModule:(NSString *)module
                           completion:(void (^)(BOOL))completion {
    dispatch_async(self.compileQueue, ^{
        NSError *error = nil;
        BOOL success = [self axs_liquidglass_libraryForModule:module error:&error] != nil;
        if (!success && error) {
            NSLog(@"[LiquidGlass] shader module %@ failed: %@", module, error.localizedDescription);
        }
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(success);
            });
        }
    });
}

- (id<MTLRenderPipelineState>)axs_liquidglass_pipelineForModule:(NSString *)module
                                                         vertexFunction:(NSString *)vertex
                                                       fragmentFunction:(NSString *)fragment
                                                            pixelFormat:(MTLPixelFormat)pixelFormat
                                                                  error:(NSError **)error {
    NSString *key = [NSString stringWithFormat:@"%@|%@|%@|%lu",
                     module, vertex, fragment, (unsigned long)pixelFormat];
    [self.lock lock];
    id<MTLRenderPipelineState> cached = self.pipelines[key];
    [self.lock unlock];
    if (cached) {
        return cached;
    }

    id<MTLLibrary> library = [self axs_liquidglass_libraryForModule:module error:error];
    if (!library) {
        return nil;
    }
    id<MTLFunction> vertexFunction = [library newFunctionWithName:vertex];
    id<MTLFunction> fragmentFunction = [library newFunctionWithName:fragment];
    if (!vertexFunction || !fragmentFunction) {
        if (error) {
            *error = [NSError errorWithDomain:@"com.axs.liquidglass" code:5 userInfo:@{
                NSLocalizedDescriptionKey : [NSString stringWithFormat:@"Missing shader entry %@/%@", vertex, fragment],
            }];
        }
        return nil;
    }

    MTLRenderPipelineDescriptor *descriptor = [MTLRenderPipelineDescriptor new];
    descriptor.vertexFunction = vertexFunction;
    descriptor.fragmentFunction = fragmentFunction;
    descriptor.colorAttachments[0].pixelFormat = pixelFormat;
    // Glass output is premultiplied: the shader multiplies color by coverage.
    MTLRenderPipelineColorAttachmentDescriptor *attachment = descriptor.colorAttachments[0];
    attachment.blendingEnabled = YES;
    attachment.sourceRGBBlendFactor = MTLBlendFactorOne;
    attachment.destinationRGBBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
    attachment.sourceAlphaBlendFactor = MTLBlendFactorOne;
    attachment.destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;

    NSError *pipelineError = nil;
    id<MTLRenderPipelineState> pipeline = [self.device newRenderPipelineStateWithDescriptor:descriptor
                                                                                      error:&pipelineError];
    if (!pipeline) {
        if (error) {
            *error = pipelineError;
        }
        return nil;
    }
    [self.lock lock];
    self.pipelines[key] = pipeline;
    [self.lock unlock];
    return pipeline;
}

@end
