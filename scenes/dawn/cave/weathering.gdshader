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
#include "res://scenes/dawn/materials/stains.gdshaderinc"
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
		Stain rock = stain_around(STAIN_ROCK, local * 0.5, upward);
		vec3 coat = rock.color * clamp(dot(paint, vec3(0.3, 0.6, 0.1)) * 2.4, 0.5, 1.5);
		if (finish > 0.87 && local.z > 0.83) {
			vec2 radius = (local.xy - vec2(0.0, 1.68)) * vec2(1.0, 0.9);
			vec2 band = vec2(atan(radius.x, radius.y) * 3.82, length(radius) - 2.42 + (chip - 0.5) * 0.035);
			coat *= 1.0 + interlace(band - vec2(0.0, 0.02)) * 0.6 - interlace(band) * 0.9;
		}
		float growth = smoothstep(0.72, 1.06, 0.62 * upward.y + 0.5 * wash + 0.3 * chip) * smoothstep(-0.7, 0.7, local.z) * smoothstep(0.1, 0.8, local.y);
		rock.color = coat;
		if (growth > 0.0) {
			Stain moss = stain_around(STAIN_MOSS, local * 0.85, upward);
			rock = mix_stain(rock, moss, grown(growth, rock.height, moss.height));
		}
		NORMAL = lean(normalize(mix(NORMAL, face, 0.4)), (VIEW_MATRIX * MODEL_MATRIX * vec4(rock.tilt, 0.0)).xyz, 1.0);
		rock.color *= rock.open * (0.4 + 0.6 * smoothstep(-1.9, 1.04, local.z));
		paint = pow(rock.color, vec3(1.0 / 2.2));
		ROUGHNESS = rock.rough;
	} else if (finish > 0.56 || (finish > 0.29 && finish < 0.4)) {
		bool rind = finish > 0.56;
		Stain wood = stain_along(rind ? STAIN_BARK : STAIN_WOOD, UV * vec2(1.3, 0.7), VERTEX, NORMAL);
		vec3 coat = 0.8 * dyed(pow(paint, vec3(2.2)), rind ? STAIN_BARK : STAIN_WOOD, wood);
		NORMAL = lean(NORMAL, wood.tilt, 1.0);
		ROUGHNESS = wood.rough;
		float growth = smoothstep(0.5, 0.8, wash * 0.5 + chip * 0.35 + 0.3 * upward.y);
		paint = pow(mix(coat, vec3(0.06, 0.075, 0.015), 0.8 * growth * wood.height), vec3(1.0 / 2.2));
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
