shader_type spatial;
render_mode diffuse_burley;

uniform float radius = 10.4;
uniform float dais = 1.55;
uniform float warmth : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec2 field;

#include "res://scenes/dawn/materials/ink.gdshaderinc"

vec2 scatter(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.xx + seed.yz) * seed.zy);
}

vec4 flags(vec2 point) {
	vec2 cell = floor(point);
	float nearest = 8.0;
	float second = 8.0;
	vec2 owner = cell;
	for (int row = -1; row <= 1; row++) {
		for (int column = -1; column <= 1; column++) {
			vec2 neighbour = cell + vec2(float(column), float(row));
			vec2 offset = point - neighbour - 0.18 - 0.64 * scatter(neighbour);
			float span = length(offset);
			if (span < nearest) {
				second = nearest;
				nearest = span;
				owner = neighbour;
			} else if (span < second) {
				second = span;
			}
		}
	}
	return vec4(second - nearest, nearest, scatter(owner));
}

vec4 setts(float reach, float angle) {
	const float COURSE = 0.34;
	float course = floor(reach / COURSE);
	float count = floor(TAU * (course + 0.5) * COURSE / 0.46);
	float along = angle / TAU * count + 0.5 * mod(course, 2.0);
	vec2 inside = abs(vec2(fract(reach / COURSE), fract(along)) - 0.5);
	vec2 gap = (0.5 - inside) * vec2(1.0, 1.35);
	float edge = min(gap.x, gap.y) - 0.06 * (1.0 - smoothstep(0.0, 0.22, max(gap.x, gap.y)));
	return vec4(edge * 1.35, length(inside), scatter(vec2(course, mod(floor(along), count))));
}

vec4 stones(vec2 point) {
	float reach = length(point);
	const float RING = 3.74;
	return reach < RING ? setts(reach, atan(point.y, point.x) + PI) : flags(point * 1.62);
}

float relief(vec4 stone, vec2 point) {
	float dome = smoothstep(0.02, 0.3, stone.x);
	return dome * (0.8 + 0.4 * stone.z) + 0.16 * texture(noise, point * 0.7).r * dome;
}

void vertex() {
	field = VERTEX.xz;
}

void fragment() {
	float reach = length(field);
	vec4 broad = texture(noise, field / 9.0);
	vec4 close = texture(noise, field / 1.9);
	vec4 stone = stones(field);
	float brim = radius - 1.9 * broad.r - 0.9 * stone.w;
	if (reach > brim + 0.9 || (reach > brim && stone.x < 0.12)) {
		discard;
	}
	const vec2 STEP = vec2(0.012, 0.0);
	float near = smoothstep(22.0, 5.0, length(VERTEX));
	float height = relief(stone, field);
	vec2 slope = vec2(relief(stones(field + STEP.xy), field + STEP.xy), relief(stones(field + STEP.yx), field + STEP.yx)) - height;
	float inlay = reach < 3.74 ? 1.0 : 0.0;
	float course = floor(reach / 0.34);
	vec3 slate = mix(vec3(0.118, 0.104, 0.108), vec3(0.245, 0.205, 0.178), stone.z);
	slate = mix(slate, vec3(0.132, 0.15, 0.17), step(0.78, stone.w));
	vec3 fired = mix(vec3(0.235, 0.1, 0.062), vec3(0.3, 0.165, 0.085), stone.z);
	fired = mix(fired, vec3(0.34, 0.27, 0.19), step(0.5, mod(course, 4.0) / 3.0 - 0.45));
	vec3 color = mix(slate, fired, inlay * 0.82);
	float crumb = ink_grain(field * 9.0 + stone.zw * 31.0);
	float strata = ink_wash(field * mat2(vec2(1.4, 0.5), vec2(-3.6, 5.2)) * 0.8 + stone.zw * 17.0);
	color *= (0.8 + 0.26 * broad.g) * (1.0 + 0.95 * crumb) * mix(0.82, 1.12, ink_edge(strata + 0.35 * crumb - 0.52));
	float chipped = stone.x + 0.11 * crumb;
	float seam = 1.0 - ink_edge(chipped - 0.075);
	color *= 1.0 + 0.6 * (ink_edge(chipped - 0.075) - ink_edge(chipped - 0.115)) * (1.0 - smoothstep(0.02, 0.07, fwidth(chipped)));
	float bearing = stone.w * TAU;
	float fissure = abs(fract(dot(field, vec2(cos(bearing), sin(bearing))) * 0.9 + 0.22 * ink_wash(field * 5.0) + 0.16 * crumb + stone.z * 7.0) - 0.5) - 0.007;
	color *= mix(1.0, 0.5, ink_edge(-fissure) * step(0.72, stone.z) * (1.0 - smoothstep(0.03, 0.1, fwidth(fissure))));
	float moss = seam * smoothstep(0.38, 0.62, broad.b + 0.25 * close.g) * smoothstep(3.0, 7.0, reach);
	vec3 joint = mix(vec3(0.03, 0.022, 0.018), vec3(0.05, 0.075, 0.018), moss);
	color = mix(color, joint, seam);
	float wet = smoothstep(0.5, 0.66, broad.g * 0.7 + broad.r * 0.45) * (1.0 - seam * 0.4);
	color *= 1.0 - 0.42 * wet;
	ALBEDO = color;
	ROUGHNESS = mix(0.72 + 0.14 * seam, 0.2 + 0.12 * close.g, wet * 0.85);
	SPECULAR = mix(0.24, 0.56, wet);
	vec3 lean = (VIEW_MATRIX * vec4(-slope.x, 0.0, -slope.y, 0.0)).xyz;
	NORMAL = normalize(NORMAL + lean * 2.6 * near * (1.0 - 0.55 * wet));
	AO = mix(1.0, 0.45 + 0.55 * smoothstep(0.0, 0.2, stone.x), near) * mix(0.55, 1.0, smoothstep(dais, dais + 0.8, reach));
	AO_LIGHT_AFFECT = 0.55;
	EMISSION = color * vec3(1.0, 0.52, 0.2) * warmth * 0.5 * exp(-reach * 0.32);
}
