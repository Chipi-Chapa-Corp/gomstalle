shader_type spatial;
#include "res://scenes/world/cutaway.gdshaderinc"
#include "res://scenes/world/finish.gdshaderinc"

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 timber : source_color;
uniform bool floorboards;
uniform vec2 floor_origin;
uniform bool sliding;
uniform vec4 room;
uniform bool herringbone = true;
uniform bool gallery_aisle;
varying vec3 world;
varying vec3 axis;

void vertex() {
	if (floorboards && VERTEX.y > 0.0) {
		VERTEX.y = 0.05;
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (sliding) {
		world.xz += floor_origin - MODEL_MATRIX[3].xz;
	}
	axis = abs(MODEL_NORMAL_MATRIX * NORMAL);
}

float wood(vec2 plane, float seed) {
	vec2 uv = plane * vec2(0.24, 0.62) + seed * vec2(0.67, 1.3);
	return texture(grain, uv).r;
}

vec2 parquet(vec2 plane, out vec2 size, out float seed) {
	const float width = 0.28;
	const float span = 6.0;
	vec2 grid = vec2(plane.x + plane.y, plane.y - plane.x) * (0.707107 / width);
	vec2 cell = floor(grid);
	float offset = mod(cell.x - cell.y, 2.0 * span);
	bool along = offset < span;
	vec2 base = along ? cell - vec2(offset, 0.0) : cell - vec2(0.0, 2.0 * span - 1.0 - offset);
	seed = variation(base);
	size = vec2(span, 1.0) * width;
	return (along ? grid - base : grid.yx - base.yx) * width;
}

vec2 boards(vec2 plane, out vec2 size, out float seed) {
	float course = floor(plane.y / 0.39);
	size = vec2(2.4 + variation(vec2(course, 5.7)) * 1.35, 0.39);
	vec2 grid = plane / size;
	grid.x += variation(vec2(1.7, course));
	seed = variation(floor(grid));
	return fract(grid) * size;
}

void fragment() {
	bool gallery = world.z < -7.1 || world.x < -31.93;
	bool shelf = world.z < -10.0 || world.x < -33.7;
	if (!floorboards && !shelf && (gallery || world.y > 1.74) && obstructs_focus(world, PROJECTION_MATRIX, SCREEN_UV, VIEWPORT_SIZE)) {
		discard;
	}
	bool deck = !floorboards && gallery && abs(world.y - 2.67) < 0.004 && axis.y > 0.9;
	if (floorboards || deck) {
		vec2 plane = world.xz - room.xy;
		vec2 margin = room.zw - abs(plane);
		float border = min(margin.x, margin.y);
		if (gallery_aisle) {
			border = min(12.0 - plane.x, min(plane.x + 12.0, 2.16 - abs(plane.y))) + 0.86;
		}
		float feather = clamp(length(fwidth(plane)) * 0.36, 0.003, 0.023);
		float seed;
		vec2 size;
		vec2 board;
		bool woven = deck || ((herringbone || gallery_aisle) && border >= 1.04);
		if (woven) {
			board = parquet(gallery_aisle ? plane.yx : plane, size, seed);
		} else {
			board = boards(plane, size, seed);
		}
		vec2 margins = min(board, size - board);
		float contact = min(margins.x, margins.y);
		float fiber = wood(board, seed);
		float knot = length((board - size * vec2(0.22 + seed * 0.56, 0.38 + seed * 0.24)) * vec2(0.42, 1.0));
		float burl = smoothstep(0.68, 0.92, seed) * (1.0 - smoothstep(0.012, 0.076, knot));
		float seam = stripe(contact, 0.006, feather);
		float bevel = stripe(contact - 0.019, 0.009, feather);
		float peg = woven ? 0.0 : stripe(length(margins - vec2(0.068, 0.075)), 0.019, feather);
		float wax = texture(grain, world.xz * vec2(0.067, 0.155)).r;
		float traffic = smoothstep(0.0, 2.7, border + wax - 0.5);
		vec3 walnut = deck ? vec3(0.185, 0.081, 0.039) : timber.rgb;
		walnut *= mix(vec3(0.65, 0.6, 0.58), vec3(1.31, 1.37, 1.35), seed);
		walnut *= (0.46 + 0.94 * fiber + 0.19 * wax - 0.35 * burl) * (1.0 - 0.64 * seam + 0.15 * bevel - 0.72 * peg);
		float ebony = deck ? 0.0 : stripe(border - 0.845, 0.195, feather);
		float fillet = stripe(border - 0.71, 0.018, feather) + stripe(border - 0.977, 0.012, feather);
		float binding = min(1.0, fillet * ebony);
		walnut = mix(walnut, vec3(0.077, 0.029, 0.017) * (0.55 + wood(plane, 0.0)), ebony);
		ALBEDO = mix(walnut * (0.86 + traffic * 0.22), vec3(0.5, 0.26, 0.074) * (wax + 0.5), binding);
		EMISSION = ALBEDO * (0.049 + binding * 0.089);
		ROUGHNESS = 0.72 - 0.15 * fiber - 0.11 * wax - 0.095 * traffic + seam * 0.22 - binding * 0.15;
		METALLIC = binding * 0.51;
		NORMAL = relief(VERTEX, NORMAL, (0.0019 * fiber - 0.006 * seam - peg * 0.004) * (1.0 - ebony));
	} else {
		vec2 board = axis.y > 0.65 ? world.zx : vec2(world.y, world.x + world.z);
		float fiber = wood(board, 0.0);
		ALBEDO = timber.rgb * (0.63 + 0.72 * fiber);
		ROUGHNESS = 0.69 - fiber * 0.21;
	}
	SPECULAR = 0.31;
}
