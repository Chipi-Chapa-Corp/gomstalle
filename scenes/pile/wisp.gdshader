shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

instance uniform bool twins;
instance uniform bool focused;
instance uniform float phase;
instance uniform float draw;
instance uniform float burst;

void vertex() {
	VERTEX = MODELVIEW_MATRIX[3].xyz + VERTEX * (1.0 + 0.13 * sin(draw * PI));
}

void fragment() {
	vec2 point = (UV - 0.5) * vec2(2.0, -2.2);
	float time = TIME * 3.6 + phase;
	float radius = length(point);
	float angle = atan(point.y, point.x);
	vec3 gold = vec3(3.6, 1.7, 0.29);
	vec3 jade = vec3(0.035, 1.42, 0.94);
	vec3 color = jade;
	float alpha = 0.31 * pow(max(0.0, 1.0 - radius), 2.0);
	if (burst > 0.0) {
		float rays = pow(abs(cos(angle * 6.0)), 14.0);
		float edge = radius - burst * (0.65 + rays * 0.19);
		alpha = (1.0 - burst) * (exp(-abs(edge) * 29.0) + exp(-radius * 4.0) * (1.0 + rays));
		color = gold + vec3(1.0);
	} else {
		float side = twins && draw < 0.77 ? sign(point.x) : 0.0;
		vec2 local = point - side * vec2(0.252, sin(time) * 0.07) * (1.0 - smoothstep(0.52, 0.77, draw));
		local *= twins ? 1.22 : 1.0;
		local *= 1.0 + draw * draw * 0.57;
		float curl = max(local.y, 0.0);
		local.x += curl * (0.28 * sin(time * 1.65 - curl * 6.0 + side) + 0.17 * cos(time));
		vec2 shape = vec2(local.x * (1.0 + curl * 1.9), local.y * (0.93 - 0.55 * smoothstep(0.0, 0.38, local.y)));
		float flame = length(shape) + 0.02 * sin(14.0 * local.x + time) * smoothstep(0.08, 0.4, local.y);
		float heart = 1.0 - smoothstep(0.115, 0.205, flame);
		float blink = smoothstep(0.982, 1.0, cos(time * 0.58 + side));
		vec2 eyes = vec2(abs(local.x - 0.021 * sin(time * 0.62)), local.y) - vec2(0.079, -0.024);
		float face = 1.0 - smoothstep(0.022, 0.037, length(eyes * vec2(1.0, 0.57 + 2.4 * blink)));
		color = mix(jade, vec3(1.32, 1.82, 0.96), heart);
		color = mix(color, vec3(0.006, 0.03, 0.057), face);
		alpha += (1.0 - smoothstep(0.202, 0.315, flame)) + 0.38 * exp(-flame * 4.0);
		float spins = time * 0.4 + (angle + PI) / TAU * 8.0;
		float particle = length(vec2((fract(spins) - 0.5) * 0.44, radius - 0.55 - 0.14 * sin(floor(spins) * 4.0 + time)));
		float glint = 1.0 - smoothstep(0.006, 0.046, particle);
		if (focused || draw > 0.0) {
			float sweep = fract(0.25 - angle / TAU);
			glint += (1.0 - smoothstep(0.005, 0.021, abs(radius - 0.72))) * (sweep < draw ? 1.0 : 0.19);
		}
		color = mix(color, gold, glint);
		alpha += glint;
	}
	ALBEDO = color;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
