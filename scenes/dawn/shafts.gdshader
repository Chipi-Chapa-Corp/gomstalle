shader_type fog;

#include "dapple.gdshaderinc"

uniform vec2 slope;

void fog() {
	vec3 point = WORLD_POSITION;
	vec2 column = point.xz - point.y * slope;
	vec2 breeze = vec2(0.035, -0.024) * TIME;
	float beam = smoothstep(0.55, 0.76, opening(column));
	float eddy = bank(point.xz * 0.14 - breeze + point.y * 0.09);
	float low = smoothstep(0.39, 0.77, eddy) * (1.0 - smoothstep(0.11, 0.92, point.y));
	float cover = smoothstep(0.55, 4.1, point.y + 1.1 * eddy);
	float treetops = 1.0 - smoothstep(6.5, 15.0, point.y);
	DENSITY = 0.048 * low + cover * treetops * (0.006 + 0.099 * beam);
	ALBEDO = vec3(0.79, 0.88, 1.0);
}
