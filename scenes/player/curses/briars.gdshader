shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://scenes/player/curses/spell.gdshaderinc"

uniform float reach;
varying flat float branch;
varying float growth;
varying float light;
varying float vein;

vec3 briar(float stem, float along) {
	float seed = stem * 2.39;
	float inner = step(12.0, stem);
	float height = (1.19 + 0.32 * sin(seed) - 0.4 * inner);
	float sway = sin(age * 3.1 + seed) * 0.042;
	float angle = seed + (0.32 + 0.23 * sin(seed * 7.0)) * along + sway * along + 0.077 * sin(along * 7.8 + seed);
	float hook = smoothstep(0.65, 1.0, along);
	float distance_out = mix(2.07, 1.08, inner) - 1.07 * (1.0 - smoothstep(0.0, 0.59, along)) - 0.65 * hook;
	float level = height * (1.25 * pow(max(along, 0.0), 1.8) - 0.51 * hook * hook);
	return vec3(radial(angle) * distance_out, level - 0.04 + 0.074 * sin(along * 13.0 + seed)).xzy;
}

void vertex() {
	float index = INSTANCE_CUSTOM.x;
	float stem = mod(index, 18.0);
	branch = floor(index / 18.0);
	float seed = stem * 2.39;
	float sprout = age - 0.65 - 0.058 * (1.0 + cos(seed * 3.0));
	float retract = smoothstep(3.65, 4.0, age);
	float alive = smoothstep(0.0, 0.34, sprout) * (1.0 - retract);
	float angle = TAU * UV.x;
	float along = UV.y;
	float attach = 0.12 + branch * 0.117;
	float tip = branch < 1.0 ? along * alive : attach;
	vec3 knot = briar(stem, tip);
	vec3 tangent = normalize(briar(stem, tip + 0.01) - briar(stem, tip - 0.01));
	vec3 around = vec3(-sin(seed), 0.0, cos(seed));
	vec3 normal = normalize(cross(tangent, around));
	vec3 binormal = cross(normal, tangent);
	growth = along;
	vein = 0.0;
	if (branch < 1.0) {
		float radius = (0.115 + 0.014 * sin(32.0 * tip)) * pow(1.0 - along, 0.63) * alive;
		float twist = angle + 4.0 * along;
		vec3 bark = normal * cos(twist) + binormal * sin(twist);
		VERTEX = knot + radius * bark;
		light = bark.y * 0.47 + 0.56;
		vein = cos(angle * 3.0 + 1.34 * sin(tip * 17.0));
	} else if (branch < 7.0) {
		float unfold = smoothstep(attach - 0.14, attach + 0.1, alive);
		float twist = 2.68 * branch + 0.31 * sin(seed);
		vec3 thorn = normal * cos(twist) + binormal * sin(twist);
		vec3 edge = cross(tangent, thorn);
		float leaf = mod(branch, 3.0) == 1.0 ? 1.0 : 0.0;
		float size = 0.29 + INSTANCE_CUSTOM.y * 0.2 + leaf * 0.13;
		float width = mix(pow(1.0 - along, 1.77), bell_curve(along), leaf) * 0.093;
		float back = along * (0.18 - along * 0.8 + leaf * 0.84);
		vec3 point = thorn * (along + 0.16 * sin(along * PI)) + tangent * back;
		vec3 ridge = edge * sin(angle) + tangent * cos(angle) * (1.0 - 0.76 * leaf);
		VERTEX = knot + unfold * (size * point + width * ridge);
		light = 0.55 + 0.45 * ridge.y;
		vein = leaf * pow(abs(cos(angle)), 18.0);
	} else {
		float drift = fract(age * 0.78 + INSTANCE_CUSTOM.z);
		float dispatch = smoothstep(0.02, 0.59, age - 0.09 * INSTANCE_CUSTOM.w);
		float burst = smoothstep(0.6, 0.95, age);
		float zone = mix(2.13, 0.46 + 1.67 * INSTANCE_CUSTOM.y, burst);
		vec2 site = radial(seed + drift * burst * 0.43 + branch * 0.12) * zone;
		vec3 center = vec3(site, 0.12 + drift * (0.18 + burst * 1.66)).xzy;
		center = mix(vec3(0.0, 1.15, -reach), center, dispatch);
		center.y += sin(PI * dispatch) * (0.34 + 0.86 * INSTANCE_CUSTOM.y);
		float size = bell_curve(drift) * (0.061 - 0.034 * burst) * (1.0 - retract);
		vec3 seedling = vec3(radial(angle) * bell_curve(along), (along - 0.5) * 4.1).xzy;
		VERTEX = center + seedling * size * smoothstep(0.0, 0.12, age);
		light = 1.0;
	}
}

void fragment() {
	float sap = 0.5 + 0.5 * sin(age * 6.0 - growth * 11.0);
	vec3 gold = vec3(1.98, 0.69, 0.042);
	vec3 orange = vec3(1.02, 0.112, 0.003);
	if (branch < 1.0) {
		float split = smoothstep(0.61, 0.91, vein) * (0.39 + sap * 0.82);
		ALBEDO = vec3(0.052, 0.013, 0.014) * (0.31 + light) + orange * split + gold * pow(growth, 12.0);
	} else if (branch < 7.0) {
		bool leaf = mod(branch, 3.0) == 1.0;
		vec3 bark = leaf ? vec3(0.28, 0.046, 0.003) : vec3(0.113, 0.012, 0.007);
		float striation = leaf ? 0.041 * sin(growth * 41.0 + vein * 3.0) : 0.0;
		ALBEDO = bark * (0.22 + 0.99 * light) + mix(orange, gold, growth) * (pow(growth, 3.4) + vein * sap * 0.36 + striation);
	} else {
		ALBEDO = mix(orange, gold, growth) * 1.86;
	}
}
