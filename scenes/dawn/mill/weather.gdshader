shader_type spatial;
render_mode diffuse_burley, cull_disabled;

uniform sampler2D field : repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying float elevation;

void vertex() {
	local = VERTEX;
	elevation = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	if (COLOR.a > 0.12 && COLOR.a < 0.16) {
		float gust = TIME * 1.37 + VERTEX.x * 2.73 + VERTEX.z * 1.92;
		VERTEX.xz += vec2(sin(gust), cos(gust * 1.42)) * UV.y * UV.y * 0.021;
	}
}

#include "res://scenes/dawn/cutaway.gdshaderinc"
#include "res://scenes/dawn/relief.gdshaderinc"

void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	vec3 tint = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	vec2 surface = local.xz + local.y * vec2(-0.49, 0.86);
	float stain = texture(field, surface * 0.24).r;
	float chips = texture(field, surface * 1.52).r;
	float flecks = texture(field, surface * 4.2).r;
	float wet = 1.0 - smoothstep(0.0, 0.52, elevation + 0.32 * (stain - 0.5));
	float relief = 0.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	SPECULAR = 0.19 + wet * 0.22;
	ROUGHNESS = 0.83 - wet * 0.43;
	if (COLOR.a > 0.95) {
		vec3 amber = tint * mix(vec3(1.0, 0.5, 0.22), vec3(1.0, 1.1, 1.0), stain);
		EMISSION = amber * (1.01 + 1.2 * chips);
		tint *= 0.16;
	} else if (COLOR.a > 0.71 && COLOR.a < 0.78) {
		float grains = texture(field, local.xz * 6.04 + chips * 0.018).r;
		float scuff = texture(field, local.zx * 1.18 + stain * 0.16).r;
		float moss = smoothstep(0.42, 0.66, chips + 0.34 * (stain - 0.5) + 0.32 * UV.x);
		float sand = smoothstep(0.48, 0.71, scuff + flecks * 0.28);
		vec3 bed = mix(vec3(0.091, 0.063, 0.037), vec3(0.17, 0.128, 0.092), sand);
		vec3 meadow = mix(vec3(0.017, 0.039, 0.016), vec3(0.123, 0.182, 0.048), flecks);
		tint = mix(tint, mix(bed, meadow, moss), 0.75) * (0.32 + 0.85 * grains + 0.56 * chips);
		tint *= 0.6 + 0.48 * smoothstep(0.02, 0.09, elevation);
		wet = 1.0 - smoothstep(-0.02, 0.032, elevation - UV.y - 0.017 * flecks);
		ROUGHNESS = 0.96 - 0.42 * wet;
		SPECULAR = 0.14 + 0.17 * wet;
		relief = (0.22 * grains + 0.5 * chips + 0.4 * scuff) * 0.021;
	} else if (COLOR.a > 0.86) {
		vec3 weight = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		weight *= weight;
		float rock = triplanar_grain(field, local * 0.38, weight);
		float grit = triplanar_grain(field, local * 1.42, weight);
		float bedding = local.y + 0.21 * local.z - 0.046 * local.x + 0.12 * rock;
		float strata = texture(field, vec2(local.x + local.z, bedding * 4.7) * 0.24).r;
		float flint = texture(field, local.zx * 1.16 + local.y * vec2(0.61, -0.84)).r;
		float seam = smoothstep(0.63, 0.72, strata + 0.27 * (grit - 0.5));
		float shelf = smoothstep(0.53, 0.71, UV.y + 0.76 * (rock - 0.5) + 0.43 * (grit - 0.5) + 0.29 * (flecks - 0.5));
		float lichen = smoothstep(0.63, 0.72, 0.53 * rock + 0.54 * grit + 0.28 * (flecks - 0.5));
		vec3 moss = mix(vec3(0.024, 0.061, 0.019), vec3(0.167, 0.238, 0.043), grit * 0.68 + flecks * 0.41);
		tint = mix(tint, vec3(0.195, 0.211, 0.103), lichen * 0.81);
		tint *= 0.25 + 0.56 * rock + 0.37 * strata + 0.29 * flint + 0.24 * flecks - 0.53 * seam;
		tint = mix(tint, moss * (0.32 + 0.95 * flecks + 0.35 * grit), shelf);
		relief = (0.49 * rock + 0.24 * strata + 0.25 * grit + 0.17 * flecks - 0.18 * seam + 0.44 * shelf) * 0.032;
		SPECULAR = 0.18 + 0.16 * wet;
		ROUGHNESS = 0.94 - 0.26 * wet - 0.11 * flint;
	} else if (COLOR.a > 0.5) {
		float facets = floor((0.7 * stain + 0.3 * chips) * 7.0) / 7.0;
		float lichen = smoothstep(0.63, 0.72, stain + 0.36 * (chips - 0.5));
		tint = mix(tint, vec3(0.098, 0.129, 0.046), lichen);
		tint *= 0.31 + 0.92 * facets + 0.32 * flecks;
		relief = (chips + 0.64 * facets) * 0.014;
	} else if (COLOR.a > 0.25) {
		vec2 grain = UV * vec2(1.05, 0.18);
		float warp = texture(field, grain * 0.67).r;
		grain.x += 0.089 * warp + chips * 0.012;
		float rings = texture(field, grain).r;
		float fibre = texture(field, grain * vec2(3.92, 1.14)).r;
		float detail = 1.0 - smoothstep(1.6, 5.5, length(VERTEX));
		float strand = texture(field, UV * vec2(15.7, 0.39) + vec2(0.27 * warp + 0.086 * rings, 0.037 * chips), 0.76).r;
		float fray = strand + 0.22 * (flecks - 0.5);
		float splinter = smoothstep(0.47, 0.63, fray) - 1.6 * smoothstep(0.59, 0.74, fray);
		float groove = abs(fract(18.0 * grain.x + 0.67 * rings) - 0.5);
		float split = (1.0 - smoothstep(0.0, 0.115 + fwidth(groove), groove)) * smoothstep(0.47, 0.64, fibre);
		float wear = smoothstep(0.38, 0.64, stain + 0.21 * (fibre - 0.5));
		tint = mix(tint, vec3(0.091, 0.073, 0.065), wear * 0.46);
		tint *= (0.32 + 0.48 * rings + 0.58 * fibre + 0.24 * flecks - 0.51 * split);
		tint *= 1.0 + detail * (0.24 * splinter + 0.64 * (strand - 0.5) - 0.04);
		relief = 0.005 * (rings + 0.52 * fibre - 0.78 * split + 0.042 * detail * strand);
	} else if (COLOR.a > 0.12 && COLOR.a < 0.16) {
		float vein = (1.0 - smoothstep(0.0, 0.38 + fwidth(UV.x), abs(UV.x))) * (0.7 + 0.61 * flecks);
		tint *= 0.91 + 0.48 * vein + 0.38 * chips;
		tint = mix(tint, vec3(0.49, 0.33, 0.048), 0.25 * smoothstep(0.79, 1.0, UV.y));
		EMISSION = tint * 0.042 * UV.y;
		SPECULAR = 0.12;
		ROUGHNESS = 0.76;
		relief = vein * 0.002;
	} else {
		tint *= 0.58 + 0.63 * chips + 0.23 * flecks;
	}
	NORMAL = surface_relief(NORMAL, VERTEX, relief, 1.0, 0.0);
	ALBEDO = tint * (1.0 - 0.46 * wet);
}
