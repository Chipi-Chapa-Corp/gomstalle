shader_type spatial;
#include "res://scenes/dawn/owl/bark.gdshaderinc"

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	ALBEDO = bark(COLOR.rgb, local, UV);
	ROUGHNESS = mix(0.90, 0.78, clamp(UV.y, 0.0, 1.0));
	SPECULAR = 0.22;
}
