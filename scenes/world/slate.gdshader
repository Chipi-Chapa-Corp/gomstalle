shader_type spatial;
#include "res://scenes/world/finish.gdshaderinc"

uniform sampler2D palette : source_color, filter_linear_mipmap;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec2 floor_origin;
uniform bool sliding;
uniform vec4 room;
uniform vec4 paving : source_color = vec4(0.0);
uniform bool hexagons;
uniform bool brick;
varying vec2 ground;
varying float face;

void vertex() {
	if (paving.a > 0.0 && VERTEX.y > 0.0) {
		VERTEX.y = 0.05;
		NORMAL = vec3(0.0, 1.0, 0.0);
	}
	ground = (mat3(MODEL_MATRIX) * VERTEX).xz + (sliding ? floor_origin : MODEL_MATRIX[3].xz);
	face = smoothstep(0.0, 0.05, VERTEX.y);
}

float flags(vec2 point, out vec2 local, out float tone) {
	float depth = brick ? 0.41 : 0.83;
	float row = floor(point.y / depth);
	float width = brick ? 0.79 : mix(1.13, 1.94, variation(vec2(row, 5.19)));
	vec2 size = vec2(width, depth);
	vec2 cell = point / size;
	cell.x += brick ? row * 0.5 : variation(vec2(row, -0.371));
	tone = variation(floor(cell));
	local = (fract(cell) - 0.5) * size;
	vec2 gap = 0.5 * size - abs(local);
	float corner = (gap.x + gap.y - 0.057) * 0.707107;
	return min(min(gap.x, gap.y), corner);
}

float honeycomb(vec2 point, out vec2 local, out float tone) {
	const vec2 pitch = vec2(0.86, 1.489564);
	vec2 first = point - pitch * round(point / pitch);
	vec2 second = mod(point, pitch) - 0.5 * pitch;
	local = dot(first, first) < dot(second, second) ? first : second;
	tone = variation(round((point - local) * 2.0 / pitch));
	return 0.43 - max(abs(local.x), dot(abs(local), vec2(0.5, 0.866025)));
}

void fragment() {
	float pits = texture(grain, ground * 0.53).r;
	float wear = texture(grain, ground * 0.054).r;
	if (paving.a == 0.0) {
		ALBEDO = texture(palette, UV).rgb * (0.39 + 0.21 * wear + 0.11 * pits);
		ROUGHNESS = 0.87 - 0.22 * wear;
	} else {
		vec2 plane = ground - room.xy;
		vec2 margin = room.zw - abs(plane);
		float border = min(margin.x, margin.y);
		float feather = clamp(length(fwidth(ground)) * 0.34, 0.004, 0.024);
		vec2 local;
		float tone;
		float distance_to_edge;
		if (hexagons) {
			distance_to_edge = honeycomb(plane, local, tone);
		} else {
			distance_to_edge = flags(plane, local, tone);
		}
		vec2 vein_axis = vec2(local.x + local.y * (tone - 0.25), local.y - local.x * (tone + 0.22));
		float strata = texture(grain, vein_axis * vec2(0.073, 0.39) + tone).r;
		float quartz = stripe(strata + 0.17 * pits - 0.62, 0.009, 0.04) * smoothstep(0.54, 0.81, tone);
		float grain_edge = (pits - 0.5) * 0.042 - 0.043 * smoothstep(0.69, 0.83, pits);
		float gap = distance_to_edge + grain_edge;
		float mortar = 1.0 - smoothstep(0.012 - feather, 0.016 + feather, gap);
		float lip = 1.0 - smoothstep(0.009, 0.059, gap);
		float rubbed = smoothstep(0.02, 0.18, gap + (wear - 0.5) * 0.14);
		vec3 hue = mix(vec3(0.66, 0.72, 0.81), vec3(1.24, 1.14, 1.01), tone);
		vec3 stone = paving.rgb * hue * (0.49 + 0.49 * wear + 0.38 * strata + 0.18 * pits + 0.31 * quartz);
		stone *= 0.78 + 0.22 * rubbed + 0.16 * lip;
		vec3 joint = mix(vec3(0.03, 0.032, 0.038), stone, 0.16 + 0.14 * pits);
		vec3 field = mix(stone, joint, mortar);
		float trim = stripe(border - 1.207, 0.134, feather);
		float brass = trim * (stripe(border - 1.114, 0.018, feather) + stripe(border - 1.295, 0.014, feather));
		field = mix(field, paving.rgb * (0.245 + 0.18 * pits), trim);
		field = mix(field, vec3(0.42, 0.236, 0.092) * (0.42 + wear), brass);
		ALBEDO = field * (0.54 + 0.46 * smoothstep(0.2, 1.69, border)) * (0.56 + 0.44 * face);
		ROUGHNESS = 0.85 - 0.19 * wear - 0.17 * rubbed + 0.13 * mortar - 0.23 * brass;
		METALLIC = brass * 0.51;
		EMISSION = ALBEDO * (0.036 + brass * 0.11);
		float height = (0.006 * pits + 0.012 * strata - 0.012 * lip - 0.005 * mortar) * (1.0 - trim);
		NORMAL = relief(VERTEX, NORMAL, height);
	}
	SPECULAR = 0.38;
}
