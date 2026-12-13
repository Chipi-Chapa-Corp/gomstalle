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
	const float radius = 1.30;
	vec2 cell = floor(plane / (radius * 2.0) + 0.5);
	vec2 local = plane - cell * (radius * 2.0);
	vec2 corner = abs(local);
	float edge = radius - max(corner.x, corner.y);
	float mitre = abs(corner.x - corner.y) * 0.7071;
	float feather = clamp(length(fwidth(plane)) * 0.42, 0.003, 0.033);
	vec2 across = corner.x > corner.y ? local.yx : local;
	float side = sign(across.y);
	float boundary = min(edge - 0.117, mitre - 0.055);
	float joinery = 1.0 - smoothstep(-feather, feather, boundary);
	vec2 lines = vec2((across.x + across.y) * 0.7071, (across.y - across.x) * 0.7071);
	float plank = floor(lines.y / 0.32);
	float gap = 0.16 - abs(lines.y - plank * 0.32 - 0.16);
	vec2 board = mix(lines, edge < 0.117 ? across : vec2(length(local), mitre), joinery);
	float seed = variation(cell * 9.0 + vec2(side, mix(plank, 0.0, joinery)));
	float fiber = wood(board, seed);
	float contact = min(abs(boundary), mix(gap, edge, joinery));
	float seam = stripe(contact, 0.009, feather);
	float polish = stripe(contact - 0.023, 0.011, feather);
	float thread = stripe(edge - 0.081, 0.009, feather);
	float diamond = abs(corner.x + corner.y - 0.19);
	float key = stripe(diamond, 0.016, feather) + stripe(corner.x + corner.y, 0.071, feather);
	float finish = (0.66 + 0.70 * fiber) * (0.85 + 0.30 * seed);
	vec3 walnut = mix(vec3(0.186, 0.091, 0.052), vec3(0.131, 0.058, 0.035), joinery);
	walnut *= (1.0 - 0.65 * seam + 0.14 * polish) * finish;
	varnish = 0.72 - 0.24 * fiber + seam * 0.23;
	return mix(walnut, vec3(0.43, 0.24, 0.091) * finish, max(thread * 0.56, key * 0.79));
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
