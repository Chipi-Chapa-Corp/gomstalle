shader_type spatial;
#include "res://assets/castle/gatehouse/grain.gdshaderinc"

instance uniform vec4 open_tile;
varying vec2 world;
varying vec2 cloth;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	cloth = VERTEX.xz;
}

void fragment() {
	if (all(lessThan(abs(world - open_tile.xy), open_tile.zw))) {
		discard;
	}
	vec2 warp = cloth * vec2(2.2, 2.45);
	float fringe = smoothstep(1.34, 1.44, abs(cloth.x));
	vec2 wave = cos(6.283 * warp);
	float vine = abs(wave.x + wave.y * 0.73);
	float stem = 1.0 - smoothstep(0.06, 0.24, abs(vine - 0.81));
	vec2 sprig = abs(fract(warp + 0.5) - 0.5);
	float leaf = length(vec2(max(sprig.x, sprig.y) - 0.168, min(sprig.x, sprig.y) * 2.4));
	float bloom = 1.0 - smoothstep(0.09, 0.139, leaf);
	float fiber = fleck(floor(world * vec2(74.0, 96.0)));
	float rub = fleck(floor(world * 11.0));
	float age = 0.52 + 0.20 * rub + 0.37 * fiber;
	float gilt = smoothstep(0.067, 0.144, COLOR.g);
	float design = 0.14 * stem + 0.26 * bloom;
	float trim = 0.14 * (1.0 - smoothstep(0.015, 0.032, abs(abs(cloth.x) - 1.389)));
	vec3 weave = mix(COLOR.rgb, vec3(0.48, 0.25, 0.087), (design * (1.0 - fringe) + trim) * (1.0 - gilt));
	weave *= mix(vec3(0.76, 1.27, 1.21), vec3(1.07, 1.13, 1.05), gilt);
	float wear = smoothstep(0.22, 0.87, 0.37 * fiber + 0.41 * rub + 0.22 * sin(cloth.y * 4.7));
	ALBEDO = mix(weave, vec3(0.25, 0.11, 0.058), 0.36 * wear) * age;
	ROUGHNESS = 0.97 - 0.186 * gilt;
	EMISSION = ALBEDO * 0.021;
}
