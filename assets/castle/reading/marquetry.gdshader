shader_type spatial;
#include "res://scenes/world/cutaway.gdshaderinc"

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 timber : source_color;
uniform bool floorboards;
uniform vec2 floor_origin;
varying vec3 world;
varying vec3 axis;

void vertex() {
	if (floorboards && VERTEX.y > 0.0) {
		VERTEX.y = 0.05;
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (floorboards) {
		world.xz += floor_origin - MODEL_MATRIX[3].xz;
	}
	axis = abs(MODEL_NORMAL_MATRIX * NORMAL);
}

float variation(vec2 board) {
	vec3 seed = fract(board.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.x + seed.y) * seed.z);
}

float wood(vec2 plane, float seed) {
	vec2 uv = vec2(plane.x * 0.35, plane.y * 0.88) + seed * vec2(0.67, 1.3);
	return texture(grain, uv).r;
}

float stripe(float distance_to_line, float width, float feather) {
	return 1.0 - smoothstep(width - feather, width + feather, abs(distance_to_line));
}

vec3 parquet(vec2 plane, out float varnish) {
	const float width = 0.29;
	const float span = 5.0;
	vec2 grid = vec2(plane.x + plane.y, plane.y - plane.x) * (0.707107 / width);
	vec2 cell = floor(grid);
	float offset = mod(cell.x - cell.y, 2.0 * span);
	bool along = offset < span;
	vec2 base = along ? cell - vec2(offset, 0.0) : cell - vec2(0.0, 2.0 * span - 1.0 - offset);
	vec2 board = along ? grid - base : grid.yx - base.yx;
	float seed = variation(base);
	vec2 margins = min(board, vec2(span, 1.0) - board) * width;
	float contact = min(margins.x, margins.y);
	float feather = clamp(length(fwidth(plane)) * 0.36, 0.003, 0.025);
	float fiber = wood(board * width, seed);
	float seam = stripe(contact, 0.0065, feather);
	float bevel = stripe(contact - 0.016, 0.008, feather);
	float wax = texture(grain, plane / 6.5).r;
	vec3 walnut = mix(vec3(0.125, 0.058, 0.032), vec3(0.223, 0.111, 0.057), seed);
	walnut *= (0.64 + 0.54 * fiber + 0.18 * wax) * (1.0 - 0.57 * seam + 0.16 * bevel);
	varnish = 0.74 - 0.15 * fiber - 0.16 * wax + seam * 0.22;
	return walnut;
}

void fragment() {
	bool gallery = world.z < -7.1 || world.x < -31.93;
	bool shelf = world.z < -10.0 || world.x < -33.7;
	if (!floorboards && !shelf && (gallery || world.y > 1.74) && obstructs_focus(world, PROJECTION_MATRIX, SCREEN_UV, VIEWPORT_SIZE)) {
		discard;
	}
	bool deck = gallery && abs(world.y - 2.67) < 0.004 && axis.y > 0.9;
	if (floorboards || deck) {
		vec2 center = deck ? vec2(-24.35, -8.84) : vec2(-24.3, -2.02);
		if (deck && world.z > -7.3) {
			center = vec2(-33.52, -0.8);
		}
		float varnish;
		ALBEDO = parquet(world.xz - center, varnish) * (deck ? 0.86 : 1.0);
		EMISSION = ALBEDO * (deck ? 0.047 : 0.0);
		ROUGHNESS = varnish;
	} else {
		vec2 board = axis.y > 0.65 ? world.zx : vec2(world.y, world.x + world.z);
		float fiber = wood(board, 0.0);
		ALBEDO = timber.rgb * (0.63 + 0.72 * fiber);
		ROUGHNESS = 0.69 - fiber * 0.21;
	}
	SPECULAR = 0.31;
}
