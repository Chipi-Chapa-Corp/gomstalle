shader_type spatial;

float brush(vec2 point) {
	vec3 seed = fract(point.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.x + seed.y) * seed.z);
}

float oak(vec2 point) {
	vec2 knot = fract(point * vec2(3.0, 1.2)) - 0.5;
	float curl = exp(-24.0 * dot(knot, knot));
	float course = point.x * 17.0 + 0.25 * sin(point.y * 6.0 + point.x * 12.0);
	float rings = course + 1.8 * curl * sin(7.5 * knot.x) + 0.08 * sin(course * 8.0 + point.y * 14.0);
	float stroke = fract(rings);
	float furrow = smoothstep(0.60, 0.95, stroke) - smoothstep(0.95, 1.0, stroke);
	float splinter = brush(floor(vec2(rings * 5.0, point.y * 6.0)));
	float detail = 1.0 - smoothstep(0.25, 0.85, fwidth(course));
	return 0.94 + 0.12 * sin(rings * 2.4) - 0.47 * curl
		+ detail * (0.30 * splinter + 0.15 * (1.0 - smoothstep(0.0, 0.2, stroke)) - 0.49 * furrow);
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fleck = brush(floor(vec2(world.x + world.y * 0.77, world.z + world.y) * 55.0));
	bool timber = UV.x > 2.0;
	float metal = timber ? 0.0 : UV.x;
	float glow = timber ? 0.0 : UV.y;
	vec3 pigment = COLOR.rgb * (0.92 + 0.16 * fleck);
	if (timber) {
		pigment *= oak(UV);
	}
	pigment *= mix(0.48, 1.0, smoothstep(0.04, 0.53, world.y));
	ALBEDO = pigment;
	ROUGHNESS = 0.82 - metal * 0.56 - 0.095 * fleck;
	METALLIC = metal * 0.7;
	EMISSION = pigment * (0.085 + metal * 0.19 + glow);
}
