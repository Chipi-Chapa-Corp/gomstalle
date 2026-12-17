shader_type fog;

#include "dapple.gdshaderinc"

uniform vec2 slope;

void fog() {
	vec3 point = WORLD_POSITION;
	vec2 column = point.xz - point.y * slope;
	vec2 breeze = vec2(0.035, -0.024) * TIME;
	float beam = smoothstep(0.56, 0.76, opening(column));
	float eddy = bank(point.xz * 0.14 - breeze + point.y * 0.09);
	float curl = bank(point.xz * 0.43 + breeze * 1.7 - point.y * 0.21);
	float low = smoothstep(0.34, 0.8, 0.7 * eddy + 0.3 * curl) * (1.0 - smoothstep(0.1, 1.5, point.y));
	float cover = smoothstep(1.2, 5.0, point.y + 1.4 * eddy);
	float treetops = 1.0 - smoothstep(7.5, 16.0, point.y);
	DENSITY = 0.002 + 0.016 * low + cover * treetops * (0.002 + 0.085 * beam);
	ALBEDO = vec3(0.66, 0.84, 1.0);
}
