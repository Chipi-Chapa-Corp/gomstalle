shader_type spatial;
render_mode cull_disabled, diffuse_burley;

varying vec3 local;
varying float phase;

float pigment(vec2 point) {
	vec3 value = fract(vec3(point.xyx) * vec3(0.1031, 0.11369, 0.13787));
	value += dot(value, value.yzx + 19.19);
	return fract((value.x + value.y) * value.z);
}

float brush(vec2 point) {
	vec2 cell = floor(point);
	vec2 weight = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(pigment(cell), pigment(cell + vec2(1, 0)), weight.x), mix(pigment(cell + vec2(0, 1)), pigment(cell + vec2(1)), weight.x), weight.y);
}

void vertex() {
	local = VERTEX;
	phase = dot(MODEL_MATRIX[3].xz, vec2(1.13, 1.65)) + 1.87 * sign(VERTEX.x);
}

#include "res://scenes/dawn/cutaway.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	vec3 tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec2 point = local.xy + local.z * vec2(-0.49, 0.86);
	float stain = brush(point * 23.0);
	float grain = brush(point * 107.0);
	float flecks = mix(pigment(floor(point * 413.0)), 0.5, smoothstep(0.001, 0.003, length(fwidth(point))));
	float relief = 0.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	SPECULAR = 0.16;
	ROUGHNESS = 0.81;
	if (COLOR.a > 0.95) {
		float flicker = 0.65 * sin(TIME * 4.9 + phase) + 0.35 * sin(TIME * 11.0 + phase * 4.3);
		vec2 pane = UV - vec2(0.5, 0.44);
		float edge = abs(pane.x);
		float wash = brush(UV * vec2(23.0, 3.4) + stain * 0.27);
		float warmth = clamp(1.07 - 1.92 * length(pane * vec2(0.78, 1.12)) + 0.26 * (wash - 0.5) + 0.087 * flicker, 0.0, 1.0);
		vec2 flame = pane + vec2(0.052 * flicker + 0.085 * sin(11.0 * pane.y + TIME * 3.7 + phase), 0.043);
		float wick = 1.0 - smoothstep(0.064, 0.27, length(flame * vec2(1.48 + 2.1 * flame.y, 0.92)));
		float tracery = max(0.081 - UV.y, UV.y - 0.962 + 0.32 * pow(2.0 * edge, 1.78));
		float trim = smoothstep(-0.014, 0.006, tracery);
		float bevel = smoothstep(-0.043, -0.035, tracery) - smoothstep(-0.03, -0.021, tracery);
		float diamond = abs(pane.x) + 1.6 * abs(UV.y - 0.815);
		float filigree = 1.0 - smoothstep(0.012, 0.026, abs(diamond - 0.119));
		vec3 amber = mix(vec3(0.49, 0.071, 0.005), vec3(2.3, 0.73, 0.091), warmth);
		EMISSION = (amber + vec3(2.1, 1.45, 0.51) * wick) * (0.56 + 0.24 * grain + 0.21 * wash + flicker * 0.076) * (1.0 - 0.965 * trim - 0.58 * bevel - 0.65 * filigree);
		tint = mix(vec3(0.23, 0.052, 0.007), vec3(0.067, 0.03, 0.023), trim);
		ROUGHNESS = 0.27;
	} else if (COLOR.a > 0.4) {
		float oxide = smoothstep(0.64, 0.85, stain + 0.36 * (grain - 0.5));
		tint = mix(tint, vec3(0.049, 0.149, 0.133), oxide * 0.84);
		tint *= 0.65 + 0.42 * grain + 0.31 * flecks;
		ROUGHNESS = 0.37 + oxide * 0.35 + 0.19 * grain;
		METALLIC = 0.38;
		SPECULAR = 0.42;
		relief = (grain + 0.54 * stain) * 0.00155;
	} else if (COLOR.a > 0.25) {
		vec2 wood = UV * vec2(42.0, 5.2);
		vec2 knot = (UV - vec2(0.015, 0.083)) * vec2(48.0, 17.0);
		wood.x += 1.12 * brush(wood * 0.39) + 0.085 * grain + knot.x * 2.45 * exp(-dot(knot, knot));
		float ring = brush(wood);
		float fiber = brush(wood * vec2(4.4, 1.13));
		float split = smoothstep(0.62, 0.8, ring + 0.29 * (fiber - 0.5));
		tint *= 0.34 + 0.47 * ring + 0.75 * fiber + 0.33 * flecks - 0.69 * split;
		relief = (ring + 0.33 * fiber - 0.68 * split) * 0.004;
		float pattern;
		if (COLOR.a < 0.3) {
			float margin = abs(UV.x) - 0.088 + 0.004 * sin(UV.y * 19.0);
			float twist = abs(cos(46.0 * UV.y)) * 0.008;
			pattern = abs(abs(margin) - twist) + max(0.0, abs(UV.y + 0.143) - 0.282);
			pattern += max(0.0, 0.072 - abs(UV.y + 0.197));
		} else {
			float weave = 0.023 * cos((UV.y - 1.331) * 42.0);
			pattern = abs(abs(sin(UV.x * 30.0) * 0.032) - abs(weave)) + max(0.0, abs(UV.y - 1.331) - 0.071);
		}
		float cut = pattern + 0.0018 * (grain - 0.5);
		float groove = (1.0 - smoothstep(0.002, 0.005, cut)) * (1.0 - smoothstep(0.003, 0.011, length(fwidth(UV))));
		tint = mix(tint, vec3(0.079, 0.022, 0.014), groove);
		tint += vec3(0.48, 0.235, 0.063) * groove * (1.0 - smoothstep(0.0007, 0.0021, cut)) * (grain + 0.42);
		relief -= groove * 0.002;
	} else if (COLOR.a > 0.18) {
		float scales = UV.x * 17.0 - 1.64 * cos(UV.y * 3.14) + 0.16 * stain;
		float iris = length((UV - vec2(0.62, -0.07)) * vec2(1.0, 0.316));
		float hem = smoothstep(0.76, 0.82, UV.x - 0.055 * sin(UV.y * 11.0)) + smoothstep(0.81, 1.0, abs(UV.y));
		tint *= 0.9 + 0.19 * sin(scales) + 0.18 * flecks - 0.12 * cos(UV.y * 23.0);
		tint = mix(tint, vec3(0.24, 0.072, 0.047), clamp(hem, 0.0, 1.0));
		tint = mix(tint, vec3(0.085, 0.035, 0.053), 1.0 - smoothstep(0.108, 0.14, iris));
		tint = mix(tint, vec3(1.0, 0.55, 0.09), 1.0 - smoothstep(0.046, 0.073, iris));
		EMISSION = 0.17 * tint;
	} else {
		tint *= 0.49 + 0.6 * stain + 0.31 * grain + 0.13 * flecks;
		if (COLOR.a > 0.06 && COLOR.g > COLOR.r) {
			float vein = min(abs(UV.x), 1.8 * abs(fract(4.0 * UV.y - 0.71 * abs(UV.x)) - 0.5));
			tint *= 0.82 + 0.41 * (1.0 - smoothstep(0.0, 0.1, vein)) + 0.24 * UV.y;
		}
	}
	vec3 gradient = dFdx(relief) * dFdy(VERTEX) - dFdy(relief) * dFdx(VERTEX);
	NORMAL = normalize(NORMAL + cross(NORMAL, gradient) / max(0.000001, length(cross(dFdx(VERTEX), dFdy(VERTEX)))));
	ALBEDO = tint;
}
