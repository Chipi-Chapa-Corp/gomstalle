shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;

#include "res://scenes/dawn/meadow/pressure.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 world;
varying float compact;

void vertex() {
	world = VERTEX.xz;
	vec2 pressure = soil_pressure(trail_at(world));
	compact = pressure.x;
	float loose = 1.0 - 0.97 * compact;
	VERTEX.y = surface_height(world, pressure, grain) + VERTEX.y * loose * (1.0 + pressure.y * 0.64) - 0.006 * compact;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), compact));
}

void fragment() {
	float grit = texture(grain, world * 4.89).r;
	float sand = texture(grain, world * 11.6).r;
	vec3 paint = COLOR.rgb * (0.64 + 0.49 * grit + 0.23 * sand);
	if (COLOR.a > 0.67) {
		float vein = abs(fract(4.5 * UV.y - 0.64 * abs(UV.x) + 0.11 * grit) - 0.5);
		float rib = 1.0 - smoothstep(0.02, 0.12 + fwidth(UV.x), abs(UV.x));
		paint *= 0.84 + 0.28 * rib + 0.16 * (1.0 - smoothstep(0.0, 0.11 + fwidth(vein), vein));
		paint *= 0.87 + 0.22 * grit;
	} else {
		vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)) + NORMAL * 0.000000001);
		NORMAL = normalize(mix(NORMAL, facet * sign(dot(facet, NORMAL)), 0.62));
		paint *= 0.81 + 0.19 * smoothstep(0.41, 0.57, grit + 0.16 * (sand - 0.5));
	}
	ALBEDO = pow(max(paint, 0.0) * (1.0 - compact * 0.41), vec3(2.2));
	ROUGHNESS = 0.93;
}
