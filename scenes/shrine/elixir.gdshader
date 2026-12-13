shader_type spatial;
render_mode unshaded;

varying vec2 point;

void vertex() {
	point = VERTEX.xz / 0.6;
}

void fragment() {
	float radius = length(point);
	float angle = atan(point.y, point.x) + 1.1 * TIME + radius * 4.0;
	float swirl = sin(17.0 * radius + sin(3.0 * angle) * 1.1 - 2.8 * TIME);
	float ripple = sin(23.0 * radius + 1.3 * cos(4.0 * angle) + 2.7 * TIME);
	float crest = smoothstep(0.65, 1.0, swirl * 0.75 + ripple * 0.25);
	vec3 brew = mix(vec3(0.006, 0.25, 0.106), vec3(0.049, 0.85, 0.148), 1.0 - radius);
	brew += vec3(0.31, 0.78, 0.16) * (crest + smoothstep(0.87, 0.955, radius));
	ALBEDO = brew;
}
