shader_type spatial;
#include "res://scenes/dawn/owl/bark.gdshaderinc"

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float style = COLOR.a;
	if (style > 0.55 && style < 0.65) {
		ALBEDO = moss_shade(COLOR.rgb, local);
		ROUGHNESS = 0.96;
		SPECULAR = 0.08;
		RIM = 0.22;
		RIM_TINT = 0.45;
	} else if (style > 0.80 && style < 0.90) {
		ALBEDO = bracket_shade(COLOR.rgb, local, UV);
		ROUGHNESS = mix(0.84, 0.67, smoothstep(-0.15, 0.15, UV.y));
		SPECULAR = 0.28;
	} else {
		ALBEDO = bark(COLOR.rgb, local, UV);
		ROUGHNESS = mix(0.90, 0.78, clamp(UV.y, 0.0, 1.0));
		SPECULAR = 0.22;
	}
}
