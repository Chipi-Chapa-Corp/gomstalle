shader_type canvas_item;

void fragment() {
	float apron = smoothstep(0.61, 0.81, UV.y);
	float header = (1.0 - smoothstep(0.0, 0.19, UV.y)) * smoothstep(0.04, 0.37, abs(UV.x - 0.5));
	float corners = smoothstep(0.37, 0.69, length(UV - 0.5));
	vec3 velvet = mix(vec3(0.029, 0.037, 0.075), vec3(0.067, 0.084, 0.123), 1.0 - corners);
	COLOR = vec4(velvet, clamp(0.95 * apron + 0.78 * header + 0.38 * corners, 0.0, 0.99));
}
