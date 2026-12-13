shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

#include "res://scenes/player/curses/spell.gdshaderinc"

varying float height;

void vertex() {
	VERTEX *= 1.19;
	height = VERTEX.y;
	float dissolve = smoothstep(4.7, 5.09, age);
	float wave = sin(11.0 * height - age * 4.0);
	float veil = 1.0 - smoothstep(0.1, 1.4, height);
	VERTEX.x += wave * (0.023 + veil * 0.054 + 0.36 * dissolve);
	VERTEX.z -= veil * (0.23 + 0.18 * wave);
	VERTEX.y += 0.12 + 0.072 * sin(age * 2.8) + 0.24 * dissolve;
}

void fragment() {
	float rim = pow(max(1.0 - abs(dot(NORMAL, VIEW)), 0.0), 2.3);
	float value = dot(COLOR.rgb, vec3(0.23, 0.51, 0.26));
	float glint = line(sin(height * 2.6 - age * 3.2 + UV2.x), 7.8);
	float appearing = smoothstep(0.7, 1.07, age) * 3.45;
	float vanishing = smoothstep(4.7, 5.05, age) * 3.45;
	float cutoff = min(appearing - height, height - vanishing);
	float haze = 0.66 + 0.34 * sin(age * 4.8 + height * 7.0);
	vec3 plum = mix(vec3(0.014, 0.002, 0.034), vec3(0.51, 0.171, 0.66), value * value);
	vec3 sheen = vec3(0.24, 0.153, 0.59) * (0.29 * glint + rim * haze);
	ALBEDO = plum + sheen + vec3(1.16, 0.32, 0.96) * (line(cutoff, 17.0) + 1.0 - step(0.1, COLOR.a));
	ALPHA = (0.83 + rim * 0.13) * smoothstep(0.0, 0.17, cutoff) * smoothstep(0.1, 1.48, height);
}
