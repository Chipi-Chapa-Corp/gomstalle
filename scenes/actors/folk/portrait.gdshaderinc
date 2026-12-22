float ink(float edge, float smoothing) {
	return 1.0 - smoothstep(-smoothing, smoothing, edge);
}

vec3 portrait(vec2 face) {
	float aa = 0.06;
	float span = identity == 0 ? 5.65 : 6.01;
	vec2 eye = vec2(abs(face.x) - span, face.y - (identity == 0 ? 1.38 : 1.06));
	float mark = 0.0;
	float groove = 0.0;
	if (identity == 0) {
		vec2 corner = vec2(abs(face.x) - 8.52, face.y - 1.38);
		for (int line = 0; line < 3; line++) {
			float turn = -0.42 + 0.4 * float(line);
			vec2 axis = vec2(cos(turn), sin(turn));
			float reach = dot(corner, axis);
			float across = abs(dot(corner, vec2(-axis.y, axis.x)) - 0.04 * reach * reach);
			groove = max(groove, ink(across - 0.06, 0.1) * ink(abs(reach - 1.15) - 0.65, 0.4));
		}
		for (int line = 0; line < 2; line++) {
			float height = 6.45 + 0.85 * float(line) + 0.02 * face.x * face.x + 0.12 * sin(face.x * 0.9 + float(line));
			groove = max(groove, ink(abs(face.y - height) - 0.07, 0.14) * (1.0 - smoothstep(2.5, 5.6, abs(face.x))));
		}
	}
	if (identity == 0 || identity == 3) {
		groove = max(groove, 0.8 * ink(abs(eye.y + (identity == 0 ? 2.0 : 2.1) - 0.094 * eye.x * eye.x - 0.085 * eye.x) - 0.1, 0.14) * ink(abs(eye.x - 0.52) - 1.9, 0.5));
	}
	if (identity == 1 || identity == 2) {
		vec2 spots = vec2(abs(face.x) - 7.62, face.y + 2.92 + sign(face.x) * 0.28);
		mark = 0.62 * ink(min(length(spots), min(length(spots - vec2(1.58, 0.24)), length(spots - vec2(0.88, -0.87)))) - 0.21, aa);
	}
	if (identity == 4) {
		mark = 0.92 * ink(length(face - vec2(7.19, -3.84)) - 0.34, aa);
	}
	return vec3(mark, groove, 0.0);
}
