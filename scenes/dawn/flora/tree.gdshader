shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_lambert_wrap, specular_disabled, alpha_to_coverage;

#include "res://scenes/dawn/flora/flora.gdshaderinc"
#include "res://scenes/dawn/materials/bark.gdshaderinc"

uniform sampler2D foliage : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec3 young = vec3(1.0);
uniform vec3 old = vec3(1.0);
uniform float crust = 1.0;
uniform float glow = 0.22;
varying vec3 world;
varying vec3 tint;
varying vec3 upright;
varying float rise;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float height = length(MODEL_MATRIX[1].xyz);
	vec3 offset = VERTEX - root;
	float seed = chance(root.xz * 5.0);
	float phase = CUSTOM0.x;
	float along = clamp(offset.y / height, 0.0, 1.0);
	rise = offset.y;
	vec3 breeze = wind_at(root.xz + offset.xz * 0.6, TIME);
	vec2 sway = vec2(sin(TIME * 1.15 + seed * TAU), sin(TIME * 0.87 + seed * 23.0)) * (0.12 + 0.4 * breeze.z) * FORCE;
	VERTEX.xz += (breeze.xy * 0.8 + sway) * along * along * height * 0.026;
	float reach = COLOR.a;
	float bob = sin(TIME * (1.5 + phase) + phase * 20.0 + seed * 17.0) * (0.2 + breeze.z) * FORCE;
	VERTEX.y += reach * reach * height * 0.011 * (bob - 0.75 * breeze.z * FORCE);
	VERTEX.xz += breeze.xy * reach * reach * height * 0.007;
	world = VERTEX;
	upright = NORMAL;
	tint = pigment(COLOR.rgb) * (UV.x < -0.5 ? vec3(crust) : mix(young, old, seed));
}

void fragment() {
	vec3 normal = normalize(upright);
	vec3 view = normalize(CAMERA_POSITION_WORLD - world);
	if (UV.x < -0.5) {
		normal = facing(normal, view);
		ALBEDO = barked(tint, vec2(UV.x * -0.37, rise * 0.242), world, 0.12 - 0.05 * rise, normal);
		AO = mix(0.44, 0.8, clamp(rise * 0.6, 0.0, 1.0));
		ALPHA = 1.0;
	} else {
		vec4 leaf = texture(foliage, UV);
		vec2 texels = fwidth(UV) * 2048.0;
		float cover = leaf.a * (1.0 + 0.22 * max(0.0, log2(max(texels.x, texels.y))));
		ALPHA = clamp((cover - 0.46) / max(fwidth(cover), 0.001) + 0.5, 0.0, 1.0);
		ALBEDO = leaf.rgb * tint;
		BACKLIGHT = ALBEDO * vec3(1.18, 1.08, 0.5) * glow * 0.8;
		normal = normalize(normal + 0.35 * view);
		AO = mix(0.45, 1.0, clamp(dot(tint, vec3(0.2)), 0.0, 1.0));
	}
	ALPHA_SCISSOR_THRESHOLD = 0.02;
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = 0.25;
	AO_LIGHT_AFFECT = 0.4;
}
