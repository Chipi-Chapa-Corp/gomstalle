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
#include "res://scenes/dawn/relief.gdshaderinc"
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
		vec2 grain_uv = style == 0 ? UV * vec2(0.42, 0.088) : UV.yx * vec2(1.09, 0.14);
		grain_uv.x += 0.062 * wash(UV * vec2(0.24, 0.12)) + 0.008 * flecks;
		float grain_flow = wash(grain_uv);
		float striae = wash(grain_uv * 2.92 + 0.048 * grain_flow);
		float scute = wash(grain_uv * vec2(0.67, 1.72) + 0.016 * striae);
		float crack = smoothstep(0.68, 0.78, grain_flow + striae * 0.24);
		float papery = smoothstep(0.51, 0.57, scute + 0.08 * flecks);
		float bevel = smoothstep(0.53, 0.62, grain_flow) * (1.0 - crack);
		float highlights = smoothstep(0.59, 0.68, striae) * (1.0 - crack);
		value *= 0.73 + 0.24 * papery + 0.17 * bevel + 0.19 * highlights + 0.26 * striae - 0.43 * crack;
		paint = mix(paint, vec3(0.43, 0.35, 0.34), 0.63 * washout);
		vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)) + NORMAL * 0.000000001);
		NORMAL = normalize(mix(NORMAL, facet * sign(dot(facet, NORMAL)), style == 0 ? 0.49 : 0.24));
		if (style == 0) {
			float streak = wash(grain_uv * vec2(5.77, 1.7) + grain_flow * 0.067);
			value *= 0.98 + 0.18 * smoothstep(0.52, 0.74, streak) - 0.12 * smoothstep(0.60, 0.7, 1.0 - streak);
			float detail = 1.0 - smoothstep(1.6, 6.0, length(VERTEX));
			detail *= 1.0 - smoothstep(0.0015, 0.007, length(fwidth(UV)));
			float fibre = texture(grain, UV * vec2(4.86, 0.71) + vec2(0.18 * grain_flow, 0.03 * flecks), 1.08).r;
			float scales = texture(grain, UV * vec2(1.69, 1.24) + 0.11 * grain_flow, 1.29).r;
			float edge = scales + 0.16 * (fibre - 0.5) + 0.13 * (grit - 0.5);
			float flake = smoothstep(0.43, 0.57, edge);
			float lip = flake * (1.0 - smoothstep(0.51, 0.66, edge));
			float fissure = smoothstep(0.56, 0.74, fibre + 0.16 * (streak - 0.5) + 0.11 * crack);
			value *= 1.0 + detail * (0.16 * (flake - 0.5) + 0.23 * lip - 0.29 * fissure + 0.21 * (grit - 0.5));
			float carpet = washout + 0.42 * upward + 0.31 * flecks + 0.18 * grit - 0.054 * max(0.0, local.y - 0.4);
			float moss = smoothstep(0.98, 1.1, carpet);
			paint = mix(paint, vec3(0.365, 0.46, 0.158) * (0.65 + 0.75 * grit), moss);
			float height = 0.0011 * scales + 0.003 * grain_flow;
			NORMAL = surface_relief(NORMAL, VERTEX, height, 0.48 * detail, 2.4);
			ROUGHNESS = 0.65 + 0.27 * moss + 0.07 * detail * flake;
		} else {
			float depth = clamp(UV.y, 0.0, 1.0);
			float ripple = sin(depth * 42.0 + grain_flow * 1.53 + washout * 3.2);
			float band = smoothstep(0.19, 0.91, ripple);
			value = mix(value * (0.97 - 0.21 * band), 0.73 + 0.31 * flecks, 0.32 + 0.68 * smoothstep(0.68, 0.99, depth));
		}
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
