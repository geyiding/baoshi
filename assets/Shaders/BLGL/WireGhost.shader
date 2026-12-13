shader_type spatial;
render_mode shading_model_unlit, blend_mix, depth_test_disabled, depth_draw_never;

uniform vec4 u_color = vec4(0.96, 0.80, 0.46, 0.88);

void fragment() {
    ALBEDO = u_color.rgb;
    ALPHA = u_color.a;
}
