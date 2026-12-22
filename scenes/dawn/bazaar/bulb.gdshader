shader_type spatial;

uniform float fill : hint_range(0.0, 1.0) = 0.0;
varying float lit;
varying float phase;

void vertex() {
	lit = smoothstep(INSTANCE_CUSTOM.x - 0.02, INSTANCE_CUSTOM.x + 0.03, fill * 1.05 - 0.02);
	phase = INSTANCE_CUSTOM.y;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float flicker = 0.9 + 0.1 * sin(TIME * (2.0 + 3.0 * phase) + phase * 40.0);
	vec3 warm = mix(vec3(1.0, 0.42, 0.1), vec3(1.0, 0.8, 0.42), facing);
	EMISSION = warm * mix(0.12, 2.9 * flicker, lit);
	ALBEDO = vec3(0.24, 0.16, 0.09);
	ROUGHNESS = 0.25;
}
