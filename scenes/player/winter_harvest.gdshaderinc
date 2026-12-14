float frost_surge(float clock, float strike) {
	float cycle = mod(clock, 5.7);
	float burst = smoothstep(2.42, 2.67, cycle) - smoothstep(3.21, 4.93, cycle);
	return mix(burst, 1.0, strike);
}

vec3 frost_light(vec3 rest, float clock, float surge, float glow) {
	float across = abs(rest.x);
	float slit = rest.y - 1.43 - 0.39 * across;
	float heart = exp(-12.0 * across);
	float sweep = exp(-29.0 * abs(across - 0.28 * surge));
	float halo = exp(-17.0 * abs(slit)) + 0.63 * heart;
	float height = abs(slit);
	float ridge = across - 0.092 - 0.34 * height + 0.018 * abs(fract(8.7 * height + rest.x + slit) * 2.0 - 1.0);
	float split = min(abs(ridge), abs(ridge + 0.83 * (height - 0.19 + 0.18 * rest.x)));
	float crack = 1.0 - smoothstep(0.001, 0.005 + fwidth(split), split);
	crack *= smoothstep(0.066, 0.14, height) * (1.0 - smoothstep(0.19, 0.48, height));
	float spread = smoothstep(height, height + 0.15, 0.64 * surge);
	float scintillation = 0.89 + 0.11 * sin(13.0 * clock + 64.0 * rest.y);
	vec3 frost = vec3(0.006, 0.19, 0.92) * halo * (0.064 + 0.39 * surge);
	frost += vec3(0.19, 1.38, 2.75) * (crack * spread + glow * (0.16 + 1.74 * sweep));
	return frost * scintillation;
}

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
		float phase = clock - 0.46 * abs(rest.x);
		float cycle = mod(phase, 5.7);
		float focus = smoothstep(0.86, 2.24, cycle) - smoothstep(2.44, 2.65, cycle);
		float surge = frost_surge(phase, strike);
		motion = mix(0.16 * sin(phase * 3.307) - 0.79 * focus, 1.0, surge);
		if (rest.y > 1.7) {
			motion *= 1.62;
		}
		position += controls.xyz * motion;
		return;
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
