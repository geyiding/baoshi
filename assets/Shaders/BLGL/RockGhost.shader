shader_type spatial;
render_mode shading_model_unlit, blend_mix, cull_back, depth_draw_never;

uniform float u_alpha = 0.22;

void fragment() {
    float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
    float rim = pow(1.0 - ndv, 1.8);
    vec3 col = mix(vec3(0.42, 0.36, 0.30), vec3(0.92, 0.82, 0.64), rim);
    ALBEDO = col;
    ALPHA = u_alpha * (0.55 + rim * 0.85);
}
