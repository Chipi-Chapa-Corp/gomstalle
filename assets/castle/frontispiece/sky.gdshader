shader_type spatial;
render_mode unshaded, fog_disabled;

void fragment() {
	vec3 midnight = vec3(0.01, 0.025, 0.108);
	vec3 horizon = vec3(0.068, 0.299, 0.69);
	float dusk = smoothstep(0.21, 0.78, UV.y);
	vec2 moon = (UV - vec2(0.467, 0.259)) * vec2(2.0, 1.0);
	float glow = 0.61 * exp(-length(moon) * 21.0);
	float crescent = (1.0 - smoothstep(0.038, 0.040, length(moon))) * smoothstep(0.034, 0.036, length(moon - vec2(0.017, -0.012)));
	ALBEDO = mix(midnight, horizon, dusk) + vec3(0.38, 0.82, 1.0) * (glow + crescent * 1.3);
}
