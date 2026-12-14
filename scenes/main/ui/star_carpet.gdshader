shader_type spatial;

varying vec2 tile;

void vertex() {
	tile = VERTEX.xz;
}

float stroke(float d, float width) {
	float feather = clamp(fwidth(d), 0.001, 0.02);
	return 1.0 - smoothstep(width - feather, width + feather, abs(d));
}

void fragment() {
	vec2 p = tile - vec2(0.0, 3.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	float angle = mod(a + PI / 8.0, PI / 4.0) - PI / 8.0;
	vec2 spoke = vec2(cos(angle), abs(sin(angle))) * r;
	float star = abs(spoke.x - 0.77) * 0.42 + spoke.y;
	float filigree = min(abs(r - 1.14), abs(r - 1.32));
	float mark = max(stroke(filigree, 0.014), stroke(r - 1.37, 0.005));
	mark = max(mark, stroke(r - 0.65, 0.012));
	float tick = stroke(sin(a * 36.0), 0.18) * stroke(r - 1.23, 0.047);
	mark = max(mark, tick);
	mark = max(mark, stroke(star - 0.135, 0.009));
	mark = max(mark, stroke(star - 0.095, 0.005));
	mark = max(mark, stroke(length(spoke - vec2(1.22, 0.0)) - 0.05, 0.026));
	vec2 petal = vec2(cos(PI / 8.0 - abs(angle)), sin(PI / 8.0 - abs(angle))) * r;
	float bud = abs(petal.x - 0.92) * 0.68 + petal.y;
	float braid = abs(r - 1.058) - 0.031 * cos(32.0 * a);
	float accent = max(stroke(bud - 0.064, 0.009), stroke(braid, 0.006) * smoothstep(0.048, 0.11, spoke.y));
	accent = max(accent, stroke(r - 0.598, 0.005));
	mark = max(mark, accent * 0.56);
	float hem = abs(p.x);
	float knot = abs(hem - 1.76) + abs(mod(p.y, 0.42) - 0.21) * 0.56;
	mark = max(mark, max(stroke(hem - 1.58, 0.015), stroke(hem - 1.94, 0.014)));
	mark = max(mark, stroke(knot - 0.117, 0.009));
	vec2 cell = abs(fract((p + 0.07) * vec2(2.5, 1.8)) - 0.5);
	float damask = stroke(abs(cell.x - 0.25) + abs(cell.y - 0.25) - 0.218, 0.016);
	vec3 velvet = mix(vec3(0.069, 0.009, 0.018), vec3(0.132, 0.019, 0.023), damask);
	vec3 textile = mix(vec3(0.013, 0.034, 0.064), velvet, step(1.4, r));
	float weave = sin(116.0 * p.y) * sin(95.0 * p.x) * 0.052;
	weave += 0.06 * sin(17.0 * p.x + 2.4 * cos(6.7 * p.y)) + 0.023 * cos(87.0 * p.x);
	float contact = smoothstep(0.02, 0.59, length(p * vec2(0.7, 1.35)));
	ALBEDO = mix(textile, vec3(0.48, 0.239, 0.07), mark) * (0.25 + 0.75 * contact + weave);
	ROUGHNESS = 0.91 - 0.48 * mark;
	METALLIC = mark * 0.52;
	EMISSION = vec3(0.23, 0.088, 0.017) * mark * (0.53 + 0.45 * contact + weave);
}
