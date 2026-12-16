shader_type spatial;
#include "res://scenes/dawn/owl/bark.gdshaderinc"
#include "res://scenes/dawn/owl/feather.gdshaderinc"

instance uniform float blink = 0.0;
varying vec3 local;
varying vec3 world;

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float style = COLOR.a;
	float pixel = length(fwidth(world)) * 0.42;
	float detail = 1.0 - smoothstep(0.0025, 0.014, pixel);
	float cut = 0.0;
	float ao = 1.0;
	float angularity = 0.18;

	if (style > 0.65 && style < 0.72) {
		vec3 e_alb, e_emi;
		float e_rough, e_spec;
		eye_surface(local, UV, blink, detail, e_alb, e_emi, e_rough, e_spec, cut, ao);
		ALBEDO = e_alb;
		EMISSION = e_emi;
		ROUGHNESS = e_rough;
		SPECULAR = e_spec;
		angularity = 0.04;
	} else if (style > 0.72 && style < 0.80 || style > 0.88) {
		// Realistic pebbled reptilian avian toe scales & ochre cere (Voronoi fracture!) -> striated glossy dark keratin talons & hooked beak
		float horn = smoothstep(0.80, 0.94, style);
		vec4 scute = owl_fracture(local * 145.0 + owl_facets(local * 32.0) * 0.35);
		float crack = 1.0 - smoothstep(0.015, 0.12, scute.x);
		float pebble = smoothstep(0.04, 0.28, scute.x);
		vec3 grain = mix(vec3(0.5), owl_facets(local * vec3(280.0, 95.0, 280.0)), detail);
		vec3 skin_col = COLOR.rgb * (0.78 + 0.32 * scute.y + 0.14 * pebble - 0.36 * crack);
		vec3 horn_col = COLOR.rgb * (0.90 + 0.16 * (grain.x - 0.5));
		ALBEDO = mix(skin_col, horn_col, horn);
		cut = mix((0.0022 * pebble - 0.0032 * crack) * detail, 0.0008 * (grain.y - 0.5) * detail, horn);
		ao = mix(1.0 - 0.38 * crack, 1.0, horn);
		angularity = mix(0.32, 0.10, horn);
		ROUGHNESS = mix(0.76, 0.34, horn);
		SPECULAR = mix(0.26, 0.48, horn);
	} else if (style >= 0.80 && style <= 0.88) {
		ALBEDO = bracket_surface(COLOR.rgb, local, UV, detail, cut);
		angularity = 0.26;
		ROUGHNESS = mix(0.86, 0.68, smoothstep(-0.15, 0.15, UV.y));
		SPECULAR = 0.26;
	} else if (style > 0.55 && style < 0.65) {
		ALBEDO = moss_surface(COLOR.rgb, local, detail, cut, ao);
		angularity = 0.24;
		ROUGHNESS = 0.96;
		SPECULAR = 0.08;
		RIM = 0.18;
		RIM_TINT = 0.45;
	} else if (style > 0.05 && style < 0.45) {
		if (style > 0.39) {
			ALBEDO = feather_disc(COLOR.rgb, local, UV, detail, cut, ao);
			angularity = 0.05;
			ROUGHNESS = 0.85;
			SPECULAR = 0.13;
			RIM = 0.17;
			RIM_TINT = 0.52;
		} else if (style > 0.345) {
			ALBEDO = feather_flight(COLOR.rgb, local, UV, detail, cut, ao);
			angularity = 0.05;
			ROUGHNESS = 0.80;
			SPECULAR = 0.14;
			RIM = 0.14;
			RIM_TINT = 0.42;
		} else if (style > 0.285) {
			float fleck_str = clamp((style - 0.30) / 0.04, 0.0, 1.0);
			ALBEDO = feather_plume(COLOR.rgb, local, UV, true, fleck_str, detail, cut, ao);
			angularity = 0.06;
			ROUGHNESS = 0.80;
			SPECULAR = 0.15;
			RIM = 0.16;
			RIM_TINT = 0.50;
		} else if (style > 0.23) {
			ALBEDO = feather_undercoat(COLOR.rgb, local, detail, cut, ao);
			angularity = 0.06;
			ROUGHNESS = 0.88;
			SPECULAR = 0.12;
			RIM = 0.14;
			RIM_TINT = 0.48;
		} else if (style < 0.085) {
			ALBEDO = feather_shank(COLOR.rgb, local, UV, detail, cut, ao);
			angularity = 0.06;
			ROUGHNESS = 0.88;
			SPECULAR = 0.13;
			RIM = 0.16;
			RIM_TINT = 0.50;
		} else {
			float streak_str = clamp((0.215 - style) / 0.11, 0.0, 1.0);
			ALBEDO = feather_plume(COLOR.rgb, local, UV, false, streak_str, detail, cut, ao);
			angularity = 0.06;
			ROUGHNESS = 0.85;
			SPECULAR = 0.13;
			RIM = 0.17;
			RIM_TINT = 0.52;
		}
	} else {
		ALBEDO = bark_surface(COLOR.rgb, local, UV, detail, cut, ao);
		angularity = 0.46;
		ROUGHNESS = mix(0.88, 0.78, clamp(UV.y, 0.0, 1.0));
		SPECULAR = 0.24;
	}

	NORMAL = owl_relief(VERTEX, NORMAL, cut, angularity);
	AO = ao;
}
