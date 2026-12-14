const float STYLE_RELIEF = 0.3;

vec3 restyle(vec3 dye) {
	float value = dot(dye, vec3(0.3, 0.55, 0.15));
	return mix(vec3(value), dye, 0.92) * 1.04;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float wrap = pow(clamp(facing * 0.62 + 0.38, 0.0, 1.0), 1.7);
	float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float sheen = grazing * clamp(facing * 0.5 + 0.65, 0.0, 1.0);
	float terminator = smoothstep(-0.35, 0.05, facing) * (1.0 - smoothstep(0.05, 0.45, facing));
	vec3 scatter = vec3(0.36, 0.17, 0.07) * terminator;
	DIFFUSE_LIGHT += (vec3(wrap + 0.75 * sheen) + scatter) * ATTENUATION * LIGHT_COLOR / PI;
	float gloss = 1.0 - ROUGHNESS;
	float highlight = pow(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), mix(4.0, 12.0, gloss));
	SPECULAR_LIGHT += highlight * gloss * SPECULAR_AMOUNT * 0.24 * ATTENUATION * LIGHT_COLOR;
}
