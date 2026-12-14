shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;

void fragment() {
	vec2 offset = abs(UV) - vec2(COLOR.r);
	float distance_to_base = length(max(offset, vec2(0.0))) + min(max(offset.x, offset.y), 0.0);
	ALBEDO = vec3(0.007, 0.004, 0.012);
	ALPHA = 0.86 * (1.0 - smoothstep(COLOR.g - 0.11, COLOR.g + 0.36, distance_to_base));
}
