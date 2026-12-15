float sap(vec3 p) {
	vec3 a = fract(p * vec3(0.1031, 0.11369, 0.13787));
	a += dot(a, a.yzx + 19.19);
	return fract((a.x + a.y) * a.z);
}

float fleck(vec3 p) {
	vec3 cell = floor(p);
	vec3 t = smoothstep(vec3(0.0), vec3(1.0), fract(p));
	vec3 x = vec3(1.0, 0.0, 0.0);
	vec3 y = x.zxy;
	vec3 z = x.yzx;
	return mix(
		mix(mix(sap(cell), sap(cell + x), t.x), mix(sap(cell + y), sap(cell + x + y), t.x), t.y),
		mix(mix(sap(cell + z), sap(cell + z + x), t.x), mix(sap(cell + z + y), sap(cell + x + y + z), t.x), t.y),
		t.z
	);
}

float fiber_fbm(vec3 p, vec3 scale) {
	float f1 = fleck(p * scale);
	float f2 = fleck(p * scale * 2.15 + vec3(4.1, 1.7, 8.3));
	float f3 = fleck(p * scale * 4.4 + vec3(9.2, 3.4, 2.1));
	float v = f1 * 0.48 + f2 * 0.34 + f3 * 0.18;
	float fissure = smoothstep(0.26, 0.42, v);
	float plate = smoothstep(0.55, 0.82, v);
	return 0.62 + 0.36 * fissure + 0.18 * plate;
}

vec3 bark(vec3 base, vec3 point, vec2 flow) {
	float limb = clamp(flow.x, 0.0, 1.0);
	float torn = clamp(flow.y, 0.0, 1.0);
	vec3 warp = vec3(
		fleck(point * 4.2),
		fleck(point * 3.8 + vec3(7.3, 1.9, 4.1)),
		fleck(point * 4.4 + vec3(13.7, 5.2, 2.8))
	) - 0.5;
	vec3 wp = point + warp * 0.032;

	float bt = fiber_fbm(wp, vec3(44.0, 5.5, 44.0));
	float bb = fiber_fbm(wp, vec3(6.2, 44.0, 38.0));
	float fine = fleck(point * 135.0) - 0.5;
	float bark_val = mix(bt, bb, limb) + 0.12 * fine;

	float sole_mask = smoothstep(-0.095, -0.112, point.y);
	float sole_val = 0.78 + 0.16 * (fleck(point * 38.0) - 0.5) + 0.10 * fine;
	vec3 outer = base * clamp(mix(bark_val, sole_val, sole_mask), 0.34, 1.28);

	float ft = fleck(wp * vec3(120.0, 14.0, 120.0)) * 0.6 + fleck(wp * vec3(220.0, 28.0, 220.0)) * 0.4;
	float fb = fleck(wp * vec3(14.0, 120.0, 105.0)) * 0.6 + fleck(wp * vec3(28.0, 220.0, 190.0)) * 0.4;
	float fib = mix(ft, fb, limb);
	vec3 heart = base * (0.86 + 0.28 * (fib - 0.5) + 0.08 * fine);
	return mix(outer, heart, torn);
}
