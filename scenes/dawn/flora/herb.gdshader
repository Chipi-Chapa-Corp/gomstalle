shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_lambert_wrap, specular_disabled;

#include "res://scenes/dawn/flora/flora.gdshaderinc"
#include "res://scenes/dawn/meadow/pressure.gdshaderinc"

uniform float range = 40.0;
uniform float lift = 0.0;
varying vec3 tint;
varying float shelter;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float seed = chance(root.xz * 7.0);
	float weight = COLOR.a;
	float phase = CUSTOM0.x;
	vec3 offset = (VERTEX - root) * (1.0 - smoothstep(0.78 * range, range, distance(root.xz, CAMERA_POSITION_WORLD.xz)));
	vec3 breeze = wind_at(root.xz + offset.xz * 0.5, TIME);
	float flutter = sin(TIME * (4.5 + 3.0 * phase) + phase * 40.0 + dot(root.xz, vec2(3.0, 2.0))) * (0.05 + 0.17 * breeze.z) * FORCE;
	vec2 bend = breeze.xy * 0.82 + vec2(-WIND.y, WIND.x) * flutter + WIND * flutter * 0.5;
	vec4 imprint = trail_at(root.xz);
	bend += imprint.xy * imprint.z * 3.0;
	bend *= 1.15 / (0.8 + length(bend));
	float height = max(offset.y, 0.0) * weight;
	offset.xz += bend * height;
	offset.y -= height * (1.0 - inversesqrt(1.0 + dot(bend, bend))) * 1.1;
	offset.y *= 1.0 - 0.8 * imprint.z;
	VERTEX = root + offset + vec3(0.0, lift, 0.0);
	tint = pigment(COLOR.rgb) * mix(vec3(0.86, 0.98, 0.94), vec3(1.2, 1.06, 0.8), seed);
	shelter = mix(0.42, 1.0, clamp((offset.y + 0.001) / CUSTOM0.y, 0.0, 1.0));
}

void fragment() {
	vec3 normal = facing(normalize(NORMAL), normalize(-VERTEX));
	NORMAL = normalize(normal + 0.5 * (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = clamp(tint, 0.0, 1.0);
	BACKLIGHT = ALBEDO * vec3(1.1, 1.0, 0.6) * 0.42;
	ROUGHNESS = 0.25;
	AO = clamp(shelter, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.5;
}
