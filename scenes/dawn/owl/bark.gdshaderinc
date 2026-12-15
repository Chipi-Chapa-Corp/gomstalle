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

float bark_pattern(vec3 p, vec3 scale) {
	float f1 = fleck(p * scale);
	float f2 = fleck(p * scale * 2.2 + vec3(4.1, 1.7, 8.3));
	float f3 = fleck(p * scale * 4.5 + vec3(9.2, 3.4, 2.1));
	float crack1 = 1.0 - smoothstep(0.0, 0.13, abs(f1 - 0.5));
	float crack2 = 1.0 - smoothstep(0.0, 0.16, abs(f2 - 0.5));
	return 0.90 + 0.18 * (f1 - 0.5) + 0.22 * (f2 - 0.5) + 0.16 * (f3 - 0.5) - 0.34 * crack1 - 0.18 * crack2;
}

vec3 bark(vec3 base, vec3 point, vec2 flow) {
	float limb = clamp(flow.x, 0.0, 1.0);
	float torn = clamp(flow.y, 0.0, 1.0);
	vec3 warp = vec3(
		fleck(point * 3.8),
		fleck(point * 3.4 + vec3(7.3, 1.9, 4.1)),
		fleck(point * 3.9 + vec3(13.7, 5.2, 2.8))
	) - 0.5;
	vec3 wp = point + warp * 0.045;
	float bt = bark_pattern(wp, vec3(38.0, 4.4, 38.0));
	float bb = bark_pattern(wp, vec3(5.2, 38.0, 34.0));
	float fine = fleck(point * 128.0) - 0.5;
	vec3 outer = base * clamp(mix(bt, bb, limb) + 0.14 * fine, 0.28, 1.35);

	float ft = fleck(wp * vec3(115.0, 13.0, 115.0));
	float fb = fleck(wp * vec3(13.0, 115.0, 96.0));
	float fib = mix(ft, fb, limb);
	float ridge = 1.0 - smoothstep(0.0, 0.15, abs(fib - 0.5));
	vec3 heart = base * (0.88 + 0.26 * (fib - 0.5) - 0.12 * ridge + 0.08 * fine);
	return mix(outer, heart, torn);
}
