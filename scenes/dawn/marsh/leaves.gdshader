shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 point;

void vertex() {
	point = VERTEX;
	float breeze = sin(dot(point.xz, vec2(3.3, 2.4)) + TIME * 1.63);
	float sway = breeze + 0.31 * sin(point.z * 5.4 - TIME * 2.7);
	if (COLOR.a > 0.4 && COLOR.a < 0.7) {
		VERTEX.y += 0.0025 * sway;
	} else {
		VERTEX.xz += vec2(0.042, 0.024) * sway * point.y * point.y;
	}
}

void fragment() {
	vec2 brush = point.xz + point.y * vec2(0.36, 0.71);
	float paint = texture(grain, brush * 0.74).r;
	float detail = texture(grain, brush * 4.4).r;
	vec3 color = COLOR.rgb * (0.67 + 0.41 * paint + 0.23 * detail);
	ROUGHNESS = 0.72;
	SPECULAR = 0.13;
	if (COLOR.a < 0.2) {
		float vein = 1.0 - smoothstep(0.025, 0.089, abs(UV.x));
		color *= 0.84 + vein * 0.26 + 0.24 * smoothstep(0.9, 1.0, abs(UV.x));
		color += vec3(0.14, 0.068, 0.024) * smoothstep(0.88, 1.0, UV.y);
		EMISSION = color * color * 0.043;
	} else if (COLOR.a < 0.4) {
		float velvet = texture(grain, brush * 14.0).r;
		color *= 0.78 + 0.47 * velvet;
		color += vec3(0.11, 0.065, 0.023) * pow(1.0 - min(abs(dot(VIEW, NORMAL)), 1.0), 3.0);
	} else if (COLOR.a < 0.7) {
		float spoke = abs(fract(UV.x * 14.0 + 0.53 + 0.065 * paint) - 0.5);
		float rib = 1.0 - smoothstep(0.0, 0.031 + fwidth(spoke), spoke);
		float vein = abs(fract(UV.y * 13.0 - spoke * 1.54 + 0.37 * detail) - 0.5);
		float fine = texture(grain, brush * 12.63 + 0.018 * paint).r;
		float wax = smoothstep(0.54, 0.72, fine + 0.29 * (detail - 0.5));
		float branch = (1.0 - smoothstep(0.0, 0.09 + fwidth(vein), vein)) * (1.0 - smoothstep(0.2, 0.48, spoke));
		color *= 0.87 + 0.29 * rib + 0.24 * branch + 0.21 * (fine - 0.5);
		color += vec3(0.19, 0.12, 0.044) * (smoothstep(0.93, 1.0, UV.y) + 1.0 - smoothstep(0.05, 0.17, UV.y));
		color *= 0.34 + 0.66 * smoothstep(0.32, 0.99, abs((mat3(INV_VIEW_MATRIX) * NORMAL).y));
		ROUGHNESS = 0.36 + paint * 0.13 - 0.16 * wax;
		SPECULAR = 0.29;
	} else if (COLOR.a < 0.78) {
		color *= 0.56 + 0.52 * paint + 0.28 * smoothstep(0.53, 0.62, detail);
		ROUGHNESS = 0.24 + 0.18 * detail;
		SPECULAR = 0.32;
	} else if (COLOR.a < 0.95) {
		EMISSION = color * color * vec3(0.63, 1.9, 4.5) * (1.13 - UV.y);
	}
	ALBEDO = pow(max(color, 0.0), vec3(2.2));
}
