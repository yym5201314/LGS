#import "AxsLiquidGlassRecipeStore.h"
#import "AxsLiquidGlassPaths.h"

@interface AxsLiquidGlassRecipeStore ()
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSDictionary *> *recipes;
@property (nonatomic, strong) NSMutableSet<NSString *> *missing;
@property (nonatomic, strong) NSLock *lock;
@end

@implementation AxsLiquidGlassRecipeStore

+ (instancetype)axs_liquidglass_shared {
    static AxsLiquidGlassRecipeStore *instance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[self alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _recipes = [NSMutableDictionary dictionary];
        _missing = [NSMutableSet set];
        _lock = [[NSLock alloc] init];
    }
    return self;
}

- (NSDictionary *)axs_liquidglass_recipeNamed:(NSString *)name {
    if (name.length == 0) {
        return nil;
    }
    [self.lock lock];
    NSDictionary *cached = self.recipes[name];
    BOOL known = [self.missing containsObject:name];
    [self.lock unlock];
    if (cached || known) {
        return cached;
    }

    NSString *path = [[axs_liquidglass_recipeDirectory()
                       stringByAppendingPathComponent:name] stringByAppendingPathExtension:@"json"];
    NSData *data = [NSData dataWithContentsOfFile:path];
    NSDictionary *recipe = nil;
    if (data.length > 0) {
        id decoded = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
        if ([decoded isKindOfClass:[NSDictionary class]]) {
            recipe = decoded;
        }
    }

    [self.lock lock];
    if (recipe) {
        self.recipes[name] = recipe;
    } else {
        [self.missing addObject:name];
        NSLog(@"[LiquidGlass] recipe unavailable: %@", path);
    }
    [self.lock unlock];
    return recipe;
}

- (NSDictionary *)axs_liquidglass_baseTabRecipeForDarkMode:(BOOL)dark {
    NSString *name = dark ? @"NativeTabRecipe-27-base-dark" : @"NativeTabRecipe-27-base-light";
    return [self axs_liquidglass_recipeNamed:name] ?: [self axs_liquidglass_recipeNamed:@"NativeTabRecipe"];
}

@end
