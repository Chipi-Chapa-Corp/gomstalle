shader_type canvas_item;

uniform vec4 mist_color : source_color = vec4(0.14, 0.21, 0.34, 1.0);
uniform float density : hint_range(0.0, 1.0) = 0.26;
uniform float speed_x : hint_range(-0.2, 0.2) = 0.018;
uniform float scale_uv : hint_range(1.0, 10.0) = 3.2;
uniform float vertical_start : hint_range(0.0, 1.0) = 0.42;
uniform float vertical_peak : hint_range(0.0, 1.0) = 0.92;

float hash21(vec2 point) {
	point = fract(point * vec2(123.34, 456.21));
	point += dot(point, point + 45.32);
	return fract(point.x * point.y);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 local = fract(point);
	local = local * local * (3.0 - 2.0 * local);
	float a = hash21(cell);
	float b = hash21(cell + vec2(1.0, 0.0));
	float c = hash21(cell + vec2(0.0, 1.0));
	float d = hash21(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

float fbm(vec2 point) {
	float total = 0.0;
	float amp = 0.52;
	for (int octave = 0; octave < 4; octave++) {
		total += amp * value_noise(point);
		point = point * 2.04 + vec2(17.1, 31.7);
		amp *= 0.5;
	}
	return total;
}

void fragment() {
	vec2 uv_a = vec2(UV.x * scale_uv + TIME * speed_x, UV.y * scale_uv * 0.72);
	vec2 uv_b = vec2(UV.x * scale_uv * 1.45 - TIME * speed_x * 0.65, UV.y * scale_uv * 0.95 + 4.3);
	float cloud = fbm(uv_a) * 0.62 + fbm(uv_b) * 0.38;
	float wisps = smoothstep(0.34, 0.84, cloud);
	float height_mask = smoothstep(vertical_start, vertical_peak, UV.y);
	float alpha_out = wisps * height_mask * density;
	COLOR = vec4(mist_color.rgb, alpha_out);
}
