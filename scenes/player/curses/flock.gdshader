shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

#include "res://scenes/player/curses/trail.gdshaderinc"

varying flat vec4 plume;
varying float strength;
varying float sheen;

void vertex() {
	plume = INSTANCE_CUSTOM;
	float side = mod(plume.x, 2.0) * 2.0 - 1.0;
	float along = UV.y;
	float across = UV.x * 2.0 - 1.0;
	float flight = min(age, 0.45);
	float spread = smoothstep(0.0, 0.13, age);
	float beat = cos(13.0 * age - 1.6);
	vec3 heading = trace(flight) - trace(flight - 0.07);
	float yaw = atan(heading.x, heading.z + 0.0001);
	if (plume.x < 26.0) {
		float row = floor(plume.x * 0.5) / 12.0;
		float span = 1.06 + 0.87 * row;
		float reach = along * span * (0.25 + 0.75 * spread);
		float lift = beat * 0.37 + row * 0.88 - 0.36;
		float width = across * 0.164 * pow(bell_curve(along), 0.74);
		vec3 wing = vec3(side * (0.35 + reach), 1.37 + 0.31 * row + width + reach * lift, 0.02);
		wing.y += (0.36 + beat * 0.21) * sin(PI * along) - abs(width) * 0.41;
		wing.z -= (1.75 - row * 1.39) * along + width + 0.33 * row;
		wing.xz = turn(-yaw) * wing.xz;
		VERTEX = trace(flight - 0.042 * along) + wing;
		strength = spread * (1.0 - smoothstep(0.31 + row * 0.08, 0.6, age));
		sheen = row * 0.67 + 0.22 * beat;
	} else if (plume.x < 36.0) {
		float phase = plume.y * TAU;
		float wingbeat = sin(20.0 * age + phase);
		float wing = abs(across);
		float trailing = 0.09 + pow(1.0 - wing, 8.0) * 0.29 + 0.048 * cos(wing * 25.0);
		vec3 bird = vec3(across * 0.58, wingbeat * wing * 0.49 + 0.12 * sin(wing * PI), 0.26 - wing * wing * 0.46 - along * trailing);
		bird.z -= 0.12 * along - 0.14 * pow(1.0 - wing, 16.0);
		bird.x += side * (0.71 + plume.z * 1.34 + 1.7 * age);
		bird.y += 1.18 + plume.w * 1.19 + 0.28 * sin(phase + age * 8.1) + age * 0.74;
		bird.xz = turn(-yaw) * bird.xz;
		VERTEX = trace(flight - plume.y * 0.23) + bird * spread;
		strength = spread * (1.0 - smoothstep(0.35 + plume.w * 0.21, 0.84, age));
		sheen = wing;
	} else {
		float birth = plume.z * 0.44;
		float drift = clamp((age - birth) / (0.56 + 0.53 * plume.y), 0.0, 1.0);
		float twist = plume.w * TAU + drift * 7.7;
		float width = across * (0.039 + 0.061 * plume.z) * pow(bell_curve(along), 0.8);
		vec3 quill = vec3(width, (along - 0.5) * (0.26 + 0.49 * plume.w), 0.12 * along * along);
		quill.xz = turn(twist) * quill.xz;
		quill.xy = turn(side * (drift * 4.7 + plume.y * 5.3)) * quill.xy;
		quill.x += side * (0.48 + 1.8 * drift * plume.w + 0.18 * sin(twist));
		quill.y += 0.75 + plume.y * 1.1 + (0.49 + 1.3 * plume.w) * sin(drift * PI) - drift * drift * 1.34;
		quill.z += 0.31 - 1.74 * drift;
		VERTEX = trace(birth) + quill;
		strength = smoothstep(0.0, 0.08, drift) * (1.0 - smoothstep(0.49, 1.0, drift));
		sheen = 0.5 + 0.49 * sin(twist);
	}
}

void fragment() {
	vec3 mint = vec3(0.13, 1.69, 0.98);
	vec3 night = vec3(0.001, 0.002, 0.006);
	float across = abs(UV.x * 2.0 - 1.0);
	if (plume.x >= 26.0 && plume.x < 36.0) {
		float contour = line(UV.y, 13.0);
		ALBEDO = night + mint * (0.003 * sheen + 0.43 * contour);
		ALPHA = strength;
	} else {
		float barbs = UV.y * 15.0 - across * 1.85 - plume.z;
		float ridge = line(across, 23.0);
		float split = smoothstep(0.74, 0.96, fract(barbs)) * smoothstep(0.28, 1.0, across);
		float gleam = line(UV.y - 0.37 - sheen * 0.56, 13.0);
		float green = 1.0 - smoothstep(0.11, 0.39, age);
		vec3 ink = mix(night, vec3(0.006, 0.013, 0.024), (0.5 + 0.5 * sheen) * fract(barbs));
		float trim = line(1.0 - across, 23.0);
		ALBEDO = ink + mint * (0.014 * gleam + 0.053 * ridge + (0.076 + 0.37 * green) * trim);
		ALBEDO += mint * green * (line(UV.y, 6.0) + 0.16 * ridge);
		ALPHA = strength * (1.0 - split);
	}
}
