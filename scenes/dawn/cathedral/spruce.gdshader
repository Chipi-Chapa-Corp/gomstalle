shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying float upward;

float wash(vec2 point) {
	return texture(grain, point).r;
}

void vertex() {
	local = VERTEX;
	upward = NORMAL.y;
	float gust = sin(1.48 * TIME + dot(VERTEX.xz, vec2(0.98, 0.53)));
	float flutter = sin(2.92 * TIME + 5.3 * VERTEX.y + VERTEX.x);
	VERTEX.xz += UV2.y * vec2(0.092 * gust + 0.023 * flutter, 0.03 * gust);
	if (UV2.x == 6.0) {
		VERTEX.xy += vec2(0.09 * sin(TIME * 0.7 + UV.x), 0.21 * sin(TIME * 0.89 + UV.x * 2.0));
	}
}

#include "res://scenes/dawn/cutaway.gdshaderinc"
#include "res://scenes/dawn/materials/stains.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	vec2 plane = local.xy + local.z * vec2(0.67, -0.81);
	float washout = wash(plane * 0.21);
	float flecks = wash(plane * 1.48);
	float grit = wash(plane * 3.43);
	vec3 paint = COLOR.rgb;
	ROUGHNESS = 0.83;
	SPECULAR = 0.2;
	float value = 0.69 + 0.33 * washout + 0.28 * flecks;
	int style = int(round(UV2.x));
	if (style < 2) {
		bool rind = style == 0;
		Stain crust = stain_along(rind ? STAIN_BARK : STAIN_WOOD, rind ? UV * vec2(0.5, 0.45) : UV * vec2(0.5, 1.0), VERTEX, NORMAL);
		crust.color *= clamp(dot(paint, vec3(0.3, 0.6, 0.1)) * 3.4, 0.5, 1.6);
		float growth = rind ? smoothstep(0.62, 1.0, 0.8 * washout + 0.5 * upward + 0.3 * flecks - 0.05 * max(0.0, local.y - 0.4)) : 0.0;
		if (growth > 0.0) {
			Stain moss = stain_flat(STAIN_MOSS, plane * 0.8);
			crust = mix_stain(crust, moss, grown(growth, crust.height, moss.height));
		}
		NORMAL = lean(NORMAL, crust.tilt, 1.0);
		ROUGHNESS = crust.rough;
		paint = pow(crust.color * crust.open, vec3(1.0 / 2.2));
		value = 1.0;
	} else if (style < 4) {
		float blade = wash(plane * vec2(2.61, 0.85));
		value *= 0.65 + 0.3 * smoothstep(0.43, 0.54, flecks + 0.05 * blade) + 0.39 * blade;
		if (style == 3) {
			value *= 0.92 + 0.15 * sin(UV.y * 111.0 - abs(UV.x) * 7.3);
		}
		SPECULAR = 0.07;
	} else if (style == 6) {
		float shimmer = 0.5 + 0.5 * sin(TIME * 1.95 + UV.x * 5.0);
		EMISSION = vec3(1.0, 0.48, 0.096) * (0.17 + shimmer * shimmer * 1.32);
		value = 0.2;
	} else {
		float ripple = sin(UV.y * 49.0 + washout + 0.8 * flecks);
		value *= 0.88 + 0.12 * ripple + 0.12 * grit;
		float gills = style == 5 ? 0.83 + 0.17 * cos(UV.x * 47.0) : 1.0;
		value *= gills;
		float glow = COLOR.a * gills * (0.73 + 0.51 * flecks);
		EMISSION = vec3(1.0, 0.24 + 0.27 * glow, 0.1 * glow) * glow * 0.91;
		ROUGHNESS = 0.54;
	}
	ALBEDO = pow(clamp(paint * value, vec3(0.0), vec3(1.0)), vec3(2.2));
}
