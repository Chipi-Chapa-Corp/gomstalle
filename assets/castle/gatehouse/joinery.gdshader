shader_type spatial;
#include "res://assets/castle/gatehouse/grain.gdshaderinc"

uniform vec4 tint : source_color;
uniform bool parquet = false;
instance uniform vec4 open_tile;
varying vec3 world;
varying vec3 grain_axis;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	grain_axis = abs(MODEL_NORMAL_MATRIX * NORMAL);
}

float grain(vec2 board) {
	vec2 knot = fract(board * vec2(0.69, 1.59)) - 0.5;
	float eye = exp(-40.0 * dot(knot, knot));
	float swell = board.y + 0.031 * sin(board.x * 2.9 + board.y * 10.1)
		+ 0.009 * sin(board.x * 8.5 + board.y * 5.3) + 0.046 * eye * sin(knot.y * 13.0);
	float fiber = swell * 21.0 + 0.09 * sin(swell * 80.0 + board.x);
	float streak = fleck(floor(vec2(board.x * 3.2, fiber * 2.4)));
	float pore = smoothstep(0.5, 0.96, fract(fiber));
	float detail = 1.0 - smoothstep(0.24, 0.89, fwidth(fiber));
	return 0.98 - 0.40 * eye + 0.17 * sin(swell * 39.0)
		+ detail * (0.32 * streak - 0.38 * pore + 0.13 * cos(fiber * 6.283));
}

void fragment() {
	if (parquet && all(lessThan(abs(world.xz - open_tile.xy), open_tile.zw))) {
		discard;
	}
	vec3 base = tint.rgb;
	vec2 plane = grain_axis.y > 0.5 ? world.xz : vec2(world.y, world.x + world.z);
	if (parquet) {
		base = COLOR.rgb;
		plane = COLOR.a > 0.5 ? world.zx : world.xz;
	} else if (grain_axis.y > 0.5 && world.x < -7.0) {
		plane = world.zx;
	}
	float metal = parquet ? UV.x : 0.0;
	float dust = fleck(floor(plane * 68.0));
	float variation = mix(grain(plane), 1.0, metal) * (0.89 + 0.22 * dust);
	ALBEDO = base * variation;
	METALLIC = metal;
	ROUGHNESS = 0.85 - 0.12 * dust - 0.47 * metal;
	EMISSION = ALBEDO * (0.04 + metal * 0.16);
}
