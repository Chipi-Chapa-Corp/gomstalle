shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

#include "res://scenes/dawn/meadow/pressure.gdshaderinc"
#include "res://scenes/dawn/materials/stains.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying float compact;

void vertex() {
	vec2 spot = VERTEX.xz;
	vec2 pressure = soil_pressure(trail_at(spot));
	compact = pressure.x;
	float loose = 1.0 - 0.97 * compact;
	VERTEX.y = surface_height(spot, pressure, grain) + VERTEX.y * loose * (1.0 + pressure.y * 0.64) - 0.006 * compact;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), compact));
	world = VERTEX;
}

void fragment() {
	vec3 tint = pow(max(COLOR.rgb, 0.0), vec3(2.2));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	if (COLOR.a > 0.67) {
		float grit = texture(grain, world.xz * 4.89).r;
		float vein = abs(fract(4.5 * UV.y - 0.64 * abs(UV.x) + 0.11 * grit) - 0.5);
		float rib = 1.0 - smoothstep(0.02, 0.12 + fwidth(UV.x), abs(UV.x));
		tint *= (0.7 + 0.5 * rib + 0.3 * (1.0 - smoothstep(0.0, 0.11 + fwidth(vein), vein))) * (0.72 + 0.5 * grit);
		ROUGHNESS = 0.6;
	} else {
		float layer = COLOR.a > 0.3 ? STAIN_ROCK : STAIN_EARTH;
		Stain crumb = stain_around(layer, world * 1.3 + 0.37, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		tint = crumb.color * crumb.open * (0.55 + 2.6 * dot(tint, vec3(0.3, 0.6, 0.1)));
		NORMAL = lean(NORMAL, (VIEW_MATRIX * vec4(crumb.tilt, 0.0)).xyz, 1.0);
	}
	ALBEDO = tint * (1.0 - compact * 0.41);
}
