shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec3 weights = abs(NORMAL * mat3(VIEW_MATRIX));
	weights *= weights;
	weights *= weights;
	weights /= dot(weights, vec3(1.0));
	vec3 position = local_position * 1.8;
	vec3 grain_x = texture(grain, position.zy).rgb - 0.5;
	vec3 grain_y = texture(grain, position.xz).rgb - 0.5;
	vec3 grain_z = texture(grain, position.xy).rgb - 0.5;
	float fine = dot(weights, vec3(grain_x.r, grain_y.r, grain_z.r));
	float large = texture(grain, local_position.xz * 0.34 + local_position.y * vec2(0.12, 0.29)).r - 0.5;
	vec3 bumps = vec3(0.0, grain_x.b, grain_x.g) * weights.x
		+ vec3(grain_y.g, 0.0, grain_y.b) * weights.y
		+ vec3(grain_z.g, grain_z.b, 0.0) * weights.z;
	float strength = COLOR.a * COLOR.a;
	NORMAL = normalize(NORMAL - mat3(VIEW_MATRIX) * bumps * strength * 0.39);
	vec3 pigment = COLOR.rgb * (1.0 + strength * (0.36 * fine + 0.25 * large));
	ALBEDO = mix(pow(max(pigment, vec3(0.0)), vec3(2.2)), pigment, float(OUTPUT_IS_SRGB));
	ROUGHNESS = clamp(COLOR.a + 0.22 * fine, 0.28, 1.0);
}
