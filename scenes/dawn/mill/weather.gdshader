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
#include "res://scenes/dawn/materials/stains.gdshaderinc"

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
		vec3 facing = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		Stain rock = stain_around(STAIN_ROCK, local * 0.5, facing);
		rock.color *= vec3(1.3, 1.06, 0.78) * clamp(dot(tint, vec3(0.3, 0.6, 0.1)) * 7.0, 0.5, 1.5);
		Stain moss = stain_around(STAIN_MOSS, local * 0.8, facing);
		rock = mix_stain(rock, moss, grown(smoothstep(0.35, 0.75, UV.y + 0.5 * (stain - 0.5) + 0.3 * (chips - 0.5)), rock.height, moss.height));
		tint = rock.color * rock.open;
		NORMAL = lean(NORMAL, (VIEW_MATRIX * vec4(rock.tilt, 0.0)).xyz, 1.0);
		SPECULAR = 0.18 + 0.16 * wet;
		ROUGHNESS = rock.rough - 0.3 * wet;
	} else if (COLOR.a > 0.5) {
		float facets = floor((0.7 * stain + 0.3 * chips) * 7.0) / 7.0;
		float lichen = smoothstep(0.63, 0.72, stain + 0.36 * (chips - 0.5));
		tint = mix(tint, vec3(0.098, 0.129, 0.046), lichen);
		tint *= 0.31 + 0.92 * facets + 0.32 * flecks;
		relief = (chips + 0.64 * facets) * 0.014;
	} else if (COLOR.a > 0.25) {
		Stain wood = stain_along(STAIN_WOOD, UV * vec2(1.1, 0.7), VERTEX, NORMAL);
		tint = dyed(tint, STAIN_WOOD, wood) * mix(1.05, 0.62, smoothstep(0.38, 0.64, stain));
		NORMAL = lean(NORMAL, wood.tilt, 1.0);
		ROUGHNESS = wood.rough - 0.35 * wet;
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
