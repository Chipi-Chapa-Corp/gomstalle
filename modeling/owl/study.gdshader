shader_type spatial;
#include "res://scenes/dawn/owl/bark.gdshaderinc"

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	ALBEDO = bark(COLOR.rgb, local, UV);
	ROUGHNESS = 0.86;
}
