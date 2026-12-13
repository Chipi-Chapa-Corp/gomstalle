shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 tint : source_color;
uniform bool steam;
uniform float pulse;
uniform float whirl;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float horizontal = UV.x * 2.0 - 1.0;
	float height = 1.0 - UV.y;
	float drift = height * 8.0 - TIME * 1.64;
	float veil = smoothstep(0.0, 0.21, height) * (1.0 - smoothstep(0.12, 1.0, height));
	if (steam) {
		horizontal -= whirl * 0.38 * (1.0 - height);
		drift -= pulse * 1.1 + whirl * 0.83;
		horizontal += (0.062 + height * 0.097) * sin(drift + 0.72 * sin(drift * 1.65 + horizontal));
		float swell = cos(horizontal * 10.1 + drift * 0.86);
		float curl = sin(horizontal * 7.3 - drift + 1.8 * swell) + 0.56 * sin(21.3 * horizontal + 2.6 * drift);
		float density = smoothstep(-1.3, 0.92, curl) + 0.68 * smoothstep(0.61, 1.32, curl);
		veil *= (1.0 - smoothstep(0.08, 0.81, abs(horizontal))) * (0.16 + 0.37 * density);
	} else {
		float beam = sin(horizontal * 21.3 + TIME + sin(9.0 * horizontal)) + sin(12.1 * horizontal - TIME * 0.71);
		float light = pow(0.5 + 0.25 * beam, 4.0);
		veil *= (1.0 - smoothstep(0.36, 0.99, abs(horizontal))) * (0.12 + light * 0.41);
	}
	ALBEDO = mix(tint.rgb, vec3(1.0), 0.15 + 0.21 * height);
	ALPHA = veil * (0.74 + 0.73 * pulse);
}
