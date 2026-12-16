shader_type spatial;
render_mode unshaded, world_vertex_coords, depth_draw_never, shadows_disabled;

#include "res://scenes/dawn/meadow/pressure.gdshaderinc"
#include "res://scenes/dawn/forest/pools.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D distances : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 air : source_color;
const int STEPS = 18;
varying vec3 world;

void vertex() {
	float patch;
	vec2 texel = ((VERTEX.xz + FIELD) * 2.0 + 0.5) / (FIELD * 4.0 + 1.0);
	VERTEX.y = basin(VERTEX.xz, textureLod(cover_map, texel, 0.0).r, patch);
	world = VERTEX;
}

vec3 mirrored(vec3 start, vec3 ray, mat4 project, mat4 unproject) {
	float stride = 0.06;
	vec3 point = start;
	vec2 spot = vec2(0.5);
	for (int step = 0; step < STEPS; step++) {
		point += ray * stride;
		vec4 clip = project * vec4(point, 1.0);
		vec2 next = clip.xy / clip.w * 0.5 + 0.5;
		if (clip.w <= 0.0 || next.x < 0.0 || next.x > 1.0 || next.y < 0.0 || next.y > 1.0) {
			break;
		}
		spot = next;
		vec4 solid = unproject * vec4(spot * 2.0 - 1.0, texture(distances, spot).r, 1.0);
		float gap = solid.z / solid.w - point.z;
		if (gap > 0.0 && gap < stride * 2.5) {
			break;
		}
		stride *= 1.33;
	}
	return textureLod(screen, spot, 0.0).rgb;
}

void fragment() {
	vec2 point = world.xz;
	vec2 pressure = soil_pressure(trail_at(point));
	float depth = world.y - surface_height(point, pressure, grain);
	float shore = smoothstep(0.0, 0.012, depth);
	float near = 1.0 - smoothstep(14.0, 22.0, length(VERTEX));
	if (shore * near < 0.01) {
		discard;
	}
	vec2 drift = TIME * vec2(0.017, -0.012);
	vec2 ripple = vec2(texture(grain, point * 0.83 + drift).r, texture(grain, point.yx * 0.83 - drift).r) - 0.5;
	vec3 surface = normalize((VIEW_MATRIX * vec4(ripple.x * 0.028, 1.0, ripple.y * 0.028, 0.0)).xyz);
	float facing = clamp(dot(VIEW, surface), 0.0, 1.0);
	vec3 ray = reflect(-VIEW, surface);
	vec3 rise = (INV_VIEW_MATRIX * vec4(ray, 0.0)).xyz;
	vec2 crowns = point + rise.xz / max(rise.y, 0.2) * 3.0;
	float gap = smoothstep(0.42, 0.66, 0.65 * textureLod(grain, crowns * 0.05, 2.0).r + 0.35 * textureLod(grain, crowns.yx * 0.17, 3.0).r);
	ALBEDO = mirrored(VERTEX, ray, PROJECTION_MATRIX, INV_PROJECTION_MATRIX) * 1.15 + air * 1.5 * gap;
	ALPHA = shore * near * (0.2 + 0.76 * pow(1.0 - facing, 1.6));
}
