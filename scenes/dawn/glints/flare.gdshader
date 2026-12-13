shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, fog_disabled, cull_disabled;

#include "sun.gdshaderinc"

uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform float sunrise;
varying flat vec3 glass;
varying flat vec2 axis;

void vertex() {
	vec4 source = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * sun_direction(sunrise), 0.0);
	vec2 offset = source.xy / max(source.w, 0.001);
	vec2 aspect = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0);
	float angle = length(offset / aspect);
	float visible = 0.0;
	bool own_lens = distance(NODE_POSITION_VIEW, vec3(0.0, 0.0, -1.0)) < 0.01;
	if (own_lens && source.w > 0.0 && angle < 1.15 && abs(offset.y) < 1.0) {
		vec2 radius = vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]) * 0.015 / source.w;
		for (int index = 0; index < 37; index++) {
			float turn = float(index) * 2.4;
			vec2 sample_uv = offset * 0.5 + 0.5 + vec2(cos(turn), sin(turn)) * radius * sqrt(float(index) / 37.0);
			float sky = step(textureLod(depth_map, sample_uv, 0.0).r, 0.0);
			vec3 light = textureLod(scene, sample_uv, 0.0).rgb;
			visible += sky * smoothstep(0.39, 0.94, dot(light, vec3(0.4, 0.55, 0.05)));
		}
	}
	float strength = visible / 37.0 * smoothstep(0.18, 0.76, sunrise) * (1.0 - smoothstep(0.55, 1.15, angle));
	vec2 center = offset * INSTANCE_CUSTOM.x;
	vec2 extent = aspect * INSTANCE_CUSTOM.y * 4.0;
	POSITION = vec4(center + VERTEX.xy * extent * step(0.001, strength), 1.0, 1.0);
	axis = offset / aspect / max(angle, 0.001);
	float spread = INSTANCE_CUSTOM.z == 1.0 ? 1.0 : smoothstep(0.03, 0.36, angle);
	glass = vec3(INSTANCE_CUSTOM.z, strength * INSTANCE_CUSTOM.w, spread);
}

void fragment() {
	vec2 local = UV * 2.0 - 1.0;
	float radial = length(local);
	if (glass.x == 0.0) {
		float angle = atan(local.y, local.x);
		float rays = exp(-abs(sin(angle * 4.0 + 0.6)) * radial * 26.0);
		float streaks = pow(0.5 + 0.5 * sin(angle * 119.0 + sin(angle * 35.0) * 5.0), 5.0);
		ALBEDO = vec3(1.0, 0.73, 0.32) * (1.8 * exp(-8.1 * radial) + (0.50 * rays + 0.12 * streaks) * exp(-3.8 * radial));
		ALPHA = glass.y * (1.0 - smoothstep(0.60, 1.0, radial));
	} else if (glass.x == 1.0) {
		vec3 band = (radial - vec3(0.80, 0.75, 0.70)) * 18.0;
		ALBEDO = exp(-band * band) * vec3(1.0, 0.81, 0.53) * (0.72 + 0.35 * dot(local, axis));
		ALPHA = glass.y * glass.z;
	} else {
		vec3 coating = vec3(0.58) + 0.42 * cos(TAU * (glass.x - vec3(0.0, 0.333, 0.667)));
		float rim = exp(-abs(radial - 0.84) * 34.0);
		float body = (0.55 + 0.31 * radial * radial) * (1.0 - smoothstep(0.79, 0.90, radial));
		float glow = exp(-radial * radial * 4.3);
		ALBEDO = coating * (body + 0.41 * rim) * (1.0 + 0.44 * dot(local, axis)) + 0.39 * glow;
		ALPHA = glass.y * glass.z;
	}
}
