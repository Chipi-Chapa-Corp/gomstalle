shader_type canvas_item;
render_mode blend_add;

uniform vec4 beam_color : source_color = vec4(0.54, 0.72, 0.96, 1.0);
uniform float intensity : hint_range(0.0, 0.6) = 0.14;

void fragment() {
	float slant = UV.x * 1.0 + UV.y * 0.42;
	float shaft_a = pow(max(0.0, sin(slant * 11.0 + TIME * 0.14) * 0.5 + 0.5), 4.0);
	float shaft_b = pow(max(0.0, sin(slant * 19.0 - TIME * 0.09 + 1.8) * 0.5 + 0.5), 5.0);
	float beams = shaft_a * 0.65 + shaft_b * 0.35;
	float vertical_fade = (1.0 - smoothstep(0.0, 0.88, UV.y)) * smoothstep(0.0, 0.14, UV.y);
	float horiz_mask = smoothstep(0.18, 0.55, UV.x) * (1.0 - smoothstep(0.84, 1.0, UV.x));
	float shimmer = 0.88 + 0.12 * sin(TIME * 0.42 + UV.x * 3.0);
	COLOR = vec4(beam_color.rgb, beams * vertical_fade * horiz_mask * shimmer * intensity);
}
