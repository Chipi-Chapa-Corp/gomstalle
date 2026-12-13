shader_type spatial;
#include "res://scenes/world/cutaway.gdshaderinc"
#include "res://scenes/world/finish.gdshaderinc"

uniform sampler2D palette : source_color, filter_linear_mipmap, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform bool masonry;
varying vec3 world;
varying vec3 face;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	if (obstructs_focus(world, PROJECTION_MATRIX, SCREEN_UV, VIEWPORT_SIZE)) {
		discard;
	}
	ALBEDO = texture(palette, UV).rgb * tint.rgb;
	ROUGHNESS = 0.67;
	if (masonry && abs(face.y) < 0.2 && ALBEDO.r < ALBEDO.b * 1.25) {
		vec2 plane = vec2(abs(face.x) > abs(face.z) ? world.z : world.x, world.y);
		float row = floor(plane.y / 0.55);
		float width = mix(0.89, 1.44, variation(vec2(7.21, row)));
		vec2 size = vec2(width, 0.55);
		vec2 block = plane / size;
		block.x += variation(vec2(row, 2.71));
		float tone = variation(floor(block));
		vec2 center = (fract(block) - 0.5) * size;
		vec2 gap = 0.5 * size - abs(center);
		float tooth = texture(grain, plane * 0.6).r;
		float damp = texture(grain, plane * vec2(0.166, 0.052)).r;
		float chisel = texture(grain, center * vec2(0.172, 0.39) + tone).r;
		float vein = texture(grain, vec2(plane.x * 0.058, plane.y * 0.41 + 0.078 * damp) + tone).r;
		float drip = texture(grain, plane * vec2(0.42, 0.036)).r;
		float corner = 0.035 + 0.085 * smoothstep(0.49, 0.78, tooth);
		float edge = min(min(gap.x, gap.y), (gap.x + gap.y - corner) * 0.707107);
		edge += (tooth - 0.5) * 0.04 - 0.038 * smoothstep(0.68, 0.84, tooth);
		float joint = smoothstep(0.002, 0.024, edge);
		float lip = 1.0 - smoothstep(0.009, 0.073, edge);
		float erosion = smoothstep(0.0, 0.62, damp - world.y * 0.38 + 0.2);
		vec3 hue = mix(vec3(0.63, 0.70, 0.8), vec3(1.22, 1.12, 0.96), tone);
		vec3 stone = ALBEDO * hue * (0.57 + 0.36 * chisel + 0.22 * tooth + 0.23 * damp);
		stone *= 0.77 + 0.37 * vein + 0.12 * smoothstep(0.36, 0.73, vein);
		stone *= mix(vec3(1.0), vec3(0.51, 0.60, 0.57), smoothstep(0.6, 0.87, drip + (tooth - 0.5) * 0.18));
		stone *= mix(vec3(1.0), vec3(0.48, 0.54, 0.53), erosion);
		stone *= 1.0 + lip * (gap.y < gap.x ? sign(center.y) * 0.28 : 0.035);
		float rail = min(abs(plane.y - 1.1), abs(plane.y - 3.3));
		float bevel = 1.0 - smoothstep(0.061, 0.11, rail);
		float flute = stripe(rail - 0.078, 0.014, 0.013);
		float seam = stripe(rail, 0.018, 0.013);
		vec3 moulding = ALBEDO * vec3(0.66, 0.65, 0.7) * (0.68 + tooth * 0.58 - flute * 0.57);
		moulding = mix(moulding, vec3(0.325, 0.149, 0.043) * (0.44 + damp), seam);
		ALBEDO = mix(mix(ALBEDO * 0.24, stone, joint), moulding, bevel);
		METALLIC = seam * 0.52;
		ROUGHNESS = 0.87 - 0.19 * chisel - seam * 0.28;
		EMISSION = ALBEDO * (0.026 + seam * 0.087);
		float height = mix(0.009 * chisel + 0.008 * vein - lip * 0.021, 0.018 - flute * 0.007, bevel);
		NORMAL = relief(VERTEX, NORMAL, height + tooth * 0.002);
	} else if (masonry && face.y > 0.84 && world.y > 3.44) {
		vec2 inset = abs(mod(world.xz + 2.0, 4.0) - 2.0);
		float along = inset.x < inset.y ? world.z : world.x;
		float joint = stripe(fract(along * 0.8) - 0.5, 0.012, 0.012);
		float rim = stripe(min(inset.x, inset.y) - 0.385, 0.033, 0.016);
		float flint = texture(grain, world.xz * 0.22).r;
		float tone = variation(vec2(floor(along * 0.8 + 0.5), 1.17));
		ALBEDO = vec3(0.069, 0.091, 0.129) * (0.54 + 0.52 * flint + 0.31 * tone + 0.33 * rim - 0.45 * joint);
		EMISSION = ALBEDO * 0.12;
		ROUGHNESS = 0.82;
		NORMAL = relief(VERTEX, NORMAL, 0.003 * flint - 0.008 * joint + 0.004 * rim);
	}
}
