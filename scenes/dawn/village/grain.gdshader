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
	} else if (finish > 0.55 || (finish < 0.4 && finish > 0.28)) {
		tint *= wood(UV, finish > 0.55, relief);
		if (finish > 0.55) {
			float patina = paint(UV * 2.7 + 4.1) * 0.44 + paint(UV * 11.6) * 0.33 + paint(UV * 47.0) * 0.23;
			float cover = smoothstep(0.58, 0.75, patina + upward * 0.17);
			tint = mix(tint, vec3(0.13, 0.148, 0.019) * (patina * 2.2 - 0.42), cover);
		}
		ROUGHNESS = finish > 0.55 ? 0.78 : 0.64;
		SPECULAR = 0.32;
	} else if (finish > 0.41) {
		float patina = paint(UV * 32.0) * 0.6 + paint(UV * 139.0) * 0.4;
		METALLIC = 0.48;
		ROUGHNESS = 0.28 + 0.29 * patina;
		SPECULAR = 0.67;
		tint *= 0.54 + patina * 0.87;
	} else if (finish > 0.18) {
		tint *= 0.79 + paint(UV * vec2(232, 123)) * 0.39;
		RIM = 0.22;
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
