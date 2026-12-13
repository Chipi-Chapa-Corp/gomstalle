shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

instance uniform float progress;

void vertex() {
	float head = smoothstep(0.03, 0.79, progress);
	float along = UV.x * head;
	float angle = mix(1.23, -1.49, along);
	float taper = pow(max(0.0, sin(PI * UV.x)), 0.58);
	float radius = 1.63 + (UV.y - 0.58) * taper * 0.83 + 0.08 * along;
	VERTEX = vec3(sin(angle) * radius - 0.36, 0.15 - along * 0.24, cos(angle) * radius + 0.06);
}

void fragment() {
	float radial = UV.y - 0.68;
	float core = exp(-radial * radial * 295.0);
	float glow = exp(-radial * radial * 39.0);
	float wake = exp(-abs(UV.y - 0.35 - UV.x * 0.17) * 32.0);
	float spark = exp(-abs(UV.y - 0.86 + UV.x * 0.11) * 78.0);
	float life = smoothstep(0.0, 0.23, progress) * (1.0 - smoothstep(0.64, 1.0, progress));
	float tail = smoothstep(progress * 1.1 - 0.83, progress * 1.1 - 0.31, UV.x);
	vec3 amber = mix(vec3(1.0, 0.034, 0.007), vec3(1.0, 0.43, 0.11), core * UV.x);
	ALBEDO = amber * (core * 2.1 + glow * 0.75 + wake * 0.58 + spark * 0.9);
	ALPHA = life * tail * smoothstep(0.0, 0.18, UV.x) * (1.0 - smoothstep(0.92, 1.0, UV.x));
}
