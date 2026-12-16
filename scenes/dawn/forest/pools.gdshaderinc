uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cover_map : repeat_disable, filter_linear;

float basin(vec2 point, float path, out float patch) {
	vec2 crosswise = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * point;
	float broad = texture(grain, point * 0.021).r;
	patch = texture(grain, crosswise * 0.097 + broad * 0.147).r;
	float dip = smoothstep(0.6, 0.72, patch + 0.22 * (broad - 0.5)) * smoothstep(0.35, 0.8, path);
	return mix(-0.11, 0.014, dip);
}
