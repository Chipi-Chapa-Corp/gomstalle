float sap(vec3 p) {
	vec3 a = fract(p * vec3(0.1031, 0.11369, 0.13787));
	a += dot(a, a.yzx + 19.19);
	return fract((a.x + a.y) * a.z);
}

float fleck(vec3 p) {
	vec3 cell = floor(p);
	vec3 t = smoothstep(vec3(0.0), vec3(1.0), fract(p));
	vec3 x = vec3(1,0,0);
	vec3 y = x.zxy;
	vec3 z = x.yzx;
	return mix(mix(mix(sap(cell), sap(cell+x), t.x), mix(sap(cell+y), sap(cell+x+y), t.x), t.y),
		mix(mix(sap(cell+z), sap(cell+z+x), t.x), mix(sap(cell+z+y), sap(cell+x+y+z), t.x), t.y), t.z);
}

vec3 bark(vec3 base, vec3 point, vec2 flow) {
	float run = point.y + point.x * 0.41;
	float twist = fleck(vec3(flow * 6.0, run * 5.0));
	vec3 fiber = vec3(flow * 43.0 + twist * 2.1, run * 5.0);
	float grain = fleck(fiber);
	float split = smoothstep(0.69, 0.79, grain);
	float chips = fleck(fiber * 3.7);
	float flecks = fleck(point * 84.0);
	float growth = fleck(point * 10.0) + flecks * 0.35;
	vec3 wood = base * (0.53 + 0.51 * grain + 0.41 * chips + 0.20 * flecks - 0.91 * split);
	return mix(wood, vec3(0.24, 0.21, 0.115) * flecks, 0.64 * smoothstep(0.94, 1.07, growth));
}
