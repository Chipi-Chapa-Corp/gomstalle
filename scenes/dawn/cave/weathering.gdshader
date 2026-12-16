shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 firepit;
varying vec3 local;
varying vec3 upward;

void vertex() {
	upward = NORMAL;
	if (COLOR.a > 0.19 && COLOR.a < 0.25) {
		VERTEX.z += 0.054 * UV.y * sin(UV.y * 4.0 - TIME * 1.65 + UV.x * 2.8);
	} else if (COLOR.a > 0.95 && VERTEX.z < 0.0) {
		float flicker = TIME * 8.0 + UV.x * 41.0;
		VERTEX.x += UV.y * (0.079 * sin(flicker - UV.y * 5.2) + 0.13 * cos(flicker * 0.57));
		VERTEX.y += UV.y * (0.113 * sin(flicker * 0.86) + 0.078 * sin(flicker * 1.78));
	}
	local = VERTEX;
}

float stroke(float value, float width) {
	float smoothing = max(0.001, fwidth(value) * 0.64);
	return 1.0 - smoothstep(width - smoothing, width + smoothing, abs(value));
}

float interlace(vec2 band) {
	float crossing = abs(fract(band.x) - 0.5) * 2.0;
	float cord = abs(abs(band.y) - 0.094 * crossing);
	return max(stroke(cord, 0.017), stroke(abs(band.y) - 0.146, 0.013));
}

#include "res://scenes/dawn/cutaway.gdshaderinc"
#include "res://scenes/dawn/relief.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	vec3 face = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)) + NORMAL * 0.000000001);
	vec2 point = local.xy + local.z * vec2(-0.49, 0.71);
	float wash = texture(grain, point * 0.143).r;
	float chip = texture(grain, point * 0.6 + wash * 0.044).r;
	float speck = texture(grain, point * 3.5).r;
	vec3 paint = clamp(COLOR.rgb, vec3(0.0), vec3(1.0));
	float finish = COLOR.a;
	ROUGHNESS = 0.83;
	SPECULAR = 0.105;
	if (finish > 0.95) {
		EMISSION = paint * paint * vec3(4.0, 3.2, 1.4);
		if (local.z < 0.0) {
			EMISSION *= mix(1.05, 0.13, UV.y);
		}
		paint *= 0.08;
	} else if (finish > 0.76) {
		NORMAL = normalize(mix(NORMAL, face, 0.83));
		vec3 weight = upward * upward;
		weight *= weight;
		weight /= dot(weight, vec3(1.0));
		chip = triplanar_grain(grain, local * 0.6 + wash * 0.044, weight);
		speck = triplanar_grain(grain, local * 3.5, weight);
		float vein = texture(grain, (local.xz + local.y * vec2(0.82, -0.75)) * vec2(0.14, 0.39) + chip * 0.03).r;
		paint *= 0.54 + 0.17 * smoothstep(0.39, 0.45, wash) + 0.26 * chip + 0.29 * speck + 0.12 * smoothstep(0.49, 0.57, vein);
		paint *= 1.0 - 0.29 * smoothstep(0.76, 0.84, vein);
		if (finish > 0.87 && local.z > 0.83) {
			vec2 radius = (local.xy - vec2(0.0, 1.68)) * vec2(1.0, 0.9);
			vec2 band = vec2(atan(radius.x, radius.y) * 3.82, length(radius) - 2.42 + (chip - 0.5) * 0.035);
			float lower = interlace(band - vec2(0.0, 0.02));
			float cut = interlace(band);
			paint *= 1.0 + lower * 0.42 - cut * 0.85;
		}
		float moss = smoothstep(0.96, 1.11, 0.56 * upward.y + 0.72 * wash + 0.53 * chip + 0.28 * speck);
		vec3 lichen = mix(vec3(0.17, 0.195, 0.068), vec3(0.53, 0.58, 0.21), speck * chip * 1.96);
		paint = mix(paint, lichen, moss * smoothstep(-0.7, 0.7, local.z) * smoothstep(0.2, 0.91, local.y));
		float detail = 1.0 - smoothstep(1.8, 5.3, length(VERTEX));
		float grit = triplanar_grain(grain, local * 8.63 + 0.021 * speck, weight);
		float flint = smoothstep(0.61, 0.71, speck + 0.33 * (grit - 0.5));
		float pores = 1.0 - smoothstep(0.24, 0.37, grit + 0.21 * (chip - 0.5));
		paint *= 1.0 + detail * (0.19 * flint - 0.15 * pores + 0.23 * (grit - 0.5));
		float height = 0.006 * chip + 0.0019 * speck + 0.0003 * (grit + flint - pores);
		NORMAL = surface_relief(NORMAL, VERTEX, height, 0.68 * detail, 2.4);
		paint *= 0.4 + 0.6 * smoothstep(-1.9, 1.04, local.z);
		ROUGHNESS = 0.68 + 0.23 * moss - 0.14 * detail * flint;
	} else if (finish > 0.56 || (finish > 0.29 && finish < 0.4)) {
		float streak = texture(grain, UV * vec2(2.4, 0.25) + chip * 0.052).r;
		paint *= 0.17 + 0.37 * chip + 0.85 * streak + 0.21 * speck;
		paint = mix(paint, vec3(0.24, 0.285, 0.07), smoothstep(0.58, 0.81, wash * 0.47 + chip * 0.25 + speck * 0.23 + 0.16 * upward.y));
	} else if (finish > 0.41) {
		paint *= 0.33 + 0.28 * speck;
		METALLIC = 0.63;
	} else if (finish > 0.18) {
		vec2 pattern = vec2(abs(UV.x - 0.5), 1.78 * (UV.y - 0.38));
		float edge = interlace(vec2(UV.y * 7.0, (pattern.x - 0.42) * 3.54));
		float diamond = stroke(pattern.x + abs(pattern.y) - 0.28, 0.018);
		float mark = max(stroke(pattern.x, 0.014), stroke(pattern.x + pattern.y, 0.021) * step(pattern.x, 0.095));
		mark *= 1.0 - smoothstep(0.137, 0.16, abs(pattern.y));
		float dye = max(edge, max(diamond, mark)) * smoothstep(0.27, 0.64, speck * 0.45 + chip * 0.55);
		paint = mix(paint, vec3(0.85, 0.63, 0.34), dye * 0.9);
		paint *= (0.64 + 0.47 * chip + 0.23 * speck) * (1.0 - 0.37 * UV.y);
		NORMAL = normalize(mix(NORMAL, face, 0.58));
	} else if (finish > 0.05) {
		paint *= 0.44 + 0.41 * chip + 0.62 * speck;
	} else {
		NORMAL = normalize(mix(NORMAL, face, 0.51));
		paint *= 0.73 + 0.34 * chip + 0.17 * speck;
		paint *= 1.0 - 0.29 * (1.0 - smoothstep(4.7, 5.86, local.y)) * smoothstep(0.33, 0.58, abs(local.x));
	}
	if (local.z < -0.5 && finish < 0.95) {
		vec3 hearth = local - firepit - vec3(0.0, 0.52, 0.0);
		float heat = (0.65 + 0.054 * sin(TIME * 6.4) + 0.035 * sin(TIME * 15.7)) / (0.17 + dot(hearth, hearth));
		EMISSION = vec3(1.0, 0.22, 0.026) * paint * heat * smoothstep(0.5, 1.8, -local.z);
	}
	ALBEDO = pow(max(paint, vec3(0.0)), vec3(2.2));
}
