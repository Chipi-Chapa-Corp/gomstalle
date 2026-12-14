shader_type spatial;
render_mode unshaded, depth_draw_never, fog_disabled;

uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float limits[129];
uniform float radius;
uniform float half_angle;

void fragment() {
	float depth = texture(scene_depth, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ndc.z = depth * 2.0 - 1.0;
	#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec3 world = (INV_VIEW_MATRIX * view).xyz / view.w;
	vec3 normal = normalize(cross(dFdx(world), dFdy(world)));
	vec3 local = transpose(mat3(MODEL_MATRIX)) * (world - MODEL_MATRIX[3].xyz);
	local.z += radius * 0.5;
	float angle = atan(local.x, local.z);
	float distance_to_eye = length(local.xz);
	if (abs(local.y) > 0.29 || abs(angle) >= half_angle || distance_to_eye > radius) {
		discard;
	}
	float ray = (angle / half_angle * 0.5 + 0.5) * float(limits.length() - 1);
	int index = min(int(ray), limits.length() - 2);
	float left = limits[index];
	float right = limits[index + 1];
	float edge = abs(left - right) > 0.5 ? min(left, right) : mix(left, right, fract(ray));
	float margin = min(edge - distance_to_eye, (half_angle - abs(angle)) * distance_to_eye);
	float rim = 1.0 - smoothstep(0.0, 0.065, margin);
	float strength = 1.0 - smoothstep(radius * 0.33, radius, distance_to_eye) * 0.65;
	float pulse = 0.96 + 0.04 * sin(TIME * 2.6 - distance_to_eye * 0.47);
	ALBEDO = mix(vec3(0.40, 0.018, 0.018), vec3(0.68, 0.062, 0.034), rim);
	ALPHA = (0.065 + rim * 0.16) * strength * pulse * smoothstep(0.0, 0.025, margin)
		* smoothstep(0.18, 0.8, distance_to_eye) * (1.0 - smoothstep(0.12, 0.29, abs(local.y)))
		* smoothstep(0.38, 0.85, abs(normal.y));
}
