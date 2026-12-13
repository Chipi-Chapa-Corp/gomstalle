uniform sampler2D trodden : hint_default_black, filter_linear, repeat_disable;
const vec2 FIELD = vec2(21.0, 16.0);

vec4 trail_at(vec2 point) {
	vec2 texel = point / vec2(48.0, 40.0) + vec2(0.5);
	vec4 footprint = textureLod(trodden, texel, 0.0);
	float press = smoothstep(0.028, 0.95, footprint.b);
	return vec4(footprint.rg * 2.0 - 1.0, press, min(footprint.a, 4.0 * press));
}

vec2 soil_pressure(vec4 imprint) {
	float bed = smoothstep(0.09, 0.92, imprint.a);
	float lip = smoothstep(0.26, 0.95, imprint.z) * (1.0 - smoothstep(0.06, 0.59, imprint.a));
	return vec2(bed, lip);
}

float surface_height(vec2 point, vec2 pressure, sampler2D pattern) {
	vec2 margin = FIELD - abs(point);
	float strength = smoothstep(0.0, 0.44, min(margin.x, margin.y));
	float swell = textureLod(pattern, point * 0.217, 1.0).r;
	float clods = textureLod(pattern, point * 0.692 + swell * 0.031, 2.45).r;
	float loose = 0.072 * (swell - 0.5) + 0.034 * smoothstep(0.39, 0.78, clods);
	float packed = -0.084 + 0.013 * (swell - 0.5);
	return strength * (mix(loose, packed, pressure.x) + pressure.y * (0.024 + 0.046 * clods));
}
