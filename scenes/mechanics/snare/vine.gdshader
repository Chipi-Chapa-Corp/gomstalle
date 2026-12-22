shader_type spatial;
render_mode cull_disabled;

uniform vec2 span;
uniform mat4 left_peg;
uniform mat4 right_peg;
uniform vec3 left_socket;
uniform vec3 right_socket;
uniform mat4 spool;
uniform vec2 unfold;
uniform float payout;
uniform float settle;
uniform vec3 trailing;
uniform mat4 stance;
uniform float spring;
uniform float life = 1.0;
uniform float brush;

varying vec3 rest;
varying float sap;
varying float cord;
varying float height;

vec3 unwind(vec3 point, vec4 guide) {
	float sine = sin(guide.w);
	float cosine = cos(guide.w);
	float run = 0.5 + 0.37 * sine + 0.13 * asin(clamp(sine, -1.0, 1.0)) * (2.0 / PI);
	float strand = sign(cosine);
	vec3 start = left_peg[3].xyz;
	vec3 finish = right_peg[3].xyz;
	vec2 feed = vec2(distance(start, spool[3].xyz), distance(finish, spool[3].xyz));
	feed = mix(clamp(feed / 3.19, vec2(0.055), vec2(0.5)), vec2(0.5), payout);
	float wound = clamp(run, feed.x, 1.0 - feed.y);
	float angle = TAU * (6.0 * wound + 0.5);
	vec3 radial = vec3(cos(angle), sin(angle), 0.0);
	vec3 turn = radial * (0.072 + 0.008 * strand);
	turn.z = 0.061 * (wound - 0.5);
	vec3 guide_point = (spool * vec4(turn, 1.0)).xyz;
	float along = min(1.0, min(run / feed.x, (1.0 - run) / feed.y));
	vec3 peg = run < 0.5 ? start : finish;
	vec3 cable = mix(peg, guide_point, along);
	float bow = 4.0 * along * (1.0 - along);
	cable.y -= bow * (0.022 + 0.115 * distance(peg, guide_point));
	cable.z -= bow * strand * (0.008 + 0.104 * payout);
	vec3 across = normalize(vec3(sine * span.y, 0.0, -cosine * span.x));
	vec3 offset = point - guide.xyz;
	vec3 winding = mat3(spool) * (radial * dot(offset, across) + vec3(0.0, 0.0, offset.y));
	vec3 core = mix(offset * 0.42, winding * 0.18, smoothstep(0.86, 1.0, along));
	vec3 landing = point + trailing * run;
	vec3 line = mix(cable + core, landing, settle);
	line.y += sin(PI * settle) * sin(PI * run) * (0.061 - 0.073 * strand);
	line.y = max(line.y, min(point.y, 0.012));
	return line;
}

void vertex() {
	rest = VERTEX;
	float part = COLOR.a;
	float moving = smoothstep(0.49, 0.69, part);
	cord = step(0.27, part);
	if (settle < 1.0 || unfold.y < 1.0) {
		if (part > 0.75) {
			VERTEX = unwind(rest, CUSTOM0);
		} else {
			bool left = CUSTOM0.w < 0.0;
			mat4 peg = left ? left_peg : right_peg;
			float open = left ? unfold.x : unfold.y;
			vec3 socket = left ? left_socket : right_socket;
			vec3 stem = rest - socket;
			float slide = smoothstep(0.0, 0.57, open);
			float flex = smoothstep(0.32, 1.0, open);
			vec3 hinge = mix(CUSTOM0.xyz, stem, vec3(flex, slide, flex));
			hinge.y += 0.31 * (length(CUSTOM0.xz) - length(stem.xz)) * sin(PI * flex);
			VERTEX = (peg * vec4(hinge, 1.0)).xyz;
			NORMAL = mat3(peg) * NORMAL;
		}
	}
	if (spring > 0.0) {
		vec2 circle = rest.xz / span;
		vec2 square = circle * circle;
		float cuff = mix(1.0, inversesqrt(sqrt(max(0.1, dot(square, square)))), 0.81);
		vec3 hoop = vec3(circle.x * 1.218 * cuff, 0.577 + 0.51 * rest.y, circle.y * 0.56 * cuff);
		vec3 drawn = (stance * vec4(hoop, 1.0)).xyz;
		VERTEX = mix(rest, drawn, spring * moving);
		VERTEX.x -= sign(rest.x) * (1.0 - moving) * spring * smoothstep(0.12, 0.51, rest.y) * 0.074;
		VERTEX.y += moving * 0.21 * sin(PI * spring);
		NORMAL = normalize(mix(NORMAL, mat3(stance) * NORMAL, spring * moving));
	}
	sap = moving * sin(PI * spring);
	VERTEX.y *= 1.0 - 0.44 * brush;
	VERTEX.y = mix(-0.085, VERTEX.y, life);
	height = VERTEX.y;
}

#include "res://scenes/actors/folk/zoom.gdshaderinc"
void fragment() {
	fade_near_camera(INV_VIEW_MATRIX[3].xyz, FRAGCOORD.xy);
	float part = COLOR.a;
	float foliage = step(0.07, part) * (1.0 - step(0.15, part));
	float bead = step(0.15, part) * (1.0 - step(0.26, part));
	float tracer = step(0.86, part) * (1.0 - step(0.94, part));
	float stripe = dot(rest, vec3(168.0, 26.0, -89.0));
	stripe += 1.7 * sin(dot(rest, vec3(31.0, 43.0, 16.0)));
	float grain = sin(stripe) * (1.0 - smoothstep(0.7, 3.8, fwidth(stripe)));
	float wear = sin(rest.y * 151.0 + rest.x * 14.0) * sin(1.7 * stripe);
	vec3 dye = pow(max(COLOR.rgb, 0.0), vec3(2.2));
	vec3 moss = mix(vec3(0.51, 0.63, 0.27), vec3(0.45, 0.7, 0.46), cord);
	dye = mix(dye, mix(dye * moss, vec3(0.089, 0.135, 0.054), 0.45), brush);
	float fiber = 0.94 + grain * 0.17 + wear * 0.07;
	ALBEDO = dye * fiber * mix(0.57, 1.0, smoothstep(0.0, 0.044, height));
	ROUGHNESS = 0.89 - 0.55 * bead;
	SPECULAR = 0.19 + 0.16 * bead;
	BACKLIGHT = dye * foliage * 0.59;
	EMISSION = dye * fiber * (1.0 - brush * 0.82) * (0.064 + 0.21 * cord + 0.056 * tracer + 0.35 * bead + 0.038 * foliage + 1.35 * sap);
}
