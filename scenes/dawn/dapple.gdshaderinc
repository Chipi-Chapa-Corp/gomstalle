float drift(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.x + seed.y) * seed.z);
}

float bank(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(
		mix(drift(cell), drift(cell + vec2(1.0, 0.0)), blend.x),
		mix(drift(cell + vec2(0.0, 1.0)), drift(cell + 1.0), blend.x),
		blend.y
	);
}

float opening(vec2 column) {
	float canopy = bank(column * 0.41 + 6.7);
	float boughs = bank(column * 1.24 + 0.58 * canopy);
	return 0.68 * canopy + 0.32 * boughs;
}
