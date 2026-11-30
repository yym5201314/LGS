#import <Foundation/Foundation.h>
#import "AxsLiquidGlassConfig.h"
#import "AxsLiquidGlassEffects.h"
#import "AxsLiquidGlassMetal.h"

static BOOL axs_liquidglass_is_springboard_process(void) {
    return [[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.springboard"];
}

static void axs_liquidglass_warm_up_shaders(void) {
    AxsLiquidGlassConfig *config = AxsLiquidGlassConfig.axs_liquidglass_shared;
    if (!config.axs_liquidglass_isEnabled) {
        return;
    }
    [AxsLiquidGlassMetal.axs_liquidglass_shared
        axs_liquidglass_prepareModule:AxsLiquidGlassShaderModuleGlass
                           completion:nil];
}

%hook SpringBoard

- (void)applicationDidFinishLaunching:(id)application {
    %orig;
    axs_liquidglass_warm_up_shaders();
}

%end

%ctor {
    @autoreleasepool {
        // Readers load a snapshot; they never write default preferences.
        [AxsLiquidGlassConfig axs_liquidglass_shared];
        // The preference observer keeps existing surfaces in sync.
        [AxsLiquidGlassEffects axs_liquidglass_shared];
        // Compiling the recovered optics source is expensive; only the host process
        // that owns most glass surfaces pays for it at launch.
        if (axs_liquidglass_is_springboard_process()) {
            axs_liquidglass_warm_up_shaders();
        }
    }
}
