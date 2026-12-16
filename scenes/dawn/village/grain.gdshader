shader_type spatial;
render_mode diffuse_burley, cull_disabled;

#include "res://scenes/dawn/materials/stains.gdshaderinc"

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

vec3 timber(vec3 point, vec3 normal, vec2 section, vec2 board, inout vec3 tilt, inout float rough, out float relief) {
	vec3 facing = abs(cross(dFdx(vec3(section, board.x)), dFdy(vec3(section, board.x))));
	facing /= max(0.000000001, length(facing));
	float end = smoothstep(0.46, 0.93, facing.z);
	float across = mix(section.x, section.y, smoothstep(0.4, 0.9, facing.x));
	Stain oak = stain_along(STAIN_WOOD, vec2(across * 1.15 + board.y * 0.37, board.x * 0.75 + board.y), point, normal);
	vec2 pith = section + vec2(0.24, 0.25) * (vec2(hash(vec2(board.y)), hash(vec2(board.y + 13.41))) - 0.5);
	float growth = length(pith) * 33.0 + 0.5 * paint(section * 21.0);
	float ring = groove(growth, 0.12) * end;
	float bevel = 1.0 - smoothstep(0.67, 0.99, max(facing.x, max(facing.y, facing.z)));
	tilt = oak.tilt * (1.0 - end);
	rough = oak.rough;
	relief = -0.0016 * ring;
	float tone = 0.8 + 0.5 * hash(vec2(floor(board.y * 7.0), 3.0));
	return mix(1.15 * dyed(vec3(1.0), STAIN_WOOD, oak), vec3(1.15) * (1.0 - 0.5 * ring), end) * tone + 0.5 * bevel;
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
	vec3 tilt = vec3(0.0);
	if (finish > 0.95) {
		EMISSION = tint * 2.7;
		tint *= 0.25;
	} else if (finish > 0.76) {
		Stain stone = stain_along(STAIN_ROCK, UV * 0.8, VERTEX, NORMAL);
		tint = 0.85 * dyed(tint, STAIN_ROCK, stone);
		tilt = stone.tilt;
		ROUGHNESS = stone.rough;
	} else if (finish > 0.25 && finish < 0.31) {
		tint *= timber(VERTEX, NORMAL, UV, UV2, tilt, ROUGHNESS, relief);
		SPECULAR = 0.23;
	} else if (finish > 0.55 || (finish < 0.4 && finish > 0.31)) {
		Stain board = stain_along(finish > 0.55 ? STAIN_BARK : STAIN_WOOD, UV * vec2(1.1, 0.7), VERTEX, NORMAL);
		tint = 0.95 * dyed(tint, finish > 0.55 ? STAIN_BARK : STAIN_WOOD, board);
		tilt = board.tilt;
		ROUGHNESS = board.rough;
		if (finish > 0.55) {
			float growth = smoothstep(0.5, 0.8, 0.5 * paint(UV * 2.7 + 4.1) + 0.3 * paint(UV * 11.6) + 0.35 * upward);
			if (growth > 0.0) {
				Stain moss = stain_flat(STAIN_MOSS, UV * 1.3);
				float cover = grown(growth, board.height, moss.height);
				tint = mix(tint, moss.color * moss.open, cover);
				tilt *= 1.0 - cover;
			}
		}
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
	NORMAL = lean(NORMAL, tilt, 1.0);
	vec3 gradient = dFdx(relief) * dFdy(VERTEX) - dFdy(relief) * dFdx(VERTEX);
	float area = length(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = normalize(NORMAL + 0.48 * cross(NORMAL, gradient) / max(0.0000001, area + 1.8 * length(gradient)));
	ALBEDO = tint;
}
