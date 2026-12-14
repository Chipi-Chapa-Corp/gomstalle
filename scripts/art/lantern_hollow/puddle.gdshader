shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D reflection : filter_linear, repeat_disable;

void fragment() {
	vec2 current = UV * vec2(37.0, 68.0);
	float ripple = sin(current.y + sin(current.x) + TIME * 1.3);
	float shimmer = cos(current.x * 0.72 + current.y * 1.6 - TIME);
	vec2 offset = vec2(shimmer, ripple + 0.45 * shimmer) * vec2(0.002, 0.006);
	vec3 sky = texture(reflection, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + offset).rgb;
	float grazing = 1.0 - max(dot(VIEW, NORMAL), 0.0);
	vec3 bed = vec3(0.25, 0.276, 0.34);
	vec3 color = mix(bed, sky, 0.21 + 0.68 * grazing * grazing);
	ALBEDO = mix(pow(color, vec3(2.2)), color, float(OUTPUT_IS_SRGB));
}
