shader_type spatial;
#include "res://scenes/world/cutaway.gdshaderinc"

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
		vec2 block = plane / vec2(1.0, 0.5);
		block.x += floor(block.y) * 0.5;
		vec2 center = fract(block) - 0.5;
		vec2 gap = (0.5 - abs(center)) * vec2(1.0, 0.5);
		float tone = fract(dot(floor(block), vec2(0.618, 0.37)));
		float wear = texture(grain, plane / 4.5).r;
		float distance_to_grout = min(gap.x, gap.y) + (wear - 0.5) * 0.02;
		float joint = smoothstep(0.004, 0.027, distance_to_grout);
		float lip = 1.0 - smoothstep(0.012, 0.047, distance_to_grout);
		float facet = gap.y < gap.x ? sign(center.y) : sign(center.x) * 0.4;
		ALBEDO *= mix(0.36, 0.77 + 0.18 * tone + 0.22 * wear + 0.32 * facet * lip, joint);
		ROUGHNESS = 0.86 - 0.18 * wear;
	}
}
