shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled, diffuse_lambert_wrap;

#include "res://scenes/dawn/cutaway.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
instance uniform vec2 tread = vec2(0.0);
varying vec3 rest;
varying vec3 pigment;

void vertex() {
	rest = VERTEX;
	float height = max(0.0, rest.y);
	float swell = dot(rest.xz, vec2(0.92, 0.57)) - 1.41 * TIME;
	float eddy = dot(rest.xz, vec2(-3.1, 2.7)) - 2.7 * TIME;
	float pressure = 0.071 * sin(swell - 0.57 * height) + 0.031 * sin(eddy - 1.24 * height);
	float swing = height * pressure;
	vec2 direction = vec2(0.91, 0.41);
	VERTEX.xz += direction * (height * swing);
	VERTEX.y -= 0.5 * height * swing * swing;
	NORMAL.xz += direction * (swing * NORMAL.y);
	NORMAL = normalize(NORMAL);
	pigment = COLOR.rgb * mix(0.58, 1.05, smoothstep(0.03, 0.89, height));
	float force = length(tread);
	if (force > 0.001) {
		vec2 foot = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xz;
		vec2 forward = tread / force;
		float seed = fract(dot(foot, vec2(11.04, 29.27)));
		float stagger = 0.078 * dot(foot - MODEL_MATRIX[3].xz, forward) + 0.15 * seed;
		float crush = smoothstep(0.015 + stagger, 0.81 + stagger, force);
		vec2 spread = vec2(-forward.y, forward.x);
		forward = normalize(forward + spread * (0.77 * seed - 0.38));
		float bend = crush * (1.33 + seed * 0.18);
		vec2 growth = rest.xz - foot;
		float lean = dot(growth, forward);
		float reach = height * (0.76 + 0.14 * seed) - 0.42 * lean;
		VERTEX.xz = mix(VERTEX.xz, rest.xz, 0.96 * crush) + forward * reach * sin(bend);
		VERTEX.y = mix(VERTEX.y, rest.y * (0.048 + 0.075 * seed), 1.0 - cos(crush * 1.570796));
		NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.86 * crush));
		pigment *= 1.0 - 0.24 * crush;
	}
}

void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	vec2 position = rest.xz + rest.y * vec2(0.31, -0.75);
	float edge = abs(UV.x);
	float tip = UV.y;
	float mottle = texture(grain, position * 1.9).r;
	float spots = texture(grain, position * 9.6).r;
	float brush = texture(grain, position * 0.68).r;
	if (dawn_focus.w > 0.0 && dawn_focus.w < 0.49 && CAMERA_POSITION_WORLD.y < 0.88) {
		float radius = length(MODEL_MATRIX[0].xz);
		float near = distance(CAMERA_POSITION_WORLD.xz, MODEL_MATRIX[3].xz) / radius;
		float arc = length(VERTEX.xy * vec2(0.88, 1.4)) / (0.23 - VERTEX.z);
		float mask = (1.0 - smoothstep(0.64, 1.09, near)) * (1.0 - smoothstep(0.46, 0.67, arc + 0.18 * (mottle - 0.5)));
		float dither = fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.005838))));
		if (mask > dither) {
			discard;
		}
	}
	float detail = 1.0 - smoothstep(0.034, 0.46, fwidth(edge));
	float warmth = smoothstep(0.58, 0.92, spots + 0.46 * (brush - 0.5));
	vec3 tint = pigment * (0.65 + 0.37 * brush + 0.25 * mottle + 0.11 * spots);
	float light = 0.26;
	if (COLOR.a > 0.25) {
		float vein = 1.0 - smoothstep(0.006, 0.061 + fwidth(edge), edge);
		float rim = smoothstep(0.83, 1.0, edge);
		float strands = texture(grain, UV * vec2(0.45, 0.068)).r;
		float rib = 0.0;
		if (COLOR.a < 0.8) {
			float wide = 1.0 - step(0.5, COLOR.a);
			float line = tip - edge * (0.22 + 0.065 * edge) + 0.009 * (spots - 0.5);
			float veins = line * (4.0 + 2.1 * wide);
			float pixel = fwidth(veins);
			float width = max(0.026, pixel * 0.8);
			rib = 1.0 - smoothstep(0.0, width + 0.047, abs(fract(veins) - 0.5));
			rib *= (1.0 - smoothstep(0.06, 0.29, pixel)) * (1.0 - edge * edge);
			tint *= 0.89 + 0.14 * cos(veins * 6.283) * detail + 0.17 * strands;
			tint = mix(tint, vec3(0.54, 0.38, 0.12), 0.46 * warmth * (0.14 + 0.86 * rim));
		} else {
			tint *= 0.74 + 0.51 * strands;
		}
		vec3 gold = vec3(0.79, 0.81, 0.38);
		tint = mix(tint, gold, (0.54 * vein + 0.33 * rib + 0.19 * rim) * detail);
		float relief = 0.0026 * vein + 0.0014 * rib + 0.0013 * mottle + 0.0007 * spots;
		vec3 slope = dFdx(relief) * dFdy(VERTEX) - dFdy(relief) * dFdx(VERTEX);
		float area = length(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = normalize(NORMAL + detail * cross(NORMAL, slope) / max(0.0000001, area + 2.0 * length(slope)));
		light += 0.53 * tip + 0.17 * rim + 0.16 * mottle;
	}
	float foreground = smoothstep(0.7, 3.0, length(VERTEX));
	tint = mix(vec3(dot(tint, vec3(0.3, 0.55, 0.15))) * vec3(0.82, 0.95, 1.08), tint, 0.6 + 0.4 * foreground);
	ALBEDO = pow(clamp(tint, 0.0, 1.0), vec3(2.2)) * mix(0.4, 1.0, foreground);
	BACKLIGHT = sqrt(max(ALBEDO, 0.0)) * vec3(1.39, 1.11, 0.61) * light * foreground * foreground;
	ROUGHNESS = 0.91;
	SPECULAR = 0.0;
}
