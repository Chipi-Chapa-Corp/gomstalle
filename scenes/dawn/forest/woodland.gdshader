shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D faults : repeat_enable, filter_linear_mipmap;
uniform float wind = 0.0;
varying vec3 world;
varying vec3 local;
varying vec3 orientation;

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	orientation = MODEL_NORMAL_MATRIX * NORMAL;
	VERTEX.x += wind * VERTEX.y * sin(dot(world.xz, vec2(0.64, 0.92)) + TIME * 1.8);
}

#include "res://scenes/dawn/cutaway.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	vec3 paint = COLOR.rgb;
	ROUGHNESS = 0.83;
	SPECULAR = 0.065;
	if (COLOR.a < 0.25) {
		float knot = texture(grain, UV * vec2(0.123, 0.061)).r;
		vec2 twist = UV * vec2(0.38, 0.081) + (knot - 0.5) * vec2(0.102, 0.037);
		float cut = texture(grain, twist).r;
		float fiber = texture(grain, twist * vec2(6.6, 2.67)).r;
		float chip = texture(grain, UV * vec2(1.75, 1.14)).r;
		float facets = texture(faults, twist + vec2(fiber * 0.009, cut * 0.081)).r;
		float line = twist.x * 17.4 + cut * 0.78 + fiber * 0.124 + chip * 0.058;
		float slot = abs(fract(line) - 0.5);
		float distance_fade = 1.0 - smoothstep(0.19, 0.65, fwidth(line));
		float split = 1.0 - smoothstep(0.031, 0.119, slot);
		float bevel = smoothstep(0.103, 0.14, slot) * (1.0 - smoothstep(0.14, 0.216, slot));
		float grooves = (bevel * 0.16 - split * 0.39) * distance_fade;
		paint *= 0.23 + cut * 0.38 + fiber * 0.39 + chip * 0.33 + 0.23 * smoothstep(0.08, 0.21, facets) + grooves + 0.14 * smoothstep(0.67, 0.76, chip);
		float moss = smoothstep(0.94, 1.06, knot + chip * 0.48 + cut * 0.24 + orientation.y * 0.15 - clamp(local.y * 0.066, 0.0, 0.38));
		paint = mix(paint, vec3(0.31, 0.327, 0.145) * (chip + 0.37), moss);
		ROUGHNESS = 0.86 - 0.23 * bevel;
		SPECULAR = 0.12;
	} else if (COLOR.a < 0.6) {
		vec3 weight = orientation * orientation;
		weight /= dot(weight, vec3(1.0));
		float rock = dot(weight, vec3(texture(grain, world.yz * 0.21).r, texture(grain, world.xz * 0.17).r, texture(grain, world.xy * 0.21).r));
		float chip = texture(grain, world.xz + world.y * vec2(-0.88, 0.36)).r;
		float moss = smoothstep(0.72, 0.78, local.y + (rock - 0.5) * 1.4 + (chip - 0.5) * 0.6);
		float seam = texture(faults, (world.xy + world.zy * 0.7) * vec2(0.11, 0.23) + rock * 0.056).r;
		paint *= 0.57 + 0.22 * smoothstep(0.39, 0.45, rock) + 0.16 * smoothstep(0.58, 0.63, rock) + 0.24 * chip + 0.19 * smoothstep(0.01, 0.08, seam);
		paint = mix(paint, vec3(0.295, 0.357, 0.14) * (chip + 0.47), moss);
		ROUGHNESS = 0.57 + 0.23 * chip;
		SPECULAR = 0.27;
	} else if (COLOR.a < 0.8) {
		vec2 tuft = world.xz + world.y * vec2(-0.74, 0.59);
		float clump = texture(grain, tuft * 0.77).r;
		float spores = texture(grain, tuft * 3.43).r;
		paint *= 0.46 + 0.56 * clump + 0.42 * spores + 0.29 * smoothstep(0.65, 0.69, spores);
	} else {
		vec2 point = world.xz + world.y * vec2(0.47, 0.72);
		float brush = texture(grain, point * 0.29).r;
		float fleck = texture(grain, point * 1.35).r;
		float vein = (1.0 - smoothstep(0.015, 0.086, abs(UV.x))) * smoothstep(0.02, 0.24, UV.y);
		float side = UV.y * 7.0 - abs(UV.x) * 1.45 + brush * 0.23;
		float stripes = (1.0 - smoothstep(0.025, 0.12, abs(fract(side) - 0.5))) * (1.0 - smoothstep(0.14, 0.52, fwidth(side)));
		paint *= 0.69 + brush * 0.36 + fleck * 0.21 + 0.22 * vein + 0.116 * stripes;
	}
	ALBEDO = pow(clamp(paint, 0.0, 1.0), vec3(2.2));
}
