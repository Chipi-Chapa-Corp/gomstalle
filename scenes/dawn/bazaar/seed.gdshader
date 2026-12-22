shader_type spatial;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float pulse = 0.88 + 0.12 * sin(TIME * 3.4 + NODE_POSITION_WORLD.x * 2.0);
	float stripe = 0.5 + 0.5 * cos(UV.x * TAU * 6.0);
	vec3 core = mix(vec3(0.95, 0.2, 0.01), vec3(1.0, 0.5, 0.08), pow(facing, 1.6) * mix(0.55, 1.0, stripe));
	EMISSION = core * (0.55 + 0.75 * facing) * pulse;
	ALBEDO = vec3(0.3, 0.16, 0.04);
	ROUGHNESS = 0.3;
}
