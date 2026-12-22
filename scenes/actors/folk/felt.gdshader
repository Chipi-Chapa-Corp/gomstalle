shader_type spatial;

instance uniform vec2 hem = vec2(0.0);
instance uniform vec2 curl = vec2(0.0);
instance uniform float daylight = 1.0;
varying vec3 local_position;
varying vec3 local_normal;

void vertex() {
	local_position = VERTEX;
	local_normal = NORMAL;
	float flare = mix(hem.x, hem.y, smoothstep(-5.0, 5.0, VERTEX.x));
	float drape = (1.0 - smoothstep(-3.0, 5.0, VERTEX.y)) * smoothstep(-1.0, 7.0, VERTEX.z);
	VERTEX.z += 4.65 * flare * drape;
	VERTEX.y += 4.85 * flare * drape;
	if (curl.x > 0.0) {
		float bend = max(-0.043 * VERTEX.y, 0.0) * (curl.x + curl.y * VERTEX.x * 0.062);
		vec2 rotation = vec2(cos(bend), -sin(bend));
		mat2 turn = mat2(rotation, vec2(-rotation.y, rotation.x));
		VERTEX.yz = turn * VERTEX.yz;
		NORMAL.yz = turn * turn * NORMAL.yz;
	}
}

float fleck(vec2 cell) {
	vec3 fiber = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	fiber += dot(fiber, fiber.yzx + 33.33);
	return fract((fiber.x + fiber.y) * fiber.z) - 0.5;
}

float grain(vec2 coord) {
	vec2 cell = floor(coord);
	vec2 phase = smoothstep(vec2(0.0), vec2(1.0), fract(coord));
	return mix(
		mix(fleck(cell), fleck(cell + vec2(1, 0)), phase.x),
		mix(fleck(cell + vec2(0, 1)), fleck(cell + vec2(1, 1)), phase.x),
		phase.y
	);
}

float weave(vec2 loom, float fine, bool knit) {
	if (knit) {
		float column = abs(fract(loom.x * 0.437) - 0.5);
		float row = fract(loom.y * 0.524 - column * 1.57);
		float ply = sin(PI * row);
		float rib = smoothstep(0.0, 0.135, column) * (1.0 - smoothstep(0.33, 0.51, column));
		return (ply - 0.61) * 0.48 + (rib - 0.65) * 0.28 + fine * 0.076 * sin(18.85 * row + column * 6.0);
	}
	float herringbone = abs(fract(loom.x * 0.158) - 0.5);
	float course = loom.y * 0.829 - herringbone * 4.28;
	float twill = sin(course * TAU);
	float thread = cos(loom.x * 11.63 + twill) * sin(loom.y * 12.74);
	return 0.173 * twill + 0.079 * sin(course * PI) + fine * 0.108 * thread;
}

float fair_isle(vec3 point, float yarn, float pixel_size) {
	float course = atan(point.x, point.z) * 2.22817;
	float column = abs(fract(course) - 0.5);
	float row = abs(point.y - 10.12);
	float edge = max(0.23, pixel_size * 0.61);
	float diamond = abs(column * 6.14 + row - 3.09) + yarn * 0.39;
	float border = abs(row - 4.01) + 0.27 * sin(course * 43.982);
	float stitch = min(diamond, min(column * 5.32 + row - 0.26, border + 0.22));
	return 1.0 - smoothstep(0.46 - edge, 0.46 + edge, stitch);
}

float compass(vec2 point, float pixel_size) {
	vec2 petal = abs(point - vec2(0.0, -14.21));
	float radius = length(petal);
	float rays = min(min(petal.x, petal.y), abs(petal.x - petal.y) * 0.79);
	float star = abs(radius + 3.21 * rays - 6.52);
	float border = abs(radius - 7.38) + 0.13;
	float heart = abs(radius - 1.29);
	float edge = max(0.21, pixel_size * 0.63);
	return 1.0 - smoothstep(0.38 - edge, 0.38 + edge, min(min(border, star * 0.48), heart));
}

float leaf(vec2 point, vec2 axis, float span, float width) {
	float along = dot(point, axis) / span;
	return abs(dot(point, vec2(-axis.y, axis.x))) + width * (along * along - 1.0);
}

float sprig(vec2 point) {
	vec2 p = point + vec2(0.0, 11.46);
	p.x = abs(p.x + 0.11 * sin(0.71 * p.y));
	float stem = max(abs(p.y + 0.75) - 5.18, p.x - 0.41);
	float lower = leaf(p - vec2(2.42, -1.6), vec2(0.81, 0.5864), 2.98, 1.02);
	float upper = leaf(p - vec2(1.95, 1.45), vec2(0.707, 0.707), 2.54, 0.86);
	float crown = leaf(p - vec2(0.0, 4.12), vec2(0.0, 1.0), 2.27, 1.06);
	return min(min(stem, crown), min(lower, upper));
}

#include "zoom.gdshaderinc"
#include "style.gdshaderinc"
void fragment() {
	fade_near_camera(INV_VIEW_MATRIX[3].xyz, FRAGCOORD.xy);
	vec3 dye = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	vec2 point = local_position.xy + local_position.z * vec2(0.83, 0.38);
	float size = length(fwidth(local_position));
	float fine = 1.0 - smoothstep(0.14, 0.71, size);
	float medium = 1.0 - smoothstep(0.52, 1.73, size);
	float wash = grain(point * 0.32);
	float knot = grain(point * 1.38 + wash);
	vec3 grain_cell = floor(local_position * 4.12);
	float fuzz = fleck(grain_cell.xy + grain_cell.z * vec2(0.61, 0.57));
	float relief = 0.0;
	ROUGHNESS = 0.85;
	SPECULAR = 0.17;
	RIM = 0.15;
	RIM_TINT = 0.62;
	if (COLOR.a > 0.85) {
		vec3 loom = local_position + 0.17 * wash + 0.067 * knot;
		vec3 weight = local_normal * local_normal;
		weight *= weight;
		weight /= max(0.001, dot(weight, vec3(1.0)));
		bool knit = COLOR.a < 0.95 || (COLOR.a > 0.96 && COLOR.a < 0.978);
		float stitch = 1.0 - smoothstep(0.32, 1.05, size);
		vec3 threads = vec3(weave(loom.zy, fine, knit), weave(loom.xz, fine, knit), weave(loom.xy, fine, knit));
		float yarn = stitch * dot(threads, weight) + fine * fuzz * 0.14;
		float slub = wash * 0.32 + medium * knot * 0.31;
		if (COLOR.a < 0.89) {
			float motif = fair_isle(loom, yarn, size);
			dye = mix(dye, vec3(0.51, 0.43, 0.285), motif * 0.82);
			yarn += motif * 0.16;
		} else if (COLOR.a > 0.93 && COLOR.a < 0.95) {
			float motif = compass(loom.xy, size);
			dye = mix(dye, vec3(0.59, 0.33, 0.12), motif * 0.83);
			yarn += motif * 0.13;
		} else if (COLOR.a > 0.98 && COLOR.a < 0.992) {
			float edge = max(0.17, size * 0.5);
			float distance_to_leaf = sprig(loom.xy);
			float motif = 1.0 - smoothstep(-edge, edge, distance_to_leaf);
			float silk = sin(11.57 * abs(loom.x) + 8.26 * loom.y) * fine;
			dye *= mix(0.42, 1.0, smoothstep(0.0, 0.66, distance_to_leaf));
			dye = mix(dye, vec3(0.76, 0.405, 0.114) * (0.93 + 0.15 * silk), motif);
			yarn += motif * (0.22 + 0.18 * silk);
		}
		float nap = smoothstep(0.21, 0.47, knot + 0.23 * wash + fine * fuzz * 0.52) * stitch;
		dye *= max(0.29, 0.95 + slub + yarn);
		dye += vec3(0.038, 0.028, 0.019) * nap;
		relief = (yarn + slub * 0.45 + nap * 0.11) * (knit ? 0.0032 : 0.0019);
		ROUGHNESS = 0.84 + knot * 0.15 - yarn * 0.12;
		RIM = 0.22 + 0.14 * nap;
		if (COLOR.a > 0.98) {
			float mottle = smoothstep(-0.35, 0.35, wash + 0.5 * knot);
			dye = mix(dye * vec3(0.62, 0.55, 0.42), dye * vec3(0.86, 0.79, 0.58), mottle * 0.7);
			ROUGHNESS = 0.48 + 0.2 * mottle;
			SPECULAR = 0.4;
			RIM = 0.1;
			relief -= 0.0007 * mottle;
		}
	} else if (COLOR.a > 0.76) {
		float staple = grain(point * vec2(2.94, 1.06) + knot * 0.57 + wash);
		float wool = fine * (staple * 0.72 + fuzz * 0.37) + medium * knot * 0.67;
		dye *= max(0.24, 0.94 + wash * 0.35 + wool);
		RIM = 0.31;
		ROUGHNESS = 0.93;
		relief = wool * 0.00154;
	} else if (COLOR.a > 0.58) {
		float strand = grain(point * vec2(3.13, 0.265) + wash * 0.47 + sin(0.29 * local_position.y));
		float shade = smoothstep(1.0, 8.0, -local_position.z) * smoothstep(-5.3, 5.0, local_position.y);
		dye *= 0.93 + 0.19 * wash + medium * strand * 0.53 + fine * fuzz * 0.19;
		dye *= mix(vec3(1.0), vec3(0.6, 0.5, 0.42), shade);
		RIM = 0.26;
		relief = (medium * strand + fine * fuzz * 0.29) * 0.00064;
	} else if (COLOR.a > 0.38) {
		float patina = smoothstep(-0.2, 0.49, wash + knot * 0.41);
		float wear = medium * knot;
		float crease = (1.0 - smoothstep(0.01, 0.098, abs(wash + 0.16 * knot))) * medium;
		float burnish = smoothstep(0.15, 0.6, knot + 0.4 * wash);
		dye *= 0.74 + 0.36 * patina + 0.2 * wear - 0.08 * crease + 0.15 * burnish;
		ROUGHNESS = 0.42 + 0.14 * wash + 0.1 * wear + 0.3 * crease;
		SPECULAR = 0.45;
		relief = 0.00066 * (wear - 0.52 * crease + patina * 0.34);
	} else if (COLOR.a > 0.25) {
		METALLIC = 0.38;
		ROUGHNESS = 0.57 + 0.23 * knot;
		dye *= 0.94 + 0.43 * wash;
	}
	relief *= STYLE_RELIEF;
	vec3 across = dFdx(VERTEX);
	vec3 along = dFdy(VERTEX);
	vec3 tangent = cross(along, NORMAL);
	vec3 bitangent = cross(NORMAL, across);
	float area = dot(across, tangent);
	vec3 slope = tangent * dFdx(relief) + bitangent * dFdy(relief);
	NORMAL = normalize(NORMAL - sign(area) * slope / max(0.0000001, abs(area)));
	SPECULAR *= daylight;
	RIM *= daylight;
	ALBEDO = restyle(dye) * daylight;
}
