float variation(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.x + seed.y) * seed.z);
}

float stripe(float distance_to_line, float width, float feather) {
	return 1.0 - smoothstep(width - feather, width + feather, abs(distance_to_line));
}

vec3 relief(vec3 point, vec3 normal, float height) {
	vec3 along = dFdx(point);
	vec3 across = dFdy(point);
	vec3 first = cross(across, normal);
	vec3 second = cross(normal, along);
	float determinant = dot(along, first);
	vec3 gradient = dFdx(height) * first + dFdy(height) * second;
	return normalize(max(abs(determinant), 0.0000001) * normal - sign(determinant) * gradient);
}
