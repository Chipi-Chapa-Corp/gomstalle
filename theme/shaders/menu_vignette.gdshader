shader_type canvas_item;

uniform vec4 scrim_color : source_color = vec4(0.028, 0.042, 0.075, 1.0);
uniform float left_strength : hint_range(0.0, 0.85) = 0.56;
uniform float fade_end : hint_range(0.1, 0.85) = 0.44;
uniform float vignette_strength : hint_range(0.0, 0.6) = 0.24;

void fragment() {
	float left_veil = smoothstep(fade_end, 0.0, UV.x) * left_strength;
	vec2 vig_uv = (UV - vec2(0.5)) * vec2(1.3, 1.15);
	float vignette = clamp(dot(vig_uv, vig_uv) * vignette_strength, 0.0, 0.48);
	float total_alpha = clamp(left_veil + vignette * (1.0 - left_veil), 0.0, 0.82);
	COLOR = vec4(scrim_color.rgb, total_alpha);
}
