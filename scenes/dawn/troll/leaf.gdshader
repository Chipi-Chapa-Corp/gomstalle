shader_type spatial;
render_mode cull_disabled;

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	if (abs(point.x) > 0.62 * (1.0 - point.y * point.y) * (1.0 - 0.25 * point.y)) {
		discard;
	}
	float rib = 1.0 - smoothstep(0.0, 0.07, abs(point.x));
	ALBEDO = COLOR.rgb * (0.82 + 0.3 * rib);
	ROUGHNESS = 0.72;
	BACKLIGHT = COLOR.rgb * 0.45;
}
