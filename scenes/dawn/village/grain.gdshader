shader_type spatial;
render_mode diffuse_burley, cull_disabled;

varying float upward;

void vertex() {
	upward = NORMAL.y;
}

float hash(vec2 point) {
	vec3 value = fract(vec3(point.xyx) * vec3(0.1031, 0.11369, 0.13787));
	value += dot(value, value.yzx + 19.19);
	return fract((value.x + value.y) * value.z);
}

float paint(vec2 point) {
	vec2 cell = floor(point);
	vec2 weight = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(hash(cell), hash(cell + vec2(1, 0)), weight.x), mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1)), weight.x), weight.y);
}

float cut(float value, float width) {
	float delta = max(0.002, fwidth(value));
	return 1.0 - smoothstep(width - delta, width + delta, abs(value));
}

float groove(float phase, float width) {
	float footprint = max(0.001, fwidth(phase));
	float distance = abs(fract(phase + 0.5) - 0.5);
	float line = 1.0 - smoothstep(width - 0.5 * footprint, width + 0.5 * footprint, distance);
	return line * (1.0 - smoothstep(0.16, 0.57, footprint));
}

vec3 timber(vec2 section, vec2 board, out float relief) {
	vec3 wood_point = vec3(section, board.x);
	vec3 normal = abs(cross(dFdx(wood_point), dFdy(wood_point)));
	normal /= max(0.000000001, length(normal));
	float end = smoothstep(0.46, 0.93, normal.z);
	float across = mix(section.x, section.y, smoothstep(0.4, 0.9, normal.x));
	vec2 seed = vec2(board.y, board.y * 1.713);
	vec2 point = vec2(across, board.x);
	vec2 station = floor(point / vec2(0.27, 0.89) + 0.5);
	vec2 center = station * vec2(0.27, 0.89) + (vec2(hash(station + seed), hash(station + seed + 3.9)) - 0.5) * vec2(0.118, 0.54);
	vec2 knot = (point - center) * vec2(1.0, 0.48);
	float radius = length(knot) * (0.89 + 0.29 * hash(station + seed + 5.2));
	float strength = smoothstep(0.4, 0.63, hash(station + seed + 9.2)) * (1.0 - end);
	float whirl = strength * (1.0 - smoothstep(0.0, 0.094, radius));
	float bend = across - (knot.x + knot.y * 0.19) * whirl;
	float drift = paint(vec2(bend * 7.13, board.x * 2.64) + seed) - 0.5;
	float split = paint(vec2(bend * 26.0, board.x * 5.4) + seed) - 0.5;
	float grain = bend + drift * 0.029 + split * 0.0071;
	vec2 pith = section + vec2(0.24, 0.25) * (vec2(hash(seed), hash(seed + 13.41)) - 0.5);
	float radial = length(pith * vec2(0.91, 1.05));
	float end_warp = paint(section * 21.64 + seed) - 0.5;
	float end_ring = radial * (33.0 + 14.0 * hash(seed + 7.8)) + end_warp * 0.44;
	float phase = mix(grain * 26.3 + board.y, end_ring, end);
	float wash = paint(vec2(phase * 0.81, board.x * 1.31) + seed);
	float growth = phase + 0.61 * wash;
	float hollow = groove(growth, 0.076);
	float rim = groove(growth - 0.16, 0.067);
	float fiber = groove(phase * 3.84 + split * 0.71, 0.083);
	float stain = strength * (1.0 - smoothstep(0.014, 0.023, radius));
	float burl = groove(radius * 114.0 + drift * 0.48, 0.18);
	float core = strength * (1.0 - smoothstep(0.004, 0.009, radius));
	float crease = mix(hollow * 0.48 + fiber * 0.21, 0.29 + 0.47 * burl, stain) + core * 0.45;
	float scuff = paint(vec2(phase * 1.81, board.x * 12.26) + seed);
	float polish = smoothstep(0.42, 0.92, scuff) * smoothstep(0.37, 0.88, wash);
	float bevel = 1.0 - smoothstep(0.67, 0.99, max(normal.x, max(normal.y, normal.z)));
	float fresh = bevel * smoothstep(0.13, 0.83, scuff + drift * 0.71);
	float scratch = groove(phase * 0.73 + scuff * 0.17, 0.057) * smoothstep(0.54, 0.92, scuff);
	float direction = hash(seed + 12.35) * TAU;
	float check = groove(dot(pith, vec2(cos(direction), sin(direction))) * 7.3 + end_warp * 0.156, 0.013);
	crease += check * end * smoothstep(0.041, 0.108, radial) * 0.59;
	vec3 oak = mix(vec3(0.67, 0.53, 0.43), vec3(1.48, 1.57, 1.51), wash);
	float patina = 1.01 + rim * 0.36 - crease + 0.24 * drift + 0.13 * split;
	relief = 0.0012 * wash - 0.0025 * crease + 0.00043 * rim - 0.00072 * scratch;
	return oak * max(0.12, patina) + vec3(0.58, 0.72, 0.77) * (0.32 * polish + fresh + scratch);
}

vec3 cord(vec2 uv, out float relief) {
	float turn = uv.x * 3.0 + uv.y + 0.017 * sin(uv.y * 4.81);
	float ridge = 0.5 - 0.5 * cos(turn * TAU) * (1.0 - smoothstep(0.2, 0.64, fwidth(turn)));
	float seam = groove(turn, 0.091);
	float thread = groove(turn * 4.0 + uv.y * 0.86, 0.133);
	float yarn = 0.88 + ridge * 0.31 - seam * 0.39 - thread * 0.31;
	relief = 0.0061 * ridge - 0.0007 * thread;
	return mix(vec3(0.89, 0.79, 0.68), vec3(1.06, 1.21, 1.24), ridge) * yarn;
}

vec3 wood(vec2 uv, bool bark, out float relief) {
	vec2 wood_uv = uv * (bark ? vec2(1.65, 0.9) : vec2(6.7, 3.4));
	vec2 cell = floor(wood_uv);
	vec2 offset = fract(wood_uv) - 0.36 - vec2(hash(cell), hash(cell + 71.9)) * 0.28;
	float radius = length(offset * vec2(1.0, 1.12));
	float whirl = (1.0 - smoothstep(0.03, 0.36, radius)) * smoothstep(0.27, 0.55, hash(cell + 0.23));
	wood_uv.x -= (offset.x * 0.84 + offset.y * 0.54) * whirl;
	float bend = paint(wood_uv * 1.63) + 0.29 * paint(wood_uv * 4.26 + 4.12);
	vec2 grain = vec2(wood_uv.x * 3.9 + bend * 1.58 + 0.18 * paint(wood_uv * 14.4), wood_uv.y);
	float fiber = paint(grain * vec2(3.77, 4.02));
	float chips = paint(grain * vec2(12.81, 24.7) + 8.19);
	float streak = paint(grain * vec2(16.7, 3.17));
	float wash = paint(grain * vec2(1.2, 1.7));
	float phase = grain.x + 0.35 * wash + 0.1 * fiber;
	float swirls = radius * 39.0 + bend * 1.62;
	float line = mix(phase * 2.81, swirls, smoothstep(0.26, 0.88, whirl));
	float rings = sin(line * 6.283 + streak) * (1.0 - smoothstep(0.1, 0.54, fwidth(line)));
	float pore = smoothstep(0.72, 0.98, streak * 0.54 + chips * 0.46);
	float shade = 0.51 + 0.35 * wash + 0.27 * fiber + 0.21 * streak + 0.14 * rings - pore * 0.48;
	relief = 0.0014 * shade;
	if (bark) {
		float furrow = fract(phase + chips * 0.026);
		float seam = abs(furrow - 0.5);
		float split = cut(seam, 0.021 + 0.061 * fiber);
		float scale_line = grain.y * 2.23 + hash(floor(vec2(phase + 0.5, 0.0))) * 3.16 + 0.095 * chips + 0.18 * fiber;
		float chip = cut(fract(scale_line) - 0.51, 0.044) * smoothstep(0.35, 0.74, wash) * smoothstep(0.02, 0.27, seam);
		float gouge = max(split, chip);
		float rim = cut(furrow - 0.674, 0.086) * (1.0 - gouge);
		float ridge = smoothstep(0.04, 0.22, seam);
		float scars = smoothstep(0.33, 0.67, paint(wood_uv * 8.69) * 0.7 + chips * 0.3);
		shade = (0.36 + 0.51 * ridge) * shade + rim * 0.27 - 0.19 * gouge;
		shade += 0.34 * scars * fiber + 0.41 * smoothstep(0.63, 0.88, streak * 0.48 + fiber * 0.36 + chips * 0.16);
		relief = 0.005 * ridge + 0.001 * rim + 0.003 * fiber - 0.001 * gouge;
	}
	shade *= 1.0 - smoothstep(0.82, 0.99, whirl) * (0.53 - rings * 0.36);
	vec3 autumn = mix(vec3(0.75, 0.8, 1.05), vec3(1.06, 1.14, 0.92), wash);
	return autumn * max(0.11, shade);
}

#include "res://scenes/dawn/cutaway.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	vec3 tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 0.84;
	SPECULAR = 0.16;
	float finish = COLOR.a;
	float relief = 0.0;
	if (finish > 0.95) {
		EMISSION = tint * 2.7;
		tint *= 0.25;
	} else if (finish > 0.76) {
		float stone = paint(UV * 16.0) * 0.57 + paint(UV * 51.0) * 0.32 + paint(UV * 168.0) * 0.11;
		tint *= 0.5 + 0.93 * stone;
		relief = 0.009 * stone;
	} else if (finish > 0.25 && finish < 0.31) {
		tint *= timber(UV, UV2, relief);
		ROUGHNESS = 0.66;
		SPECULAR = 0.23;
	} else if (finish > 0.55 || (finish < 0.4 && finish > 0.31)) {
		tint *= wood(UV, finish > 0.55, relief);
		if (finish > 0.55) {
			float patina = paint(UV * 2.7 + 4.1) * 0.44 + paint(UV * 11.6) * 0.33 + paint(UV * 47.0) * 0.23;
			float cover = smoothstep(0.58, 0.75, patina + upward * 0.17);
			tint = mix(tint, vec3(0.13, 0.148, 0.019) * (patina * 2.2 - 0.42), cover);
		}
		ROUGHNESS = finish > 0.55 ? 0.78 : 0.64;
		SPECULAR = 0.32;
	} else if (finish > 0.46) {
		float patina = paint(UV * 32.0) * 0.6 + paint(UV * 139.0) * 0.4;
		METALLIC = 0.48;
		ROUGHNESS = 0.28 + 0.29 * patina;
		SPECULAR = 0.67;
		tint *= 0.54 + patina * 0.87;
	} else if (finish > 0.4) {
		float rib = UV.x * 5.0;
		float petal = UV.y - 0.18 * cos(rib * TAU);
		float fluting = groove(rib, 0.027);
		float fillet = groove(petal - 0.52, 0.024);
		float trim = max(fluting, fillet);
		float patina = paint(UV * vec2(24, 4)) * 0.53 + paint(UV * vec2(49, 18)) * 0.47;
		tint = mix(tint, vec3(0.61, 0.27, 0.065), trim) * (0.51 + patina);
		relief = trim * 0.0021 + patina * 0.0007;
		METALLIC = 0.17;
		ROUGHNESS = 0.52;
	} else if (finish > 0.18) {
		float warp = groove(UV.x * 67.0, 0.19);
		float weft = groove(UV.y * 47.0, 0.17);
		tint *= 0.89 + paint(UV * vec2(24, 11)) * 0.25 - (warp + weft) * 0.11;
		RIM = 0.14;
	} else if (finish > 0.13) {
		tint *= cord(UV, relief);
		ROUGHNESS = 0.93;
	} else if (finish > 0.03) {
		float midrib = cut(UV.x, 0.048) * (1.0 - smoothstep(0.05, 0.6, fwidth(UV.x)));
		float side = cut(fract(UV.y * 6.1 - abs(UV.x) * 1.14) - 0.5, 0.028);
		tint *= (0.71 + 0.43 * paint(UV * 11.87) + 0.21 * midrib + 0.12 * side);
	}
	vec3 gradient = dFdx(relief) * dFdy(VERTEX) - dFdy(relief) * dFdx(VERTEX);
	float area = length(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = normalize(NORMAL + 0.48 * cross(NORMAL, gradient) / max(0.0000001, area + 1.8 * length(gradient)));
	ALBEDO = tint;
}
