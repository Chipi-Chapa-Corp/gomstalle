shader_type spatial;
render_mode cull_back, world_vertex_coords, diffuse_lambert_wrap;

#include "res://scenes/dawn/flora/flora.gdshaderinc"
#include "res://scenes/dawn/materials/bark.gdshaderinc"

uniform float mossy = 0.13;
uniform float range = 400.0;
varying vec3 world;
varying vec3 upright;
varying vec3 local;
varying vec3 tint;
varying float rise;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	VERTEX = root + (VERTEX - root) * (1.0 - smoothstep(0.78 * range, range, distance(root.xz, CAMERA_POSITION_WORLD.xz)));
	world = VERTEX;
	rise = VERTEX.y - root.y;
	upright = NORMAL;
	local = (VERTEX - root) * 0.55 + chance(root.xz * 3.0) * 7.0;
	tint = pigment(COLOR.rgb);
}

void fragment() {
	vec3 normal = normalize(upright);
	vec3 color = hewn(tint, local, smoothstep(40.0, 8.0, length(VERTEX)), normal);
	float cover = mossed(color, normal, world, mossy);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = 0.45;
	SPECULAR = 0.35 * (1.0 - cover);
	AO = mix(0.4, 1.0, smoothstep(-0.05, 0.5, rise));
	AO_LIGHT_AFFECT = 0.5;
}
