shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform float clock;
uniform float opening;

float random_cell(vec2 grid) {
	vec3 seed = fract(grid.xyx * vec3(0.1031, 0.103, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.x + seed.y) * seed.z);
}

float grove(vec2 point, float scale, float offset) {
	float across = point.x * scale + offset;
	float seed = random_cell(vec2(floor(across), scale));
	float slope = abs(point.x) * (0.61 + 0.09 * sin(across * 0.28));
	float altitude = (point.y - slope) * scale;
	float height = seed * 1.9 + 1.15;
	float taper = abs(fract(across) - 0.5) * 4.7;
	float twigs = (0.26 + taper * 0.19) * fract(altitude * 2.6 + seed - taper);
	return 1.0 - smoothstep(height - 0.07, height, altitude + taper + twigs);
}

void fragment() {
	vec2 point = vec2((UV.x - 0.5) * 2.2, (1.0 - UV.y) * 3.24);
	float arch = 1.82 - length(vec2(abs(point.x) + 0.75, max(point.y - 1.53, 0.0)));
	float border = min(arch, point.y);
	if (border < 0.0) {
		discard;
	}
	vec2 sky = point - vec2(0.0, 1.04);
	sky.x += dot(INV_VIEW_MATRIX[2].xz, normalize(MODEL_MATRIX[0].xz)) * 0.22;
	vec2 moon = sky - vec2(-0.09, 1.16);
	float radius = length(moon);
	float horizon = exp(-abs(sky.y) * 2.0);
	vec3 light = vec3(0.016, 0.009, 0.064) + vec3(0.16, 0.27, 0.48) * horizon;
	float aurora = sky.x * 5.0 + clock * 0.57 + sin(sky.y * 5.0 + clock * 0.42) * 0.56;
	float wave = sin(aurora) * 0.14 + 0.035 * sin(aurora * 3.0 - clock);
	light += vec3(0.0, 0.38, 0.28) * exp(-abs(sky.y - 0.52 - wave) * 4.2) * (0.85 + 0.15 * sin(aurora * 24.0));
	vec2 sky_cell = sky * 10.0;
	float star = random_cell(floor(sky_cell));
	vec2 ray = abs(fract(sky_cell) - 0.5);
	float sparkle = 1.0 - smoothstep(0.0, 0.28, min(ray.x, ray.y) * 1.8 + max(ray.x, ray.y) * 0.54);
	light += sparkle * step(0.87, star) * (1.3 + sin(star * 124.0 + clock * 3.0));
	light += vec3(0.095, 0.16, 0.27) * exp(-abs(radius - 0.34) * 6.2);
	float crescent = max(radius - 0.344, 0.286 - length(moon - vec2(0.124, 0.093)));
	light += vec3(2.2, 1.45, 0.61) * (1.0 - smoothstep(0.0, 0.011, crescent));
	light = mix(light, vec3(0.06, 0.25, 0.32), grove(sky, 9.0, 2.0));
	light = mix(light, vec3(0.024, 0.107, 0.18), grove(sky + vec2(0.022, 0.305), 5.4, 8.0));
	light = mix(light, vec3(0.003, 0.022, 0.069), grove(sky + vec2(0.086, 0.648), 3.3, 11.0));
	float distance_along = max(-sky.y, 0.0);
	float river = sky.x + sin(distance_along * 7.0 + 1.0) * distance_along * 0.45;
	float water = (0.042 + distance_along * 0.3) - abs(river);
	float foam = sin(distance_along * 61.0 + sin(sky.x * 47.0) * 0.56 - clock * 2.5);
	light = mix(light, vec3(0.17, 0.68, 0.79) * (0.95 - 0.66 * distance_along + foam * 0.15), smoothstep(-0.04, 0.0, water) * smoothstep(0.0, 0.09, distance_along));
	float current = 0.042 + 0.031 * sin(7.0 * point.y + 3.1 * clock + point.x) + 0.021 * sin(11.0 * point.y - clock * 2.2);
	float veil = max(0.0, 1.0 - opening) * 1.13;
	vec3 glow = vec3(0.08, 1.18, 0.86) * (exp(-border * 14.0) + exp(-abs(border - current - veil) * 51.0));
	vec3 glass = vec3(0.007, 0.062, 0.083) * (1.0 + sin(point.y * 8.0 - clock * 6.0) * 0.52);
	ALBEDO = mix(light, glass, smoothstep(-0.06, 0.06, veil - border)) + glow;
}
