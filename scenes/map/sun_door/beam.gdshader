shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

instance uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float edge = pow(clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0), 1.7);
	float rays = 0.72 + 0.28 * sin(UV.x * 50.0 + TIME * 0.7) * sin(UV.x * 23.0 - TIME * 0.43);
	float fade = smoothstep(0.0, 0.25, UV.y) * (0.35 + 0.65 * UV.y);
	ALBEDO = vec3(1.0, 0.62, 0.22) * strength * edge * rays * fade * 0.62;
}
