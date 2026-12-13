shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled;

uniform vec4 tint : source_color;
uniform bool primed;
uniform float progress;
uniform float cursor;
uniform bool timing;
uniform bool missed;
uniform float pulse;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

vec4 gauge(vec2 uv) {
	vec2 centered = abs(uv - 0.5);
	centered.y *= 2.76;
	float edge = max(centered.y, (centered.x - 0.445) * 9.3 + centered.y * 0.48);
	float horizontal = (uv.x - 0.051) / 0.898;
	vec3 face = vec3(0.023, 0.031, 0.04);
	if (timing) {
		float window = 1.0 - step(0.183, abs(horizontal - 0.5));
		face = mix(face, tint.rgb * 1.3, window);
		float diamond = abs(horizontal - cursor) * 7.72 + centered.y;
		face = mix(face, vec3(0.018), 1.0 - smoothstep(0.31, 0.39, diamond));
		face = mix(face, vec3(1.65), 1.0 - smoothstep(0.22, 0.29, diamond));
		if (missed) {
			face = mix(face, vec3(0.92, 0.07, 0.03), pulse * 0.81);
		}
	} else {
		face = mix(face, tint.rgb * (1.04 - (uv.y - 0.5) * 2.8), step(horizontal, progress));
	}
	face = mix(face, vec3(0.01, 0.012, 0.017), smoothstep(0.244, 0.307, edge));
	face = mix(face, vec3(0.38, 0.278, 0.168), smoothstep(0.3, 0.361, edge));
	face = mix(face, vec3(0.009, 0.012, 0.02), smoothstep(0.381, 0.45, edge));
	return vec4(face, 1.0 - smoothstep(0.425, 0.51, edge));
}

void fragment() {
	vec2 point = (UV - 0.5) * vec2(3.357, 1.0);
	float distance_to_center = length(point);
	float arc = smoothstep(-0.88, 0.99, sin(atan(point.y, point.x) - TIME * 1.94));
	float rim = 1.0 - smoothstep(0.025, 0.054, abs(distance_to_center - 0.399));
	vec3 enamel = vec3(0.009, 0.016, 0.028) + tint.rgb * (0.029 + rim * (0.57 + 0.83 * arc));
	vec4 paint = primed ? gauge(UV) : vec4(enamel, 1.0 - smoothstep(0.439, 0.485, distance_to_center));
	ALBEDO = paint.rgb;
	ALPHA = paint.a;
}
