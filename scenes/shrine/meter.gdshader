shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled;

uniform vec4 tint : source_color;
uniform int kind;
uniform bool primed;
uniform bool missed;
uniform float pulse;
uniform float progress;
uniform int arrow;
uniform int count;
uniform int revealed;
uniform bool recall;
uniform vec4 glyphs;
uniform float cursor;
uniform float target;
uniform float window;

const vec3 INK = vec3(0.009, 0.016, 0.028);
const vec3 GOLD = vec3(1.0, 0.58, 0.16);
const vec3 PAPER = vec3(1.35, 1.24, 0.96);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

float stroke(float dist, float width) {
	return 1.0 - smoothstep(width - 0.009, width + 0.009, abs(dist));
}

float key(vec2 point, float direction) {
	float angle = direction * PI * 0.5;
	vec2 offset = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle))) * point;
	float shaft = stroke(offset.x, 0.036) * stroke(offset.y - 0.024, 0.137);
	float tip = stroke(offset.y + 0.144 - abs(offset.x), 0.05) * stroke(offset.x, 0.147);
	return max(shaft, tip);
}

vec4 medallion(float edge, vec3 face, vec3 trim) {
	face = mix(face, trim, stroke(edge + 0.052, 0.019));
	face = mix(face, INK, smoothstep(-0.027, -0.015, edge));
	return vec4(face, 1.0 - smoothstep(-0.011, 0.011, edge));
}

vec4 compass(vec2 point, vec3 accent) {
	float radius = length(point);
	float angle = atan(point.y, point.x);
	float reverse = progress < 0.5 ? 1.0 : -1.0;
	float arc = fract((angle * reverse - TIME * 3.0) / TAU);
	vec3 face = INK + tint.rgb * (0.03 + stroke(radius - 0.453, 0.018) * 0.42);
	float sweep = stroke(radius - 0.212, 0.034) * smoothstep(0.0, 0.9, arc);
	face += tint.rgb * sweep * 1.4;
	for (int index = 0; index < 4; index++) {
		float direction = float(index);
		vec2 local = point - vec2(sin(direction * PI * 0.5), -cos(direction * PI * 0.5)) * 0.53;
		float cell = length(local);
		bool active = index == arrow;
		vec3 light = active ? accent * (1.3 + 0.2 * sin(TIME * 6.0)) : tint.rgb * 0.28;
		face = mix(face, active ? light : INK, stroke(cell, 0.216));
		face += stroke(cell - 0.227, 0.015) * light;
		face = mix(face, active ? INK : PAPER * 0.5, key(local, direction));
	}
	return medallion(radius - 0.888, face, mix(GOLD * 0.47, accent, arc));
}

vec4 spell(vec2 point, vec3 accent) {
	float center = float(count - 1) * 0.5;
	float place = clamp(round(point.x / 0.69 + center), 0.0, float(count - 1));
	vec2 local = point - vec2(0.69 * (place - center), 0.0);
	float radius = length(local);
	bool solved = int(place) < revealed;
	bool current = int(place) == revealed;
	vec3 face = INK + tint.rgb * (solved ? 0.58 : 0.04);
	float mask = recall && !solved ? stroke(abs(local.x) + abs(local.y), 0.073) : key(local, glyphs[int(place)]);
	face = mix(face, solved ? INK : PAPER, mask);
	float halo = stroke(radius - 0.22, 0.011);
	face += halo * tint.rgb * (current ? 0.85 : 0.26);
	return medallion(radius - 0.327, face, current ? accent : GOLD * 0.57);
}

vec4 orbits(vec2 point, vec3 accent) {
	vec2 offset = abs(point);
	float edge = max(offset.y - 0.34, offset.x + 0.66 * offset.y - 1.52);
	float phase = point.x / 2.44 + 0.5;
	float lane = stroke(phase - target, window) * stroke(point.y, 0.25);
	vec3 face = INK + GOLD * 0.3 * stroke(point.y, 0.01);
	face = mix(face, accent, lane);
	face = mix(face, INK, key(point - vec2((target - 0.5) * 2.44, 0.0), target < 0.5 ? 3.0 : 1.0));
	vec2 star = abs(point - vec2((cursor - 0.5) * 2.44, 0.0));
	float ray = min(star.x + 3.0 * star.y, star.y + 2.0 * star.x);
	face = mix(face, INK, stroke(ray, 0.227));
	face = mix(face, vec3(2.5), stroke(ray, 0.171));
	return medallion(edge, face, accent * 0.72);
}

void fragment() {
	vec2 point = (UV - 0.5) * vec2(3.12, 1.86);
	vec3 accent = mix(GOLD, missed ? vec3(1.0, 0.053, 0.017) : tint.rgb * 1.45, pulse);
	vec4 paint;
	if (!primed) {
		paint = medallion(length(point) - 0.284, INK, tint.rgb);
	} else if (kind == 0) {
		paint = compass(point, accent);
	} else if (kind == 1) {
		paint = spell(point, accent);
	} else {
		paint = orbits(point, accent);
	}
	ALBEDO = paint.rgb;
	ALPHA = paint.a;
}
