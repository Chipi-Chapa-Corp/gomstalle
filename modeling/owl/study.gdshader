shader_type spatial;
#include "res://scenes/dawn/owl/bark.gdshaderinc"

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float style = COLOR.a;
	if (style > 0.90) {
		// Keratin (talons, bill): smooth worn horn
		float fine = fleck(local * 260.0) - 0.5;
		ALBEDO = COLOR.rgb * (0.96 + 0.10 * fine);
		ROUGHNESS = 0.40;
		SPECULAR = 0.44;
	} else if (style > 0.80) {
		// Shelf fungi brackets
		ALBEDO = bracket_shade(COLOR.rgb, local, UV);
		ROUGHNESS = mix(0.84, 0.67, smoothstep(-0.15, 0.15, UV.y));
		SPECULAR = 0.28;
	} else if (style > 0.72) {
		// Scaled avian toe skin & knuckle pads
		float sc = fleck(local * 320.0) * 0.55 + fleck(local * 640.0) * 0.45;
		float grain = smoothstep(0.28, 0.74, sc);
		ALBEDO = COLOR.rgb * (0.84 + 0.28 * grain);
		ROUGHNESS = 0.76;
		SPECULAR = 0.24;
	} else if (style > 0.55 && style < 0.65) {
		// Velvet moss
		ALBEDO = moss_shade(COLOR.rgb, local);
		ROUGHNESS = 0.96;
		SPECULAR = 0.08;
		RIM = 0.22;
		RIM_TINT = 0.45;
	} else if (style > 0.05 && style < 0.45) {
		// Soft sculpted feathers / feathered shanks
		float across = abs(UV.x);
		float vane = UV.y - 0.22 * across;
		float barb = sin(vane * 110.0) * (1.0 - smoothstep(0.01, 0.08, fwidth(vane)));
		float fine = fleck(local * 310.0) - 0.5;
		ALBEDO = COLOR.rgb * (0.97 + 0.04 * barb + 0.10 * fine);
		ROUGHNESS = 0.85;
		SPECULAR = 0.18;
		RIM = 0.16;
		RIM_TINT = 0.48;
	} else {
		// Bark and torn wood
		ALBEDO = bark(COLOR.rgb, local, UV);
		ROUGHNESS = mix(0.90, 0.78, clamp(UV.y, 0.0, 1.0));
		SPECULAR = 0.22;
	}
}
