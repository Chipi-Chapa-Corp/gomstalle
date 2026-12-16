shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;

#include "res://scenes/dawn/flora/flora.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec3 local;
varying vec3 orientation;

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mat3 model = mat3(MODEL_MATRIX);
	orientation = normalize(model * (NORMAL / vec3(dot(model[0], model[0]), dot(model[1], model[1]), dot(model[2], model[2]))));
	VERTEX = (VIEW_MATRIX * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(orientation, 0.0)).xyz);
}

vec3 bark_seed(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yxz + 31.32);
	return fract((seed.xxy + seed.yxx) * seed.zyx);
}

#include "res://scenes/dawn/cutaway.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	vec3 paint = COLOR.rgb;
	ROUGHNESS = 0.83;
	SPECULAR = 0.065;
	vec3 upright = normalize(orientation);
	float luma = dot(paint, vec3(0.3, 0.6, 0.1));
	if (COLOR.a < 0.8) {
		vec3 skin = facing(upright, normalize(CAMERA_POSITION_WORLD - world));
		float near = smoothstep(40.0, 8.0, length(VERTEX));
		float cover = 0.0;
		if (COLOR.a < 0.25) {
			ALBEDO = barked(vec3(0.2, 0.125, 0.085) * clamp(luma * 7.0, 0.7, 2.3), UV * vec2(0.66, 0.242), world, 0.12 - 0.05 * local.y, -girdle(world, skin, UV.x), skin);
		} else if (COLOR.a < 0.45) {
			float bed = UV.y + 0.16 * (texture(grain, UV * vec2(0.061, 0.17)).r - 0.5);
			float lip = fract(bed);
			vec3 kind = bark_seed(vec2(floor(bed), 17.0));
			float crease = 1.0 - smoothstep(0.0, 0.07 + fwidth(bed), lip);
			float ledge = smoothstep(0.83, 0.99, lip);
			vec3 tint = mix(vec3(0.13, 0.118, 0.1), vec3(0.235, 0.222, 0.195), smoothstep(-0.2, 3.2, world.y)) * (0.8 + 0.4 * kind.z);
			tint *= clamp(luma * 1.2, 0.5, 1.2) * (1.0 - 0.6 * crease) * (1.0 + 0.3 * ledge);
			vec3 color = hewn(tint, world * 0.42 + vec3(0.0, floor(bed) * 0.37, 0.0), near * 0.4, skin);
			cover = mossed(color, skin, world, 0.12 + 0.3 * ledge);
			ALBEDO = color;
		} else if (COLOR.a < 0.6) {
			vec3 color = hewn(vec3(0.2, 0.185, 0.16) * clamp(luma * 2.7, 0.55, 1.35), world * 0.55, near, skin);
			cover = mossed(color, skin, world, 0.1);
			ALBEDO = color;
		} else {
			vec3 color = vec3(0.04, 0.06, 0.016);
			cover = mossed(color, skin, world, 2.0);
			ALBEDO = color * clamp(luma * 3.2, 0.6, 1.5);
		}
		NORMAL = normalize((VIEW_MATRIX * vec4(skin, 0.0)).xyz);
		SPECULAR = 0.3 * (1.0 - cover);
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
