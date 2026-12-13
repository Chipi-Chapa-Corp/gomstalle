shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, fog_disabled;

uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 tint : source_color;
uniform vec2 slope;
uniform float sill;
uniform vec3 offset;
varying flat mat4 view_to_window;

void vertex() {
	view_to_window = inverse(MODELVIEW_MATRIX);
	view_to_window[3].xyz += offset;
}

vec3 project_ray(vec3 point) {
	return vec3(point.xy - slope * point.z, point.z);
}

float lancets(vec2 point) {
	vec2 radial = vec2(abs(abs(point.x) - 0.61), max(0.0, point.y - 1.49));
	float arch = length(radial + vec2(0.23, 0.0)) - 0.759;
	float rose = length(point - vec2(0.0, 2.69)) - 0.408;
	return min(max(arch, -point.y), rose);
}

float glass(vec2 point) {
	vec2 diagonal = vec2(point.x / 0.55, point.y / 0.74);
	vec2 grid = abs(fract(vec2(diagonal.x + diagonal.y, diagonal.x - diagonal.y)) - 0.5);
	float lead = 1.0 - smoothstep(0.30, 0.50, max(grid.x, grid.y));
	vec2 petal = abs(point - vec2(0.0, 2.69));
	float quatrefoil = length(vec2(max(petal.x, petal.y) - 0.19, min(petal.x, petal.y)));
	float pane = point.y > 2.24 ? 1.0 - smoothstep(0.135, 0.21, quatrefoil) : lead;
	return (1.0 - smoothstep(-0.09, 0.09, lancets(point))) * (0.20 + 0.8 * pane);
}

void fragment() {
	float depth = textureLod(scene_depth, SCREEN_UV, 0.0).r;
	vec4 receiver = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	vec3 hit = (view_to_window * vec4(receiver.xyz / receiver.w, 1.0)).xyz;
	vec3 from = project_ray(view_to_window[3].xyz);
	vec3 to = project_ray(hit);
	vec3 path = to - from;
	vec3 entry = (vec3(-1.24, 0.0, 0.0) - from) / path;
	vec3 exit_point = (vec3(1.24, 3.19, 16.0) - from) / path;
	vec3 near_t = min(entry, exit_point);
	vec3 far_t = max(entry, exit_point);
	float start = max(max(near_t.x, near_t.y), max(near_t.z, 0.0));
	float end = min(min(far_t.x, far_t.y), min(far_t.z, 1.0));
	if (end <= start) {
		discard;
	}
	vec3 normal = normalize(cross(dFdx(hit), dFdy(hit)));
	float pool = glass(to.xy) * step(-sill - 0.02, hit.y) * smoothstep(0.1, 1.1, hit.z);
	pool *= 0.16 + 0.84 * abs(normal.y);
	float light = 0.0;
	for (int sample_index = 0; sample_index < 6; sample_index++) {
		vec3 sample_point = from + path * mix(start, end, (float(sample_index) + 0.5) / 6.0);
		float outline = 1.0 - smoothstep(-0.25, 0.12, lancets(sample_point.xy));
		float bands = 0.73 + 0.20 * cos(sample_point.x * 22.0) + 0.07 * cos(sample_point.x * 47.0);
		light += outline * bands / (1.0 + sample_point.z * 0.34);
	}
	float distance_fade = 1.0 - smoothstep(24.0, 32.0, length(view_to_window[3].xyz));
	ALBEDO = tint * distance_fade * (0.127 * pool + light * length(path) * (end - start) * 0.0105);
	ALPHA = 1.0;
}
