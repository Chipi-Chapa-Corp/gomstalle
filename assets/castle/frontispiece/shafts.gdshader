shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled;

void fragment() {
	float projection = UV.x * 1.68 + UV.y;
	float width = mix(0.021, 0.09, UV.y);
	float rays = 0.0;
	for (int index = 0; index < 3; index++) {
		float axis = 1.34 + float(index) * 0.17;
		float offset = abs(axis - projection);
		rays += 0.5 * exp(-offset * 6.0) + 0.7 * exp(-offset * offset / (width * width));
	}
	float haze = (1.0 - smoothstep(0.2, 1.0, UV.y)) * smoothstep(0.0, 0.25, UV.x) * (1.0 - smoothstep(0.82, 1.0, UV.x));
	ALBEDO = vec3(0.026, 0.057, 0.124);
	ALPHA = rays * haze * smoothstep(0.0, 0.121, UV.y);
}
