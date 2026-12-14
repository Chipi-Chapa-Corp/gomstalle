shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, fog_disabled;

uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D veins : filter_linear_mipmap, repeat_disable;
uniform float age;
uniform float reach;
uniform float duration;

void fragment() {
	float depth = textureLod(scene_depth, SCREEN_UV, 0.0).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec3 world = (INV_VIEW_MATRIX * view).xyz / view.w;
	vec3 local = transpose(mat3(MODEL_MATRIX)) * (world - MODEL_MATRIX[3].xyz);
	local.y += 0.85;
	local.z += reach * 0.5;
	bool attached = reach == 0.0;
	float border = attached ? 0.66 - length(local.xz) : min(1.6 - abs(local.x), min(local.z, reach - local.z));
	if (border <= 0.0 || local.y < -0.58 || local.y > 2.26) {
		discard;
	}
	float height = max(0.0, local.y - 0.06);
	vec2 surface = local.xz + local.y * vec2(0.57, 0.82);
	vec2 stamp = vec2(0.5 + surface.x / 3.2, surface.y / 8.0);
	if (attached) {
		stamp = vec2(0.5, 0.4) + surface * vec2(0.35, 0.23);
	}
	vec3 frost = texture(veins, 1.0 - abs(mod(stamp, 2.0) - 1.0)).rgb;
	float field = frost.b + (frost.g - 0.5) * 0.43;
	float edge = smoothstep(0.0, 0.38, border + field * 0.41 - 0.22) * smoothstep(0.0, 0.055, border);
	float along = local.z / max(0.01, reach);
	float onset = attached ? 0.0 : 0.42;
	float impact = age - onset;
	float flash = exp(-abs(impact - 0.026) * 18.0);
	float front = attached ? 1.0 : smoothstep(0.0, 0.405, age) * 1.16 - along;
	float surge = smoothstep(-0.02, 0.16, front + (field - 0.45) * 0.19);
	float hoar = smoothstep(-0.06, 0.12, impact - height * 0.14 + (field - 0.48) * 0.22);
	float climb = 1.0 - smoothstep(0.37, 2.07, height + 0.89 - field * 1.83);
	float coating = edge * smoothstep(-0.55, -0.12, local.y) * mix(1.0, climb, smoothstep(0.0, 0.35, height));
	coating *= 1.0 - smoothstep(0.44, 1.82, height) * 0.86;
	if (attached) {
		coating *= 0.38;
	} else {
		coating *= smoothstep(0.03, 0.92, local.z + 0.18 - height * 0.43);
	}
	float melt = smoothstep(0.0, 0.42, duration - age - 0.56 * (1.0 - field));
	float warning = 1.0 - smoothstep(0.0, 0.1, impact);
	float filament = frost.r * frost.r * (0.48 + 0.52 * frost.b);
	float tip = exp(-abs(front - 0.13) * 11.0) * warning;
	float glint = pow(max(0.0, cos(frost.g * 6.0 + local.z * 1.43 - age * 5.0)), 15.0);
	vec3 ice = mix(vec3(0.002, 0.009, 0.068), vec3(0.085, 0.26, 0.49), frost.g * frost.g);
	ice += vec3(0.012, 0.092, 0.21) * (frost.b + glint * frost.g * 0.65);
	ice += vec3(0.14, 0.52, 0.96) * (filament * (1.05 + flash * 1.32) + flash * 0.32 + tip * 0.55);
	ice += vec3(0.41, 0.67, 0.77) * smoothstep(0.49, 0.86, filament);
	float line = 0.048 + 0.72 * frost.r + 0.26 * frost.b + tip * 0.45;
	float frozen = 0.35 + 0.31 * frost.b + 0.37 * frost.r + flash * 0.19;
	ALBEDO = ice;
	ALPHA = coating * melt * surge * min(1.0, line * warning * (1.0 - smoothstep(0.08, 0.63, height)) + frozen * hoar);
}
