instance uniform vec4 zoom_fade = vec4(0.0);

void fade_near_camera(vec3 eye, vec2 pixel) {
	if (zoom_fade.w > 0.0 && distance(eye, zoom_fade.xyz) < 0.001) {
		float pattern = fract(52.982 * fract(dot(floor(pixel), vec2(0.06711, 0.005838))));
		if (pattern < zoom_fade.w) {
			discard;
		}
	}
}
