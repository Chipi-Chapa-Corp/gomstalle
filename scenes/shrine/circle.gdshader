shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 tint : source_color;
uniform float progress;
uniform float pulse;
uniform bool focus;

float stroke(float distance_to_line, float width) {
	float aa = max(fwidth(distance_to_line) * 0.55, 0.001);
	return 1.0 - smoothstep(width - aa, width + aa, abs(distance_to_line));
}

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	float radius = length(point);
	float angle = atan(point.x, -point.y) + PI;
	float spin = angle + TIME * 0.084;
	float filled = step(angle, TAU * progress);
	float orbit = stroke(radius - 0.862, 0.009) + 0.67 * stroke(radius - 0.679, 0.006);
	float ticks = stroke(radius - 0.774, 0.015) * step(0.56, cos(48.0 * spin));
	float corners = mod(spin + PI / 4.0, PI / 2.0) - PI / 4.0;
	vec2 compass = vec2(radius * sin(corners), radius * cos(corners) - 0.77);
	float diamond = abs(compass.x) * 1.4 + abs(compass.y);
	float rune = stroke(diamond - 0.123, 0.012) + stroke(diamond, 0.044);
	float ring = mix(orbit + ticks, rune, 1.0 - smoothstep(0.135, 0.16, diamond));
	ring += filled * stroke(radius - 0.86, 0.021);
	float glow = 0.21 * exp(-16.0 * abs(radius - 0.82)) + 0.09 * (1.0 - smoothstep(0.46, 0.88, radius));
	float response = 0.74 + 0.07 * sin(TIME * 2.3) + (focus ? 0.63 : 0.0) + pulse * 1.21;
	ALBEDO = mix(tint.rgb, vec3(1.0), 0.21 * filled) * response;
	ALPHA = ring + glow;
}
