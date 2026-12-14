shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

#include "res://scenes/player/curses/spell.gdshaderinc"

varying flat vec4 voice;
varying float strength;

void vertex() {
	voice = INSTANCE_CUSTOM;
	float toll = age - 0.55;
	float swell = smoothstep(0.0, 0.44, age);
	float angle = UV.x * TAU;
	strength = swell;
	if (voice.x < 2.0) {
		float spiral = voice.x * PI + 6.4 * UV.x + age * 5.7;
		float radius = 1.36 - 0.97 * UV.x + 0.56 * sin(PI * UV.x) + 1.32 * max(toll, 0.0);
		float rise = 0.18 + (2.26 + 0.97 * swell) * UV.x + (UV.y - 0.5) * 0.96;
		VERTEX = vec3(radial(spiral) * radius, rise).xzy;
		strength *= 1.0 - smoothstep(0.02, 0.45, toll);
	} else if (voice.x < 5.0) {
		float echo = toll - (voice.x - 2.0) * 0.081;
		float wave = clamp(echo / 0.48, 0.0, 1.0);
		float radius = 0.68 + 5.32 * (1.0 - pow(1.0 - wave, 1.7));
		float ripple = sin(angle * 9.0 + age * 9.0) * 0.13 + sin(angle * 4.0 - age * 12.0) * 0.14;
		float center = 1.86 - 1.35 * wave + ripple + (voice.x - 3.0) * 0.17;
		VERTEX = vec3(radial(angle) * (radius - 0.58 * UV.y), center + (UV.y - 0.5) * 1.13).xzy;
		strength = smoothstep(0.0, 0.05, echo) * (1.0 - smoothstep(0.26, 0.56, echo));
	} else {
		float phase = (voice.x - 5.0) * TAU / 12.0;
		float travel = smoothstep(0.0, 0.64, toll);
		float reach = mix(2.55 - 1.06 * swell, 5.75, travel);
		float orbit = phase + 1.05 * swell + travel * 0.48;
		float high = 1.69 + 0.51 * cos(phase * 5.0) + 0.42 * sin(age * 5.3 + phase) + travel * voice.z;
		float along = 1.0 - UV.y;
		orbit -= along * along * 0.52;
		vec2 facing = radial(orbit);
		vec2 tangent = vec2(-facing.y, facing.x);
		float veil = along * (1.0 + travel * 2.45);
		vec2 center = facing * (reach - veil * 0.6) + tangent * (0.12 * sin(phase + age * 7.0 + 8.0 * UV.y) * along);
		VERTEX = vec3(center + tangent * ((UV.x - 0.5) * (0.88 + 0.48 * travel)), high + (UV.y - 0.7) * (2.18 + 0.5 * travel)).xzy;
		strength = smoothstep(0.05, 0.36, age) * (1.0 - smoothstep(0.34 + voice.w * 0.17, 0.95, toll));
	}
}

void fragment() {
	float toll = age - 0.55;
	float flash = line(toll, 11.0);
	vec3 aqua = vec3(0.024, 0.79, 0.59);
	vec3 ivory = vec3(0.93, 1.27, 0.91);
	if (voice.x < 2.0) {
		float pitch = UV.x * 33.0 - age * 18.0;
		float seam = UV.y - 0.5 + 0.13 * sin(pitch);
		float trill = line(seam, 34.0) + line(seam + 0.09 * cos(pitch * 1.71), 42.0);
		ALBEDO = aqua + ivory * (trill + flash);
		ALPHA = strength * bell_curve(UV.x) * (0.21 * trill + 0.24 * line(seam, 7.0));
	} else if (voice.x < 5.0) {
		float seam = UV.y - 0.48 + 0.04 * sin(UV.x * TAU * 14.0);
		float edge = line(seam, 41.0);
		float hum = pow(0.5 + 0.5 * sin(UV.x * TAU * 72.0), 5.0) * line(seam, 6.5);
		ALBEDO = mix(aqua, ivory, edge) * (1.0 + edge);
		ALPHA = strength * (0.49 * edge + 0.23 * line(seam, 7.0) + 0.3 * hum);
	} else {
		vec2 mask = (UV - vec2(0.5, 0.74)) * vec2(2.68, 5.15);
		float cranium = length(mask * vec2(1.0 + max(0.0, -mask.y) * 0.49, 1.0));
		float eye = length(vec2(abs(mask.x) - 0.34, mask.y - 0.02 - 0.39 * abs(mask.x)) * vec2(4.01, 4.67));
		float mouth = length((mask + vec2(0.0, 0.54)) * vec2(4.97, 3.0 - 0.61 * flash + 0.45 * sin(age * 27.0)));
		float nose = length((mask + vec2(0.0, 0.1)) * vec2(10.0, 7.9));
		float sockets = smoothstep(0.75, 1.1, min(nose, min(eye, mouth)));
		float face = (1.0 - smoothstep(0.46, 1.02, cranium)) * sockets;
		float brows = line(eye - 1.36, 5.1) * smoothstep(0.1, 0.33, mask.y);
		float halo = line(cranium - 0.96, 17.0);
		float tail = line(mask.x, 3.5) * smoothstep(0.0, 0.54, UV.y) * (1.0 - smoothstep(0.48, 0.73, UV.y));
		float wisps = 0.5 + 0.5 * sin(mask.x * 24.0 + UV.y * 6.0 - age * 6.8);
		ALBEDO = vec3(0.001, 0.014, 0.021) + aqua * (halo + 0.87 * tail + 1.6 * line(eye, 6.1));
		ALBEDO += ivory * (face * (0.58 + 0.44 * flash) + 0.52 * brows);
		ALPHA = strength * (0.91 * (1.0 - smoothstep(0.75, 1.18, cranium)) + tail * (0.34 + 0.53 * wisps));
	}
}
