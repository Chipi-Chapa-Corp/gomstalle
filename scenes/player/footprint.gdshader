shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;

void fragment() {
	vec2 position = UV * 2.0 - 1.0;
	vec2 heel = abs(position + vec2(0.0, 0.53)) * vec2(1.65, 3.8);
	float toe = length((position - vec2(0.0, 0.36)) * vec2(1.21, 1.9));
	float edge = min(max(heel.x, heel.y), toe);
	float tread = 0.83 + 0.17 * cos((position.y - abs(position.x) * 0.15) * 25.0);
	ALBEDO = vec3(0.32, 0.21, 0.13);
	ALPHA = 0.33 * tread * (1.0 - smoothstep(0.61, 1.08, edge));
}
