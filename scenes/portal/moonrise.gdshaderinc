vec2 turn(vec2 point, float angle) {
	vec2 axis = vec2(cos(angle), sin(angle));
	return mat2(axis, vec2(-axis.y, axis.x)) * point;
}

vec3 veil(vec2 center, vec2 sweep) {
	float edge = max(0.0, min(-sweep.x - 0.23, center.y - 0.267));
	vec2 phase = center * vec2(0.53, 0.25) - vec2(0.03, 0.23) * clock;
	float drift = textureLod(vapor, phase, 0.0).r;
	float wisp = textureLod(vapor, phase * 1.92 + vec2(0.41 * drift, 0.18 * clock), 0.0).r;
	float width = edge - 0.29 * drift * (0.44 + wisp);
	float silk = 1.0 - smoothstep(0.0, 0.024, abs(width));
	float light = exp(-7.9 * edge) * (0.31 + 0.51 * wisp);
	return JADE * light + PEARL * (0.18 * silk + 0.45 * exp(-38.0 * edge));
}

vec3 shallows(vec2 ground, vec2 screen) {
	float radius = length(ground);
	vec2 whirl = turn(ground, 0.66 * radius + clock * 0.49);
	float mist = textureLod(vapor, whirl * 0.35 - clock * 0.031, 0.0).r;
	float glint = pow(max(0.0, sin(22.0 * radius + 7.0 * mist + 3.4 * clock)), 5.0);
	float reflection = exp(-5.0 * abs(ground.x + 0.55 * (mist - 0.5)));
	float depth = abs(ground.y);
	vec2 ripple = vec2((mist - 0.5) * 0.18, -0.15 - 0.061 * glint) * depth;
	vec3 bridge = textureLod(destination, screen + ripple, 0.0).rgb;
	float spill = smoothstep(0.64, 1.03, clock) * exp(-depth * 2.9);
	vec3 water = vec3(0.002, 0.009, 0.023) + JADE * mist * (0.053 + 0.18 * glint);
	water += PEARL * reflection * (0.063 + 0.77 * glint) * mist;
	return water + spill * (bridge * PEARL + JADE * 0.46 + PEARL * exp(-depth * 19.0) * 0.32);
}
