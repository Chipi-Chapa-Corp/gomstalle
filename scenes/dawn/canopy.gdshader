shader_type spatial;
render_mode cull_disabled, unshaded;

#include "dapple.gdshaderinc"

varying vec2 column;

void vertex() {
	column = VERTEX.xz;
}

void fragment() {
	float gap = opening(column);
	vec2 twig = mat2(vec2(0.86, 0.52), vec2(-0.52, 0.86)) * column;
	float branch = bank(twig * vec2(1.38, 0.63) - gap);
	float foliage = bank((column + 0.18 * branch) * 2.84);
	float leaf = bank(twig * vec2(5.5, 8.9));
	if (0.36 * gap + 0.22 * branch + 0.19 * foliage + 0.23 * leaf > 0.455) {
		discard;
	}
}
