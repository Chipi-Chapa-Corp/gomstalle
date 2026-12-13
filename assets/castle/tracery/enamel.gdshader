shader_type spatial;
#include "res://scenes/world/cutaway.gdshaderinc"

instance uniform vec4 open_tile;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grain(vec3 point) {
	vec3 seed = fract(point * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.x + seed.y) * seed.z);
}

void fragment() {
	if (COLOR.a > 0.5 && obstructs_focus(world, PROJECTION_MATRIX, SCREEN_UV, VIEWPORT_SIZE)) {
		discard;
	}
	if (all(lessThan(abs(world.xz - open_tile.xy), open_tile.zw))) {
		discard;
	}
	float fleck = grain(floor(world * 44.0));
	float patina = grain(floor(world * 11.0));
	vec3 pigment = COLOR.rgb * (0.90 + 0.14 * fleck + 0.06 * patina);
	ALBEDO = pigment * (1.0 - 0.87 * smoothstep(0.20, 0.45, UV.y));
	ROUGHNESS = 0.89 - UV.x * 0.61 - 0.07 * fleck;
	METALLIC = UV.x * 0.72;
	float glow = UV.y;
	if (glow >= 2.5) {
		glow *= 0.92 + 0.13 * sin(TIME * 6.7 + world.x * 7.0) + 0.11 * sin(TIME * 11.0 - world.y * 7.8);
	}
	EMISSION = pigment * (glow + UV.x * 0.073 + 0.023);
}
