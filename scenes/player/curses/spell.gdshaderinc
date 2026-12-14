uniform float age;

mat2 turn(float angle) {
	float cosine = cos(angle);
	float sine = sin(angle);
	return mat2(vec2(cosine, sine), vec2(-sine, cosine));
}

vec2 radial(float angle) {
	return vec2(cos(angle), sin(angle));
}

float bell_curve(float phase) {
	return max(0.0, 4.0 * phase * (1.0 - phase));
}

float line(float distance_from_center, float width) {
	return exp(-abs(distance_from_center) * width);
}
