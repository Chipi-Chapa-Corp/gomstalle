shader_type canvas_item;
render_mode unshaded;

uniform sampler2D crest : source_color, filter_linear, repeat_disable;
uniform float seconds;

float grain(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.11369, 0.13787));
	a += dot(a, a.yzx + 19.19);
	return fract((a.x + a.y) * a.z);
}

float noise(vec2 p) {
	vec2 c = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(c), grain(c + vec2(1, 0)), f.x),
		mix(grain(c + vec2(0, 1)), grain(c + 1.0), f.x), f.y);
}

float vapor(vec2 p) {
	float smoke = 0.0;
	float weight = 0.54;
	for (int i = 0; i < 6; i++) {
		smoke += weight * noise(p);
		p = mat2(vec2(1.65, 1.31), vec2(-1.31, 1.65)) * p + seconds * 0.073;
		weight *= 0.51;
	}
	return smoke;
}

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.44)) * vec2(1.77778, 1.0);
	float time = seconds;
	float zoom = 1.0 + 0.17 * exp(-time * 9.0) + 0.017 * time;
	float haze = vapor(p * 3.3 + vec2(time * 0.09, 1.7));
	float swirl = vapor(p * 4.2 + vec2(haze * 2.8, haze + time * 0.12));
	float falloff = exp(-dot(p, p) * 4.0);
	vec3 bg = vec3(0.009, 0.013, 0.041) + vec3(0.032, 0.089, 0.154) * falloff;
	bg += vec3(0.035, 0.36, 0.35) * pow(swirl, 2.4) * falloff;
	bg += vec3(0.21, 0.073, 0.024) * pow(haze, 3.0) * smoothstep(0.18, 0.7, length(p));
	vec2 uv = p * vec2(1080.0 / 1240.0, 1080.0 / 484.0) / zoom + 0.5;
	vec4 gold = texture(crest, uv);
	float shine = uv.x + uv.y * 0.18 - time * 0.89 + 0.15;
	float wave = exp(-shine * shine * 125.0);
	vec3 gleam = vec3(1.0, 0.86, 0.54);
	vec2 spark = p - vec2(-0.002, -0.126) * zoom;
	float pulse = 0.7 + 0.24 * sin(time * 5.0) + 1.25 * exp(-time * 6.0);
	vec3 light = vec3(0.31, 1.0, 0.82) * pulse;
	bg += light * exp(-10.0 * length(spark)) * 0.57;
	vec3 color = mix(bg, gold.rgb * (1.0 + 0.35 * wave) + gleam * wave * 0.42, gold.a);
	color += light * (0.6 * exp(-length(spark * vec2(8, 530))) + 0.37 * exp(-length(spark * vec2(350, 25))));
	color += (grain(FRAGCOORD.xy + floor(time * 30.0)) - 0.5) * 0.012;
	COLOR = vec4(color * (1.0 - smoothstep(2.04, 2.24, seconds)), 1.0);
}
