vec3 surface_relief(vec3 normal, vec3 point, float height, float strength, float damping) {
	vec3 across = dFdx(point);
	vec3 along = dFdy(point);
	vec3 slope = dFdx(height) * along - dFdy(height) * across;
	float area = length(cross(across, along));
	return normalize(normal + strength * cross(normal, slope) / max(0.000001, area + damping * length(slope)));
}
