#import "AxsLiquidGlassMaterial.h"

static double axs_liquidglass_number(NSDictionary *filter, NSString *key, double fallback) {
    id value = filter[key];
    return [value isKindOfClass:[NSNumber class]] ? [value doubleValue] : fallback;
}

static vector_float2 axs_liquidglass_point(NSDictionary *filter, NSString *key, double fallbackX, double fallbackY) {
    id value = filter[key];
    if ([value isKindOfClass:[NSArray class]] && [(NSArray *)value count] >= 2) {
        return simd_make_float2([value[0] doubleValue], [value[1] doubleValue]);
    }
    return simd_make_float2(fallbackX, fallbackY);
}

static AxsLiquidGlassHalf4 axs_liquidglass_color_matrix_row(double white, double black, double saturation,
                                                       vector_float3 fill, int row) {
    static const double luma[3] = {0.2126, 0.7152, 0.0722};
    AxsLiquidGlassHalf4 result = {{0, 0, 0, 0}};
    for (int column = 0; column < 3; column++) {
        double identity = (row == column) ? 1.0 : 0.0;
        result.c[column] = (__fp16)(white * (luma[column] + saturation * (identity - luma[column])));
    }
    result.c[3] = (__fp16)(black + fill[row]);
    return result;
}

@interface AxsLiquidGlassMaterial ()
@property (nonatomic, strong) NSDictionary *filter;
@end

@implementation AxsLiquidGlassMaterial

+ (instancetype)axs_liquidglass_materialWithRecipe:(NSDictionary *)recipe {
    AxsLiquidGlassMaterial *material = [[self alloc] init];
    id filter = recipe[@"filter"];
    material.filter = [filter isKindOfClass:[NSDictionary class]] ? filter : @{};
    material.axs_liquidglass_refractionStrength = 20.0;
    material.axs_liquidglass_blurRadius = 2.0;
    material.axs_liquidglass_edgeWidth = 12.0;
    material.axs_liquidglass_outerEdgeWidth = 2.0;
    material.axs_liquidglass_meshResolution = 12.0;
    material.axs_liquidglass_opacity = 1.0;
    return material;
}

+ (UIColor *)axs_liquidglass_colorFromHexString:(NSString *)hex {
    if (![hex isKindOfClass:[NSString class]]) {
        return nil;
    }
    NSString *text = [hex stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if ([text hasPrefix:@"#"]) {
        text = [text substringFromIndex:1];
    }
    if (text.length != 6 && text.length != 8) {
        return nil;
    }
    unsigned long long raw = 0;
    NSScanner *scanner = [NSScanner scannerWithString:text];
    if (![scanner scanHexLongLong:&raw] || !scanner.isAtEnd) {
        return nil;
    }
    CGFloat alpha = 1.0;
    if (text.length == 8) {
        alpha = (CGFloat)(raw & 0xFF) / 255.0;
        raw >>= 8;
    }
    CGFloat red = (CGFloat)((raw >> 16) & 0xFF) / 255.0;
    CGFloat green = (CGFloat)((raw >> 8) & 0xFF) / 255.0;
    CGFloat blue = (CGFloat)(raw & 0xFF) / 255.0;
    return [UIColor colorWithRed:red green:green blue:blue alpha:alpha];
}

- (AxsLiquidGlassBackgroundSDFUniforms)axs_liquidglass_uniformsForSize:(CGSize)size
                                                          cornerRadius:(CGFloat)cornerRadius {
    NSDictionary *filter = self.filter;

    double innerAmount = axs_liquidglass_number(filter, @"inputInnerRefractionAmount", -49.6);
    double outerAmount = axs_liquidglass_number(filter, @"inputOuterRefractionAmount", 12.4);
    double strengthScale = self.axs_liquidglass_refractionStrength / 20.0;
    double edgeWidth = MAX(1.0, self.axs_liquidglass_edgeWidth);
    double outerEdgeWidth = MAX(1.0, self.axs_liquidglass_outerEdgeWidth);

    AxsLiquidGlassBackgroundSDFUniforms uniforms = {0};
    AxsLiquidGlassBackgroundUniforms *glass = &uniforms.glass;

    glass->displacement_mat = simd_make_float4(1.0f, 0.0f, 0.0f, 1.0f);
    glass->inner_refraction_amount = (float)(innerAmount * strengthScale);
    glass->inner_refraction_inv_height = (float)(1.0 / edgeWidth);
    glass->outer_refraction_amount = (float)(outerAmount * strengthScale);
    glass->outer_refraction_inv_height = (float)(1.0 / (outerEdgeWidth * 4.0));
    glass->refraction_threshold0 = (float)axs_liquidglass_number(filter, @"inputRefractionDistance0", -1.0);
    glass->refraction_threshold1 = (float)axs_liquidglass_number(filter, @"inputRefractionDistance1", -0.6667);
    glass->blur_radius = (float)MAX(0.0, self.axs_liquidglass_blurRadius);

    glass->edge_bleed_blur_radius = (float)axs_liquidglass_number(filter, @"inputBleedBlurRadius", 0.0);
    glass->edge_bleed_amount = (float)axs_liquidglass_number(filter, @"inputBleedAmount", 21.7);
    double bleedHeight = axs_liquidglass_number(filter, @"inputBleedHeight", 21.7);
    glass->edge_bleed_inv_height = (float)(bleedHeight > 0.0 ? 1.0 / bleedHeight : 0.0);

    glass->shadow_amount = (float)axs_liquidglass_number(filter, @"inputShadowAmount", 38.75);
    double shadowHeight = axs_liquidglass_number(filter, @"inputShadowHeight", 24.8);
    glass->shadow_inv_height = (float)(shadowHeight > 0.0 ? 1.0 / shadowHeight : 0.0);
    glass->shadow_offset = axs_liquidglass_point(filter, @"inputShadowOffset", 0.0, 8.0);
    glass->shadow_blur_radius = (float)axs_liquidglass_number(filter, @"inputShadowBlurRadius", 0.0);
    double shadowRadius = axs_liquidglass_number(filter, @"inputShadowRadius", 24.0);
    glass->shadow_inv_radius = (float)(shadowRadius > 0.0 ? 1.0 / shadowRadius : 0.0);

    vector_float3 fill = simd_make_float3(0.0f, 0.0f, 0.0f);
    id fillValue = filter[@"inputFaceColorMatrixFillColor"];
    if ([fillValue isKindOfClass:[NSArray class]] && [(NSArray *)fillValue count] >= 3) {
        fill = simd_make_float3([fillValue[0] floatValue], [fillValue[1] floatValue], [fillValue[2] floatValue]);
    }

    double faceWhite = axs_liquidglass_number(filter, @"inputFaceColorMatrixWhite", 0.8048387);
    double faceBlack = axs_liquidglass_number(filter, @"inputFaceColorMatrixBlack", 0.1548387);
    double faceSaturation = axs_liquidglass_number(filter, @"inputFaceColorMatrixSaturation", 1.3);
    glass->face_cm0 = axs_liquidglass_color_matrix_row(faceWhite, faceBlack, faceSaturation, fill, 0);
    glass->face_cm1 = axs_liquidglass_color_matrix_row(faceWhite, faceBlack, faceSaturation, fill, 1);
    glass->face_cm2 = axs_liquidglass_color_matrix_row(faceWhite, faceBlack, faceSaturation, fill, 2);

    double bleedWhite = axs_liquidglass_number(filter, @"inputBleedColorMatrixWhite", 0.5);
    double bleedBlack = axs_liquidglass_number(filter, @"inputBleedColorMatrixBlack", 0.0);
    double bleedSaturation = axs_liquidglass_number(filter, @"inputBleedColorMatrixSaturation", 1.0);
    glass->bleed_cm0 = axs_liquidglass_color_matrix_row(bleedWhite, bleedBlack, bleedSaturation, fill, 0);
    glass->bleed_cm1 = axs_liquidglass_color_matrix_row(bleedWhite, bleedBlack, bleedSaturation, fill, 1);
    glass->bleed_cm2 = axs_liquidglass_color_matrix_row(bleedWhite, bleedBlack, bleedSaturation, fill, 2);

    double shadowWhite = axs_liquidglass_number(filter, @"inputShadowColorMatrixWhite", 0.5);
    double shadowBlack = axs_liquidglass_number(filter, @"inputShadowColorMatrixBlack", 0.0);
    double shadowSaturation = axs_liquidglass_number(filter, @"inputShadowColorMatrixSaturation", 1.0);
    glass->shadow_cm0 = axs_liquidglass_color_matrix_row(shadowWhite, shadowBlack, shadowSaturation, fill, 0);
    glass->shadow_cm1 = axs_liquidglass_color_matrix_row(shadowWhite, shadowBlack, shadowSaturation, fill, 1);
    glass->shadow_cm2 = axs_liquidglass_color_matrix_row(shadowWhite, shadowBlack, shadowSaturation, fill, 2);

    glass->shadow_contribution = (float)axs_liquidglass_number(filter, @"inputShadowVibrancyContribution", 0.0);
    glass->shadow_face_opacity = (float)axs_liquidglass_number(filter, @"inputSDRShadowOpacity", 0.1);

    glass->blur_alpha0 = (float)axs_liquidglass_number(filter, @"inputBlurOpacity0", 0.0);
    glass->blur_alpha1 = (float)axs_liquidglass_number(filter, @"inputBlurOpacity1", 0.0);
    glass->blur_alpha2 = (float)axs_liquidglass_number(filter, @"inputBlurOpacity2", 0.0);
    glass->blur_alpha3 = (float)axs_liquidglass_number(filter, @"inputBlurOpacity3", 0.0);
    glass->blur_dist0 = (float)axs_liquidglass_number(filter, @"inputBlurDistance0", -31.0);
    glass->blur_dist1 = (float)axs_liquidglass_number(filter, @"inputBlurDistance1", -1.0);
    glass->blur_dist2 = (float)axs_liquidglass_number(filter, @"inputBlurDistance2", 0.0);
    glass->blur_dist3 = (float)axs_liquidglass_number(filter, @"inputBlurDistance3", 0.0);
    glass->edge_bleed_dist0 = (float)axs_liquidglass_number(filter, @"inputBleedDistance0", 1.0);
    glass->edge_bleed_dist1 = (float)axs_liquidglass_number(filter, @"inputBleedDistance1", 0.0);
    glass->edge_bleed_opacity = (float)axs_liquidglass_number(filter, @"inputBleedOpacity", 0.0);
    glass->face_opacity = (float)(axs_liquidglass_number(filter, @"inputFaceOpacity", 1.0) * self.axs_liquidglass_opacity);
    glass->bleed_darken = simd_make_float2((float)axs_liquidglass_number(filter, @"inputBleedDarkenBlend", 0.0), 0.0f);
    glass->shadow_dist_offset = (float)axs_liquidglass_number(filter, @"inputShadowDistanceOffset", 0.0);
    glass->shadow_opacity = (float)axs_liquidglass_number(filter, @"inputShadowOpacity", 0.38125);
    glass->refraction_opacity = (float)axs_liquidglass_number(filter, @"inputRefractionOpacity", 0.3);
    glass->holding_tone_opacity = (float)axs_liquidglass_number(filter, @"inputSDRHoldingToneEnabled", 1.0);
    glass->sdr_shadow_dist0 = (float)axs_liquidglass_number(filter, @"inputSDRGradientDistance0", -0.6667);
    glass->sdr_shadow_dist1 = (float)axs_liquidglass_number(filter, @"inputSDRGradientDistance1", -0.3333);
    glass->clamp_limit = (float)axs_liquidglass_number(filter, @"inputClamp", 1.0);
    glass->preserve_hue = (float)axs_liquidglass_number(filter, @"inputClampPreserveHue", 0.0);
    glass->sdr_white_value = (float)axs_liquidglass_number(filter, @"inputSDRHoldingToneWhite", 0.97);
    glass->x86_workaround = (float)axs_liquidglass_number(filter, @"inputSDRHoldingToneEnabled", 1.0);
    glass->complex_refraction = 1.0f;

    double width = MAX(1.0, size.width);
    double height = MAX(1.0, size.height);
    double radius = MAX(0.5, MIN(cornerRadius, MIN(width, height) * 0.5));
    // The recovered shader treats larger blend values as rounder corners.
    double cornerBlend = MIN(1.0, MAX(0.0, (self.axs_liquidglass_meshResolution - 4.0) / 10.0));

    uniforms.sdf.arg = simd_make_float4((float)(width * 0.5), (float)(height * 0.5), 4.0f, 0.0f);
    uniforms.sdf.tr = simd_make_float4(1.0f, 0.0f, 0.0f, 1.0f);
    uniforms.sdf.arg2 = simd_make_float4((float)cornerBlend, (float)cornerBlend,
                                         (float)radius, (float)radius);
    return uniforms;
}

@end
