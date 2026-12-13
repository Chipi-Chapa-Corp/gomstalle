shader_type canvas_item;
render_mode unshaded;

void fragment() {
	float apron = 1.0 - smoothstep(0.23, 0.61, UV.x);
	float edge = smoothstep(0.70, 0.88, UV.y);
	float corner = smoothstep(0.42, 0.74, length(UV - vec2(0.5)));
	float shade = 0.8 * apron + 0.9 * edge + 0.4 * corner;
	vec2 grid = UV * vec2(16.0, 9.0) + vec2(0.04, 0.18) * TIME;
	vec2 cell = floor(grid);
	float seed = fract(sin(dot(cell, vec2(31.73, 71.53))) * 187.51);
	vec2 spot = fract(grid) - vec2(0.5 + 0.22 * sin(TIME * 0.7 + seed * 65.0), 0.15 + seed * 0.7);
	float d = length(spot);
	float flicker = 0.5 + 0.5 * sin(TIME * 1.5 + seed * 50.0);
	float glint = (0.25 * (1.0 - smoothstep(0.0, 0.075, d)) + 1.0 - smoothstep(0.004, 0.018, d)) * flicker * seed * apron;
	vec3 night = mix(vec3(0.017, 0.026, 0.059), vec3(0.065, 0.093, 0.132), apron * (1.0 - corner));
	COLOR = vec4(mix(night, vec3(1.0, 0.8, 0.38), glint), min(0.95, shade + glint));
}
