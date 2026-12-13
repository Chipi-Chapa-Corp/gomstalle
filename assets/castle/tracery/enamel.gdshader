shader_type spatial;
#include "res://scenes/world/cutaway.gdshaderinc"
#include "res://scenes/world/finish.gdshaderinc"

uniform bool limestone;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
instance uniform vec4 open_tile;
varying vec3 world;
varying vec3 axis;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	axis = abs(MODEL_NORMAL_MATRIX * NORMAL);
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
	if (limestone && UV.x < 0.5) {
		vec2 plane = axis.y > 0.7 ? world.xz : vec2(axis.x > axis.z ? world.z : world.x, world.y);
		float pits = texture(mineral, plane * 0.62).r;
		float sediment = texture(mineral, plane * vec2(0.126, 0.29)).r;
		float stain = texture(mineral, plane * vec2(0.24, 0.048)).r;
		float runoff = smoothstep(0.46, 0.83, stain + 0.11 * pits);
		float damp = 1.0 - smoothstep(0.28, 1.26, world.y + sediment * 0.68);
		pigment *= (0.53 + 0.58 * sediment + 0.36 * pits) * mix(vec3(1.0), vec3(0.68, 0.72, 0.78), runoff);
		pigment *= mix(vec3(1.0), vec3(0.33, 0.38, 0.43), damp);
		float limestone_cap = step(3.9, world.y) * step(0.92, axis.y);
		ALBEDO = pigment;
		EMISSION = pigment * (0.023 + limestone_cap * 0.13);
		ROUGHNESS = 0.93 - 0.23 * stain;
		NORMAL = relief(VERTEX, NORMAL, 0.006 * pits + 0.011 * sediment);
	}
}
