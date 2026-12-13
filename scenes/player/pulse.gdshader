shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 offset = abs(UV * 2.0 - 1.0);
	float margin = length(offset * offset);
	float edge = smoothstep(0.48, 1.34, margin);
	COLOR = vec4(0.61, 0.042, 0.025, COLOR.a * edge * 0.31);
}
