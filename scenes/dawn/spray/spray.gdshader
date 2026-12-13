shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;

void fragment() {
	if (COLOR.g > 0.5) {
		float travel = UV.x * 4.4 - TIME * 0.86;
		float curl = UV.y + 0.24 * sin(travel) + 0.1 * cos(travel * 2.4 + TIME);
		float thread = exp(-18.0 * curl * curl) * (1.0 - smoothstep(0.1, 0.97, abs(UV.x)));
		COLOR = vec4(0.33, 0.52, 0.59, 0.075 * thread * COLOR.a);
	} else {
		float tilt = COLOR.r * 2.0 - 1.0;
		vec2 local = UV * 1.25;
		local.x *= 1.0 - (0.25 + 0.10 * tilt) * COLOR.b * local.y;
		local.x += 0.09 * tilt * local.y * local.y;
		local.y += 0.043 * tilt * sin(4.0 * local.x);
		float radius = length(local);
		float coverage = 1.0 - smoothstep(0.89, 1.05, radius);
		vec2 pixel = SCREEN_PIXEL_SIZE / length(dFdx(UV * 1.25));
		vec2 refraction = SCREEN_UV - local * pixel * (2.1 + 3.8 * radius * radius);
		vec2 blur = pixel * (0.04 + 0.19 * radius * radius);
		vec3 bent = texture(scene, refraction + blur).rgb + texture(scene, refraction - blur).rgb;
		blur.x *= -1.0;
		bent += texture(scene, refraction + blur).rgb + texture(scene, refraction - blur).rgb;
		vec3 water = bent * 0.25 * (1.0 - 0.55 * smoothstep(0.57, 0.95, radius));
		vec2 light = vec2(-0.45, -0.89);
		float height = dot(local, light);
		float side = dot(local, vec2(light.y, -light.x));
		vec2 sun = vec2((radius - 0.69) * 10.0, side * 3.8);
		vec2 sky = vec2((radius - 0.76) * 6.7, side * 1.8);
		float glint = exp(-dot(sun, sun)) * smoothstep(0.30, 0.65, height);
		float caustic = exp(-dot(sky, sky)) * smoothstep(0.18, 0.65, -height);
		water += vec3(0.73, 0.90, 1.0) * (0.04 + caustic * 0.42) + vec3(1.0, 0.99, 0.94) * glint;
		COLOR = vec4(water, coverage * COLOR.a * 0.95);
	}
}
