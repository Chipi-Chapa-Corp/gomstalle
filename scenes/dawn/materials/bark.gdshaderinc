#include "res://scenes/dawn/materials/stains.gdshaderinc"
#include "res://scenes/dawn/materials/ink.gdshaderinc"

vec3 barked(vec3 color, vec2 around, vec3 world, float amount, inout vec3 normal) {
	const vec3 LUMA = vec3(0.25, 0.6, 0.15);
	const vec2 PLATE = vec2(0.9, 0.62);
	Stain plate = stain_along(STAIN_BARK, around * PLATE, world, normal);
	Stain flake = stain_along(STAIN_BARK, around * PLATE * 2.7 + 0.37, world, normal);
	float broad = texture(noise, around * vec2(0.31, 0.12)).r;
	float ridge = plate.height + 0.22 * (flake.height - 0.5) + 0.3 * (broad - 0.5);
	float crack = ink_edge(ridge - 0.27);
	float face = ink_edge(ridge - 0.47);
	float lip = face - ink_edge(ridge - 0.53);
	float pixel = fwidth(ridge);
	vec3 hue = mix(plate.color, flake.color, 0.3) / STAIN_TONES[0];
	vec3 painted = color * mix(vec3(dot(hue, LUMA)), hue, 0.75);
	painted *= mix(0.74, 1.12, face) * (1.0 + 0.85 * ink_grain(around * vec2(41.0, 13.0)));
	painted *= 1.0 + 0.7 * lip * (1.0 - smoothstep(0.04, 0.16, pixel));
	painted = mix(color * vec3(0.2, 0.15, 0.19), painted, crack);
	normal = normalize(normal + (plate.tilt + 0.5 * flake.tilt) * 1.1);
	mossed(painted, normalize(normal + vec3(0.0, 0.55, 0.0)), world, amount);
	return painted;
}

vec3 hewn(vec3 tint, vec3 point, float fade, inout vec3 normal) {
	const vec3 LUMA = vec3(0.25, 0.6, 0.15);
	Stain slab = stain_around(STAIN_ROCK, point * 0.42, normal);
	Stain chip = stain_around(STAIN_ROCK, point * 1.3 + 0.31, normal);
	vec3 lean_weight = abs(normal);
	vec2 plane = lean_weight.y > max(lean_weight.x, lean_weight.z) ? point.xz : lean_weight.x > lean_weight.z ? point.zy : point.xy;
	float crumb = ink_grain(plane * 19.0);
	vec3 hue = mix(slab.color, chip.color, 0.35) / STAIN_TONES[3];
	vec3 color = tint * mix(vec3(dot(hue, LUMA)), hue, 0.8) * (0.96 + 0.9 * crumb) * mix(0.45, 1.05, slab.open);
	color *= mix(1.0, 0.5, ink_edge(0.36 - slab.height));
	vec3 lichen = ink_spots(plane * 2.9 + 0.12 * crumb, 0.24);
	color = mix(color, mix(vec3(0.36, 0.37, 0.16), vec3(0.42, 0.27, 0.12), lichen.y) * (0.9 + 1.4 * crumb), 0.75 * ink_edge(lichen.x + 0.5 * crumb));
	normal = normalize(normal + (slab.tilt + 0.6 * chip.tilt) * fade);
	return color;
}
