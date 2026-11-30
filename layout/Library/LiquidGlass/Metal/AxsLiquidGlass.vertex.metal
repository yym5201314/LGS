// Namespaced host adapter. The recovered fragment entry points sample a full-scene
// texture with window-normalized coordinates, so the vertex stage must keep the
// glass quad in view space while mapping the sample into the shared snapshot.
struct AxsLiquidGlassGeometry {
    float4 rect;    // glass surface in window points (xy origin, zw size)
    float4 screen;  // window size in points (xy)
};

vertex LGNativeVarying axs_liquidglass_vertex(uint id [[vertex_id]],
                                              constant AxsLiquidGlassGeometry &g [[buffer(0)]]) {
    float2 uv = float2(id & 1, id >> 1);
    float2 local = uv * g.rect.zw;
    LGNativeVarying out;
    out.position = float4(local.x / g.rect.z * 2.0 - 1.0,
                          1.0 - local.y / g.rect.w * 2.0, 0.0, 1.0);
    out.sdf_uv = local - 0.5 * g.rect.zw;
    out.src_uv = (g.rect.xy + local) / g.screen.xy;
    return out;
}
