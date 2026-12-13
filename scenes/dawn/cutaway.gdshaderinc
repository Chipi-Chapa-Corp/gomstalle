instance uniform vec4 dawn_focus = vec4(0.0);

void clear_sight(vec3 point, mat4 camera, vec2 pixel) {
	vec3 target = (camera * vec4(dawn_focus.xyz, 1.0)).xyz;
	target.z += dawn_focus.w;
	float depth = point.z + dawn_focus.w;
	float forward = depth * camera[1].y - point.y * camera[1].z;
	float giant = smoothstep(0.63, 1.45, dawn_focus.y);
	float perspective = clamp(-point.z / max(dawn_focus.w, 0.3), 0.3, 1.0);
	vec2 center = point.xy - perspective * vec2(0.0, mix(0.1, 0.46, giant));
	float edge = length(center * vec2(1.0, 0.87)) - perspective * mix(0.53, 1.1, giant);
	float height = dawn_focus.y + dot(vec3(point.xy, depth), camera[1].xyz) - 0.18;
	float fade = (1.0 - smoothstep(0.0, 1.5 * fwidth(edge), edge)) * smoothstep(0.0, 1.5 * fwidth(forward), forward);
	fade *= smoothstep(0.0, 1.5 * fwidth(height), height);
	float dither = fract(52.982 * fract(dot(floor(pixel), vec2(0.06711, 0.005838))));
	if (dawn_focus.w > 0.3 && dot(target, target) < 0.0001 && fade > dither) {
		discard;
	}
}
