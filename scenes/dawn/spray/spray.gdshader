shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
varying float age;

void vertex() {
	float cycle = TIME * (0.12 + COLOR.r * 0.045) + COLOR.r * 2.7;
	age = fract(cycle);
	if (COLOR.g < 0.5) {
		float direction = floor(cycle) * 2.4 + COLOR.r * 9.6;
		VERTEX += vec2(sin(direction), cos(direction * 1.31)) * 1.8;
	}
}

void fragment() {
	if (COLOR.g > 0.5) {
		float travel = UV.x * 4.4 - TIME * 0.86;
		float curl = UV.y + 0.24 * sin(travel) + 0.1 * cos(travel * 2.4 + TIME);
		float thread = exp(-18.0 * curl * curl) * (1.0 - smoothstep(0.1, 0.97, abs(UV.x)));
		COLOR = vec4(0.33, 0.52, 0.59, 0.075 * thread * COLOR.a);
	} else {
		float life = smoothstep(0.0, 0.18, age) * (1.0 - smoothstep(0.66, 1.0, age));
		vec2 local = UV * vec2(1.55, 1.26 + 0.14 * COLOR.r);
		local.y += 0.23 - 0.45 * age * age;
		local.x *= 1.0 - 0.15 * local.y;
		float radius = length(local);
		float coverage = 1.0 - smoothstep(0.76, 1.02, radius);
		vec2 lens = local * (0.008 + 0.012 * radius) * vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0);
		vec3 base = texture(scene, SCREEN_UV).rgb;
		vec3 bent = texture(scene, SCREEN_UV - lens).rgb;
		float rim = smoothstep(0.48, 0.91, radius);
		vec2 catchlight = local + vec2(0.27, 0.55);
		float glint = exp(-24.0 * dot(catchlight, catchlight));
		vec3 water = mix(bent * (1.0 - rim * 0.33), vec3(0.33, 0.54, 0.63), 0.05 + glint * 0.42);
		COLOR = vec4(base + clamp(water - base, -0.22, 0.2), coverage * life * COLOR.a * 0.84);
	}
}
