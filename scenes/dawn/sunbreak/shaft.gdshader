shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, fog_disabled;

uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float strength;
varying vec3 eye;
varying vec3 point;

void vertex() {
	eye = transpose(mat3(MODELVIEW_MATRIX)) * -MODELVIEW_MATRIX[3].xyz;
	point = VERTEX;
}

float shaft(vec3 origin, vec3 ray, float reach, vec3 radius) {
	vec3 start = origin / radius;
	vec3 slope = ray / radius;
	float scale = length(slope);
	vec3 axis = slope / scale;
	float center = -dot(start, axis);
	vec3 offset = start + center * axis;
	float visible_length = smoothstep(-1.35, 1.35, reach * scale - center) - smoothstep(-1.35, 1.35, -center);
	return visible_length * exp(-dot(offset, offset)) / (0.65 + scale * radius.y);
}

void fragment() {
	float depth = textureLod(scene_depth, SCREEN_UV, 0.0).r;
	vec4 surface = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float reach = length(surface.xyz) / surface.w;
	vec3 ray = normalize(point - eye);
	vec3 source = eye - vec3(0.0, 0.0, 1.9);
	float haze = shaft(source, ray, reach, vec3(1.95, 1.17, 6.9));
	float beam = shaft(source, ray, reach, vec3(1.12, 0.25, 6.1));
	float fringe = shaft(source - vec3(0.3, 0.51, 0.0), ray, reach, vec3(0.83, 0.105, 5.6));
	float split = shaft(source + vec3(0.37, 0.45, 0.0), ray, reach, vec3(0.68, 0.062, 5.9));
	float thread = shaft(source + vec3(0.1, 0.27, -1.6), ray, reach, vec3(0.45, 0.028, 4.7));
	ALBEDO = vec3(1.0, 0.26, 0.032) * haze * 0.23 + vec3(1.0, 0.49, 0.096) * (beam * 0.42 + fringe * 0.24 + split * 0.16)
		+ vec3(1.0, 0.73, 0.26) * thread * 0.16;
	ALPHA = strength;
}
