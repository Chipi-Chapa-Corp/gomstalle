shader_type canvas_item;
render_mode unshaded;

float glint(vec2 offset, float phase) {
	float spark = pow(0.5 + 0.5 * sin(TIME * 2.2 + phase), 6.0);
	float halo = 1.0 - smoothstep(0.0, 22.0, length(offset));
	float rays = max(0.0, 1.0 - abs(offset.x * offset.y) * 0.08);
	return spark * halo * (0.32 + 0.65 * rays);
}

void fragment() {
	vec2 point = UV * vec2(500.0, 234.0);
	float flame = 0.52 + 0.13 * sin(TIME * 3.4) + 0.05 * sin(TIME * 7.3);
	float light = flame * (1.0 - smoothstep(0.0, 31.0, distance(point, vec2(249.0, 95.0))));
	light += glint(point - vec2(148.0, 44.0), 0.0);
	light += glint(point - vec2(354.0, 65.0), 2.1);
	light += glint(point - vec2(250.0, 210.0), 4.2);
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.81, 0.43), light * (1.0 - COLOR.a));
	COLOR.rgb += light * vec3(0.65, 0.38, 0.13);
	COLOR.a = max(COLOR.a, light);
}
