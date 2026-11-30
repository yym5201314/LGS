#pragma once

#import <UIKit/UIKit.h>
#import <Metal/Metal.h>
#import <simd/simd.h>
#include <stddef.h>

// Layout mirrors LGNativeSDF / LGNativeBG in NativeOptics.metal.
// Every field offset is asserted below; do not reorder without updating the shader.

typedef struct {
    __fp16 c[4];
} AxsLiquidGlassHalf4;

typedef struct {
    vector_float4 arg;   // xy: half size, z: SDF mode, w: radial normal blend
    vector_float4 tr;    // normal transform 2x2
    vector_float4 arg2;  // xy: corner blend, z/w: corner radii
} AxsLiquidGlassSDFUniforms;

typedef struct {
    vector_float4 displacement_mat;

    float inner_refraction_amount;
    float inner_refraction_inv_height;
    float outer_refraction_amount;
    float outer_refraction_inv_height;
    float refraction_threshold0;
    float refraction_threshold1;
    float blur_radius;
    float edge_bleed_blur_radius;
    float edge_bleed_amount;
    float edge_bleed_inv_height;
    float shadow_amount;
    float shadow_inv_height;
    vector_float2 shadow_offset;
    float shadow_blur_radius;
    float shadow_inv_radius;

    AxsLiquidGlassHalf4 face_cm0;
    AxsLiquidGlassHalf4 face_cm1;
    AxsLiquidGlassHalf4 face_cm2;
    AxsLiquidGlassHalf4 bleed_cm0;
    AxsLiquidGlassHalf4 bleed_cm1;
    AxsLiquidGlassHalf4 bleed_cm2;
    AxsLiquidGlassHalf4 shadow_cm0;
    AxsLiquidGlassHalf4 shadow_cm1;
    AxsLiquidGlassHalf4 shadow_cm2;

    float shadow_contribution;
    float shadow_face_opacity;
    float blur_alpha0;
    float blur_alpha1;
    float blur_alpha2;
    float blur_alpha3;
    float blur_dist0;
    float blur_dist1;
    float blur_dist2;
    float blur_dist3;
    float edge_bleed_dist0;
    float edge_bleed_dist1;
    float edge_bleed_opacity;
    float face_opacity;
    vector_float2 bleed_darken;
    float shadow_dist_offset;
    float shadow_opacity;
    float refraction_opacity;
    float holding_tone_opacity;
    float sdr_shadow_dist0;
    float sdr_shadow_dist1;
    float clamp_limit;
    float preserve_hue;
    float sdr_white_value;
    float x86_workaround;
    float complex_refraction;
    uint8_t pad_260[12];
} AxsLiquidGlassBackgroundUniforms;

typedef struct {
    AxsLiquidGlassSDFUniforms sdf;
    AxsLiquidGlassBackgroundUniforms glass;
} AxsLiquidGlassBackgroundSDFUniforms;

_Static_assert(offsetof(AxsLiquidGlassBackgroundUniforms, shadow_offset) == 64, "layout");
_Static_assert(offsetof(AxsLiquidGlassBackgroundUniforms, face_cm0) == 80, "layout");
_Static_assert(offsetof(AxsLiquidGlassBackgroundUniforms, shadow_contribution) == 152, "layout");
_Static_assert(offsetof(AxsLiquidGlassBackgroundUniforms, bleed_darken) == 208, "layout");
_Static_assert(offsetof(AxsLiquidGlassBackgroundUniforms, pad_260) == 260, "layout");
_Static_assert(sizeof(AxsLiquidGlassBackgroundUniforms) == 272, "layout");
_Static_assert(sizeof(AxsLiquidGlassBackgroundSDFUniforms) == 320, "layout");

@interface AxsLiquidGlassMaterial : NSObject

// A nil recipe falls back to the values recovered from NativeTabRecipe.json.
+ (instancetype)axs_liquidglass_materialWithRecipe:(nullable NSDictionary *)recipe;

@property (nonatomic, assign, getter=axs_liquidglass_isDark) BOOL axs_liquidglass_dark;
@property (nonatomic, assign) double axs_liquidglass_refractionStrength;
@property (nonatomic, assign) double axs_liquidglass_blurRadius;
@property (nonatomic, assign) double axs_liquidglass_edgeWidth;
@property (nonatomic, assign) double axs_liquidglass_outerEdgeWidth;
@property (nonatomic, assign) double axs_liquidglass_meshResolution;
@property (nonatomic, assign) double axs_liquidglass_opacity;

- (AxsLiquidGlassBackgroundSDFUniforms)axs_liquidglass_uniformsForSize:(CGSize)size
                                                          cornerRadius:(CGFloat)cornerRadius;

+ (UIColor *)axs_liquidglass_colorFromHexString:(NSString *)hex;

@end
