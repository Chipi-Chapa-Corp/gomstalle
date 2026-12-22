shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform float daylight : hint_range(0.0, 1.0) = 0.0;
varying float level;

float hash(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1331, 0.11369, 0.23787));
	seed += dot(seed, seed.yzx + 19.19);
	return fract((seed.x + seed.y) * seed.z);
}

float wash(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(hash(cell), hash(cell + vec2(1, 0)), blend.x), mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1, 1)), blend.x), blend.y);
}

void vertex() {
	level = UV.y;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec2 flow = vec2(UV.x * 9.0, UV.y * 4.0);
	float swirl = wash(flow + vec2(TIME * 0.13, -TIME * 0.42)) * 0.6 + wash(flow * 2.3 - vec2(TIME * 0.2, TIME * 0.7)) * 0.4;
	float tide = fill * 1.04 + 0.018 * sin(UV.x * 37.7 + TIME * 1.7) * step(0.01, fill);
	float inside = smoothstep(0.015, -0.015, level - tide);
	float surface = exp(-abs(level - tide) * 46.0) * step(0.01, fill);
	float sparks = smoothstep(0.83, 0.97, wash(vec2(UV.x * 42.0, UV.y * 17.0 - TIME * 0.8))) * inside;
	vec3 amber = mix(vec3(0.95, 0.24, 0.03), vec3(1.0, 0.62, 0.16), swirl);
	vec3 glow = amber * (0.55 + 1.5 * swirl) * mix(0.5, 1.6, facing * facing) * mix(1.0, 2.1, fill);
	vec3 idle = vec3(0.42, 0.17, 0.045) * (0.35 + 0.8 * swirl) * (0.3 + facing * facing);
	EMISSION = mix(idle, glow, inside) + vec3(1.0, 0.75, 0.32) * (surface * 1.5 + sparks * 1.7);
	EMISSION *= 1.0 - 0.8 * daylight;
	ALBEDO = vec3(0.09, 0.055, 0.035);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
