shader_type canvas_item;
render_mode unshaded;

uniform float closure;

void fragment() {
	vec2 point = (UV - vec2(0.5)) / SCREEN_PIXEL_SIZE;
	float radius = length(point) * 2.0 / length(1.0 / SCREEN_PIXEL_SIZE);
	float angle = atan(point.y, point.x) + 0.37 * closure;
	float motion = sin(PI * closure);
	float edge = radius - mix(1.065, -0.096, closure);
	float twist = 12.0 * angle + 1.8 * edge;
	float petals = 0.046 * pow(abs(sin(twist * 0.5)), 2.0);
	float leaf = fract((twist + edge * 15.0) / TAU);
	float seam = exp(-36.0 * min(leaf, 1.0 - leaf));
	float face = edge - petals;
	float braid = abs(abs(edge - 0.071) - 0.017 * abs(sin(1.5 * twist)));
	float spokes = pow(abs(cos(2.0 * twist)), 18.0) * exp(-51.0 * abs(edge - 0.105));
	float rim = exp(-abs(face) * 220.0) + exp(-braid * 430.0) * 0.71 + spokes;
	vec3 enamel = vec3(0.008, 0.014, 0.036) + vec3(0.045, 0.122, 0.164) * (leaf + seam) * motion;
	vec3 jade = vec3(0.07, 0.31, 0.28) * exp(-18.0 * abs(face));
	vec3 brass = vec3(1.0, 0.72, 0.34) * (rim + 0.32 * seam * exp(-7.0 * abs(edge)));
	float falloff = smoothstep(0.28, 1.02, radius) * 0.63;
	COLOR = vec4(enamel + (jade + brass) * motion, max(falloff, smoothstep(-0.026, 0.0, face)));
}
