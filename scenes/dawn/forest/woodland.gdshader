shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;

#include "res://scenes/dawn/materials/stains.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float wind = 0.0;
varying vec3 world;
varying vec3 local;
varying vec3 orientation;

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mat3 model = mat3(MODEL_MATRIX);
	orientation = normalize(model * (NORMAL / vec3(dot(model[0], model[0]), dot(model[1], model[1]), dot(model[2], model[2]))));
	VERTEX.x += wind * VERTEX.y * sin(dot(world.xz, vec2(0.64, 0.92)) + TIME * 1.8);
	VERTEX = (VIEW_MATRIX * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(orientation, 0.0)).xyz);
}

vec3 bark_seed(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yxz + 31.32);
	return fract((seed.xxy + seed.yxx) * seed.zyx);
}

void dress(Stain coat, inout vec3 normal, inout vec3 albedo, inout float roughness) {
	normal = lean(normal, coat.tilt, 1.0);
	albedo = coat.color * coat.open;
	roughness = coat.rough;
}

#include "res://scenes/dawn/cutaway.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	vec3 paint = COLOR.rgb;
	ROUGHNESS = 0.83;
	SPECULAR = 0.065;
	vec3 facing = normalize(orientation);
	float luma = dot(paint, vec3(0.3, 0.6, 0.1));
	if (COLOR.a < 0.45) {
		bool wooden = COLOR.a < 0.25;
		Stain crust;
		float growth;
		if (wooden) {
			crust = stain_along(STAIN_BARK, UV * vec2(0.8, 0.5), VERTEX, NORMAL);
			crust.color *= clamp(luma * 7.0, 0.7, 2.3);
			growth = 0.62 * texture(grain, world.xz * 0.13 + world.y * vec2(-0.04, 0.11)).r + 0.42 * facing.y - clamp(local.y * 0.05, 0.0, 0.3);
		} else {
			float bed = UV.y + 0.16 * (texture(grain, UV * vec2(0.061, 0.17)).r - 0.5);
			float lip = fract(bed);
			vec3 kind = bark_seed(vec2(floor(bed), 17.0));
			float crease = 1.0 - smoothstep(0.0, 0.07 + fwidth(bed), lip);
			float ledge = smoothstep(0.83, 0.99, lip);
			crust = stain_around(STAIN_ROCK, world * 0.27 + vec3(0.0, floor(bed) * 0.37, 0.0), facing);
			crust.tilt = (VIEW_MATRIX * vec4(crust.tilt, 0.0)).xyz;
			crust.color *= mix(vec3(0.6, 0.56, 0.5), vec3(1.0, 0.96, 0.86), smoothstep(-0.2, 3.2, world.y)) * (0.82 + 0.3 * kind.z);
			crust.color *= clamp(luma * 2.6, 0.5, 1.4) * (1.0 - 0.6 * crease) * (1.0 + 0.3 * ledge);
			growth = 0.5 * ledge + 0.62 * max(facing.y, 0.0) + 0.5 * texture(grain, world.xz * 0.21 + world.y * 0.13).r - 0.05;
		}
		growth = smoothstep(0.44, 0.78, growth);
		if (growth > 0.0) {
			Stain pelt = stain_around(STAIN_MOSS, world * 0.6, facing);
			pelt.tilt = (VIEW_MATRIX * vec4(pelt.tilt, 0.0)).xyz;
			crust = mix_stain(crust, pelt, grown(growth, crust.height, pelt.height));
		}
		dress(crust, NORMAL, ALBEDO, ROUGHNESS);
		SPECULAR = 0.16;
	} else if (COLOR.a < 0.6) {
		Stain stone = stain_around(STAIN_ROCK, world * 0.46, facing);
		stone.color *= clamp(luma * 2.7, 0.55, 1.35) * mix(vec3(0.62, 0.5, 0.46), vec3(1.0), smoothstep(0.0, 0.3, local.y + 0.2));
		float growth = smoothstep(0.5, 0.9, 0.62 * facing.y + 0.5 * texture(grain, world.xz * 0.27 + 0.2).r);
		if (growth > 0.0) {
			stone = mix_stain(stone, stain_around(STAIN_MOSS, world * 0.8, facing), grown(growth, stone.height, 0.6));
		}
		stone.tilt = (VIEW_MATRIX * vec4(stone.tilt, 0.0)).xyz;
		dress(stone, NORMAL, ALBEDO, ROUGHNESS);
		SPECULAR = 0.2;
	} else if (COLOR.a < 0.8) {
		Stain pelt = stain_around(STAIN_MOSS, world * 0.8, facing);
		pelt.tilt = (VIEW_MATRIX * vec4(pelt.tilt, 0.0)).xyz;
		pelt.color *= clamp(luma * 3.2, 0.5, 1.6);
		dress(pelt, NORMAL, ALBEDO, ROUGHNESS);
	} else if (COLOR.a < 0.95) {
		float gills = texture(grain, world.xz * 9.1 + world.y * 3.7).r;
		paint *= 0.55 + 0.5 * gills;
		EMISSION = paint * paint * vec3(0.5, 1.1, 1.0) * (0.35 + 0.65 * smoothstep(0.0, -0.6, orientation.y));
		ROUGHNESS = 0.6;
	} else if (COLOR.a < 0.99) {
		EMISSION = paint * paint * vec3(2.6, 1.9, 1.2);
		ROUGHNESS = 0.3;
	} else {
		vec2 point = world.xz + world.y * vec2(0.47, 0.72);
		float brush = texture(grain, point * 0.29).r;
		float fleck = texture(grain, point * 1.35).r;
		float vein = (1.0 - smoothstep(0.015, 0.086, abs(UV.x))) * smoothstep(0.02, 0.24, UV.y);
		float side = UV.y * 7.0 - abs(UV.x) * 1.45 + brush * 0.23;
		float stripes = (1.0 - smoothstep(0.025, 0.12, abs(fract(side) - 0.5))) * (1.0 - smoothstep(0.14, 0.52, fwidth(side)));
		float leaf = smoothstep(0.0, 0.13, paint.g - paint.r);
		paint *= mix(vec3(1.0), vec3(0.96, 0.87, 0.89), leaf);
		paint *= 0.73 + brush * 0.32 + fleck * 0.16 + 0.14 * vein + 0.09 * stripes;
	}
	if (COLOR.a >= 0.8) {
		ALBEDO = pow(clamp(paint, 0.0, 1.0), vec3(2.2));
	}
}
