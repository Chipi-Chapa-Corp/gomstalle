shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D faults : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec2 point = world.xz;
	float hollow = texture(grain, point * 0.031).r;
	float stain = texture(grain, point * vec2(0.095, 0.18)).r;
	float paint = texture(grain, point * vec2(0.52, 0.79) + 0.08 * stain).r;
	float dust = texture(grain, point * 2.4).r;
	float slate = texture(faults, point * vec2(0.41, 0.63) + paint * 0.043).r;
	float grit = texture(faults, point * 1.68).r;
	float moss = smoothstep(0.31, 0.75, hollow * 0.69 + stain * 0.31 + (paint - 0.5) * 0.51);
	float trail = smoothstep(0.22, 0.73, COLOR.r + (stain - 0.5) * 0.68 + (paint - 0.5) * 0.43);
	vec3 bracken = mix(vec3(0.122, 0.175, 0.147), vec3(0.34, 0.365, 0.165), moss);
	vec3 loam = mix(vec3(0.19, 0.146, 0.138), vec3(0.415, 0.31, 0.235), smoothstep(0.24, 0.78, stain));
	vec3 ground = mix(bracken, loam, trail);
	float plates = smoothstep(0.19, 0.36, slate + 0.34 * (paint - 0.5)) * smoothstep(0.4, 0.63, dust);
	ground = mix(ground, vec3(0.42, 0.39, 0.34), plates * 0.35);
	float stones = smoothstep(0.42, 0.52, grit) * smoothstep(0.42, 0.59, stain);
	ground *= 0.61 + paint * 0.37 + dust * 0.31 + 0.23 * slate + stones * 0.51;
	float level = 0.7 * hollow + 0.3 * stain + (paint - 0.5) * 0.18 + (dust - 0.5) * 0.12;
	float wet = smoothstep(0.54, 0.577, level) * smoothstep(0.34, 0.68, trail);
	ground = mix(ground, vec3(0.139, 0.163, 0.198) * (0.78 + 0.37 * paint + 0.15 * dust), wet * 0.82);
	ground *= COLOR.g * (1.0 - 0.49 * COLOR.b);
	vec2 ripple = vec2(paint, dust) - 0.5;
	vec2 slopes = mix(ripple * 0.39 + (grit - 0.16) * vec2(0.13, -0.15), ripple * vec2(0.057, 0.092), wet);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slopes.x, 0.0, slopes.y, 0.0)).xyz);
	ALBEDO = pow(clamp(ground, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.96 - trail * 0.14 - 0.16 * plates;
	SPECULAR = 0.0;
}
