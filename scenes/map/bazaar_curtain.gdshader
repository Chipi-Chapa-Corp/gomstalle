shader_type spatial;
render_mode cull_disabled;

uniform vec4 dye : source_color;
uniform vec2 panel_size;
instance uniform float side = 1.0;
instance uniform float brush = 0.0;

varying vec2 cloth;
varying float fold;

void vertex() {
	cloth = vec2(VERTEX.x * side, -VERTEX.y) / panel_size + 0.5;
	float drop = cloth.y;
	float phase = cloth.x * 5.0 * TAU + 0.5 * sin(cloth.x * 15.0 + drop * 2.4) + side * 0.42;
	float amplitude = mix(0.048, 0.095, drop);
	fold = sin(phase) + 0.22 * sin(phase * 2.0 + 1.0);
	float seam = pow(max(1.0 - cloth.x, 0.0), 3.0) * smoothstep(0.50, 1.0, drop);
	float pull = drop * drop * brush;
	VERTEX.x += side * seam * (0.46 + 0.16 * abs(brush));
	VERTEX.y += seam * 0.40 + drop * drop * (0.045 + 0.036 * cos(phase) * (1.0 - seam)) + 0.4 * pull * brush;
	VERTEX.z += amplitude * fold + 0.08 * drop * drop + pull * (0.60 + 0.16 * sin(phase + drop * 4.0));
	float slope = amplitude * 5.0 * TAU * (cos(phase) + 0.44 * cos(phase * 2.0 + 1.0)) / panel_size.x;
	NORMAL = normalize(vec3(-slope * side, drop * (0.1 + 0.6 * brush), 1.0));
}
float stitch(float distance_to_line, float width) {
	return 1.0 - smoothstep(width, width + max(0.0005, fwidth(distance_to_line)), abs(distance_to_line));
}

void fragment() {
	vec2 woven = cloth * panel_size;
	float edge = min(cloth.x, 1.0 - cloth.x) * panel_size.x;
	float hem = panel_size.y - woven.y;
	float border = min(edge, min(hem, woven.y));
	float backing = smoothstep(0.0, 0.07, edge) * smoothstep(0.0, 0.23, woven.y);
	float thread = max(stitch(border - 0.037, 0.006), stitch(hem - 0.19, 0.007));
	float rhombus = abs(fract(cloth.x * 11.0) - 0.5) * 0.19 + abs(hem - 0.113);
	thread = max(thread, stitch(rhombus - 0.055, 0.008));
	if (!FRONT_FACING) {
		thread *= 0.24;
	}
	vec2 yarn = woven * 86.0;
	vec2 weave = sin(yarn * TAU) * (1.0 - smoothstep(vec2(0.12), vec2(0.5), fwidth(yarn)));
	vec3 color = dye.rgb * mix(0.38, 1.04, backing);
	color = mix(color, vec3(0.75, 0.44, 0.115), thread * 0.82);
	ALBEDO = color * (0.86 + 0.16 * fold + 0.04 * (weave.x + weave.y));
	ROUGHNESS = 0.87;
	SPECULAR = 0.24;
}
