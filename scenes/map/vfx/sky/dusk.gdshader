shader_type sky;

#include "res://scenes/map/vfx/glints/sun.gdshaderinc"

uniform float daylight : hint_range(0.0, 1.0) = 0.0;

const vec3 MOON = normalize(vec3(-56.0, 62.0, -86.0));
const float MOON_RADIUS = 0.045;
const mat2 TURN = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));

vec3 scatter(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.xxy + seed.yzz) * seed.zyx);
}

float wash(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(
		mix(scatter(cell).x, scatter(cell + vec2(1.0, 0.0)).x, blend.x),
		mix(scatter(cell + vec2(0.0, 1.0)).x, scatter(cell + vec2(1.0)).x, blend.x),
		blend.y
	);
}

vec3 stars(vec2 point) {
	vec3 seed = scatter(floor(point));
	vec2 offset = fract(point) - (0.17 + seed.xy * 0.66);
	float distance_squared = dot(offset, offset);
	float bright = smoothstep(0.973, 1.0, seed.z);
	float core = exp(-distance_squared * (1950.0 - 1470.0 * bright));
	float glint = core * smoothstep(0.61, 1.0, seed.z) + 0.11 * bright * exp(-distance_squared * 85.0);
	float twinkle = 0.84 + 0.16 * sin(seed.x * TAU + TIME * (0.7 + seed.y));
	return mix(vec3(0.27, 0.44, 0.71), vec3(0.86, 0.69, 0.48), seed.x) * glint * twinkle;
}

vec3 silver(vec3 direction, float radius) {
	vec3 east = normalize(cross(MOON, vec3(0.0, 1.0, 0.0)));
	vec2 face = vec2(dot(direction, east), dot(direction, cross(east, MOON))) / MOON_RADIUS;
	float depth = sqrt(max(0.0, 1.0 - radius * radius));
	vec2 stone = face * (1.65 - depth * 0.43) + vec2(2.4, 1.6);
	float dust = wash(stone * 19.0);
	float maria = wash(stone * 1.85) + 0.5 * wash(TURN * stone * 4.7) + 0.24 * dust;
	float basalt = smoothstep(0.81, 1.09, maria);
	vec3 pearl = mix(vec3(0.53, 1.06, 1.53), vec3(0.29, 0.6, 0.91), basalt);
	return pearl * (0.68 + depth * 0.25 + 0.12 * dust + face.y * 0.14) + vec3(0.24, 0.44, 0.56) * smoothstep(0.86, 1.0, radius);
}

float billow(vec2 point) {
	return 0.64 * wash(point) + 0.36 * wash(TURN * point * 2.15);
}

vec3 clouds(vec3 direction, vec3 behind, float twilight, float sunrise, float moon_distance, float sun_distance) {
	vec2 plane = direction.xz / (0.68 + direction.y);
	vec2 wind = TIME * vec2(0.009, -0.003);
	vec2 point = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * plane * vec2(4.2, 8.0) - wind + vec2(1.95, 5.95);
	float drift = wash(point * 0.49 + 0.25 * wind);
	float curl = wash(TURN * point * 2.9 + drift);
	point += vec2(drift + 0.12 * curl, drift * 0.61 - 0.16 * curl);
	float brush = wash(point * vec2(5.5, 5.4) + curl);
	float grain = wash(TURN * point * vec2(15.0, 21.0) + brush);
	float flecks = wash(point * vec2(31.0, 27.0) + grain);
	float fold = billow(point);
	float density = fold * 0.59 + 0.18 * curl + 0.12 * brush + 0.075 * grain + 0.035 * flecks;
	float moonbeam = exp(-moon_distance * 6.4) * (1.0 - twilight);
	float sunlight = exp(-sun_distance * 2.5) * twilight;
	float opening = 1.0 - smoothstep(0.02, 0.21, moon_distance);
	density -= 0.175 * opening + 0.105 * (1.0 - smoothstep(0.05, 0.24, sun_distance));
	float body = smoothstep(0.463, 0.532, density);
	float lining = 1.0 - smoothstep(0.48, 0.61, density);
	float relief = clamp(0.32 + 3.3 * (fold - billow(point + vec2(-0.055, -0.19))), 0.0, 1.0);
	float light = (0.15 + 0.85 * relief) * (0.21 + 0.79 * lining) * (0.58 + brush * 0.58 + grain * 0.26);
	vec3 shadow = mix(vec3(0.02, 0.044, 0.12), vec3(0.04, 0.029, 0.096), twilight);
	shadow += vec3(0.007, 0.013, 0.024) * (curl * brush + grain * 0.24);
	shadow += vec3(0.095, 0.042, 0.041) * sunrise;
	vec3 glow = mix(vec3(0.03, 0.06, 0.13), vec3(0.124, 0.067, 0.16), twilight);
	glow += vec3(0.3, 0.46, 0.68) * moonbeam + vec3(0.76, 0.175 + 0.21 * sunrise, 0.1) * sunlight;
	vec3 cloud = shadow + glow * (light + 0.22 * lining * lining);
	float cirrus = wash(point * vec2(1.04, 5.8) + vec2(brush * 0.24, drift * 1.7) + 0.49 * wind);
	float veil = smoothstep(0.49, 0.78, cirrus * 0.65 + 0.23 * brush + 0.12 * grain);
	vec3 streak = shadow + glow * (0.42 + 0.5 * brush);
	vec3 sky = mix(behind, streak, veil * 0.54);
	float cover = 0.42 + 0.53 * smoothstep(0.06, 0.32, direction.y);
	return mix(sky, cloud, body * cover * (1.0 - opening * 0.15));
}

void sky() {
	float twilight = smoothstep(0.12, 0.76, daylight);
	float sunrise = smoothstep(0.62, 1.0, daylight);
	float height = max(0.0, EYEDIR.y);
	float night = 1.0 - twilight;
	vec3 sun = sun_direction(sunrise);
	float sun_distance = length(EYEDIR - sun);
	float moon_distance = length(EYEDIR - MOON);
	vec3 zenith = mix(vec3(0.008, 0.017, 0.07), vec3(0.031, 0.046, 0.174), twilight);
	zenith += vec3(0.02, 0.048, 0.065) * sunrise;
	float afterglow = smoothstep(-0.55, 0.95, dot(normalize(EYEDIR.xz + 0.00001), normalize(sun.xz)));
	vec3 horizon = mix(mix(vec3(0.03, 0.15, 0.2), vec3(0.42, 0.13, 0.19), afterglow), vec3(0.2, 0.108, 0.29), twilight);
	horizon += night * vec3(0.62, 0.2, 0.0) * afterglow * afterglow * exp(-height * 9.0);
	vec3 color = mix(zenith, horizon, exp(-height * mix(2.1, 4.7, twilight)));
	float east = smoothstep(-0.25, 0.89, dot(EYEDIR, sun)) * twilight;
	float ember = east * (1.0 - smoothstep(0.02, 0.31 + sunrise * 0.14, height));
	color = mix(color, vec3(0.54, 0.105, 0.215) + vec3(0.23, 0.081, -0.097) * sunrise, ember);
	color += vec3(0.51, 0.21, 0.019) * east * exp(-height * 11.0);
	color += vec3(1.0, 0.49, 0.104) * (0.3 * twilight + 0.87 * sunrise) * exp(-sun_distance * 9.0);
	color += night * (vec3(0.035, 0.066, 0.11) * exp(-moon_distance * 5.0) + vec3(0.32, 0.34, 0.54) * exp(-moon_distance * 27.0));
	color += night * vec3(0.037, 0.06, 0.09) * exp(-sun_distance * 5.0);
	if (!AT_CUBEMAP_PASS && EYEDIR.y > 0.0) {
		if (night > 0.0) {
			color += stars(EYEDIR.xz * (41.0 / (1.0 + height))) * night * smoothstep(0.06, 0.39, height);
			float radius = moon_distance / MOON_RADIUS;
			if (radius < 1.04) {
				color = mix(color, silver(EYEDIR, radius), night * (1.0 - smoothstep(0.976, 1.024, radius)));
			}
		}
		color += vec3(1.74, 0.74, 0.16) * sunrise * (1.0 - smoothstep(0.03, 0.034, sun_distance));
		color = mix(color, clouds(EYEDIR, color, twilight, sunrise, moon_distance, sun_distance), smoothstep(0.1 * night, mix(0.072, 0.5, night), height));
		if (sunrise > 0.0 && sun_distance < 0.56) {
			float eastward = dot(EYEDIR.xz, vec2(-sun.z, sun.x));
			float angle = eastward / max(0.031, sun_distance);
			float beams = billow(vec2(7.5 * angle, TIME * 0.023));
			float haze = (1.0 - smoothstep(0.06, 0.56, sun_distance)) * sunrise;
			color += vec3(0.33, 0.16, 0.04) * haze * smoothstep(0.36, 0.72, beams);
			float mist = billow(vec2(eastward * 8.0 - TIME * 0.012, height * 112.0));
			color = mix(color, vec3(0.91, 0.23, 0.074), 0.42 * smoothstep(0.49, 0.77, mist) * haze * exp(-height * 9.0));
		}
	}
	COLOR = mix(color, zenith, smoothstep(0.0, 0.16, -EYEDIR.y));
	if (AT_CUBEMAP_PASS) {
		vec3 roof = mix(vec3(0.125, 0.13, 0.27), vec3(0.42, 0.44, 0.68), sunrise);
		vec3 ring = mix(mix(vec3(0.008, 0.1, 0.125), vec3(0.4, 0.105, 0.13), afterglow), mix(vec3(0.3, 0.42, 0.66), vec3(1.05, 0.5, 0.3), afterglow * afterglow), sunrise);
		vec3 floor = mix(vec3(0.034, 0.04, 0.026), vec3(0.17, 0.16, 0.09), sunrise);
		float up = EYEDIR.y;
		COLOR = mix(mix(ring, roof, smoothstep(0.0, 0.85, up)), floor, smoothstep(0.05, -0.55, up));
		COLOR += vec3(0.4, 0.55, 0.85) * exp(-moon_distance * 3.0) * night * 0.12;
	}
}
