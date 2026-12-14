shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
varying vec3 world;
varying vec3 surface;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	surface = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	float drift = texture(clouds, world.xz / 33.0 + vec2(TIME * 0.004, -TIME * 0.002)).r;
	float cloud = texture(clouds, world.zx / 16.0 - vec2(TIME * 0.003, TIME * 0.002)).r;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float moon = max(dot(surface, vec3(-0.49, 0.84, 0.24)), 0.0);
	vec3 light = vec3(0.11, 0.18, 0.32) * (0.36 + moon * 2.67);
	vec3 slate = COLOR.rgb * light + vec3(0.006, 0.009, 0.018) * (0.4 + moon);
	if (surface.y > 0.14 && surface.y < 0.94) {
		vec2 axis = normalize(vec2(surface.z, -surface.x));
		float row = world.y * 3.8;
		float seam = fract(dot(axis, world.xz) * 2.3 + floor(row) * 0.5);
		float course = fract(row) - 0.089 * abs(seam - 0.5);
		slate *= 0.73 + 0.27 * smoothstep(0.01, 0.18, course);
		slate += vec3(0.008, 0.012, 0.02) * smoothstep(0.75, 0.91, course);
		slate *= 0.84 + 0.16 * smoothstep(0.0, 0.095, seam);
	}
	slate += vec3(0.049, 0.105, 0.162) * edge * (0.45 + moon);
	float candle = UV.y * (0.83 + 0.09 * sin(TIME * 2.9 + world.x));
	vec3 pigment = slate + COLOR.rgb * candle;
	float veil = 1.0 - smoothstep(-1.6, 3.0, world.y - (drift * 0.6 + cloud * 0.4 - 0.5) * 4.5);
	float depth = smoothstep(25.0, 53.0, -VERTEX.z);
	vec3 mist = vec3(0.025, 0.065, 0.119) * (0.33 + drift * 0.86 + cloud * 0.28);
	ALBEDO = mix(pigment, mist, clamp(veil * 0.77 + depth * 0.38, 0.0, 0.94));
}
