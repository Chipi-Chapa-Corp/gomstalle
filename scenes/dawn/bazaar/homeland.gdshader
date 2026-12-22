shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, specular_disabled;

uniform float strength : hint_range(0.0, 1.0) = 0.0;

varying vec3 gaze;

void vertex() {
	gaze = VERTEX - (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float ridge(float x, float scale, float seed) {
	return 0.5 * sin(x * scale + seed) + 0.27 * sin(x * scale * 2.3 + seed * 1.7) + 0.12 * sin(x * scale * 5.1 + seed);
}

float cottage(vec2 at, float size, out float pane) {
	at /= size;
	float wall = step(abs(at.x), 0.5) * step(0.0, at.y) * step(at.y, 0.7);
	float roof = step(0.6, at.y) * step(abs(at.x), 0.78 * (1.5 - at.y));
	pane = step(length(at - vec2(0.0, 0.36)), 0.17);
	return max(wall, roof);
}

void fragment() {
	vec2 slant = gaze.xy / max(-gaze.z, 0.2);
	vec2 at = (UV - 0.5) * vec2(2.6, -2.6);
	vec2 far = at + slant * 2.6;
	vec2 middle = at + slant * 1.4;
	vec2 near = at + slant * 0.6;
	vec3 sky = mix(vec3(0.95, 0.4, 0.09), vec3(0.5, 0.13, 0.2), smoothstep(-0.1, 1.2, far.y));
	float disc = length(far - vec2(0.0, 0.25));
	sky += vec3(1.0, 0.66, 0.24) * exp(-disc * 3.2);
	float turn = atan(far.x, far.y - 0.25);
	sky += vec3(0.5, 0.26, 0.08) * smoothstep(0.1, 0.9, sin(turn * 14.0 + TIME * 0.12)) * exp(-disc * 0.9);
	sky = mix(sky, vec3(3.0, 2.3, 1.2), smoothstep(0.36, 0.33, disc));
	vec3 tone = sky;
	tone = mix(tone, vec3(0.5, 0.13, 0.07), step(far.y, -0.02 + 0.14 * ridge(far.x, 1.6, 2.0)));
	float hill = -0.34 + 0.12 * ridge(middle.x, 1.4, 5.2);
	float pane;
	for (int index = -2; index < 3; index++) {
		float spot = float(index) * 0.58 + 0.21 + 0.2 * sin(float(index) * 4.3);
		float ground = -0.36 + 0.12 * ridge(spot, 1.4, 5.2);
		float house = cottage(middle - vec2(spot, ground), 0.3 + 0.12 * sin(float(index) * 2.7 + 0.6), pane);
		tone = mix(tone, mix(vec3(0.13, 0.03, 0.035), vec3(3.0, 1.5, 0.4), pane), house);
	}
	tone = mix(tone, vec3(0.2, 0.06, 0.025), step(middle.y, hill));
	tone = mix(tone, vec3(0.075, 0.025, 0.015), step(near.y, -0.8 + 0.12 * ridge(near.x, 2.1, 0.7)));
	ALBEDO = tone * mix(0.02, 1.0, strength);
}
