vec2 ink_seed(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.xx + seed.yz) * seed.zy);
}

float ink_wash(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(
		mix(ink_seed(cell).x, ink_seed(cell + vec2(1.0, 0.0)).x, blend.x),
		mix(ink_seed(cell + vec2(0.0, 1.0)).x, ink_seed(cell + vec2(1.0)).x, blend.x), blend.y);
}

float ink_grain(vec2 point) {
	float pixel = max(length(dFdx(point)), length(dFdy(point)));
	float total = 0.0;
	float share = 0.5;
	for (int octave = 0; octave < 5; octave++) {
		total += (ink_wash(point) - 0.5) * share * (1.0 - smoothstep(0.35, 0.9, pixel));
		point = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * point + 7.3;
		pixel *= 2.0;
		share *= 0.62;
	}
	return total;
}

float ink_edge(float distance_inside) {
	float pixel = max(fwidth(distance_inside), 0.00001);
	return smoothstep(-0.7 * pixel, 0.7 * pixel, distance_inside);
}

float ink_strokes(float across, float along, float width, float reach) {
	float column = floor(across);
	vec2 seed = ink_seed(vec2(column, 11.0));
	float taper = 1.0 - along / (reach * (0.35 + 0.65 * seed.x));
	float inside = width * clamp(taper, 0.0, 1.0) * (0.6 + 0.4 * seed.y) - abs(across - column - 0.5 - 0.22 * (seed.y - 0.5));
	float pixel = max(fwidth(across), 0.00001);
	return smoothstep(-0.7 * pixel, 0.7 * pixel, inside) * step(0.0, taper) * (1.0 - smoothstep(0.25, 0.7, pixel));
}

vec3 ink_spots(vec2 point, float share) {
	vec2 cell = floor(point);
	float nearest = -1.0;
	vec2 owner = vec2(0.0);
	for (int row = -1; row <= 1; row++) {
		for (int column = -1; column <= 1; column++) {
			vec2 home = cell + vec2(float(column), float(row));
			vec2 seed = ink_seed(home);
			float size = step(1.0 - share, seed.y) * (0.1 + 0.24 * fract(seed.y * 17.0));
			float inside = size - length(point - home - 0.25 - 0.5 * seed);
			if (size > 0.0 && inside > nearest) {
				nearest = inside;
				owner = seed;
			}
		}
	}
	return vec3(nearest, owner);
}
