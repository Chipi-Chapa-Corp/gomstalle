shader_type spatial;

instance uniform float age;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 sole;
varying vec2 world;

void vertex() {
	sole = VERTEX.xz;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float pad(vec2 point, vec2 extent) {
	vec2 offset = abs(point / extent);
	return (pow(dot(offset * offset, offset), 0.33333) - 1.0) * extent.x;
}

void fragment() {
	float fleck = texture(grain, world * 4.8).r - 0.5;
	float mud = texture(grain, world * 1.4).r - 0.5;
	float wash = texture(grain, world * vec2(0.46, 0.83)).r - 0.5;
	vec2 point = sole + vec2(0.042 * wash, 0.032 * mud);
	float toe = pad(point - vec2(0.009, 0.19), vec2(0.39, 0.366));
	float heel = pad(point + vec2(0.012, 0.329), vec2(0.313, 0.218));
	float cut = min(toe, heel) + 0.056 * mud + 0.021 * fleck;
	float edge = smoothstep(-0.044, 0.018, cut);
	float lip = 1.0 - smoothstep(0.0, 0.077, abs(cut - 0.019));
	float crease = abs(point.y - 0.157 + 0.42 * point.x * point.x);
	float fold = (1.0 - smoothstep(0.007, 0.029, abs(crease - 0.069))) * smoothstep(0.02, 0.1, -toe);
	float depth = -cut + wash * 0.35 + mud * 0.081 - fold * 0.15;
	float water = smoothstep(0.095, 0.148, depth - 0.16 * (1.0 - smoothstep(0.08, 0.72, age)));
	float height = edge * 0.031 + lip * (0.012 + mud * 0.029) + fold * 0.012;
	height += mix(0.003 * fleck + 0.013 * mud, 0.0015 * mud, water);
	vec3 displaced = VERTEX + NORMAL * height;
	vec3 slope = normalize(cross(dFdx(displaced), dFdy(displaced)));
	NORMAL = slope * sign(dot(slope, NORMAL));
	vec3 clay = mix(vec3(0.041, 0.018, 0.016), vec3(0.19, 0.081, 0.04), edge);
	clay *= 0.89 + 0.36 * lip + 0.62 * fold + 0.5 * mud + 0.3 * fleck;
	ALBEDO = mix(clay, vec3(0.022, 0.015, 0.021), water);
	ROUGHNESS = mix(0.71 - lip * 0.31, 0.16, water);
	SPECULAR = mix(0.27, 0.63, water);
	float fade = smoothstep(1.65, 3.6, age + 0.43 + 0.51 * wash + 0.35 * mud);
	ALPHA = (1.0 - fade) * (1.0 - smoothstep(0.021, 0.12, cut - 0.11 * mud)) * 0.91;
}
