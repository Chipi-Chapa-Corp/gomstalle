shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	float puff = smoothstep(1.0, 0.1, length(point)) * (0.75 + 0.25 * sin(point.x * 5.0 + point.y * 7.0));
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * puff;
}
