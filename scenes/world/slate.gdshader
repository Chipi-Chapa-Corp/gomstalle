shader_type spatial;

uniform sampler2D palette : source_color, filter_linear_mipmap;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 stone;
varying vec2 tile_origin;

void vertex() {
	stone = VERTEX;
	tile_origin = MODEL_MATRIX[3].xz;
}

void fragment() {
	vec2 ground = stone.xz;
	vec2 slab = floor(ground * 0.5 + 0.5) * 2.0;
	vec2 corner = abs(ground - slab);
	float bevel = abs(corner.x + corner.y - 1.36);
	float inlay = step(1.36, corner.x + corner.y);
	vec2 cell = slab + tile_origin + inlay * sign(ground - slab);
	float hue = fract(sin(dot(cell, vec2(56.82, 49.92))) * 364.24);
	vec2 uv = (ground + tile_origin) / 8.0;
	float veins = texture(grain, uv).r;
	float pitting = texture(grain, uv * 6.7).r;
	float wear = smoothstep(0.25, 0.83, veins * 0.7 + pitting * 0.3);
	vec3 color = texture(palette, UV).rgb;
	vec3 granite = mix(vec3(0.44, 0.52, 0.57), vec3(0.68, 0.64, 0.56), hue);
	float face = smoothstep(0.0, 0.05, stone.y);
	float edge = min(1.0 - max(corner.x, corner.y) + inlay, bevel * 0.707);
	float patina = smoothstep(0.01, 0.24, edge + (pitting - 0.5) * 0.18);
	float detail = (0.86 + 0.26 * wear) * (0.83 + 0.17 * patina);
	ALBEDO = color * mix(vec3(0.48), granite * detail, face);
	ROUGHNESS = mix(0.48, 0.9, wear);
	SPECULAR = 0.38;
}
