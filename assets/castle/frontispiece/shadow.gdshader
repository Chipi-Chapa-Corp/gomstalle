shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled;

void fragment() {
	ALBEDO = vec3(0.002, 0.002, 0.007);
	ALPHA = 0.91 * (1.0 - smoothstep(0.16, 0.5, distance(UV, vec2(0.5))));
}
