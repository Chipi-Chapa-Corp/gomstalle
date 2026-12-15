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

vec3 bark(vec3 base, vec3 point, vec2 flow) {
	float limb = clamp(flow.x, 0.0, 1.0);
	float torn = clamp(flow.y, 0.0, 1.0);
	vec3 warp = vec3(
		fleck(point * 3.1),
		fleck(point * 2.9 + vec3(7.3, 1.9, 4.1)),
		fleck(point * 3.3 + vec3(13.7, 5.2, 2.8))
	) - 0.5;
	vec3 pt = (point + warp * 0.075) * vec3(28.0, 5.2, 28.0);
	vec3 pb = (point + warp * 0.055) * vec3(5.8, 28.0, 24.0);
	float g_t = fleck(pt);
	float g_b = fleck(pb);
	float c_t = fleck(pt * 2.7 + vec3(4.1, 1.7, 8.3));
	float c_b = fleck(pb * 2.7 + vec3(4.1, 1.7, 8.3));
	float grain = mix(g_t, g_b, limb);
	float chips = mix(c_t, c_b, limb);
	float split = smoothstep(0.66, 0.78, grain * 0.76 + chips * 0.24);
	float fine = fleck(point * 66.0);
	vec3 outer = base * (0.76 + 0.30 * grain + 0.18 * chips + 0.09 * fine - 0.50 * split);

	float fib_t = fleck((point + warp * 0.03) * vec3(62.0, 11.0, 62.0));
	float fib_b = fleck((point + warp * 0.03) * vec3(11.0, 62.0, 54.0));
	float fib = mix(fib_t, fib_b, limb);
	float ring = 0.5 + 0.5 * sin(length(point.xz * 48.0) + fleck(point * 12.0) * 2.6);
	vec3 heart = base * (0.86 + 0.22 * fib + 0.07 * ring);
	return mix(outer, heart, torn);
}
