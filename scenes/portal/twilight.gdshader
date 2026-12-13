shader_type sky;

uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 sun = normalize(vec3(0.037, 0.107, -1.0));
	float radius = length(EYEDIR - sun);
	float height = smoothstep(-0.035, 0.24, EYEDIR.y);
	vec2 drift = EYEDIR.xy * vec2(0.79, 2.8) + TIME * vec2(0.003, 0.0);
	float plume = texture(clouds, drift).r + 0.38 * texture(clouds, drift * 3.14).r;
	vec3 light = mix(vec3(0.21, 0.58, 0.48), vec3(0.007, 0.018, 0.078), pow(height, 0.62));
	light += vec3(0.69, 0.98, 0.87) * exp(-22.0 * radius);
	light += vec3(2.4, 2.6, 1.8) * (1.0 - smoothstep(0.028, 0.029, radius));
	COLOR = mix(light, vec3(0.016, 0.091, 0.124) + 0.12 * light, smoothstep(0.65, 1.02, plume) * 0.85);
}
