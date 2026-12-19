shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;

uniform bool ground_ring;
uniform float strength = 1.0;

varying vec2 radial;

void vertex() {
	radial = VERTEX.xz / max(length(VERTEX.xz), 0.001);
}

void fragment() {
	if (ground_ring) {
		float radius = length(radial);
		float feather = max(fwidth(radius), 0.002);
		float border = abs(radius - 0.89);
		float band = 1.0 - smoothstep(0.06, 0.06 + feather, border);
		float edge = 1.0 - smoothstep(0.006, 0.006 + feather, abs(border - 0.044));
		float angle = atan(radial.y, radial.x + 0.0001);
		float facet = abs(fract(16.0 * angle / TAU + 0.5) - 0.5);
		float jewel = 1.0 - smoothstep(0.026, 0.026 + feather, border + 0.18 * facet);
		float inlay = max(edge, jewel);
		ALBEDO = mix(vec3(0.008, 0.049, 0.035), vec3(0.28, 1.6, 0.78), inlay);
		ALPHA = 0.65 * band + 0.33 * inlay;
	} else {
		float facing = max(dot(NORMAL, VIEW), 0.0);
		float rise = 1.0 - 2.0 * UV.y;
		float shaft = smoothstep(0.032, 0.10, rise) * (1.0 - smoothstep(0.81, 1.0, rise));
		float rays = 0.5 + 0.5 * sin(UV.x * TAU * 9.0 + rise * 11.4 - TIME * 0.7);
		ALBEDO = vec3(0.11, 1.4, 0.59);
		ALPHA = strength * facing * shaft * (0.27 + 0.14 * rays * rays);
	}
}
