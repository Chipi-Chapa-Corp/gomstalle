shader_type spatial;
render_mode cull_disabled;

instance uniform float age;

mat2 turn(float angle) {
	float cosine = cos(angle);
	float sine = sin(angle);
	return mat2(vec2(cosine, sine), vec2(-sine, cosine));
}

void vertex() {
	float giant = UV.y;
	float leaf = step(0.75, COLOR.a);
	float seed = dot(MODEL_MATRIX[3].xz, vec2(7.23, 3.14)) + UV.x * 17.31;
	vec4 dice = fract(sin(seed + vec4(3.21, 0.52, 4.65, 1.13)) * 735.61);
	float angle = mix(PI + sign(mod(UV.x, 2.0) - 0.5) * (0.28 + dice.x), UV.x * 2.4 + dice.x * 1.7, giant);
	vec2 direction = vec2(sin(angle), cos(angle));
	vec2 contact = direction * mix(vec2(0.077, 0.09), vec2(0.415, 0.565), giant);
	float duration = (0.17 + dice.y * 0.23 + leaf * 0.19) * mix(0.59, 1.0, giant);
	float flight = clamp(age / duration, 0.0, 1.0);
	float rebound = clamp(age / duration - 1.0, 0.0, 0.24);
	float height = 6.0 * duration * duration * (flight * (1.0 - flight) + rebound * (0.24 - rebound));
	float travel = flight * (1.6 - 0.6 * flight) + rebound * (0.48 - rebound);
	float distance = (0.09 + 0.66 * dice.z + 0.31 * leaf) * mix(0.41, 1.0, giant);
	float tumble = TAU * flight * sign(dice.w - 0.5);
	mat2 roll = turn(tumble + rebound * (0.24 - rebound) * 29.0);
	mat2 yaw = turn(angle + tumble * (0.3 + dice.x * 0.62));
	float settle = mix(0.82, 2.08, giant) + dice.w * mix(0.19, 0.88, giant);
	float scale = (0.45 + dice.w * 0.91 + leaf * 0.14) * mix(0.56, 1.0, giant);
	VERTEX *= scale * (1.0 - smoothstep(settle, settle + 0.38, age));
	VERTEX.yz = roll * VERTEX.yz;
	NORMAL.yz = roll * NORMAL.yz;
	VERTEX.xz = yaw * VERTEX.xz;
	NORMAL.xz = yaw * NORMAL.xz;
	VERTEX.xz += contact + direction * travel * distance;
	VERTEX.y += height;
}

void fragment() {
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.62, 0.81, COLOR.a);
	SPECULAR = 0.21;
}
