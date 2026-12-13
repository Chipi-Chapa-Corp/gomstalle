shader_type spatial;

instance uniform vec2 hem = vec2(0.0);
instance uniform vec2 curl = vec2(0.0);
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

float weave(vec2 loom, float medium, float fine, float knit) {
	float stripe = abs(fract(loom.x * 0.231) - 0.5);
	float chevron = sin(17.0 * stripe + loom.y * 3.92);
	float warp = sin(loom.x * 13.42 + sin(loom.y * 3.69));
	float weft = cos(loom.y * 12.21 + warp);
	float rib = sin(4.4 * loom.y - 7.6 * abs(fract(loom.x * 0.51)-0.5));
	return medium * mix(chevron * 0.116, rib * 0.19, knit) + fine * 0.13 * warp * weft;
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

#include "res://scenes/dawn/cutaway.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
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
		vec3 loom = local_position + 0.11 * wash + 0.038 * knot;
		vec3 weight = pow(abs(local_normal),vec3(3.0));
		weight /= max(0.001, dot(weight,vec3(1.0)));
		float knit = 1.0 - step(0.95, COLOR.a);
		vec3 threads = vec3(weave(loom.zy,medium,fine,knit),weave(loom.xz,medium,fine,knit),weave(loom.xy,medium,fine,knit));
		float yarn = dot(threads,weight) + fine * fuzz * 0.21;
		float slub = wash * 0.26 + medium * knot * 0.34;
		if (COLOR.a < 0.89) {
			float motif = fair_isle(loom, yarn, size);
			dye = mix(dye, vec3(0.51, 0.43, 0.285), motif * 0.82);
			yarn += motif * 0.16;
		} else if (COLOR.a > 0.93 && COLOR.a < 0.95) {
			float motif = compass(loom.xy, size);
			dye = mix(dye, vec3(0.59, 0.33, 0.12), motif * 0.83);
			yarn += motif * 0.13;
		}
		dye *= max(0.31, 0.92 + slub + yarn);
		dye += vec3(0.043, 0.026, 0.012) * smoothstep(0.37, 0.64, fuzz + knot * 0.42) * fine;
		relief = (yarn + slub) * 0.00086;
		ROUGHNESS = 0.82 + knot * 0.18;
	} else if (COLOR.a > 0.76) {
		float staple = grain(point * vec2(3.71, 1.44) + knot);
		float wool = fine * (staple * 0.53 + fuzz * 0.47) + medium * knot * 0.62;
		dye *= max(0.24, 0.91 + wash * 0.31 + wool);
		RIM = 0.24;
		ROUGHNESS = 0.93;
		relief = wool * 0.00121;
	} else if (COLOR.a > 0.58) {
		float strand = grain(point * vec2(2.44, 0.39) + wash * 0.36);
		dye *= 0.93 + 0.12 * wash + medium * strand * 0.36 + fine * fuzz * 0.16;
		RIM = 0.36;
		relief = (medium * strand + fine * fuzz * 0.29) * 0.00048;
	} else if (COLOR.a > 0.38) {
		float patina = smoothstep(-0.2, 0.49, wash + knot * 0.41);
		float wear = fine * fuzz + medium * knot;
		dye *= 0.73 + 0.41 * patina + 0.26 * wear;
		ROUGHNESS = 0.65 + 0.18 * wash + 0.11 * wear;
		relief = 0.00048 * wear;
	} else if (COLOR.a > 0.25) {
		METALLIC = 0.38;
		ROUGHNESS = 0.57 + 0.23 * knot;
		dye *= 0.94 + 0.43 * wash;
	}
	vec3 across = dFdx(VERTEX);
	vec3 along = dFdy(VERTEX);
	vec3 tangent = cross(along, NORMAL);
	vec3 bitangent = cross(NORMAL, across);
	float area = dot(across, tangent);
	vec3 slope = tangent * dFdx(relief) + bitangent * dFdy(relief);
	NORMAL = normalize(NORMAL - sign(area) * slope / max(0.0000001, abs(area)));
	ALBEDO = dye;
}
