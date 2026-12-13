shader_type spatial;
render_mode cull_disabled;

instance uniform float blink = 0.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

float grain(vec3 point) {
	vec3 cell = fract(floor(point) * vec3(0.1031, 0.11369, 0.13787));
	cell += dot(cell, cell.yzx + 19.19);
	return fract((cell.x + cell.y) * cell.z) - 0.5;
}

#include "res://scenes/dawn/cutaway.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	vec3 paint = COLOR.rgb;
	float detail = grain(local * 355.0);
	float style = COLOR.a;
	ROUGHNESS = 0.84;
	SPECULAR = 0.23;
	if (style > 0.65 && style < 0.75) {
		float radius = length(UV);
		float angle = atan(UV.y, UV.x);
		float iris = smoothstep(0.62, 0.67, radius) * (1.0 - smoothstep(0.77, 0.91, radius));
		float ray = 0.94 + 0.06 * cos(angle * 47.0) + detail * 0.09;
		vec3 amber = mix(vec3(1.0, 0.79, 0.34), vec3(0.58, 0.25, 0.065), smoothstep(-0.74, 0.52, UV.y));
		float gleam = 1.0 - smoothstep(0.09, 0.14, length(UV - vec2(-0.26, 0.34)));
		gleam += 0.64 * (1.0 - smoothstep(0.045, 0.066, length(UV - vec2(-0.04, 0.21))));
		float arc = UV.x * UV.x;
		float seam = -0.21 + arc * 0.27;
		float lid = mix(0.83 - 0.34 * arc + sign(local.x) * UV.x * 0.21, seam, blink);
		float lower = mix(-0.97 + arc * 0.24, seam, blink);
		float open = (1.0 - smoothstep(lid - 0.04, lid, UV.y)) * smoothstep(lower, lower + 0.06, UV.y);
		paint = mix(vec3(0.055, 0.037, 0.072), amber * ray, iris);
		paint = mix(vec3(0.26, 0.146, 0.105) * (0.8 + UV.y * 0.3 + detail * 0.19), paint, open);
		paint *= 0.52 + 0.48 * smoothstep(0.015, 0.09, abs(lid - UV.y));
		EMISSION = open * (iris * amber * amber * 0.39 + vec3(1.35, 1.42, 1.56) * gleam);
		ROUGHNESS = mix(0.81, 0.27, open);
		SPECULAR = 0.3;
	} else if (style > 0.05 && style < 0.45) {
		float across = abs(UV.x);
		float vane = UV.y - 0.24 * across;
		float barb = sin(vane * 105.0) * (1.0 - smoothstep(0.01, 0.08, fwidth(vane)));
		paint *= 0.99 + 0.036 * barb + 0.11 * detail;
		if (style < 0.15) {
			float streak = 1.0 - smoothstep(0.012, 0.094, across - 0.16 * (1.0 - UV.y));
			float crossbar = 1.0 - smoothstep(0.01, 0.076, abs(vane - 0.55) + across * 0.078);
			paint *= 1.0 - max(streak, crossbar * 0.78) * 0.54 * (1.0 - smoothstep(0.71, 0.89, UV.y));
		} else if (style < 0.25) {
			float bars = cos((UV.y - across * 0.068) * 22.0);
			paint *= 0.72 + smoothstep(-0.2, 0.23, bars) * 0.34;
			paint *= 1.0 + 0.28 * smoothstep(0.88, 0.92, UV.y);
		} else if (style < 0.35) {
			float spot = 1.0 - smoothstep(0.12, 0.25, length(vec2(UV.x, (UV.y - 0.78) * 3.0)));
			paint = mix(paint, vec3(0.98, 0.86, 0.67), spot * 0.85);
		}
		RIM = 0.17;
		RIM_TINT = 0.52;
	} else if (style > 0.45 && style < 0.65) {
		vec3 fiber = style < 0.55 ? vec3(UV.x * 91.0, UV.y * 3.2, UV.y * 0.5) : local * 87.0;
		paint *= 0.98 + 0.19 * grain(fiber) + 0.16 * detail;
	} else {
		paint *= 1.0 + 0.09 * detail;
	}
	ALBEDO = pow(clamp(paint, 0.0, 1.0), vec3(2.2));
}
