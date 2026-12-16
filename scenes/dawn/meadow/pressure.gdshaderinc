uniform sampler2D trodden : hint_default_transparent, filter_nearest, repeat_disable;
const vec2 FIELD = vec2(31.0, 23.5);
const vec2 ORIGIN = vec2(-32.0, -24.0);
const ivec2 CELLS = ivec2(128, 96);
const float CELL = 0.5;
const int LAYERS = 4;

float sole_distance(vec2 local) {
	float ball = length(max(abs(local - vec2(0.0, 0.24)) - vec2(0.17, 0.14), 0.0)) - 0.26;
	float heel = length(max(abs(local - vec2(0.0, -0.43)) - vec2(0.13, 0.02), 0.0)) - 0.22;
	float blend = clamp(0.5 + 0.5 * (heel - ball) / 0.09, 0.0, 1.0);
	return mix(heel, ball, blend) - 0.09 * blend * (1.0 - blend);
}

vec4 trail_at(vec2 point) {
	ivec2 cell = ivec2(floor((point - ORIGIN) / CELL));
	vec4 imprint = vec4(0.0);
	if (any(lessThan(cell, ivec2(0))) || any(greaterThanEqual(cell, CELLS))) {
		return imprint;
	}
	for (int layer = 0; layer < LAYERS; layer++) {
		vec4 print = texelFetch(trodden, ivec2(cell.x * LAYERS + layer, cell.y), 0);
		if (print.a == 0.0) {
			break;
		}
		vec2 forward = vec2(sin(print.b), cos(print.b));
		vec2 across = vec2(forward.y, -forward.x);
		vec2 offset = point - print.rg;
		vec2 local = vec2(dot(offset, across), dot(offset, forward));
		float outline = sole_distance(local);
		float press = 1.0 - smoothstep(0.0, 0.3, outline);
		float inner = 1.0 - smoothstep(-0.085, -0.055, outline);
		float bar = abs(fract(local.y / 0.2 + 0.55 * abs(local.x)) - 0.5) * 0.2;
		float lug = inner * (1.0 - smoothstep(0.018, 0.034, bar));
		float bed = (1.0 - smoothstep(-0.035, 0.028, outline)) * (1.0 - 0.3 * lug);
		imprint.a = max(imprint.a, bed);
		if (press > imprint.z) {
			imprint.z = press;
			imprint.xy = normalize(forward * (0.66 + local.y * 0.48) + across * local.x * 1.15 + vec2(0.0001));
		}
	}
	return imprint;
}

vec2 soil_pressure(vec4 imprint) {
	float lip = smoothstep(0.3, 0.97, imprint.z) * (1.0 - smoothstep(0.0, 0.45, imprint.a));
	return vec2(imprint.a, lip);
}

float clods(vec2 point) {
	vec2 cell = floor(point - 0.5);
	float crest = 0.0;
	for (int corner = 0; corner < 4; corner++) {
		vec2 site = cell + vec2(float(corner % 2), float(corner / 2));
		vec3 seed = fract(site.xyx * vec3(0.1031, 0.1179, 0.1391));
		seed += dot(seed, seed.yzx + 31.32);
		seed = fract((seed.xxy + seed.yzz) * seed.zyx);
		vec2 offset = point - site - 0.5 - (seed.xy - 0.5) * 0.7;
		float radius = 0.4 + 0.25 * seed.z;
		float dome = max(0.0, 1.0 - dot(offset, offset) / (radius * radius));
		crest += dome * dome * (0.4 + 0.6 * seed.x) * (1.0 - crest);
	}
	return crest;
}

float surface_height(vec2 point, vec2 pressure, sampler2D pattern) {
	vec2 margin = FIELD - abs(point);
	float strength = smoothstep(0.0, 0.44, min(margin.x, margin.y));
	float swell = textureLod(pattern, point * 0.217, 1.0).r;
	vec2 warp = vec2(textureLod(pattern, point * 0.9, 2.0).r, textureLod(pattern, point.yx * 0.9 + 0.37, 2.0).r) - 0.5;
	float heap = clods(point * 5.5 + warp);
	float loose = -0.012 + 0.055 * (swell - 0.5) + heap * (0.005 + 0.012 * smoothstep(0.35, 0.7, swell));
	float packed = -0.052 + 0.01 * (swell - 0.5);
	return strength * (mix(loose, packed, pressure.x) + pressure.y * (0.042 + 0.07 * heap));
}
