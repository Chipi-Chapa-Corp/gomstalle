shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

instance uniform vec3 palm;
instance uniform float draw;

void vertex() {
	vec3 start = MODELVIEW_MATRIX[3].xyz;
	vec3 end = (VIEW_MATRIX * vec4(palm, 1.0)).xyz;
	vec3 lift = VIEW_MATRIX[1].xyz * 0.52;
	float along = UV.x;
	vec3 tangent = end - start + lift * (PI * cos(PI * along));
	vec2 across = normalize(vec2(tangent.y, -tangent.x) + 0.0001);
	VERTEX = mix(start, end, along) + lift * sin(PI * along);
	VERTEX.xy += across * (UV.y - 0.5) * (0.34 + 0.27 * sin(PI * along));
}

void fragment() {
	float along = UV.x;
	float across = UV.y - 0.5;
	float twist = along * 15.0 - TIME * 11.0;
	float width = 0.22 * sin(PI * along);
	float spiral = abs(across - width * cos(twist));
	float thread = abs(across + width * sin(twist * 1.24));
	float bead = length(vec2(thread, fract(9.0 * along - TIME * 7.0) - 0.5));
	vec3 silk = vec3(0.05, 2.1, 1.29) * (exp(-spiral * 39.0) + 0.38 * exp(-abs(across) * 7.0));
	silk += vec3(3.5, 1.73, 0.34) * (0.78 * exp(-thread * 42.0) + exp(-bead * 10.0));
	ALBEDO = silk;
	ALPHA = smoothstep(0.0, 0.19, draw) * (1.0 - smoothstep(0.85, 1.0, draw));
}
