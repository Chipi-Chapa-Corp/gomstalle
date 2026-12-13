void winter_harvest(inout vec3 position, vec3 rest, vec4 controls, int hunter, float clock, float strike, float stride) {
	if (all(equal(controls.xyz, vec3(0.0)))) {
		return;
	}
	float motion;
	if (rest.y < 0.75) {
		float wave = sin(2.9 * clock - 5.3 * rest.x + 3.1 * rest.y);
		float step_wave = sin(clock * 8.7 - 3.7 * rest.x);
		if (hunter == 2) {
			float lift = smoothstep(0.0, 0.41, stride);
			motion = mix(0.16 * wave, 0.82 + 0.1 * step_wave, lift);
		} else {
			motion = 0.59 * wave + stride * (0.28 + 0.4 * step_wave);
		}
	} else if (hunter == 2) {
		float phase = clock * 1.34 - 1.32 - rest.x * 0.91;
		float focus = smoothstep(0.14, 0.85, sin(phase));
		float release = smoothstep(0.60, 0.98, sin(phase - 1.49));
		motion = 0.12 * sin(phase * 2.0) - 0.78 * focus + 0.58 * release;
	} else if (rest.y > 1.76) {
		motion = 0.53 * sin(clock * 3.28 - 3.0 * rest.x - 1.73) + stride * 0.33 * sin(clock * 8.7);
	} else {
		float phase = clock * 1.64 - rest.x * 0.84;
		float sneer = smoothstep(0.1, 0.98, sin(phase));
		float snap = smoothstep(0.83, 1.0, sin(phase - 1.4));
		motion = -0.37 + 1.14 * sneer + 0.78 * snap + 0.17 * sin(phase * 2.0);
	}
	position += controls.xyz * mix(motion + 0.21 * stride, 1.0, strike);
}
