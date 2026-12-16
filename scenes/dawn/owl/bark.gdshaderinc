vec3 owl_scatter(vec3 cell) {
	vec3 seed = fract(cell * vec3(0.1031, 0.11369, 0.13787));
	seed += dot(seed, seed.yxz + 31.71);
	return fract((seed.xxy + seed.yxx) * seed.zyx);
}

vec3 owl_facets(vec3 point) {
	vec3 cell = floor(point);
	vec3 offset = fract(point);
	vec3 rank = step(offset.yzx, offset);
	vec3 first = rank * (1.0 - rank.zxy);
	vec3 second = max(rank, 1.0 - rank.zxy);
	float high = max(offset.x, max(offset.y, offset.z));
	float low = min(offset.x, min(offset.y, offset.z));
	float middle = offset.x + offset.y + offset.z - high - low;
	return (1.0 - high) * owl_scatter(cell) + (high - middle) * owl_scatter(cell + first)
		+ (middle - low) * owl_scatter(cell + second) + low * owl_scatter(cell + 1.0);
}

vec4 owl_fracture(vec3 point) {
	vec3 cell = floor(point);
	vec3 offset = fract(point);
	vec3 closest = vec3(0.0);
	vec3 neighbor = vec3(0.0);
	vec2 distances = vec2(20.0);
	vec2 tones = vec2(0.0);
	for (int index = 0; index < 27; index++) {
		vec3 step_cell = vec3(float(index % 3), float((index / 3) % 3), float(index / 9)) - 1.0;
		vec3 seed = owl_scatter(cell + step_cell);
		vec3 direction = step_cell + 0.11 + 0.78 * seed - offset;
		float radius = dot(direction, direction);
		if (radius < distances.x) {
			neighbor = closest;
			closest = direction;
			distances = vec2(radius, distances.x);
			tones = vec2(seed.z, tones.x);
		} else if (radius < distances.y) {
			neighbor = direction;
			distances.y = radius;
			tones.y = seed.z;
		}
	}
	vec3 direction = closest - neighbor;
	float gap = 0.5 * (distances.y - distances.x) / max(length(direction), 1e-5);
	float exposure = dot(normalize(direction), vec3(-0.28, 0.93, -0.22));
	return vec4(gap, tones.x, abs(tones.y - tones.x), exposure);
}

vec3 owl_relief(vec3 point, vec3 smooth_normal, float cut, float angularity) {
	vec3 horizontal = dFdx(point);
	vec3 vertical = dFdy(point);
	vec3 plane = cross(horizontal, vertical);
	float area = length(plane);
	if (area < 1e-10) {
		return smooth_normal;
	}
	vec3 face = (plane / area) * sign(dot(plane, smooth_normal));
	vec3 base = normalize(mix(smooth_normal, face, angularity));
	float denom = dot(plane, base);
	if (abs(denom) < 1e-10) {
		return base;
	}
	vec3 slope = cross(dFdx(cut) * vertical - dFdy(cut) * horizontal, base) / denom;
	return normalize(base - slope * inversesqrt(1.0 + 0.28 * dot(slope, slope)));
}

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

vec3 bark_surface(vec3 base, vec3 point, vec2 flow, float detail, out float cut, out float ao) {
	float limb = clamp(flow.x, 0.0, 1.0);
	float torn = clamp(flow.y, 0.0, 1.0);
	vec3 stain = owl_facets(point * 4.2 + vec3(0.41, 1.1, 0.73));
	vec3 hide = owl_facets(point * 18.0 + stain * 0.85);
	vec3 tooth = mix(vec3(0.5), owl_facets(point * 120.0 + hide), detail);
	vec3 wp = point + (stain - 0.5) * 0.026;

	vec2 rad = point.xz - vec2(-0.18, -0.055);
	float r_len = length(rad);
	float root_w = (1.0 - smoothstep(0.0, 0.42, point.y)) * smoothstep(0.14, 0.34, r_len);
	vec3 root_p = vec3(atan(rad.y, rad.x) * 0.42, r_len * 0.85 + point.y * 0.75, point.y * 1.4);

	float g_trunk = split_grain(wp, vec3(68.0, 4.8, 68.0));
	float g_root = split_grain(root_p + (stain - 0.5) * 0.02, vec3(44.0, 5.5, 42.0));
	float g_branch = split_grain(wp, vec3(5.6, 66.0, 58.0));
	float g = mix(mix(g_trunk, g_root, root_w * 0.75), g_branch, limb);

	// Evaluate Voronoi bark plates separately for trunk & branch and blend outputs (NEVER blend domain coords -> ZERO collar chirp!)
	vec4 fl_t = owl_fracture(wp * vec3(19.0, 4.2, 19.0) + 0.36 * stain + 0.20 * hide);
	vec4 fl_b = owl_fracture(wp * vec3(4.5, 22.0, 20.0) + 0.36 * stain + 0.20 * hide);
	float gr_t = 1.0 - smoothstep(0.012, 0.088, fl_t.x);
	float gr_b = 1.0 - smoothstep(0.012, 0.088, fl_b.x);
	float lp_t = 1.0 - smoothstep(0.032, 0.14, abs(fl_t.x - 0.11));
	float lp_b = 1.0 - smoothstep(0.032, 0.14, abs(fl_b.x - 0.11));
	float groove = mix(gr_t, gr_b, limb);
	float lip = mix(lp_t, lp_b, limb);
	float fl_tone = mix(fl_t.y, fl_b.y, limb);

	float crack = max(1.0 - smoothstep(0.26, 0.44, g), groove * 0.85);
	float ridge = smoothstep(0.54, 0.80, g);
	float fine = (tooth.x - 0.5);

	vec3 crevice_col = base * vec3(0.22, 0.21, 0.29);
	vec3 ridge_col = base * (vec3(0.92, 0.89, 0.84) + 0.34 * fl_tone + 0.26 * lip + 0.24 * ridge + 0.18 * fine);
	vec3 outer = mix(ridge_col, crevice_col, crack * 0.86);

	float sole_mask = smoothstep(-0.095, -0.112, point.y);
	vec3 sole_col = base * (0.62 + 0.18 * (hide.x - 0.5) + 0.08 * fine);
	outer = mix(outer, sole_col, sole_mask);
	float bark_cut = (0.0055 * hide.x + 0.0042 * ridge + 0.0038 * lip - 0.0092 * crack + 0.0012 * fine) * (1.0 - sole_mask);

	float f_t = fleck(wp * vec3(145.0, 14.0, 145.0)) * 0.58 + fleck(wp * vec3(280.0, 30.0, 280.0)) * 0.42;
	float f_b = fleck(wp * vec3(14.0, 145.0, 130.0)) * 0.58 + fleck(wp * vec3(30.0, 280.0, 240.0)) * 0.42;
	float fib = mix(f_t, f_b, limb);
	float splinter = smoothstep(0.28, 0.74, fib);
	vec3 heart = base * (0.72 + 0.44 * splinter + 0.12 * fine);
	float heart_cut = 0.0038 * splinter + 0.0014 * fine;

	cut = mix(bark_cut, heart_cut, torn);
	ao = 1.0 - 0.42 * crack * (1.0 - torn) * (1.0 - sole_mask);
	return mix(outer, heart, torn);
}

vec3 moss_surface(vec3 base, vec3 point, float detail, out float cut, out float ao) {
	vec3 clump = owl_facets(point * 38.0);
	vec4 cushion = owl_fracture(point * 96.0 + clump * 0.55);
	vec3 nap = mix(vec3(0.5), owl_facets(point * 260.0 + clump * 1.6), detail);
	float tuft = smoothstep(0.18, 0.78, 0.45 * clump.z + 0.35 * cushion.y + 0.35 * nap.y);
	float crevice = max(1.0 - smoothstep(0.02, 0.16, cushion.x), 1.0 - smoothstep(0.22, 0.46, 0.55 * clump.x + 0.45 * nap.x));
	vec3 humus = base * vec3(0.22, 0.26, 0.18);
	vec3 crown = base * mix(vec3(0.76, 0.88, 0.64), vec3(1.24, 1.18, 0.62), tuft);
	cut = (0.0078 * tuft - 0.0052 * crevice + 0.0024 * (nap.z - 0.5)) * mix(0.45, 1.0, detail);
	ao = 1.0 - 0.48 * crevice;
	return mix(crown, humus, crevice * 0.82);
}

vec3 bracket_surface(vec3 base, vec3 point, vec2 uv, float detail, out float cut) {
	float top_mask = smoothstep(-0.15, 0.15, uv.y);
	vec3 grain = owl_facets(point * 48.0);
	vec3 fine = mix(vec3(0.5), owl_facets(point * 210.0), detail);
	float rings = 0.5 + 0.5 * sin(uv.x * 26.0 + grain.x * 3.6);
	vec3 cap = base * (0.82 + 0.24 * rings + 0.14 * (fine.x - 0.5));
	float pores = fleck(point * 290.0) * 0.65 + fleck(point * 540.0) * 0.35;
	vec3 under = base * (0.82 + 0.28 * (pores - 0.5));
	cut = mix(0.0018 * (pores - 0.5), 0.0028 * rings + 0.0010 * (fine.y - 0.5), top_mask);
	return mix(under, cap, top_mask);
}
