shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float age;
uniform float reach;
uniform float duration;

varying flat float kind;
varying flat float intensity;

void vertex() {
	float index = float(INSTANCE_ID);
	vec3 seed = fract((index + 1.0) * vec3(0.61803399, 0.75487766, 0.56984029));
	bool attached = reach == 0.0;
	float impact = age - (attached ? 0.0 : 0.42);
	float life = impact + 0.15 - 0.32 * seed.y;
	kind = mod(index, 12.0);
	float twirl = seed.x * TAU + life * (1.8 + seed.z * 3.0);
	float turn = seed.z * 17.0 + life * (seed.y - 0.5) * 8.0;
	float size = 0.018 + 0.062 * seed.z * seed.z;
	float rise = max(life, 0.0);
	float height = 0.09 + rise * (1.7 + seed.z * 3.6) - 3.1 * rise * rise;
	vec3 center;
	if (attached) {
		height = 0.15 + 1.8 * fract(seed.y + rise * 0.47);
		center = vec3(cos(twirl) * 0.62, height, sin(twirl) * 0.62);
	} else {
		center = vec3((seed.x - 0.5) * 2.9 + 0.21 * sin(twirl), height, reach * fract(index * 0.41421356 + 0.7));
	}
	intensity = smoothstep(0.0, 0.13, life) * smoothstep(0.0, 0.46, duration - age - 0.36 * seed.z);
	if (kind < 1.0) {
		size = (attached ? 0.59 : 1.24) * (0.63 + seed.y * 0.71);
		center.y = 0.14 + rise * (0.14 + seed.x * 0.52);
		intensity *= 0.18;
	} else {
		size *= kind < 3.0 ? 2.48 : 1.0;
		intensity *= smoothstep(0.0, 0.19, height) * (0.68 + 0.32 * sin(age * 11.0 + seed.y * TAU));
	}
	vec2 point = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy;
	VERTEX = center + transpose(mat3(VIEW_MATRIX * MODEL_MATRIX)) * vec3(point * size, 0.0);
}

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	float radius = length(point);
	if (kind < 1.0) {
		float vapor = 0.86 + 0.14 * sin(point.x * 13.0 + sin(point.y * 6.0) + age * 3.0);
		ALBEDO = vec3(0.12, 0.34, 0.78);
		ALPHA = intensity * vapor * (1.0 - smoothstep(0.0, 0.98, radius));
	} else if (kind < 3.0) {
		float angle = abs(mod(atan(point.y, point.x) + PI / 6.0, PI / 3.0) - PI / 6.0);
		vec2 arm = vec2(cos(angle), sin(angle)) * radius;
		float barb = abs(arm.x - arm.y * 0.81 - 0.46);
		float distance_to_ice = min(arm.y, max(barb, arm.y - 0.19));
		float crystal = 1.0 - smoothstep(0.022, 0.06 + fwidth(distance_to_ice), distance_to_ice);
		ALBEDO = vec3(0.62, 1.18, 1.63);
		ALPHA = intensity * (1.0 - smoothstep(0.77, 1.0, radius)) * crystal;
	} else {
		float flake = abs(point.x) * 1.38 + abs(point.y);
		ALBEDO = vec3(0.92, 1.61, 2.46);
		ALPHA = intensity * (1.0 - smoothstep(0.32, 1.0, flake));
	}
}
