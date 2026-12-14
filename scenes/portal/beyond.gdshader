shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

uniform float clock;
uniform float opening;
uniform sampler2D vapor : repeat_enable, filter_linear_mipmap;
uniform sampler2D destination : source_color, filter_linear, repeat_disable;

varying vec3 entry;
varying flat vec3 eye;

const vec3 JADE = vec3(0.045, 0.87, 0.68);
const vec3 PEARL = vec3(0.56, 1.0, 0.87);
const vec3 AMBER = vec3(1.0, 0.43, 0.089);
const float SPRING = 1.86;
const float RADIUS = 1.335;
const float CROWN = SPRING + RADIUS;
const float STONE = 0.0;
const float ALABASTER = 1.0;
const float CHANNEL = 2.0;
const float LANTERN = 3.0;
const float MOON = 4.0;
const float POOL = 5.0;

#include "res://scenes/portal/moonrise.gdshaderinc"

void vertex() {
	entry = VERTEX;
	eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

float molding(vec2 section, vec2 extent, float bevel) {
	vec2 offset = abs(section) - extent + bevel;
	return min(max(offset.x, offset.y), 0.0) + length(max(offset, vec2(0.0))) - bevel;
}

vec2 closer(vec2 left, float distance, float finish) {
	return distance < left.x ? vec2(distance, finish) : left;
}

vec2 arch(vec2 point) {
	float rise = point.y - SPRING;
	vec2 radial = vec2(abs(point.x), max(rise, 0.0));
	float angle = atan(radial.y, max(0.0001, radial.x));
	return vec2(length(radial) - RADIUS, min(point.y, SPRING) + angle * RADIUS);
}

float growth(float run) {
	return run - mix(-0.29, SPRING + RADIUS * PI * 0.5 + 0.43, opening);
}

vec2 gate(vec3 point) {
	vec2 sweep = arch(point.xy);
	float travel = growth(sweep.y);
	vec2 section = vec2(sweep.x, point.z);
	float run = sweep.y;
	float trunk = 1.0 - smoothstep(0.28, 1.52, run);
	float root = 1.0 - smoothstep(0.0, 0.69, run);
	float bud = smoothstep(3.21, 3.97, run);
	float curve = sin(run * 4.37 - 0.9);
	float bow = 0.039 * curve + 0.14 * root;
	float seam = abs(fract(run * 2.4) - 0.5) - 0.48;
	float chiselled = molding(section - vec2(bow * 0.41, 0.0), vec2(0.185 + 0.065 * root, 0.174), 0.064);
	float cut = (chiselled + seam * 0.417 + 0.038) * 0.707;
	vec2 frame = vec2(max(chiselled, cut), STONE);
	float inside = -0.185 - 0.027 * curve - 0.033 * bud;
	frame = closer(frame, length(section - vec2(inside, 0.028)) - 0.049, CHANNEL);
	float cleft = 0.093 + bow + 0.12 * bud;
	float front = 0.154 + 0.056 * sin(5.47 * run - 1.62);
	vec2 bough = section - vec2(cleft, front);
	frame = closer(frame, length(bough) - 0.082 - 0.061 * trunk, ALABASTER);
	frame = closer(frame, length(bough - vec2(0.078, -0.088)) - 0.07 - 0.074 * root, STONE);
	float tendril = 0.19 * cos(run * 3.07 + 0.32);
	float swelling = cos(run * 5.85 - 0.73);
	vec2 vine = section - vec2(tendril + 0.047 + 0.12 * root, 0.182 + 0.054 * swelling);
	float width = 0.056 + 0.025 * swelling + 0.071 * root;
	frame = closer(frame, length(vine) - width, ALABASTER);
	frame = closer(frame, length(vine - vec2(0.005, width)) - 0.014, CHANNEL);
	float reach = clamp((run - 1.64) * 0.82, 0.0, 1.0);
	float thorn = 0.14 + 0.34 * reach - 0.14 * sin(5.62 * reach);
	float tip = 0.114 * sin(PI * reach) - 0.006;
	frame = closer(frame, length(section - vec2(thorn, 0.015)) - tip, STONE);
	float crest = clamp((run - 3.04) * 1.67, 0.0, 1.0);
	float leaf = 0.069 + 0.42 * crest;
	frame = closer(frame, length(section - vec2(leaf, 0.034)) - 0.105 * sin(PI * crest) + 0.005, ALABASTER);
	vec3 pier = vec3(abs(point.x) - RADIUS, point.y, point.z);
	float foot = length(pier.xz - vec2(0.06, 0.0)) - 0.378 + 0.49 * max(0.0, pier.y - 0.17);
	frame = closer(frame, max(foot, pier.y - 0.83), STONE);
	vec3 lantern = pier - vec3(0.0, SPRING - 0.31, 0.377);
	lantern.x += 0.14 * sin(clock * 1.82) * (lantern.y - 0.31);
	float shade = length(lantern.xz);
	frame = closer(frame, length(vec2(shade, 0.66 * lantern.y)) + 0.17 * lantern.y - 0.104, LANTERN);
	float hood = length(vec2(shade, 0.73 * lantern.y)) - 0.151;
	float split = 0.18 - abs(lantern.y) - abs(lantern.x) * 0.95;
	frame = closer(frame, max(hood, split), STONE);
	frame = closer(frame, max(shade - 0.018, abs(lantern.y - 0.198) - 0.12), STONE);
	frame = closer(frame, length((pier - vec3(0.0, SPRING + 0.008, 0.189)) * vec3(1.0, 1.0, 0.34)) - 0.084, STONE);
	float chisel = 0.065 * sin(point.z * 9.0 + clock * 3.6) + 0.049 * sin(sweep.x * 11.0 - clock * 4.1);
	frame.x = max(frame.x, travel + chisel);
	float seat = smoothstep(1.18, 1.62, clock);
	vec3 jewel = abs(point - vec3(0.0, CROWN + 0.12 + 0.043 * sin(clock * 2.8), 0.329));
	float facet = max(max(jewel.x, jewel.z), 0.705 * (jewel.x + jewel.z));
	frame = closer(frame, (facet + 0.485 * jewel.y - 0.169 * seat + 0.02 * (1.0 - seat)) * 0.89, MOON);
	float leader = length(section - vec2(inside, 0.028)) - 0.034;
	frame = closer(frame, max(leader, travel - 0.18), CHANNEL);

	float radial = length(point.xz);
	float tide = smoothstep(0.0, 0.22, opening);
	vec2 base = vec2(radial, point.y + (1.0 - tide) * 0.24);
	vec2 dais = vec2(molding(base, vec2(1.666, 0.112), 0.036), STONE);
	dais = closer(dais, molding(base, vec2(1.57, 0.163), 0.042), STONE);
	dais = closer(dais, length(base - vec2(1.233, 0.144)) - 0.028, CHANNEL);
	float wave = sin(15.0 * radial + clock * 3.8) * sin(12.0 * point.x + 2.0 * clock);
	float lip = (0.123 + 0.041 * wave) * exp(-5.4 * abs(point.z)) * smoothstep(0.42, 0.71, opening);
	dais = closer(dais, max(base.x - 1.236, base.y - 0.174 - 0.008 * wave - lip), POOL);
	return frame.x < dais.x ? frame : dais;
}

vec3 normal_at(vec3 point) {
	vec2 offset = vec2(0.003, -0.003);
	return normalize(offset.xyy * gate(point + offset.xyy).x + offset.yyx * gate(point + offset.yyx).x
		+ offset.yxy * gate(point + offset.yxy).x + offset.xxx * gate(point + offset.xxx).x);
}

float inscription(vec2 sweep) {
	float index = floor(sweep.y * 2.4);
	vec2 letter = vec2(sweep.x + 0.056, fract(sweep.y * 2.4) * 0.417 - 0.214);
	letter.x += letter.y * (0.18 * cos(index * 3.2));
	letter.y *= sign(cos(index * 1.9));
	float line = max(abs(letter.x), abs(letter.y) - 0.089);
	float thorn = max(abs(letter.x) - 0.058, abs(letter.y - abs(letter.x) * 1.15 - 0.008));
	float leaf = abs(abs(letter.x) * 1.24 + abs(letter.y + 0.056) - 0.048);
	float notch = max(abs(letter.x) - 0.042, abs(abs(letter.y - 0.032) - abs(letter.x) * 0.65 - 0.013));
	if (mod(index, 3.0) == 1.0) {
		return min(line, notch);
	}
	if (mod(index, 3.0) == 2.0) {
		return min(thorn, min(line, leaf));
	}
	return min(leaf, abs(abs(letter.x) * 1.1 + abs(letter.y - 0.042) - 0.058));
}

vec3 patina(vec3 point, vec3 ray, float finish) {
	vec3 normal = normal_at(point);
	vec2 sweep = arch(point.xy);
	float wear = textureLod(vapor, point.xy * 0.41 + point.zy * 0.36, 0.0).r;
	float grain = textureLod(vapor, (point.xy + point.zy * 0.73) * 2.7, 0.0).r;
	vec3 lamp = normalize(vec3(-0.58, 0.77, 0.53));
	float daylight = max(dot(normal, lamp), 0.0);
	float rim = pow(1.0 - clamp(dot(-ray, normal), 0.0, 1.0), 3.0);
	vec3 pendant = vec3(abs(point.x) - RADIUS, point.y - SPRING + 0.31, point.z - 0.38);
	float flame = 1.0 + 0.08 * sin(7.7 * clock) + 0.08 * sin(14.1 * clock);
	float halo = flame / (1.0 + 19.0 * dot(pendant, pendant));
	float crest = length(point.xy - vec2(0.0, CROWN + 0.12));
	float surging = 0.5 + 0.5 * sin(sweep.y * 5.2 - clock * 3.57 + wear * 2.7);
	float current = 0.14 + 0.86 * surging * surging;
	vec3 midnight = vec3(0.008, 0.005, 0.021);
	vec3 stone = mix(midnight, vec3(0.051, 0.063, 0.123), wear);
	if (finish == ALABASTER) {
		stone = mix(vec3(0.044, 0.031, 0.075), vec3(0.248, 0.32, 0.374), wear);
	}
	float vein = abs(sin(21.0 * (sweep.x + point.z * 0.6) + 7.0 * wear + 0.79 * grain));
	stone *= 0.56 + 0.41 * grain + 0.2 * smoothstep(0.07, 0.17, vein);
	float contact = clamp(gate(point + normal * 0.11).x / 0.11, 0.0, 1.0);
	vec3 light = stone * (vec3(0.26, 0.31, 0.47) + daylight * 0.91 + halo * AMBER * 3.9);
	light *= 0.29 + contact * 0.71;
	light += PEARL * rim * 0.058 + AMBER * halo * 0.056;
	light += JADE * opening * (0.39 * exp(-7.3 * crest) + (0.024 + 0.042 * current) * exp(-13.0 * abs(sweep.x + 0.18)));
	if (finish == STONE && point.y > 0.47 && abs(point.z) < 0.19 && (point.y > 1.89 || point.y < 1.28) && sweep.y < 3.74) {
		float mark = inscription(sweep);
		light *= 0.32 + 0.68 * smoothstep(0.012, 0.026, mark);
		light += mix(JADE, PEARL, current) * (0.064 + 0.65 * current) * (1.0 - smoothstep(0.004, 0.012, mark));
	}
	if (finish == CHANNEL) {
		light = mix(JADE, PEARL, rim) * (0.11 + current * 0.94);
	}
	if (finish == LANTERN) {
		light = mix(AMBER, vec3(1.0, 0.69, 0.221), abs(normal.z)) * 1.21 * flame;
	}
	if (finish == MOON) {
		light = mix(vec3(0.025, 0.064, 0.19), JADE, daylight) + PEARL * (1.4 * exp(-14.0 * crest) + 0.63 * rim);
	}
	return light + PEARL * 1.45 * exp(-9.0 * abs(growth(sweep.y))) * smoothstep(0.09, 0.25, point.y);
}

void fragment() {
	vec3 ray = normalize(entry - eye);
	vec3 start = entry + ray * 0.0005;
	start.y += 1.94;
	float span = ray.z * start.z < 0.0 ? -start.z / ray.z : 0.0;
	vec2 center = start.xy + ray.xy * span;
	float rise = smoothstep(0.63, 1.62, clock);
	float tide = sin(PI * rise);
	float curl = 0.067 * sin(center.x * 8.7 + clock * 5.7) + 0.094 * sin(center.x * 4.9 - clock * 6.3);
	float crest = 3.34 * rise + tide * (curl + 0.59 * center.x * center.x - 0.17);
	bool inside = span > 0.0 && center.y <= crest && center.y > 0.0 && arch(center).x < -0.13;
	float limit = inside ? span : 6.0;
	float depth = 0.0;
	vec2 hit = vec2(1.0);
	vec3 point = start;
	for (int march = 0; march < 80; march++) {
		point = start + ray * depth;
		if (depth > limit || point.y < 0.0 || max(abs(point.x), abs(point.z)) > 2.14) {
			break;
		}
		hit = gate(point);
		if (hit.x < 0.0025) {
			break;
		}
		depth += hit.x * 0.68;
	}
	vec3 color;
	if (hit.x < 0.0025 && hit.y == POOL) {
		color = shallows(point.xz, SCREEN_UV);
	} else if (hit.x < 0.0025) {
		color = patina(point, ray, hit.y);
	} else if (inside) {
		point = vec3(center, 0.0);
		color = textureLod(destination, SCREEN_UV, 0.0).rgb;
		color += veil(center, arch(center));
		float foam = crest - center.y;
		color += (JADE + PEARL) * 0.84 * exp(-12.0 * foam);
		color += PEARL * tide * 0.84 * exp(-64.0 * abs(foam - 0.17 - curl));
	} else {
		discard;
	}
	point.y -= 1.94;
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(point, 1.0);
	DEPTH = clip.z / clip.w;
	float pulse = exp(-abs(clock - 1.62) * 10.0);
	ALBEDO = color * (1.0 + pulse * 1.15);
}
