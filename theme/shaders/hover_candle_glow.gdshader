shader_type canvas_item;
render_mode blend_add;

uniform vec4 glow_color : source_color = vec4(1.0, 0.72, 0.3, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 shifted = vec2((UV.x - 0.34) * 1.35, (UV.y - 0.5) * 2.1);
	float dist = length(shifted);
	float soft_cloud = exp(-dist * dist * 3.2) * (1.0 - smoothstep(0.55, 1.0, dist));
	COLOR = vec4(glow_color.rgb, soft_cloud * strength * 0.26);
}
