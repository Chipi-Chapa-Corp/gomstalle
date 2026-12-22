shader_type spatial;
render_mode unshaded, depth_draw_never;

uniform vec4 tint : source_color;
uniform float remaining;
varying float height;

void vertex() {
	height = VERTEX.y / 2.15 + 0.5;
}

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float base = 1.0 - smoothstep(0.0, 0.20, height);
	float wave = abs(height - (1.0 - remaining) * 1.18 + 0.04);
	float band = 1.0 - smoothstep(0.012, 0.031 + fwidth(height), wave);
	float energy = 0.05 + 0.57 * rim * rim + 0.32 * base + band * (0.18 + 0.41 * rim);
	ALBEDO = tint.rgb * 1.85;
	ALPHA = min(energy, 1.0) * smoothstep(0.0, 0.25, remaining) * (1.0 - smoothstep(0.76, 1.0, height));
}
