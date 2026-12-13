shader_type spatial;
#include "res://assets/castle/gatehouse/grain.gdshaderinc"

float bark(vec2 grain) {
	float across = grain.x * 23.0;
	float along = grain.y;
	float track = across + 0.26 * sin(across * 0.83 + along * 4.1)
		+ 0.085 * sin(across * 4.0 - along * 8.0) + 0.13 * sin(7.0 * along);
	float furrow = fract(track);
	float fiber = fleck(floor(vec2(track, along * 2.7 + track * 2.0)));
	float splinter = fleck(floor(vec2(track * 3.0, along * 7.0)));
	float detail = 1.0 - smoothstep(0.25, 0.9, fwidth(across));
	return 0.72 + 0.45 * fiber + detail * (0.32 * splinter
		- 0.55 * smoothstep(0.57, 0.96, furrow) + 0.26 * (1.0 - smoothstep(0.0, 0.23, furrow)));
}

float end_grain(vec2 point) {
	vec2 offset = point + 0.037 * sin(5.3 * point.yx + vec2(0.5, 1.9));
	float radius = length(point);
	float age = length(offset) * 4.3 + 0.08 * sin(offset.y * 13.0 + offset.x * 5.0);
	float rings = smoothstep(0.63, 0.9, fract(age)) - smoothstep(0.9, 1.0, fract(age));
	float detail = 1.0 - smoothstep(0.24, 0.8, fwidth(age));
	float sap = smoothstep(0.65, 0.82, radius) - smoothstep(0.88, 1.0, radius);
	return 0.92 + 0.24 * sap + detail * (0.12 * sin(age * 6.283) - 0.43 * rings)
		- 0.58 * (1.0 - smoothstep(0.01, 0.18, length(offset)));
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dust = fleck(floor((world.xz + world.y * vec2(0.41, 0.89)) * 69.0));
	vec3 pigment = COLOR.rgb * (0.90 + 0.20 * dust);
	float metal = 0.0;
	float warmth = 0.084;
	if (UV.x > 5.2) {
		pigment *= end_grain(UV - vec2(7.0, 0.0));
		warmth = 0.18;
	} else if (UV.x > 2.0) {
		pigment *= bark(UV);
	} else {
		metal = UV.x;
		warmth += 0.19 * metal + UV.y;
	}
	ALBEDO = pigment;
	ROUGHNESS = 0.9 - metal * 0.62 - 0.07 * dust;
	METALLIC = metal * 0.68;
	EMISSION = pigment * warmth;
}
