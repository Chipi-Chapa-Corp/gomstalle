shader_type spatial;
render_mode cull_disabled;

uniform sampler2D reflection : source_color, filter_linear, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 span;
uniform vec3 wakes[8];
uniform float clock;
uniform float clarity;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

void fragment() {
	vec2 drift = TIME * vec2(0.013, -0.024);
	float swell = texture(grain, point * vec2(0.19, 0.39) + drift).r - 0.5;
	float wave = texture(grain, point * vec2(0.32, 1.24) - drift * 1.8 + swell * 0.12).r - 0.5;
	float crosswind = texture(grain, point * vec2(0.66, 0.26) + drift.yx + wave * 0.06).r - 0.5;
	float wind = texture(grain, point * vec2(1.09, 3.32) + drift * 2.3 + crosswind * 0.13).r - 0.5;
	vec2 slope = vec2(crosswind * 0.053 + wave * 0.035, wave * 0.095 + swell * 0.05 + wind * 0.049);
	float crests = 0.0;
	for (int index = 0; index < wakes.length(); index++) {
		float age = clock - wakes[index].z;
		if (age < 1.55) {
			vec2 delta = point - wakes[index].xy;
			float radius = length(delta);
			float front = radius - age * 0.68 - 0.062 + wave * 0.023 + swell * 0.041;
			float fade = (1.0 - smoothstep(0.1, 1.55, age)) * smoothstep(0.0, 0.064, radius);
			float pulse = fade * exp(-abs(front + 0.052) * 11.0) * (1.0 - smoothstep(0.0, 0.045, front));
			float curl = sin(front * 61.0);
			slope += delta / max(0.001, radius) * curl * pulse * 0.19;
			crests += pulse * smoothstep(0.67, 1.07, curl + wind * 1.27) * (0.69 + wave + wind);
		}
	}
	float peat = texture(grain, point * 0.64).r;
	float edge = COLOR.r + (peat - 0.5) * 0.068;
	float mud = smoothstep(0.86, 0.99, edge);
	vec3 normal = normalize(vec3(slope.x, 1.0, slope.y));
	vec3 ray = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	vec2 offset = slope * 0.62 + ray.xz * dot(ray.xz, slope);
	vec2 mirror_uv = vec2(0.5) + (point + offset) * vec2(1.0, -1.0) / span;
	vec3 reflected = mix(vec3(0.029, 0.087, 0.14), texture(reflection, mirror_uv).rgb, clarity);
	float value = dot(reflected, vec3(0.25, 0.57, 0.18));
	reflected = mix(reflected, vec3(value), 0.32);
	float grazing = 1.0 - clamp(dot(ray, normal), 0.0, 1.0);
	float silver = 0.12 + 0.44 * grazing * grazing;
	float glint = smoothstep(0.39, 0.53, wind * 0.65 + wave * 0.84 + swell * 0.33);
	vec3 water = vec3(0.009, 0.037, 0.042) * (0.48 + peat * 0.38 + swell * 0.23);
	ALBEDO = mix(water, vec3(0.062, 0.053, 0.035) * peat, mud);
	EMISSION = (reflected * vec3(0.68, 0.92, 0.83) * silver + water * 0.15 +
		vec3(0.43, 0.76, 1.0) * (crests * 0.63 + glint * 0.26)) * (1.0 - mud);
	NORMAL = mat3(VIEW_MATRIX) * normal;
	ROUGHNESS = 0.23 + mud * 0.45;
	SPECULAR = 0.14;
}
