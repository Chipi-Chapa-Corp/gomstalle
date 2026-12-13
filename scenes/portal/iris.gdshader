shader_type canvas_item;
render_mode unshaded;

uniform float closure;

void fragment() {
	vec2 point = (UV - vec2(0.5)) / SCREEN_PIXEL_SIZE;
	float radius = length(point) * 2.0 / length(1.0 / SCREEN_PIXEL_SIZE);
	float angle = atan(point.y, point.x);
	float edge = radius - mix(1.065, -0.07, closure);
	float motion = sin(PI * closure);
	float teeth = pow(max(0.0, cos(angle * 24.0 - 4.0 * closure)), 18.0);
	float thin = abs(edge - 0.021 - 0.006 * cos(angle * 8.0));
	float rim = exp(-abs(edge) * 190.0) + exp(-thin * 500.0) + teeth * exp(-abs(edge) * 48.0);
	vec3 ink = mix(vec3(0.011, 0.018, 0.047), vec3(0.05, 0.23, 0.24), motion * exp(-abs(edge) * 10.0));
	float falloff = smoothstep(0.28, 1.02, radius) * 0.63;
	COLOR = vec4(ink + vec3(1.0, 0.76, 0.36) * rim * motion, max(falloff, smoothstep(-0.027, 0.0, edge)));
}
