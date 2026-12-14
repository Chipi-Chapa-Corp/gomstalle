shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

#include "res://scenes/player/curses/trail.gdshaderinc"

varying flat vec4 ember;

void vertex() {
	ember = INSTANCE_CUSTOM;
	float side = mod(ember.x, 2.0) * 2.0 - 1.0;
	if (ember.x < 14.0) {
		float row = floor(ember.x * 0.5);
		float height = row < 5.0 ? 1.36 + 0.065 * row : 0.4;
		float width = row < 5.0 ? 0.55 : 0.28;
		float delay = UV.x * (0.18 + 0.19 * ember.y);
		float phase = age * 22.0 + row * 1.57 - UV.x * 9.0;
		float across = (UV.y - 0.5) * (0.56 + 0.43 * ember.z);
		float crest = sin(UV.x * PI);
		float curl = UV.x * UV.x * (0.85 + 0.42 * ember.w);
		float flare = 0.36 * sin(age * 5.5 + 0.38) * crest;
		float lean = row * 1.9 + UV.x * 2.4;
		vec3 tongue = vec3(
			side * (width + across * sin(lean) + 0.09 * cos(phase) + curl * 0.6 + flare),
			height + across * cos(lean) + 0.12 * sin(phase) + curl,
			0.27 - UV.x * 1.17);
		VERTEX = trace(min(age - delay, 0.65)) + tongue;
	} else {
		float birth = 0.59 * ember.y;
		float drift = clamp((age - birth) / (0.19 + ember.w * 0.36), 0.0, 1.0);
		vec3 root = vec3(side * 0.59, 0.32 + 1.34 * ember.z, 0.0);
		vec3 velocity = vec3(side * (0.14 + ember.z), 0.22 + 1.5 * ember.w, -1.6);
		float extent = bell_curve(drift);
		VERTEX = trace(birth) + root + velocity * (drift + (UV.x - 0.5) * extent * 0.13);
		VERTEX.y += (UV.y - 0.5) * extent * 0.062 - drift * drift * 0.75;
	}
}

void fragment() {
	float heat = smoothstep(0.0, 0.06, age) * (1.0 - smoothstep(0.65, 1.14, age));
	if (ember.x < 14.0) {
		float flicker = age * 23.0 + ember.z * 16.0 - UV.x * 18.0;
		float distance_from_tip = UV.x - 0.18 * sin(flicker + UV.y * 9.0);
		float wave = UV.y - 0.5 + 0.12 * sin(flicker) + 0.08 * sin(flicker * 1.6 + UV.y * 7.0);
		float core = line(wave, 19.0 + 24.0 * UV.x);
		float glow = line(wave, 6.6);
		float seam = line(wave + 0.18 * sin(UV.x * 7.0), 57.0);
		float life = smoothstep(UV.x * 0.2, UV.x * 0.2 + 0.08, age);
		life *= 1.0 - smoothstep(0.62 + UV.x * 0.17, 0.81 + UV.x * 0.16, age);
		life *= smoothstep(0.0, 0.15, UV.x) * (1.0 - smoothstep(0.28, 1.0, distance_from_tip));
		ALBEDO = vec3(1.0, 0.041, 0.003) * glow * 1.65 + vec3(1.0, 0.38, 0.031) * (core * 2.1 + seam);
		ALPHA = heat * life * bell_curve(UV.y) * bell_curve(UV.x);
	} else {
		ALBEDO = mix(vec3(2.6, 0.14, 0.02), vec3(5.0, 2.4, 0.31), ember.w);
		ALPHA = heat * bell_curve(UV.x) * bell_curve(UV.y);
	}
}
