shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float strength;
uniform vec3 tint : source_color;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;

void fragment() {
	float band = smoothstep(0.0, 0.45, UV.y) * (1.0 - smoothstep(0.7, 1.0, UV.y));
	float ripple = sin(UV.x * 150.0 + UV.y * 21.0 - TIME * 9.0);
	float rim = pow(1.0 - min(abs(dot(NORMAL, VIEW)), 1.0), 1.6);
	vec2 bend = (NORMAL.xy * 0.03 + vec2(ripple * 0.006)) * band * strength;
	vec3 behind = textureLod(screen, SCREEN_UV + bend, 1.5 * band * strength).rgb;
	ALBEDO = behind * (1.0 + 0.5 * band * strength) + tint * band * strength * (0.45 + 0.9 * rim) * (0.8 + 0.2 * ripple);
	ALPHA = clamp(band * strength * 1.6, 0.0, 1.0);
}
