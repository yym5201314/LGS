#pragma once

#import <Foundation/Foundation.h>

#ifdef THEOS_PACKAGE_SCHEME_ROOTHIDE
#import <roothide.h>
#else
#import <rootless.h>
#endif

static inline NSString *axs_liquidglass_resourcePath(NSString *rootfsPath) {
#ifdef THEOS_PACKAGE_SCHEME_ROOTHIDE
    return jbroot(rootfsPath);
#else
    return ROOT_PATH_NS_VAR(rootfsPath);
#endif
}

static inline NSString *axs_liquidglass_preferencesPath(void) {
    NSString *path = @"/var/mobile/Library/Preferences/com.axs.liquidglass.plist";
#ifdef THEOS_PACKAGE_SCHEME_ROOTHIDE
    return jbroot(path);
#else
    // Mobile user preferences do not use the rootless installation prefix.
    return path;
#endif
}

// Read-only assets installed by the package. The path is converted exactly once.
static inline NSString *axs_liquidglass_resourceDirectory(void) {
    return axs_liquidglass_resourcePath(@"/Library/LiquidGlass");
}

static inline NSString *axs_liquidglass_metalDirectory(void) {
    return [axs_liquidglass_resourceDirectory() stringByAppendingPathComponent:@"Metal"];
}

static inline NSString *axs_liquidglass_recipeDirectory(void) {
    return [axs_liquidglass_resourceDirectory() stringByAppendingPathComponent:@"Recipes"];
}
