#pragma once

#import <UIKit/UIKit.h>
#import "AxsLiquidGlassConfig.h"

// Single entry point used by the Logos hooks: decides whether a surface gets glass,
// keeps one surface per host view, and re-applies configuration on preference changes.
@interface AxsLiquidGlassEffects : NSObject

+ (instancetype)axs_liquidglass_shared;

- (BOOL)axs_liquidglass_shouldApplyFeature:(AxsLiquidGlassFeature)feature;

// Classifies a system view by its own/ancestor class names and attaches glass when
// the matching module is enabled. Used by the generic material hooks.
- (void)axs_liquidglass_attachClassifiedGlassToView:(UIView *)view;

// Inserts the glass surface at index 0 so host content stays above it.
- (void)axs_liquidglass_attachGlassToView:(UIView *)view
                                 feature:(AxsLiquidGlassFeature)feature
                            cornerRadius:(CGFloat)cornerRadius;
- (void)axs_liquidglass_attachGlassToView:(UIView *)view feature:(AxsLiquidGlassFeature)feature;

// Keeps size and corner radius in sync from the host's layout pass.
- (void)axs_liquidglass_syncGlassForView:(UIView *)view;
- (void)axs_liquidglass_removeGlassFromView:(UIView *)view;
- (void)axs_liquidglass_refreshAll;

// Dynamic Island text colour modes: native, gradient (first colour), adaptive.
- (void)axs_liquidglass_applyApertureTextColorToView:(UIView *)view;

@end
