instance uniform vec4 reaction;

float hero_expression(inout vec2 focus, vec3 rest, float clock, bool acting) {
	if (acting) {
		return reaction.z;
	}
	focus -= reaction.xy;
	return reaction.w;
}
