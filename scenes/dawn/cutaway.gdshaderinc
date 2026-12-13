instance uniform vec4 dawn_focus = vec4(0.0);

void clear_sight(vec3 point, mat4 camera, vec2 pixel) {
	vec3 target = (camera * vec4(dawn_focus.xyz, 1.0)).xyz;
	target.z += dawn_focus.w;
	float depth = point.z + dawn_focus.w;
	float forward = depth * camera[1].y - point.y * camera[1].z;
	if (dawn_focus.w > 0.0 && dot(target, target) < 0.0001 && forward > -0.12) {
		float giant = smoothstep(0.63, 1.45, dawn_focus.y);
		vec2 center = point.xy - vec2(0.0, mix(0.1, 0.46, giant));
		float radius = mix(0.43, 0.98, giant) + 0.055 * depth;
		float edge = length(center * vec2(1.0, 0.87));
		float height = dawn_focus.y + dot(vec3(point.xy, depth), camera[1].xyz);
		float fade = (1.0 - smoothstep(radius, radius + 0.24, edge)) * smoothstep(-0.12, 0.16, forward);
		fade *= smoothstep(0.13, 0.23, height);
		float dither = fract(52.982 * fract(dot(floor(pixel), vec2(0.06711, 0.005838))));
		if (fade > dither) {
			discard;
		}
	}
}
