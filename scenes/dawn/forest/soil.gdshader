shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

#include "res://scenes/dawn/meadow/pressure.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D faults : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D meadow_shade : hint_default_white, repeat_disable, filter_linear_mipmap;
uniform sampler2D cover_map : repeat_disable, filter_linear;
uniform vec4 player_contact;
varying vec3 world;
varying float contact;

void vertex() {
	if (all(lessThanEqual(abs(VERTEX.xz), FIELD))) {
		vec2 texel = ((VERTEX.xz + FIELD) * 2.0 + 0.5) / (FIELD * 4.0 + 1.0);
		COLOR.rgb = textureLod(cover_map, texel, 0.0).rgb;
		VERTEX.y += surface_height(VERTEX.xz, soil_pressure(trail_at(VERTEX.xz)), grain);
	}
	world = VERTEX;
	vec2 offset = world.xz - player_contact.xy;
	float falloff = max(0.0, 1.0 - dot(offset, offset) * player_contact.w);
	contact = 1.0 - 0.81 * player_contact.z * falloff * falloff * falloff;
}

vec4 scatter(vec2 cell) {
	vec4 seed = fract(cell.xyxy * vec4(0.1031, 0.1179, 0.1391, 0.1213));
	seed += dot(seed, seed.wzxy + 31.32);
	return fract((seed.xxyz + seed.yzww) * seed.zywx);
}

void pine(vec2 grid, float abundance, float grit, inout vec3 ground, inout float height) {
	vec4 seed = scatter(floor(grid));
	vec4 twig = fract(seed.yxwz * vec4(17.1, 21.3, 53.8, 41.3));
	vec2 axis = normalize(twig.xy - 0.5);
	vec2 lateral = vec2(axis.y, -axis.x);
	vec2 footprint = vec2(dot(dFdx(grid), lateral), dot(dFdy(grid), lateral));
	float pixel = max(0.16 * length(fwidth(grid)), 0.6 * length(footprint));
	float span = 0.14 + 0.22 * seed.z;
	vec2 offset = fract(grid) - 0.5 + (seed.xy - 0.5) * (0.87 - 2.0 * span);
	float along = dot(offset, axis) / span;
	float curve = (twig.z - 0.5) * span * 0.21 * (1.0 - along * along);
	float across = dot(offset, lateral) + curve;
	float fork = (0.14 + 0.35 * seed.x) * max(0.0, along + 0.92) * span;
	float split = min(abs(across), abs(across + fork) + step(twig.w, 0.68));
	float radius = (0.014 + 0.006 * seed.x) * (1.0 - smoothstep(0.12, 1.0, along));
	float edge = max(split - radius, span * (abs(along) - 1.0));
	float coverage = smoothstep(seed.w - 0.09, seed.w + 0.09, abundance) * (1.0 - smoothstep(0.019, 0.063, pixel));
	float needle = coverage * (1.0 - smoothstep(-pixel, pixel, edge)) * min(1.0, radius / pixel);
	float shade = coverage * (1.0 - smoothstep(-pixel, 0.029 + pixel, edge));
	float spine = 1.0 - smoothstep(0.0, 0.011 + pixel, split);
	vec3 straw = mix(vec3(0.338, 0.214, 0.116), vec3(0.76, 0.531, 0.263), seed.y);
	straw *= 0.56 + 0.48 * spine + 0.37 * grit + 0.19 * along;
	ground = mix(ground * (1.0 - shade * 0.34), straw, needle);
	height += 0.0015 * needle;
}

void litter(vec2 point, float scale, float footprint, float abundance, float grainy, inout vec3 ground, inout float height) {
	vec2 grid = point * scale;
	vec4 seed = scatter(floor(grid));
	vec4 shape = fract(seed.wzyx * vec4(17.2, 9.63, 23.51, 15.18));
	float span = 0.116 + 0.214 * seed.z;
	vec2 offset = fract(grid) - 0.5 + (seed.xy - 0.5) * (0.89 - span * 2.0);
	vec2 axis = normalize(shape.xy - 0.5);
	vec2 shard = vec2(dot(offset, axis), dot(offset, vec2(axis.y, -axis.x))) / span;
	float stone = max(step(0.85, seed.w), step(10.0, scale));
	float taper = mix(0.14 + 0.44 * seed.w, 0.39 + 0.39 * seed.x, stone);
	shard.y = (shard.y + 0.21 * (shape.z - 0.5) * shard.x * shard.x + 0.14 * (grainy - 0.5)) / taper;
	float along = abs(shard.x + shard.y * (0.26 - 0.52 * seed.x));
	float across = abs(shard.y) * (1.0 + 0.31 * clamp(shard.x, -1.0, 1.0));
	float notch = (1.0 - smoothstep(0.02, 0.21, abs(shard.y - 0.38 + seed.y))) * (1.0 - stone);
	float bevel = 0.53 + 0.21 * shape.z;
	float border = max(across, max(along + notch * 0.27, bevel * (along + across))) + 0.29 * (grainy - 0.5);
	float pixel = footprint * scale / (span * taper);
	float cover = smoothstep(shape.w - 0.12, shape.w + 0.12, abundance) * (1.0 - smoothstep(0.6, 1.5, pixel));
	float mask = cover * (1.0 - smoothstep(0.89 - 0.42 * pixel, 0.95 + 0.42 * pixel, border));
	float shadow = cover * (1.0 - smoothstep(0.84, 1.51, border + 0.235 * shard.y));
	float ring = shard.y * (2.47 + seed.x * 1.46) + 0.29 * shard.x + 0.32 * grainy;
	float blur = max(0.057, 0.68 * fwidth(ring));
	float split = abs(fract(ring) - 0.5);
	float rib = (smoothstep(0.109 - blur, 0.109 + blur, split) - 0.78) * (1.0 - smoothstep(0.12, 0.33, blur));
	vec3 bark = mix(vec3(0.233, 0.149, 0.108), vec3(0.663, 0.447, 0.233), seed.y);
	vec3 pebble = mix(vec3(0.318, 0.227, 0.166), vec3(0.59, 0.439, 0.307), seed.y);
	vec3 paint = mix(bark * (1.0 + 0.36 * rib), pebble, stone);
	paint *= 0.77 + 0.52 * grainy + 0.24 * shard.y - 0.23 * smoothstep(0.7, 1.0, border);
	ground = mix(ground * (1.0 - 0.173 * shadow), paint, mask * 0.92);
	height += mask * (0.058 + 0.13 * stone) * span / scale * (1.3 - 0.73 * border);
}

float ground_height(vec2 point, float fineness) {
	vec2 pressure = soil_pressure(trail_at(point));
	return surface_height(point, pressure, grain) + 0.009 * fineness * clods(point * 15.0) * (1.0 - 0.92 * pressure.x);
}

void fragment() {
	vec2 point = world.xz;
	float footprint = sqrt(abs(determinant(mat2(dFdx(point), dFdy(point)))));
	vec2 crosswise = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * point;
	float broad = texture(grain, point * 0.021).r;
	float patch = texture(grain, crosswise * 0.097 + broad * 0.147).r;
	float tuft = texture(grain, point * 0.363 + 0.073 * patch).r;
	float fibre = texture(grain, crosswise * vec2(1.47, 1.04) + 0.025 * tuft).r;
	float sand = texture(grain, point * 4.31).r;
	float grit = texture(grain, crosswise * 15.7 + 0.092 * vec2(sand, tuft)).r;
	float fragments = texture(faults, point * 6.72 + 0.097 * vec2(sand, fibre)).r;
	float clods = texture(faults, point * 0.213 + 0.121 * vec2(patch, tuft)).r;
	float flecks = texture(faults, crosswise * 1.34 + 0.037 * vec2(tuft, fibre)).r;
	float seam = clods + 0.36 * (tuft - 0.5) + 0.23 * (fibre - 0.5);
	float wear = COLOR.r + 0.4 * (patch - 0.5) + 0.3 * (tuft - 0.5) + 0.16 * (fibre - 0.5);
	float trail = smoothstep(0.26, 0.86, wear);
	float moss = smoothstep(-0.1, 0.17, 0.22 + 0.45 * (broad - 0.5) + 0.34 * seam - wear);
	float crown = smoothstep(-0.045, 0.34, seam);
	vec3 velvet = mix(vec3(0.163, 0.232, 0.163), vec3(0.365, 0.43, 0.215), 0.48 * broad + 0.52 * patch + 0.31 * (tuft - 0.5));
	velvet *= 0.61 + 0.32 * crown + 0.21 * fibre + 0.27 * flecks;
	float pressed = smoothstep(0.16, 0.39, seam + 0.21 * (sand - 0.5));
	float cracks = (1.0 - smoothstep(0.003, 0.049, abs(seam))) * smoothstep(0.43, 0.69, fibre);
	vec3 clay = mix(vec3(0.278, 0.213, 0.172), vec3(0.507, 0.394, 0.293), trail);
	clay *= 0.737 + 0.236 * broad + 0.194 * patch + 0.079 * pressed + 0.216 * (tuft - 0.5) - 0.16 * cracks;
	float crumbs = smoothstep(0.344, 0.543, flecks + 0.56 * (sand - 0.5));
	vec3 ground = mix(clay, velvet, moss) * (0.91 + 0.091 * fibre + 0.11 * sand + 0.12 * crumbs);
	float height = (0.025 * tuft + 0.0071 * fibre + 0.0024 * sand) * (1.0 - 0.42 * trail);
	height += moss * (0.024 * crown + 0.005 * flecks) + 0.0023 * crumbs + 0.004 * pressed - 0.0024 * cracks;
	float abundance = 0.13 + 0.55 * (1.0 - trail) * (1.0 - 0.92 * moss) + 1.12 * (patch - 0.5) + 0.8 * (tuft - 0.5);
	float detail = 1.0 - smoothstep(0.0017, 0.011, footprint);
	float ridge = fragments + 0.56 * (grit - 0.5);
	float rind = smoothstep(0.02, 0.193, ridge);
	float grit_light = smoothstep(0.57, 0.69, grit + 0.13 * (fragments - 0.5));
	float humus = 0.72 + 0.27 * rind + 0.25 * grit + 0.16 * grit_light;
	float granular = detail * (0.43 + 0.57 * smoothstep(0.25, 0.52, sand + 0.38 * (tuft - 0.5)));
	ground *= mix(1.0, humus, granular);
	height += granular * (0.0011 * rind + 0.0014 * grit + 0.0006 * grit_light);
	litter(point + 0.009 * vec2(sand, tuft), 21.4, footprint, abundance + 0.4 * (fibre - 0.5) - 0.21 * moss, grit, ground, height);
	litter(crosswise + 0.045 * vec2(patch, broad), 7.07, footprint, abundance + 0.13, mix(sand, grit, 0.46 * detail), ground, height);
	litter(point + 0.057 * vec2(tuft, patch), 3.42, footprint, abundance, mix(fibre, grit, 0.43 * detail), ground, height);
	pine(crosswise * 9.83 + 0.28 * patch, abundance + 0.08, grit, ground, height);
	pine(point * 15.47 + 0.18 * tuft, abundance, grit, ground, height);
	vec4 imprint = trail_at(point);
	vec2 pressure = soil_pressure(imprint);
	float compact = pressure.x;
	float displaced = pressure.y;
	float span = clamp(footprint * 1.5, 0.014, 0.08);
	float fineness = 1.0 - smoothstep(0.008, 0.024, footprint);
	float level = ground_height(point, fineness);
	vec2 tilt = vec2(ground_height(point + vec2(span, 0.0), fineness), ground_height(point + vec2(0.0, span), fineness)) - level;
	tilt /= span;
	vec3 loam = clay * (0.74 + 0.2 * sand + 0.14 * fragments + 0.2 * (patch - 0.5));
	ground *= mix(0.86 + 0.22 * smoothstep(-0.03, 0.05, level), 1.0, compact);
	ground = mix(ground, loam * vec3(0.94, 0.8, 0.72), 0.93 * compact);
	ground = mix(ground, clay * vec3(1.28, 1.14, 0.96) * (0.86 + 0.3 * crumbs), 0.75 * min(1.0, displaced));
	ground *= 1.0 - 0.3 * displaced * cracks;
	height *= 1.0 - 0.9 * compact;
	ground *= COLOR.g * (1.0 - 0.34 * COLOR.b);
	height *= 1.0 - 0.71 * trail;
	vec3 across = dFdx(VERTEX);
	vec3 along = dFdy(VERTEX);
	NORMAL = normalize(NORMAL - (VIEW_MATRIX * vec4(tilt.x, 0.0, tilt.y, 0.0)).xyz);
	float facing = dot(cross(across, along), NORMAL);
	vec3 slope = cross(dFdx(height) * along - dFdy(height) * across, NORMAL) * facing / (facing * facing + 0.00000000000001);
	NORMAL = normalize(NORMAL - slope * inversesqrt(1.0 + 3.0 * dot(slope, slope)));
	vec2 margin = abs(point) - FIELD;
	float shade = texture(meadow_shade, 0.5 + 0.5 * point / FIELD).r;
	shade = mix(shade, 1.0, 0.84 * imprint.z);
	float outside = smoothstep(-0.05, 0.05, max(margin.x, margin.y));
	ALBEDO = pow(clamp(ground, 0.0, 1.0), vec3(2.2)) * mix(shade, 1.0, outside) * contact;
	float damp = max(compact, trail * smoothstep(0.38, 0.71, patch + 0.24 * (tuft - 0.5)));
	ROUGHNESS = mix(0.97, 0.58, damp);
	SPECULAR = 0.24 * damp;
}
