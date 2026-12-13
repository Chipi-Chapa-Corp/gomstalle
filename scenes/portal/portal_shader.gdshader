shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;

uniform float clock;
uniform float opening;
uniform sampler2D vapor : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float wind = clock * 0.29 - r * 2.0;
	vec2 current = mat2(vec2(cos(wind), sin(wind)), vec2(-sin(wind), cos(wind))) * p;
	float height = texture(vapor, current * 0.4 + clock * 0.026).r;
	float ripples = texture(vapor, 0.62 * current + height * 0.09 - clock * 0.07).r;
	float seam = r - 0.81 + 0.095 * (height - 0.5) + 0.068 * (ripples - 0.5);
	float foam = exp(-48.0 * abs(seam));
	float crest = exp(-116.0 * abs(seam + 0.072 + 0.04 * sin(clock + 8.0 * height)));
	float pool = smoothstep(0.29, 0.78, ripples) * (1.0 - smoothstep(0.7, 0.99, r));
	vec3 aqua = vec3(0.022, 0.76, 0.64);
	ALBEDO = aqua * (0.33 * pool + foam * 0.66) + vec3(1.0, 0.62, 0.19) * crest * height;
	ALPHA = (1.0 - smoothstep(opening - 0.17, opening, r)) * opening;
}
