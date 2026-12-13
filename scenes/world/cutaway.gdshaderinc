uniform vec4 focus;
uniform vec3 sightline;

bool obstructs_focus(vec3 world_position, mat4 projection, vec2 screen, vec2 size) {
	vec3 offset = world_position - focus.xyz;
	float depth = dot(offset, sightline);
	if (focus.w <= 0.0 || projection[3].w > 0.5 || depth <= 0.0 || offset.y < -0.75) {
		return false;
	}
	vec3 perpendicular = offset - sightline * depth;
	float edge = length(perpendicular) / focus.w;
	float fade = smoothstep(0.0, 0.56, depth) * (1.0 - smoothstep(0.72, 1.0, edge));
	float dither = fract(52.982 * fract(dot(floor(screen * size), vec2(0.06711, 0.005838))));
	return fade > dither;
}
