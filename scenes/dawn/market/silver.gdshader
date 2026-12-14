shader_type spatial;
render_mode unshaded;

uniform sampler2D reflection : source_color, filter_linear;
uniform bool reflecting;

#include "res://scenes/dawn/cutaway.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	float radius = length((UV - 0.5) * 2.0);
	if (radius > 1.0) {
		discard;
	}
	vec3 haze = mix(vec3(0.14, 0.09, 0.12), vec3(0.056, 0.071, 0.111), UV.y);
	vec3 silver = haze;
	if (reflecting) {
		vec3 scene = texture(reflection, vec2(1.0 - UV.x, UV.y)).rgb;
		silver = mix(haze, scene, 0.91) * 1.25;
	}
	float bevel = 1.0 - smoothstep(0.79, 1.0, radius);
	ALBEDO = silver * (0.53 + bevel * 0.47);
}
