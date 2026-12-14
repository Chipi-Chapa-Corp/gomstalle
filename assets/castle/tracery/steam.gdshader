shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;

varying float wispy;
varying vec2 drift;

void vertex() {
	float phase = fract(dot(VERTEX, vec3(19.21, 33.13, 11.29)));
	float age = fract(TIME * (0.193 + phase * 0.086) + phase);
	wispy = sin(age * PI);
	drift = vec2(0.86 * phase + TIME * 0.29, age + phase);
	vec2 corner = UV * 2.0 - 1.0;
	vec4 point = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	point.xy += vec2(sin(TIME + phase * 17.0 + age) * 0.29 * age, 1.43 * age);
	point.xy += corner * (0.13 + age * 0.64);
	POSITION = PROJECTION_MATRIX * point;
}

void fragment() {
	vec2 offset = UV * 2.0 - 1.0;
	float swirl = sin(offset.y * 6.0 + drift.x * 6.0) * sin(offset.x * 8.0 + drift.y * 7.0);
	float opacity = 1.0 - smoothstep(0.04, 0.94, dot(offset, offset) + 0.124 * swirl);
	ALBEDO = COLOR.rgb;
	ALPHA = 0.117 * wispy * opacity;
}
