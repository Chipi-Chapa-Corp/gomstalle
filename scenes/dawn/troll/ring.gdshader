shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;

uniform float strength;
uniform vec3 tint : source_color;

void fragment() {
	float radius = length(UV * 2.0 - 1.0);
	float edge = smoothstep(0.84, 0.95, radius) * (1.0 - smoothstep(0.96, 1.0, radius));
	float cracks = smoothstep(0.55, 1.0, sin(atan(UV.y - 0.5, UV.x - 0.5) * 11.0 + radius * 7.0)) * smoothstep(0.2, 0.9, radius) * (1.0 - smoothstep(0.9, 1.0, radius));
	float pulse = 0.75 + 0.25 * sin(TIME * 14.0 - radius * 9.0);
	ALBEDO = tint * strength * (edge * 1.3 + cracks * 0.35 + 0.06 * (1.0 - radius)) * pulse;
}
