shader_type spatial;
render_mode cull_disabled, diffuse_burley;

varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

float hash(vec2 cell) {
	vec3 seed = fract(vec3(cell.xyx) * vec3(0.1331, 0.11369, 0.23787));
	seed += dot(seed, seed.yzx + 19.19);
	return fract((seed.x + seed.y) * seed.z);
}

float noise(vec2 coord) {
	vec2 cell = floor(coord);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(coord));
	return mix(
		mix(hash(cell), hash(cell + vec2(1, 0)), blend.x),
		mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1, 1)), blend.x),
		blend.y
	);
}

float line(float distance_to_line, float width, float feather) {
	return 1.0 - smoothstep(width, width + feather, abs(distance_to_line));
}

vec3 brocade(vec2 point) {
	vec2 tile = abs(point);
	float edge = max(tile.y / 0.62, tile.x / 0.945);
	float border = line(edge - 0.937, 0.013, 0.01) + line(edge - 0.76, 0.011, 0.014);
	vec2 scroll = abs(fract(tile * vec2(6.7, 6.7) + 0.5) - 0.5);
	float braid = line(scroll.x + scroll.y - 0.48, 0.073, 0.048);
	float stars = smoothstep(0.773, 0.812, edge) * (1.0 - smoothstep(0.926, 0.961, edge));
	float lozenge = dot(tile, vec2(1.4, 0.97));
	float knot = line(lozenge - 0.396, 0.016, 0.009);
	knot += line(abs(tile.x - 0.43) + tile.y * 0.67 - 0.232, 0.014, 0.01);
	vec2 spokes = vec2(max(tile.x, tile.y), min(tile.x, tile.y));
	vec2 fold = vec2(dot(spokes, vec2(0.707)), dot(spokes, vec2(0.707, -0.707)));
	vec2 petal = vec2(max(spokes.x, fold.x), min(spokes.y, fold.y));
	float flower = line(abs(petal.x - 0.157) + petal.y * 2.8 - 0.12, 0.011, 0.012);
	float thread = line(abs(tile.x - 0.43) + abs(tile.y - 0.068) - 0.082, 0.008, 0.011);
	thread += line(tile.x - 0.43, 0.014, 0.01) * step(tile.y, 0.194);
	vec3 dye = mix(vec3(0.256, 0.024, 0.028), vec3(0.076, 0.017, 0.025), stars);
	float embroidery = max(max(border, braid * stars), max(max(knot, flower), thread));
	return mix(dye, vec3(0.697, 0.305, 0.117), min(embroidery, 1.0));
}

#include "res://scenes/dawn/cutaway.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	vec3 pigment = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float finish = COLOR.a;
	vec2 surface = local_point.xy + local_point.z * vec2(0.37, 0.99);
	float mottling = noise(surface * 24.0);
	float pore = noise(surface * 157.0);
	float relief = 0.0;
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	if (finish < 0.1) {
		vec2 grain = UV * vec2(2.47, 21.3);
		vec2 knot = UV * vec2(1.45, 5.4);
		vec2 delta = fract(knot) - 0.5;
		float radius = length(delta) + mottling * 0.026;
		float swirl = (1.0 - smoothstep(0.022, 0.369, radius)) * step(0.67, hash(floor(knot)));
		grain.y += noise(grain * vec2(0.813, 0.305)) * 1.58 + delta.y * swirl * 6.8;
		grain.y += 0.114 * noise(grain * 1.39) + 0.056 * mottling;
		float fiber = noise(grain * vec2(1.64, 5.2));
		float vein = smoothstep(0.61, 0.88, noise(grain * vec2(1.8, 2.9)));
		float crack = line(fract(grain.y * 1.14) - 0.48, 0.014, 0.057) * smoothstep(0.41, 0.73, noise(grain * 0.92));
		float curl = mix(1.0, 0.61 - 0.36 * cos(radius * 64.0), swirl);
		float stain = 0.39 + 0.55 * noise(grain) + 0.22 * fiber + 0.13 * mottling + 0.09 * pore;
		float rim = max(smoothstep(0.92, 0.997, abs(UV2.x)), smoothstep(0.79, 0.985, abs(UV2.y)));
		float wear = rim * smoothstep(0.45, 0.83, mottling + 0.24 * pore);
		float wood = stain * curl - 0.26 * vein - 0.285 * crack;
		pigment *= max(0.14, wood) * (0.914 - 0.4 * rim);
		pigment += vec3(0.126, 0.054, 0.018) * wear;
		relief = (wood - 0.19 * rim) * 0.0026;
		ROUGHNESS = 0.49 + vein * 0.147 + fiber * 0.126;
		SPECULAR = 0.36;
	} else if (finish < 0.3 || finish > 0.9) {
		if (finish > 0.9) {
			pigment = brocade(local_point.xz - vec2(2.31, 2.02));
		}
		vec2 yarn = surface * 489.0;
		float weave = cos(yarn.x + yarn.y * 0.14) * sin(yarn.y);
		float thread = 0.49 + 0.28 * pore + 0.19 * mottling + 0.142 * weave;
		pigment *= thread;
		relief = thread * 0.00143;
		RIM = 0.18;
		RIM_TINT = 0.53;
	} else if (finish < 0.5) {
		float patina = smoothstep(0.41, 0.955, mottling + pore * 0.24);
		pigment *= 0.94 - patina * 0.37;
		METALLIC = 0.47;
		ROUGHNESS = 0.37 + 0.19 * patina;
		relief = 0.00071 * pore;
	} else if (finish > 0.65 && finish < 0.75) {
		float depth = pow(max(dot(VIEW, NORMAL), 0.0), 1.5);
		EMISSION = pigment * mix(0.25, 1.35, depth) * (0.8 + 0.4 * mottling);
		pigment *= 0.35;
		ROUGHNESS = 0.08;
		SPECULAR = 0.7;
	} else if (finish > 0.75) {
		float phase = TIME * 3.63 + local_point.x;
		float flame = sin(phase) * 0.04 + sin(phase * 2.4) * 0.028;
		float vertical = 1.0 - smoothstep(0.025, 0.11, abs(UV.x));
		float glow = vertical * pow(max(dot(VIEW, NORMAL), 0.0), 2.0);
		EMISSION = mix(vec3(0.94, 0.296, 0.058), vec3(1.88, 0.826, 0.176), glow) * (1.0 + flame);
		SPECULAR = 0.0;
		pigment = vec3(0.0);
	} else {
		pigment *= 0.734 + 0.24 * mottling + 0.128 * pore;
	}
	ALBEDO = pigment;
	vec3 normal = NORMAL;
	if (!FRONT_FACING) {
		normal = -normal;
	}
	vec3 across = dFdx(VERTEX);
	vec3 down = dFdy(VERTEX);
	vec3 tangent = cross(down, normal);
	vec3 bitangent = cross(normal, across);
	float area = dot(across, tangent);
	vec3 gradient = dFdx(relief) * tangent + dFdy(relief) * bitangent;
	NORMAL = normalize(max(abs(area), 0.00000001) * normal - sign(area) * gradient);
}
