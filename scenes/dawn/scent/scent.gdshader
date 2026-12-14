shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec2 source;
uniform float progress;
uniform float phase;

void vertex() {
	float seed = float(INSTANCE_ID) * 17.31;
	vec4 dice = fract(sin(seed + vec4(3.21, 0.52, 4.65, 1.13)) * 735.61);
	bool leaf = INSTANCE_ID < 12;
	float flight = clamp((progress - 0.22 * dice.x) / (0.63 + 0.15 * dice.y), 0.0, 1.0);
	float life = smoothstep(0.0, 0.2, flight) * (1.0 - smoothstep(0.5, 1.0, flight));
	float flutter = TAU * dice.z + flight * (5.0 + 6.0 * dice.x) + phase;
	float sweep = TAU * dice.w + flight * 1.25 + phase;
	vec2 drift = vec2(cos(sweep), sin(sweep)) * sqrt(dice.y) * vec2(0.37, 0.24);
	drift += vec2(sin(flutter), cos(flutter * 0.78)) * vec2(0.05, 0.07);
	float focal = abs(PROJECTION_MATRIX[1].y);
	float aspect = focal / PROJECTION_MATRIX[0].x;
	vec2 sector = source * vec2(0.76 * aspect, -0.61);
	vec2 center = sector * (1.0 - flight * 0.91) + drift - vec2(0.0, 0.08);
	float roll = atan(sector.y, sector.x) + 0.8 * sin(flutter) + flight * (dice.w - 0.5) * 4.0;
	vec2 axis = vec2(cos(roll), sin(roll));
	float size = (leaf ? 0.031 : 0.008) * (0.54 + dice.z) * (0.82 + flight * 0.58);
	vec2 span = vec2(1.0, leaf ? 0.28 + 0.26 * abs(cos(flutter)) : 0.51);
	vec2 point = center + mat2(axis, vec2(-axis.y, axis.x)) * ((UV * 2.0 - 1.0) * span) * size;
	float depth = mix(0.82, 0.38, flight) + 0.12 * dice.z;
	VERTEX = vec3(point / focal, -1.0) * depth;
	vec3 honey = vec3(1.4, 0.55, 0.09);
	vec3 sage = vec3(0.58, 1.05, 0.32);
	COLOR = vec4(mix(honey, sage, smoothstep(0.32, 0.93, dice.y)), life * (0.42 + 0.29 * sin(flutter)));
}

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	float spine = point.y + 0.18 * (1.0 - point.x * point.x);
	float edge = abs(spine) + point.x * point.x + 0.14 * abs(point.x) - 0.8;
	float softness = max(fwidth(edge), 0.055);
	float vein = 1.0 - smoothstep(0.0, 0.16, abs(spine));
	ALBEDO = COLOR.rgb * (0.65 + 0.38 * smoothstep(-0.15, 0.15, spine) + 0.32 * point.x + 0.53 * vein);
	ALPHA = COLOR.a * (1.0 - smoothstep(-softness, softness, edge));
}
