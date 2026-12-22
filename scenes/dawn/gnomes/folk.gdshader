shader_type spatial;

const int WOOL = 0;
const int LEATHER = 1;
const int HAIR = 2;
const int SKIN = 3;
const int METAL = 4;
const int WOOD = 5;
const int FACE = 7;
const int KNIT = 8;
const int FELT = 9;
const int FUR = 10;
const int ISLE = 11;
const int EYE = 12;
const vec3 IRIS[5] = { vec3(0.12, 0.43, 0.58), vec3(0.94, 0.34, 0.05), vec3(0.06, 0.55, 0.27), vec3(0.6, 0.28, 0.1), vec3(0.66, 0.26, 0.83) };

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float soiled = 1.0;
instance uniform float daylight = 1.0;
instance uniform int identity;
instance uniform vec2 gaze;
instance uniform float glaze = 0.0;
varying vec3 rest;
varying flat int kind;
varying float layer;
varying float through;
varying float fuzz;
varying float shelter;
varying float gloss;
varying vec3 strand;

void vertex() {
	rest = CUSTOM0.xyz * 0.01;
	kind = int(CUSTOM0.w + 0.02);
	layer = (CUSTOM0.w - float(kind)) / 0.9;
}

float speck(vec3 point, float scale) {
	return 0.5 * (texture(grain, scale * (point.xy + point.z * vec2(0.71, 0.53))).r + texture(grain, scale * (point.zy * vec2(1.07, 0.94) + point.x * 0.61)).r);
}

float mottle(vec3 point) {
	vec3 cell = floor(point);
	vec3 phase = fract(point);
	phase *= phase * (3.0 - 2.0 * phase);
	vec4 corner = vec4(cell.xy, cell.xy + 1.0);
	vec4 low = fract(corner.xzxz * 0.1031 + corner.yyww * 0.2973 + cell.z * 0.1731);
	vec4 high = fract(corner.xzxz * 0.1031 + corner.yyww * 0.2973 + (cell.z + 1.0) * 0.1731);
	low = fract((low + 7.13) * (low * 3.17 + 19.19) * 13.7);
	high = fract((high + 7.13) * (high * 3.17 + 19.19) * 13.7);
	vec4 slab = mix(low, high, phase.z);
	vec2 edge = mix(slab.xz, slab.yw, phase.x);
	return mix(edge.x, edge.y, phase.y);
}

vec3 scatter(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.xxy + seed.yzz) * seed.zyx);
}

float motif(vec2 stitch) {
	vec2 off = abs(vec2(mod(stitch.x, 8.0) - 4.0, stitch.y - 8.0));
	float diamond = off.x + off.y;
	return max(max(step(abs(diamond - 4.0), 0.1), step(diamond, 0.1)), step(abs(off.y - 6.0), 0.1) * step(mod(stitch.x, 2.0), 0.1));
}

#include "portrait.gdshaderinc"
vec3 iris(vec2 chart, vec3 hue, float near) {
	float off = length(chart * vec2(1.06, 0.93));
	float soft = fwidth(off) + 0.02;
	float spoke = texture(grain, vec2(atan(chart.y, chart.x) * 0.63, off * 0.05)).r;
	float jewel = smoothstep(0.5, 0.76, off + 0.1 * (spoke - 0.5)) * smoothstep(1.02, 0.84, off) * smoothstep(-0.2, 0.62, -chart.y);
	vec3 stroma = hue * (0.05 + 0.1 * smoothstep(0.5, 0.8, off) + 0.95 * jewel) * mix(1.0, 0.55 + 0.9 * spoke, near);
	stroma *= smoothstep(0.5 - soft, 0.5 + soft, off);
	return stroma + vec3(0.012, 0.004, 0.005);
}

vec3 surface(vec3 spot, vec2 chart, float detail) {
	if (kind == WOOL) {
		float course = chart.y * 2.3 - abs(fract(chart.x * 0.46) - 0.5) * 2.9;
		float twill = sin(course * TAU) * smoothstep(0.38, 0.12, fwidth(chart.y) * 2.3);
		float yarn = mix(0.5, mottle(vec3(chart * 9.0, 0.0)), detail * smoothstep(0.6, 0.15, fwidth(chart.y) * 9.0));
		return vec3(twill * 0.28 + yarn * 0.5, twill, yarn);
	}
	if (kind == FELT) {
		float nap = mottle(spot * vec3(520.0, 260.0, 520.0)) * 0.6 + mottle(spot * 190.0) * 0.4;
		float patchy = mottle(spot * 34.0);
		return vec3(nap * 1.5 + patchy, nap, patchy);
	}
	if (kind == KNIT || kind == ISLE) {
		float wing = abs(fract(chart.x) - 0.5) * 2.0;
		float row = chart.y - 0.62 * wing;
		float leg = 1.0 - pow(abs(wing * 2.0 - 1.0), 2.4);
		float loop = leg * pow(max(sin(fract(row) * PI), 0.0), 0.55);
		float hairs = texture(grain, vec2(wing * 0.21 + row * 0.07, row * 0.42 - wing * 0.2) + chart * 0.013).r;
		return vec3(loop * 1.1 + hairs * 0.9, loop, hairs);
	}
	if (kind == LEATHER) {
		float broad = speck(spot, 1.7);
		float fine = speck(spot, 4.3);
		float crease = smoothstep(0.07, 0.0, abs(fine - 0.5)) * 0.35 + smoothstep(0.05, 0.0, abs(broad - 0.5)) * 0.6;
		return vec3(0.5 * fine - crease * 0.5, fine, crease);
	}
	if (kind == HAIR) {
		float lock = texture(grain, vec2(chart.x * 0.11, chart.y * 0.5)).r;
		float wisp = texture(grain, vec2(chart.x * 0.42, chart.y * 0.8)).r;
		return vec3(0.6 * lock + 0.8 * wisp, lock, wisp);
	}
	if (kind == METAL) {
		return vec3(0.2 * speck(spot, 6.3), 0.0, 0.0);
	}
	if (kind == FACE) {
		return vec3(-0.7 * portrait(chart).y + 0.03 * mottle(spot * 300.0) * detail, 0.0, 0.0);
	}
	float fibre = kind == WOOD ? texture(grain, vec2((spot.x + spot.z) * 9.0, spot.y * 2.0)).r : 0.0;
	return vec3(fibre, fibre, 0.0);
}

#include "zoom.gdshaderinc"
void fragment() {
	fade_near_camera(INV_VIEW_MATRIX[3].xyz, FRAGCOORD.xy);
	vec3 tint = pow(max(COLOR.rgb, 0.0), vec3(2.2)) * 2.0;
	float near = smoothstep(7.0, 1.5, length(VERTEX));
	float broad = speck(rest, 1.7);
	float fine = speck(rest, 6.3);
	vec3 stuff = surface(rest, UV, near);
	float bump = 0.0021 * near;
	through = 0.08;
	fuzz = 0.0;
	ROUGHNESS = 0.92;
	SPECULAR = 0.0;
	gloss = 0.0;
	if (kind == FACE || kind == SKIN) {
		tint = mix(vec3(dot(tint, vec3(0.3, 0.55, 0.15))), tint, 0.84) * 1.16;
	}
	if (kind == FACE) {
		vec3 marks = portrait(UV);
		tint = mix(tint, vec3(0.05, 0.016, 0.012), marks.x) * (1.0 - 0.2 * marks.y);
		ROUGHNESS = 0.52;
		gloss = 0.16;
	} else if (kind == EYE) {
		vec2 spot = UV - gaze;
		vec3 view = normalize((inverse(VIEW_MATRIX * MODEL_MATRIX) * vec4(VIEW, 0.0)).xyz);
		vec2 sunk = spot - view.xy / max(view.z, 0.35) * 0.16;
		float rim = length(spot * vec2(1.06, 0.93));
		float soft = fwidth(rim) + 0.015;
		tint = mix(tint, iris(sunk, IRIS[identity], near), 1.0 - smoothstep(1.0 - soft, 1.0 + soft, rim));
		ROUGHNESS = 0.08;
		gloss = mix(0.05, 0.3, smoothstep(1.1, 0.9, rim));
		vec2 dome = spot * smoothstep(1.15, 0.8, rim) * 0.42;
		NORMAL = normalize(NORMAL + normalize((VIEW_MATRIX * MODEL_MATRIX)[0].xyz) * dome.x + normalize((VIEW_MATRIX * MODEL_MATRIX)[1].xyz) * dome.y);
		float glint = 1.0 - smoothstep(0.17 - soft, 0.17 + soft, length(spot - vec2(-0.31, 0.3)));
		EMISSION = vec3(1.0, 0.96, 0.9) * 0.42 * glint * daylight;
	} else if (kind == WOOL) {
		tint *= (0.66 + 0.56 * broad) * (1.0 + 0.12 * stuff.y + 0.5 * (stuff.z - 0.5)) * (0.86 + 0.28 * mix(0.5, fine, near));
		fuzz = 0.9;
	} else if (kind == FELT) {
		tint *= (0.62 + 0.46 * stuff.z + 0.3 * broad) * (0.84 + 0.34 * stuff.y);
		tint = mix(tint, tint * vec3(1.25, 1.1, 0.92) + 0.02, smoothstep(0.5, 0.85, stuff.z) * 0.35);
		fuzz = 0.7;
	} else if (kind == KNIT || kind == ISLE) {
		float blur = smoothstep(0.7, 0.2, max(fwidth(UV.y), fwidth(UV.x)));
		if (kind == ISLE) {
			float row = UV.y - 0.62 * abs(fract(UV.x) - 0.5) * 2.0;
			tint = mix(tint, vec3(0.7, 0.58, 0.41), motif(floor(vec2(UV.x, row))));
		}
		bump *= blur;
		tint *= mix(0.86, 0.6 + 0.42 * stuff.y, blur) * (0.66 + 0.68 * mix(0.5, stuff.z, near)) * (0.72 + 0.5 * broad) * (0.88 + 0.24 * mix(0.5, fine, near));
		tint = mix(tint, vec3(dot(tint, vec3(0.3, 0.55, 0.15))) * vec3(1.25, 1.0, 0.8), 0.08 + 0.14 * smoothstep(0.45, 0.8, broad));
		fuzz = 1.0;
	} else if (kind == LEATHER) {
		tint *= (0.6 + 0.66 * broad) * (1.0 - 0.3 * stuff.z) * (0.88 + 0.24 * stuff.y);
		ROUGHNESS = 0.56 + 0.16 * stuff.y;
		SPECULAR = 0.36;
		gloss = 0.42;
	} else if (kind == HAIR) {
		tint *= 0.5 + 0.42 * stuff.y + 0.5 * mix(0.5, stuff.z, near);
		through = 0.22;
		fuzz = 0.3;
		ROUGHNESS = 0.6;
		SPECULAR = 0.12;
		gloss = 0.28;
	} else if (kind == FUR) {
		vec2 spot = UV + 0.42 * sin(UV.yx * vec2(1.31, 0.97) + vec2(0.0, 1.7)) + 0.3 * sin(UV.yx * vec2(2.9, 3.3));
		vec3 chance = scatter(floor(spot));
		float clump = 0.5 + 0.7 * mottle(vec3(UV * 0.16, 0.5));
		float reach = clump * (0.62 + 0.38 * chance.x);
		float blend = smoothstep(0.45, 1.0, max(fwidth(UV.x), fwidth(UV.y)));
		float width = 0.58 * sqrt(max(0.0, 1.0 - layer / reach));
		float gap = length(fract(spot) - 0.3 - 0.4 * chance.yz) - width;
		if (layer > 0.01 && mix(gap, layer - 0.66 * clump, blend) > 0.0) {
			discard;
		}
		tint *= mix(0.42, 1.1, pow(min(1.0, layer / max(clump, 0.2)), 0.7)) * (0.78 + 0.44 * mix(0.5, chance.z, 1.0 - blend));
		through = 0.45;
		fuzz = 0.5;
	} else if (kind == METAL) {
		tint *= 0.6 + 0.4 * broad + 0.2 * fine;
		ROUGHNESS = 0.34 + 0.14 * fine;
		SPECULAR = 0.8;
		gloss = 2.2;
		METALLIC = 0.35;
	} else if (kind != SKIN) {
		tint *= 0.6 + 0.5 * stuff.y + 0.35 * broad;
	}
	if (kind != SKIN && kind != HAIR && kind != FUR && kind != FACE && kind != EYE) {
		float splash = smoothstep(0.2, 0.0, rest.y + 0.09 * (broad - 0.5)) * smoothstep(0.35, 0.75, fine + 0.35 * smoothstep(0.1, 0.0, rest.y));
		tint = mix(tint, vec3(0.052, 0.03, 0.018) * (0.7 + 0.6 * fine), 0.72 * splash * soiled);
		ROUGHNESS = mix(ROUGHNESS, 0.8, splash * soiled);
		gloss *= 1.0 - 0.6 * splash * soiled;
	}
	float fired = smoothstep(-0.04, 0.1, glaze * 1.5 - rest.y + 0.12 * (broad - 0.5)) * step(0.001, glaze);
	bump *= 1.0 - 0.8 * fired;
	vec3 across = dFdx(VERTEX);
	vec3 along = dFdy(VERTEX);
	vec3 first = cross(along, NORMAL);
	vec3 second = cross(NORMAL, across);
	float area = dot(across, first);
	vec2 slope = vec2(surface(rest + dFdx(rest), UV + dFdx(UV), near).x, surface(rest + dFdy(rest), UV + dFdy(UV), near).x) - stuff.x;
	NORMAL = normalize((abs(area) + 0.000000001) * NORMAL - sign(area) * (slope.x * first + slope.y * second) * bump);
	strand = normalize((first * dFdx(UV.y) + second * dFdy(UV.y)) * sign(area) + vec3(0.0000001)) + NORMAL * 0.45 * (stuff.x - 0.7);
	shelter = COLOR.a * (0.25 + 0.75 * COLOR.a);
	if (fired > 0.0) {
		vec3 dye = pow(max(COLOR.rgb, 0.0), vec3(2.2)) * 2.0;
		dye = kind == FACE || kind == EYE ? mix(dye, tint, 0.8) : dye;
		vec3 paint = mix(vec3(dot(dye, vec3(0.3, 0.55, 0.15))), dye, 1.12) * (0.82 + 0.22 * broad);
		float vein = speck(rest, 3.1);
		float craze = smoothstep(0.022, 0.004, abs(vein - 0.5)) * smoothstep(0.4, 0.62, broad) * near;
		float chip = smoothstep(0.745, 0.77, speck(rest + 0.37, 1.9));
		paint = mix(paint * (1.0 - 0.6 * craze), vec3(0.36, 0.17, 0.1) * (0.8 + 0.4 * fine), chip);
		vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float dusty = smoothstep(0.55, 0.95, up.y) * smoothstep(0.35, 0.7, fine);
		paint = mix(paint, vec3(0.1, 0.13, 0.045), dusty * 0.5);
		tint = mix(tint, paint, fired);
		ROUGHNESS = mix(ROUGHNESS, mix(0.2, 0.85, max(chip, dusty)), fired);
		SPECULAR = mix(SPECULAR, 0.5, fired);
		gloss = mix(gloss, 1.5 * (1.0 - max(chip, dusty)), fired);
		through *= 1.0 - fired;
		fuzz *= 1.0 - fired;
	}
	AO = shelter;
	AO_LIGHT_AFFECT = 0.0;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = tint * daylight * (1.0 + 0.9 * fuzz * edge * edge * edge);
	SPECULAR *= daylight;
	gloss *= daylight;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 power = ATTENUATION * LIGHT_COLOR * mix(1.0, shelter, kind == FACE || kind == EYE ? 0.3 : 0.55);
	if (kind == FACE || kind == SKIN || kind == EYE) {
		float wrap = pow(clamp(facing * 0.62 + 0.38, 0.0, 1.0), 1.5);
		float terminator = smoothstep(-0.35, 0.05, facing) * (1.0 - smoothstep(0.05, 0.45, facing));
		DIFFUSE_LIGHT += (vec3(wrap + 0.4 * edge * edge * clamp(facing * 0.5 + 0.65, 0.0, 1.0)) + vec3(0.3, 0.12, 0.05) * terminator) * power / PI;
	} else {
		float lit = clamp(facing * 0.8 + 0.2, 0.0, 1.0);
		float back = clamp(0.3 - facing * 0.7, 0.0, 1.0) * through;
		float sheen = fuzz * edge * edge * edge * clamp(facing * 0.6 + 0.5, 0.0, 1.0) * 0.8;
		DIFFUSE_LIGHT += (vec3(lit + sheen) + back * vec3(1.1, 0.9, 0.62)) * power / PI;
	}
	if (kind == HAIR) {
		float across = dot(normalize(strand), normalize(LIGHT + VIEW));
		float band = sqrt(max(0.0, 1.0 - across * across));
		SPECULAR_LIGHT += (pow(band, 140.0) * 0.05 + pow(band, 24.0) * 0.5 * ALBEDO) * gloss * smoothstep(-0.3, 0.4, facing) * power;
	} else {
		float shine = exp2(10.0 * (1.0 - ROUGHNESS) + 1.0);
		SPECULAR_LIGHT += pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), shine) * (shine + 8.0) * 0.0044 * gloss * max(facing, 0.0) * power;
	}
}
