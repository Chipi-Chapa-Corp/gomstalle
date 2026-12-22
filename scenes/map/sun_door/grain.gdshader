shader_type spatial;
render_mode cull_disabled, diffuse_burley;

varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

vec2 ink_seed(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.xx + seed.yz) * seed.zy);
}

float ink_wash(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(
		mix(ink_seed(cell).x, ink_seed(cell + vec2(1.0, 0.0)).x, blend.x),
		mix(ink_seed(cell + vec2(0.0, 1.0)).x, ink_seed(cell + vec2(1.0)).x, blend.x), blend.y);
}

float ink_grain(vec2 point) {
	float pixel = max(length(dFdx(point)), length(dFdy(point)));
	float total = 0.0;
	float share = 0.5;
	for (int octave = 0; octave < 5; octave++) {
		total += (ink_wash(point) - 0.5) * share * (1.0 - smoothstep(0.35, 0.9, pixel));
		point = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * point + 7.3;
		pixel *= 2.0;
		share *= 0.62;
	}
	return total;
}

float ink_edge(float distance_inside) {
	float pixel = max(fwidth(distance_inside), 0.00001);
	return smoothstep(-0.7 * pixel, 0.7 * pixel, distance_inside);
}

vec3 ink_spots(vec2 point, float share) {
	vec2 cell = floor(point);
	float nearest = -1.0;
	vec2 owner = vec2(0.0);
	for (int row = -1; row <= 1; row++) {
		for (int column = -1; column <= 1; column++) {
			vec2 home = cell + vec2(float(column), float(row));
			vec2 seed = ink_seed(home);
			float size = step(1.0 - share, seed.y) * (0.1 + 0.24 * fract(seed.y * 17.0));
			float inside = size - length(point - home - 0.25 - 0.5 * seed);
			if (size > 0.0 && inside > nearest) {
				nearest = inside;
				owner = seed;
			}
		}
	}
	return vec3(nearest, owner);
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

void fragment() {
	vec3 pigment = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float finish = COLOR.a;
	vec2 surface = local_point.xy + local_point.z * vec2(0.37, 0.99);
	float mottling = ink_wash(surface * 24.0);
	float pore = 0.5 + 1.2 * ink_grain(surface * 61.0);
	float relief = 0.0;
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
	if (finish < 0.1) {
		vec2 grain = UV * vec2(2.47, 21.3);
		vec2 knot = UV * vec2(1.45, 5.4);
		vec2 home = floor(knot);
		vec2 delta = fract(knot) - 0.5;
		float gnarl = step(0.67, ink_seed(home).x);
		float radius = length(delta * vec2(1.0, 0.8)) + 0.02 * mottling;
		float swirl = (1.0 - smoothstep(0.05, 0.4, radius)) * gnarl;
		float flow = grain.y * 0.62 + 1.9 * ink_wash(grain * vec2(0.8, 0.21)) + sign(delta.y) * swirl * 1.5;
		float year = abs(fract(flow) - 0.5) - 0.5 + (0.09 + 0.17 * ink_wash(vec2(grain.x * 1.7, floor(flow) * 3.1)));
		float late = ink_edge(year) * (1.0 - smoothstep(0.3, 0.8, fwidth(flow)));
		float split = ink_edge(year - 0.12) * step(0.62, ink_wash(vec2(grain.x * 0.9, floor(flow) * 5.3)));
		float eye = ink_edge(0.13 - radius) * gnarl;
		float halo = ink_edge(0.17 - radius) * gnarl - eye;
		float fiber = ink_grain(vec2(grain.x * 3.0, flow * 13.0));
		float tone = 0.66 + 0.36 * ink_wash(vec2(grain.x * 0.35, floor(flow) * 1.7)) + 0.16 * mottling;
		float wood = tone * (1.0 + 0.95 * fiber) * (1.0 - 0.36 * late) * (1.0 - 0.6 * split) * (1.0 - 0.62 * eye) * (1.0 - 0.3 * halo);
		float rim = max(smoothstep(0.92, 0.997, abs(UV2.x)), smoothstep(0.79, 0.985, abs(UV2.y)));
		float wear = ink_edge(rim + 0.5 * fiber + 0.3 * mottling - 0.72);
		pigment *= max(0.14, wood) * (0.95 - 0.3 * rim);
		pigment = mix(pigment, pigment * 1.5 + vec3(0.11, 0.055, 0.02), 0.7 * wear);
		relief = (wood - 0.19 * rim) * 0.0022;
		ROUGHNESS = 0.6 - 0.25 * fiber;
		SPECULAR = 0.36;
	} else if (finish < 0.3 || finish > 0.9) {
		if (finish > 0.9) {
			pigment = brocade(local_point.xz - vec2(2.31, 2.02));
		}
		vec2 yarn = surface * 489.0;
		float weave = cos(yarn.x + yarn.y * 0.14) * sin(yarn.y) * (1.0 - smoothstep(0.5, 1.6, length(fwidth(yarn))));
		float thread = 0.49 + 0.28 * pore + 0.19 * mottling + 0.142 * weave;
		pigment *= thread;
		relief = thread * 0.00143;
		RIM = 0.18;
		RIM_TINT = 0.53;
	} else if (finish < 0.5) {
		float crumb = ink_grain(surface * 27.0);
		float patina = ink_edge(ink_wash(surface * 9.0) + 0.9 * crumb - 0.66);
		pigment *= (1.05 + 0.6 * crumb) * mix(vec3(1.12), vec3(0.86, 0.8, 0.72), patina);
		METALLIC = 0.2;
		ROUGHNESS = 0.36 + 0.3 * patina;
		SPECULAR = 0.6;
		relief = 0.0012 * crumb;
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
		float crumb = ink_grain(surface * 19.0);
		float stroke = ink_wash(surface * mat2(vec2(5.2, 2.4), vec2(-7.0, 15.0)));
		vec3 fleck = ink_spots(surface * 21.0, 0.16);
		pigment *= (0.92 + 0.75 * crumb) * mix(0.84, 1.1, ink_edge(stroke + 0.4 * crumb - 0.5));
		pigment *= 1.0 - 0.42 * ink_edge(fleck.x - 0.03) * (1.0 - smoothstep(0.2, 0.6, fwidth(surface.y) * 21.0));
		relief = 0.0016 * crumb;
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
