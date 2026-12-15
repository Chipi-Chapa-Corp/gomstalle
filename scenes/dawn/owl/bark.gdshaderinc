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

float split_grain(vec3 p, vec3 scale) {
	float f1 = fleck(p * scale);
	float f2 = fleck(p * scale * 2.15 + vec3(4.1, 1.7, 8.3));
	float f3 = fleck(p * scale * 4.35 + vec3(9.2, 3.4, 2.1));
	return f1 * 0.46 + f2 * 0.34 + f3 * 0.20;
}

vec3 bark(vec3 base, vec3 point, vec2 flow) {
	float limb = clamp(flow.x, 0.0, 1.0);
	float torn = clamp(flow.y, 0.0, 1.0);
	vec3 warp = vec3(
		fleck(point * 4.5),
		fleck(point * 3.9 + vec3(7.3, 1.9, 4.1)),
		fleck(point * 4.7 + vec3(13.7, 5.2, 2.8))
	) - 0.5;
	vec3 wp = point + warp * 0.024;

	vec2 rad = point.xz - vec2(-0.18, -0.055);
	float r_len = length(rad);
	float root_w = (1.0 - smoothstep(0.0, 0.42, point.y)) * smoothstep(0.14, 0.34, r_len);
	vec3 root_p = vec3(atan(rad.y, rad.x) * 0.42, r_len * 0.85 + point.y * 0.75, point.y * 1.4);

	float g_trunk = split_grain(wp, vec3(72.0, 4.8, 72.0));
	float g_root = split_grain(root_p + warp * 0.02, vec3(46.0, 5.5, 42.0));
	float g_branch = split_grain(wp, vec3(5.6, 68.0, 60.0));
	float g = mix(mix(g_trunk, g_root, root_w * 0.75), g_branch, limb);

	float crack = 1.0 - smoothstep(0.26, 0.44, g);
	float ridge = smoothstep(0.56, 0.80, g);
	float fine = fleck(point * vec3(165.0, 22.0, 165.0)) - 0.5;
	float micro = fleck(point * 220.0) - 0.5;

	vec3 crevice_col = base * vec3(0.24, 0.22, 0.32);
	vec3 ridge_col = base * (vec3(1.18, 1.12, 1.02) + 0.34 * ridge + 0.22 * fine + 0.10 * micro);
	vec3 outer = mix(ridge_col, crevice_col, crack * 0.86);

	float sole_mask = smoothstep(-0.095, -0.112, point.y);
	vec3 sole_col = base * (0.62 + 0.18 * (fleck(point * 42.0) - 0.5) + 0.08 * micro);
	outer = mix(outer, sole_col, sole_mask);

	float f_t = fleck(wp * vec3(145.0, 14.0, 145.0)) * 0.58 + fleck(wp * vec3(280.0, 30.0, 280.0)) * 0.42;
	float f_b = fleck(wp * vec3(14.0, 145.0, 130.0)) * 0.58 + fleck(wp * vec3(30.0, 280.0, 240.0)) * 0.42;
	float fib = mix(f_t, f_b, limb);
	float splinter = smoothstep(0.28, 0.74, fib);
	vec3 heart = base * (0.74 + 0.42 * splinter + 0.10 * micro);
	return mix(outer, heart, torn);
}

vec3 moss_shade(vec3 base, vec3 point) {
	float n1 = fleck(point * 72.0);
	float n2 = fleck(point * 175.0 + vec3(3.1, 7.4, 2.2));
	float n3 = fleck(point * 360.0 + vec3(11.3, 1.9, 6.7));
	float nap = n1 * 0.34 + n2 * 0.40 + n3 * 0.26;
	float pit = 1.0 - smoothstep(0.24, 0.50, nap);
	float tip = smoothstep(0.58, 0.84, nap);
	vec3 deep = base * vec3(0.32, 0.38, 0.26);
	vec3 tuft = base * (vec3(1.02, 1.08, 0.84) + 0.28 * tip);
	return mix(tuft, deep, pit * 0.84);
}

vec3 bracket_shade(vec3 base, vec3 point, vec2 uv) {
	float top_mask = smoothstep(-0.15, 0.15, uv.y);
	float rings = 0.5 + 0.5 * sin(uv.x * 26.0 + fleck(point * 36.0) * 3.2);
	float fine_top = fleck(point * 150.0) - 0.5;
	vec3 cap = base * (0.86 + 0.20 * rings + 0.10 * fine_top);
	float pores = fleck(point * 290.0) * 0.65 + fleck(point * 540.0) * 0.35;
	vec3 under = base * (0.84 + 0.26 * (pores - 0.5));
	return mix(under, cap, top_mask);
}
