shader_type canvas_item;
render_mode blend_add;

uniform vec4 glow_color : source_color = vec4(1.0, 0.66, 0.24, 1.0);
uniform float intensity : hint_range(0.0, 1.5) = 0.48;
uniform float flicker_speed : hint_range(0.0, 10.0) = 2.8;
uniform float phase_offset = 0.0;

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.0;
	float dist = length(centered);
	float flicker = 0.92 + 0.05 * sin(TIME * flicker_speed + phase_offset) + 0.03 * sin(TIME * flicker_speed * 2.27 + phase_offset * 1.7);
	float radial = exp(-dist * dist * 3.4) * (1.0 - smoothstep(0.6, 1.0, dist));
	COLOR = vec4(glow_color.rgb, clamp(radial * intensity * flicker, 0.0, 1.0));
}
