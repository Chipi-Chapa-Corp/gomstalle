vec3 sun_direction(float sunrise) {
	return normalize(vec3(-0.779, -0.063 + 0.27 * sunrise, -0.625));
}
