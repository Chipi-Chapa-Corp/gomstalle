shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float clock;
uniform float opening;
uniform sampler2D vapor : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 point = (UV - vec2(0.5)) * 4.2;
	float radius = length(point);
	float tide = texture(vapor, point * 0.45 + clock * 0.046).r;
	float distance = radius - 1.675;
	float shadow = 1.0 - smoothstep(-0.045, 0.24, distance);
	float wake = distance - 0.26 * fract(0.52 * clock) + 0.18 * (tide - 0.5);
	float pulse = exp(-61.0 * abs(wake)) * sin(PI * fract(0.52 * clock));
	float glint = exp(-21.0 * abs(distance - 0.08 * tide));
	ALBEDO = vec3(0.004, 0.009, 0.022) + vec3(0.045, 0.87, 0.68) * (pulse + glint) * tide;
	ALPHA = clamp(0.87 * shadow + 0.42 * pulse + 0.56 * glint, 0.0, 1.0) * opening * (1.0 - smoothstep(1.89, 2.07, radius));
}
