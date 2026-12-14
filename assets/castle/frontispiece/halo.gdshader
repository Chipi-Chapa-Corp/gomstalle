shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;

varying float phase;

void vertex() {
	phase = dot(MODEL_MATRIX[3].xz, vec2(14.1, 21.3));
}

void fragment() {
	float radius = length(UV - 0.5) * 2.0;
	float glow = 0.41 * exp(-radius * 4.3) + 1.09 * exp(-radius * 12.0);
	float pulse = 0.92 + 0.12 * sin(TIME * 7.3 + phase) + 0.06 * sin(TIME * 13.0);
	ALBEDO = vec3(1.0, 0.32, 0.045);
	ALPHA = glow * pulse * (1.0 - smoothstep(0.62, 1.0, radius));
}
