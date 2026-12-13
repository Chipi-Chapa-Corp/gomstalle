shader_type spatial;
render_mode unshaded, depth_draw_always;

varying float height;

void vertex() {
	height = VERTEX.y;
	float wake = 1.0 - smoothstep(0.25, 1.25, height);
	VERTEX.x += sin(TIME * 2.4 + height * 3.8) * 0.075 * wake;
	VERTEX.z -= 0.14 * wake;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.3);
	float glow = 0.5 + 0.5 * sin(TIME * 2.7 - height * 4.0);
	float light = max(0.0, dot(NORMAL, vec3(-0.4, 0.74, 0.54)));
	float dye = dot(COLOR.rgb, vec3(0.25, 0.5, 0.25));
	ALBEDO = mix(vec3(0.01, 0.07, 0.18), vec3(0.42, 0.93, 1.0), dye) * (0.55 + light);
	EMISSION = vec3(0.35, 0.91, 1.0) * (1.8 * rim + 0.14 * glow + 0.35 * dye);
	ALPHA = (0.62 + 0.28 * rim + 0.08 * glow) * smoothstep(0.17, 1.50, height);
}
