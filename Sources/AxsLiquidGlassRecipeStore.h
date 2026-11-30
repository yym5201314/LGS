#pragma once

#import <Foundation/Foundation.h>

@interface AxsLiquidGlassRecipeStore : NSObject

+ (instancetype)axs_liquidglass_shared;

// Cached JSON lookup from /Library/LiquidGlass/Recipes. Returns nil when the
// asset is missing or malformed; callers keep their built-in defaults.
- (nullable NSDictionary *)axs_liquidglass_recipeNamed:(NSString *)name;

// Base tab-bar recipe; the 27 series is the recovered iOS 27 material.
- (nullable NSDictionary *)axs_liquidglass_baseTabRecipeForDarkMode:(BOOL)dark;

@end
