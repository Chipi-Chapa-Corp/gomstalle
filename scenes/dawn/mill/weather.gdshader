shader_type spatial;
render_mode diffuse_burley, cull_disabled;

uniform sampler2D field : repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying float elevation;

void vertex() {
	local = VERTEX;
	elevation = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

#include "res://scenes/dawn/cutaway.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	vec3 tint = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	vec2 surface = local.xz + local.y * vec2(-0.49, 0.86);
	float stain = texture(field, surface * 0.24).r;
	float chips = texture(field, surface * 1.52).r;
	float flecks = texture(field, surface * 4.2).r;
	float wet = 1.0 - smoothstep(0.0, 0.52, elevation + 0.32 * (stain - 0.5));
	float relief = 0.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	SPECULAR = 0.19 + wet * 0.22;
	ROUGHNESS = 0.83 - wet * 0.43;
	if (COLOR.a > 0.95) {
		vec3 amber = tint * mix(vec3(1.0, 0.5, 0.22), vec3(1.0, 1.1, 1.0), stain);
		EMISSION = amber * (1.01 + 1.2 * chips);
		tint *= 0.16;
	} else if (COLOR.a > 0.5) {
		float facets = floor((0.7 * stain + 0.3 * chips) * 7.0) / 7.0;
		float lichen = smoothstep(0.63, 0.72, stain + 0.36 * (chips - 0.5));
		tint = mix(tint, vec3(0.098, 0.129, 0.046), lichen);
		tint *= 0.31 + 0.92 * facets + 0.32 * flecks;
		relief = (chips + 0.64 * facets) * 0.014;
	} else if (COLOR.a > 0.25) {
		vec2 grain = UV * vec2(1.05, 0.18);
		float warp = texture(field, grain * 0.67).r;
		grain.x += 0.089 * warp + chips * 0.012;
		float rings = texture(field, grain).r;
		float fibre = texture(field, grain * vec2(3.92, 1.14)).r;
		float groove = abs(fract(18.0 * grain.x + 0.67 * rings) - 0.5);
		float split = (1.0 - smoothstep(0.0, 0.115 + fwidth(groove), groove)) * smoothstep(0.47, 0.64, fibre);
		float wear = smoothstep(0.38, 0.64, stain + 0.21 * (fibre - 0.5));
		tint = mix(tint, vec3(0.091, 0.073, 0.065), wear * 0.46);
		tint *= (0.32 + 0.48 * rings + 0.58 * fibre + 0.24 * flecks - 0.51 * split);
		relief = 0.005 * (rings + 0.52 * fibre - 0.78 * split);
	} else {
		tint *= 0.58 + 0.63 * chips + 0.23 * flecks;
	}
	vec3 gradient = dFdx(relief) * dFdy(VERTEX) - dFdy(relief) * dFdx(VERTEX);
	NORMAL = normalize(NORMAL + cross(NORMAL, gradient) / max(0.000001, length(cross(dFdx(VERTEX), dFdy(VERTEX)))));
	ALBEDO = tint * (1.0 - 0.46 * wet);
}
