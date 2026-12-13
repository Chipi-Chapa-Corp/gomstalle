shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, fog_disabled, cull_disabled;

#include "sun.gdshaderinc"

uniform sampler2D scene : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float creep;
varying flat vec2 sunward;

vec2 scatter(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.xx + seed.yz) * seed.zy);
}

float wash(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(
		mix(scatter(cell).x, scatter(cell + vec2(1.0, 0.0)).x, blend.x),
		mix(scatter(cell + vec2(0.0, 1.0)).x, scatter(cell + vec2(1.0)).x, blend.x),
		blend.y
	);
}

float grain(vec2 point) {
	return 0.55 * wash(point) + 0.3 * wash(point * 2.3) + 0.15 * wash(point * 5.7);
}

vec4 plates(vec2 point) {
	vec2 cell = floor(point);
	float nearest = 8.0;
	float second = 8.0;
	vec2 outward = vec2(0.0);
	vec2 owner = cell;
	for (int row = -1; row <= 1; row++) {
		for (int column = -1; column <= 1; column++) {
			vec2 neighbour = cell + vec2(float(column), float(row));
			vec2 offset = point - neighbour - scatter(neighbour);
			float span = length(offset);
			if (span < nearest) {
				second = nearest;
				nearest = span;
				outward = offset;
				owner = neighbour;
			} else if (span < second) {
				second = span;
			}
		}
	}
	return vec4(outward, second - nearest, scatter(owner).y);
}

void vertex() {
	sunward = (mat3(VIEW_MATRIX) * sun_direction(1.0)).xy;
	float own_lens = step(distance(NODE_POSITION_VIEW, vec3(0.0, 0.0, -1.0)), 0.01);
	POSITION = vec4(VERTEX.xy * 2.0 * own_lens, 1.0, 1.0);
}

void fragment() {
	vec2 frame = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) * 2.0 - 1.0;
	vec2 point = frame * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	float ragged = grain(point * 3.1);
	float reach = length(frame) + 0.3 * dot(normalize(frame + vec2(0.0001)), sunward) + 0.3 * (ragged - 0.5);
	float depth = reach - mix(1.66, 0.84, creep);
	if (depth < -0.3) {
		discard;
	}
	vec2 warp = vec2(grain(point * 5.0), grain(point * 5.0 + 7.3)) - 0.5;
	vec4 slab = plates(point * 3.4 + warp * 0.45);
	vec4 chip = plates(point * 9.5 + warp * 0.9);
	float front = depth + 0.1 * (slab.w - 0.5) + 0.035 * (chip.w - 0.5);
	float solid = smoothstep(-0.004, 0.004, front);
	float seam = 1.0 - smoothstep(0.004, 0.05, slab.z);
	float split = (1.0 - smoothstep(0.004, 0.07, chip.z)) * smoothstep(0.45, 0.65, grain(point * 4.0 + 17.0));
	float body = grain(point * 7.0 + slab.w * 13.0);
	float tooth = grain(point * 26.0);
	float crust = smoothstep(0.57, 0.63, grain(point * 4.2 + 3.0) + 0.16 * (grain(point * 23.0) - 0.5));
	vec2 facet = (fract(slab.w * vec2(13.7, 71.3)) - 0.5) * 1.3 + (fract(chip.w * vec2(23.1, 47.9)) - 0.5) * 0.8;
	vec2 bevel = slab.xy * (1.0 - smoothstep(0.0, 0.17, slab.z)) * 1.7 + chip.xy * (1.0 - smoothstep(0.0, 0.14, chip.z)) * 0.6;
	vec3 slope = normalize(vec3(facet + bevel + (vec2(tooth, grain(point * 26.0 + 5.0)) - 0.5) * 0.8, 1.0));
	vec3 sunlight = normalize(vec3(sunward * 2.0 + vec2(-0.25, 0.55), 0.6));
	float lit = max(0.0, dot(slope, sunlight));
	vec3 rock = mix(vec3(0.13, 0.142, 0.158), vec3(0.33, 0.3, 0.26), smoothstep(0.25, 0.75, body));
	rock *= 0.82 + 0.36 * tooth;
	float fleck = wash(point * 95.0);
	rock = mix(rock, vec3(0.45, 0.42, 0.37), 0.55 * smoothstep(0.8, 0.94, fleck));
	rock *= 1.0 - 0.18 * smoothstep(0.8, 0.94, 1.0 - fleck);
	vec3 moss = mix(vec3(0.07, 0.12, 0.045), vec3(0.34, 0.37, 0.19), smoothstep(0.3, 0.75, grain(point * 31.0)));
	rock = mix(rock, moss, crust);
	rock *= vec3(0.33, 0.39, 0.52) + vec3(1.05, 0.8, 0.54) * lit;
	rock *= (1.0 - 0.72 * seam) * (1.0 - 0.38 * split);
	rock *= 1.0 - 0.55 * smoothstep(0.1, 0.65, front);
	float reaching = smoothstep(-0.17, -0.01, front) * (1.0 - solid);
	float crack = max(1.0 - smoothstep(0.004, 0.035, slab.z), split) * reaching;
	float ember = exp(-abs(front) * 90.0) + 0.55 * crack * smoothstep(-0.09, 0.0, front);
	vec3 world = textureLod(scene, SCREEN_UV, 0.0).rgb;
	float ashen = smoothstep(-0.3, -0.01, depth);
	vec3 pale = vec3(dot(world, vec3(0.3, 0.55, 0.15))) * vec3(0.92, 0.9, 0.86);
	vec3 cracking = mix(pale, vec3(0.035, 0.028, 0.022), crack);
	ALBEDO = mix(cracking, rock, solid) + vec3(1.3, 0.52, 0.1) * ember;
	ALPHA = clamp(max(max(0.75 * ashen, crack), max(solid, ember)), 0.0, 1.0);
}
