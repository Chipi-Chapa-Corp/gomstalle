shader_type spatial;

const int WOOL = 0;
const int LEATHER = 1;
const int HAIR = 2;
const int SKIN = 3;
const int METAL = 4;
const int WOOD = 5;
const int GLOW = 6;
const int EYE = 7;
const int KNIT = 8;
const int FELT = 9;
const int FUR = 10;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float soiled = 1.0;
instance uniform float daylight = 1.0;
varying vec3 rest;
varying flat int kind;
varying float through;
varying float fuzz;
varying float shelter;
varying float gloss;
varying vec3 strand;

void vertex() {
	rest = CUSTOM0.xyz * 0.01;
	kind = int(CUSTOM0.w + 0.5);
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

vec3 gaze_tint(vec2 chart, vec3 iris) {
	float off = length(chart);
	float soft = fwidth(off) + 0.02;
	float spoke = texture(grain, vec2(atan(chart.y, chart.x) * 0.9, off * 0.06)).r;
	float lit = 0.5 + 0.9 * smoothstep(0.5, -0.7, chart.y);
	vec3 stroma = iris * mix(0.34, 1.3, smoothstep(0.38, 0.82, off + 0.3 * (spoke - 0.5))) * (0.72 + 0.62 * spoke) * lit;
	stroma = mix(vec3(0.006, 0.004, 0.006), stroma, smoothstep(0.42 - soft, 0.42 + soft, off));
	stroma = mix(stroma, vec3(0.012, 0.007, 0.006), smoothstep(0.84, 0.98, off));
	vec3 white = mix(vec3(0.82, 0.76, 0.68), vec3(0.5, 0.26, 0.19), smoothstep(1.6, 2.7, off));
	return mix(stroma, white, smoothstep(1.0 - soft, 1.0 + soft, off));
}

#include "zoom.gdshaderinc"
void fragment() {
	fade_near_camera(INV_VIEW_MATRIX[3].xyz, FRAGCOORD.xy);
	vec3 tint = pow(max(COLOR.rgb, 0.0), vec3(2.2)) * 2.0;
	float occlusion = COLOR.a;
	float near = smoothstep(7.0, 1.5, length(VERTEX));
	float broad = speck(rest, 1.7);
	float fine = speck(rest, 6.3);
	float relief = fine;
	through = 0.08;
	fuzz = 0.0;
	ROUGHNESS = 0.92;
	SPECULAR = 0.0;
	gloss = 0.0;
	if (kind == WOOL) {
		float column = abs(fract(UV.x * 0.46) - 0.5);
		float course = UV.y * 2.3 - column * 2.9;
		float twill = sin(course * TAU) * smoothstep(0.55, 0.2, fwidth(course));
		float yarn = mottle(vec3(UV * 9.0, 0.0));
		relief = twill * 0.5 + yarn * 0.5;
		tint *= (0.72 + 0.4 * broad) * (1.0 + 0.2 * twill + 0.42 * (yarn - 0.5));
		fuzz = 0.9;
	} else if (kind == FELT) {
		float nap = mottle(rest * vec3(520.0, 260.0, 520.0)) * 0.6 + mottle(rest * 190.0) * 0.4;
		float patchy = mottle(rest * 34.0);
		relief = nap * 1.5 + patchy;
		tint *= (0.62 + 0.46 * patchy + 0.3 * broad) * (0.84 + 0.34 * nap);
		tint = mix(tint, tint * vec3(1.25, 1.1, 0.92) + 0.02, smoothstep(0.5, 0.85, patchy) * 0.35);
		fuzz = 0.7;
	} else if (kind == KNIT) {
		float row = UV.y + 0.55 * abs(fract(UV.x) - 0.5);
		float blur = smoothstep(0.9, 0.35, max(fwidth(row), fwidth(UV.x)));
		float loop = mix(0.5, (1.0 - pow(abs(fract(UV.x) * 2.0 - 1.0), 3.0)) * clamp(1.35 * sin(fract(row) * PI), 0.0, 1.0), blur);
		relief = loop * 2.2 + fine * 0.5;
		tint *= 0.5 + 0.72 * loop + 0.24 * (fine - 0.5);
		fuzz = 1.1;
	} else if (kind == LEATHER) {
		float crease = smoothstep(0.06, 0.0, abs(fine - 0.5)) * 0.6 + smoothstep(0.04, 0.0, abs(broad - 0.5)) * 0.5;
		relief = fine - crease * 0.6;
		tint *= (0.62 + 0.62 * broad) * (1.0 - 0.34 * crease) * (0.86 + 0.28 * fine);
		ROUGHNESS = 0.46 + 0.2 * fine;
		SPECULAR = 0.42;
		gloss = 0.5;
	} else if (kind == HAIR || kind == FUR) {
		float lock = texture(grain, vec2(UV.x * 0.053, UV.y * 0.9)).r;
		float wisp = texture(grain, vec2(UV.x * 0.19, UV.y * 1.7)).r;
		tint *= 0.5 + 0.5 * lock + 0.46 * mix(0.5, wisp, near);
		relief = 0.5 * lock + 0.7 * wisp;
		through = 0.5;
		fuzz = kind == FUR ? 0.9 : 0.35;
		ROUGHNESS = 0.55;
		SPECULAR = kind == FUR ? 0.0 : 0.16;
		gloss = kind == FUR ? 0.1 : 0.55;
	} else if (kind == SKIN) {
		float pore = mottle(rest * 640.0);
		float flush = mottle(rest * 60.0);
		tint *= mix(vec3(0.94, 0.9, 0.88), vec3(1.06, 1.03, 1.02), flush) * (0.95 + 0.1 * pore);
		relief = pore * 0.16;
		through = 0.35;
		ROUGHNESS = 0.5;
		SPECULAR = 0.2;
		gloss = 0.35;
		tint *= mix(vec3(1.0), vec3(1.14, 0.9, 0.84), pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0));
	} else if (kind == METAL) {
		tint *= 0.45 + 0.5 * broad + 0.34 * fine;
		relief = fine * 0.3;
		ROUGHNESS = 0.3 + 0.2 * fine;
		SPECULAR = 0.9;
		gloss = 3.2;
		METALLIC = 0.35;
	} else if (kind == EYE) {
		relief = 0.0;
		ROUGHNESS = 0.08;
		SPECULAR = 0.6;
		gloss = 1.0;
		tint = gaze_tint(UV, tint);
		vec3 bounce = reflect(-VIEW, NORMAL);
		EMISSION = vec3(0.95, 0.93, 1.0) * (smoothstep(0.955, 0.975, dot(bounce, normalize(vec3(-0.42, 0.62, 0.66)))) * 0.75 + smoothstep(0.985, 0.995, dot(bounce, normalize(vec3(0.5, -0.1, 0.86)))) * 0.16) * daylight;
	} else {
		float fibre = texture(grain, vec2((rest.x + rest.z) * 9.0, rest.y * 2.0)).r;
		tint *= 0.6 + 0.5 * fibre + 0.35 * broad;
		relief = fibre;
	}
	if (kind != SKIN && kind != HAIR && kind != FUR && kind != EYE) {
		float splash = smoothstep(0.2, 0.0, rest.y + 0.09 * (broad - 0.5)) * smoothstep(0.35, 0.75, fine + 0.35 * smoothstep(0.1, 0.0, rest.y));
		tint = mix(tint, vec3(0.052, 0.03, 0.018) * (0.7 + 0.6 * fine), 0.72 * splash * soiled);
		ROUGHNESS = mix(ROUGHNESS, 0.8, splash * soiled);
		gloss *= 1.0 - 0.6 * splash * soiled;
	}
	vec3 across = dFdx(VERTEX);
	vec3 along = dFdy(VERTEX);
	vec3 first = cross(along, NORMAL);
	vec3 second = cross(NORMAL, across);
	float area = dot(across, first);
	NORMAL = normalize((abs(area) + 0.000000001) * NORMAL - sign(area) * (dFdx(relief) * first + dFdy(relief) * second) * 0.0021 * near);
	strand = normalize((first * dFdx(UV.y) + second * dFdy(UV.y)) * sign(area) + vec3(0.0000001)) + NORMAL * 0.45 * (relief - 0.6);
	shelter = occlusion * (0.25 + 0.75 * occlusion);
	AO = shelter;
	AO_LIGHT_AFFECT = 0.0;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = tint * daylight * (1.0 + 0.9 * fuzz * edge * edge * edge);
	SPECULAR *= daylight;
	gloss *= daylight;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = clamp(facing * 0.8 + 0.2, 0.0, 1.0);
	float back = clamp(0.3 - facing * 0.7, 0.0, 1.0) * through;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float sheen = fuzz * edge * edge * edge * clamp(facing * 0.6 + 0.5, 0.0, 1.0) * 0.8;
	vec3 blood = kind == SKIN ? vec3(0.34, 0.1, 0.04) * smoothstep(-0.4, 0.05, facing) * (1.0 - smoothstep(0.05, 0.5, facing)) : vec3(0.0);
	vec3 power = ATTENUATION * LIGHT_COLOR * mix(1.0, shelter, 0.55);
	DIFFUSE_LIGHT += (vec3(lit + sheen) + blood + back * vec3(1.1, 0.9, 0.62)) * power / PI;
	if (kind == HAIR) {
		float across = dot(normalize(strand), normalize(LIGHT + VIEW));
		float band = sqrt(max(0.0, 1.0 - across * across));
		SPECULAR_LIGHT += (pow(band, 140.0) * 0.05 + pow(band, 24.0) * 0.5 * ALBEDO) * gloss * smoothstep(-0.3, 0.4, facing) * power;
	} else {
		float shine = exp2(10.0 * (1.0 - ROUGHNESS) + 1.0);
		SPECULAR_LIGHT += pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), shine) * (shine + 8.0) * 0.0044 * gloss * max(facing, 0.0) * power;
	}
}
