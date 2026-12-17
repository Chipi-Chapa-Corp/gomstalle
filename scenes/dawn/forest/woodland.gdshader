shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D faults : repeat_enable, filter_linear_mipmap;
uniform float wind = 0.0;
varying vec3 world;
varying vec3 local;
varying vec3 orientation;

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	orientation = MODEL_NORMAL_MATRIX * NORMAL;
	VERTEX.x += wind * VERTEX.y * sin(dot(world.xz, vec2(0.64, 0.92)) + TIME * 1.8);
}

vec3 bark_seed(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yxz + 31.32);
	return fract((seed.xxy + seed.yxx) * seed.zyx);
}

vec3 bark_plate(vec2 point) {
	vec2 cell = floor(point);
	vec2 center = fract(point) - 0.13;
	vec2 nearest = vec2(8.0);
	vec2 face = vec2(0.0);
	for (int row = -1; row <= 1; row++) {
		for (int column = -1; column <= 1; column++) {
			vec2 neighbor = vec2(float(column), float(row));
			vec3 seed = bark_seed(cell + neighbor);
			vec2 offset = neighbor + 0.74 * seed.xy - center;
			float distance_sq = dot(offset, offset);
			face = mix(face, vec2(offset.x, seed.z), step(distance_sq, nearest.x));
			nearest.y = min(nearest.y, max(nearest.x, distance_sq));
			nearest.x = min(nearest.x, distance_sq);
		}
	}
	return vec3(nearest.y - nearest.x, face);
}

float bark_split(float line, float width) {
	float pixel = max(0.038, 0.9 * fwidth(line));
	float groove = fract(line) - 0.5;
	float split = smoothstep(-pixel, pixel, groove + width) - smoothstep(-pixel, pixel, groove - width);
	float glint = 1.0 - smoothstep(0.008, 0.064 + pixel, abs(groove - width - 0.07));
	return (1.0 - smoothstep(0.09, 0.24, pixel)) * (0.25 * glint * smoothstep(0.0, 0.08, width) - 0.54 * split);
}

#include "res://scenes/dawn/cutaway.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	vec3 paint = COLOR.rgb;
	ROUGHNESS = 0.83;
	SPECULAR = 0.065;
	if (COLOR.a < 0.25) {
		vec2 timber = UV + MODEL_MATRIX[3].xz;
		float detail = 1.0 - smoothstep(0.019, 0.090, length(fwidth(UV)));
		float bend = texture(grain, timber * vec2(0.106, 0.048), 1.5).r - 0.5;
		float chisel = texture(grain, timber * vec2(0.49, 0.21), 0.9).r - 0.5;

		vec2 site = timber * vec2(0.69, 0.41) + 0.072 * local.xz;
		vec3 seed = bark_seed(floor(site));
		vec2 scar = fract(site) - 0.5 - (seed.xy - 0.5) * 0.33;
		scar.x += scar.y * (seed.y - 0.5) * 0.47 + chisel * 0.036;
		float radius = length(scar * vec2(1.84, 1.02)) * (1.0 + seed.x * 0.5 + clamp(scar.y, -0.12, 0.12)) + chisel * 0.03;
		float knot = (1.0 - smoothstep(0.12, 0.27, radius)) * step(0.71, seed.z);
		vec2 flow = timber + vec2(bend * 0.23 + chisel * 0.044 - scar.x * knot * 1.08, bend * 0.25);
		float stroke = texture(grain, flow * vec2(1.83, 0.21)).r;
		float fiber = texture(grain, flow * vec2(6.21, 0.51)).r;
		float flake = texture(grain, timber * vec2(3.76, 2.37)).r;

		vec3 plate = bark_plate(flow * vec2(6.7, 1.12) + vec2(0.093 * stroke + 0.031 * flake, 0.19 * chisel));
		float edge = plate.x - 0.21 * (stroke - 0.5) - 0.081 * (flake - 0.5);
		float ridge = smoothstep(0.01, 0.185, edge);
		float softness = max(0.095, 1.3 * fwidth(edge));
		float bevel = (1.0 - smoothstep(0.01, softness, abs(edge - 0.12))) * 0.095 / softness;
		float lip = bevel * smoothstep(-0.25, 0.41, plate.y);
		float line = flow.x * 15.9 + 0.81 * stroke + chisel * 0.53 + 0.058 * flake;
		float width = clamp(0.81 * (stroke - 0.49) + 0.17 * (fiber - 0.5), 0.0, 0.23);
		float face = 0.68 + plate.z * 0.13 + plate.y * 0.19 + 0.34 * stroke + 0.27 * fiber;
		face += 0.16 * smoothstep(0.58, 0.65, fiber) + 0.25 * (flake - 0.5);
		float shade = (face + bark_split(line, width)) * (0.57 + ridge * 0.43) + 0.36 * lip;

		float ring = fract(radius * 26.0 + 0.21 * stroke + 0.15 * flake + 2.4 * scar.x);
		float eye = knot * (1.0 - smoothstep(0.10, 0.136, radius));
		float curl = smoothstep(0.018, 0.054, radius) * (0.4 + 0.6 * smoothstep(0.06, 0.29, ring) - 0.6 * smoothstep(0.49, 1.0, ring));
		shade = mix(shade, 0.32 + 1.08 * curl + (fiber - 0.5) * 0.26, eye);
		vec3 hue = mix(vec3(0.95, 0.89, 0.96), vec3(1.15, 1.06, 0.90), plate.z);
		paint *= mix(vec3(1.0), hue * shade + lip * vec3(0.13, 0.25, 0.24), detail);

		float cover = texture(grain, world.xz * 0.13 + world.y * vec2(-0.04, 0.11)).r;
		float moss = smoothstep(0.87, 0.96, cover + 0.17 * orientation.y + 0.33 * flake + 0.13 * stroke - clamp(local.y * 0.048, 0.0, 0.29));
		paint = mix(paint, vec3(0.31, 0.35, 0.155) * (0.17 + 0.39 * ridge + flake), 0.73 * moss * detail);

		float height = mix(0.014 * ridge + 0.012 * face, 0.013 * curl, eye) + 0.007 * moss;
		vec3 slope = dFdx(height) * dFdy(VERTEX) - dFdy(height) * dFdx(VERTEX);
		float area = length(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = normalize(NORMAL + detail * cross(NORMAL, slope) / max(0.0000001, area + 1.8 * length(slope)));
		ROUGHNESS = 0.86 - 0.12 * lip * detail;
		SPECULAR = 0.15;
	} else if (COLOR.a < 0.6) {
		vec3 weight = orientation * orientation;
		weight /= dot(weight, vec3(1.0));
		float rock = dot(weight, vec3(texture(grain, world.yz * 0.21).r, texture(grain, world.xz * 0.17).r, texture(grain, world.xy * 0.21).r));
		vec2 face = world.xz + world.y * vec2(-0.29, 0.23);
		float chip = texture(grain, face).r;
		float moss = smoothstep(0.72, 0.78, local.y + (rock - 0.5) * 1.4 + (chip - 0.5) * 0.6);
		float seam = texture(faults, (world.xy + world.zy * 0.7) * vec2(0.11, 0.23) + rock * 0.056).r;
		float shale = texture(grain, face * vec2(4.2, 1.7) + rock * 0.05).r;
		float grit = texture(grain, (world.xz + world.y * vec2(0.19, -0.22)) * 14.7).r;
		float cleft = texture(faults, face * 1.74 + 0.068 * vec2(chip, shale)).r;
		float core = smoothstep(0.03, 0.18, cleft + 0.24 * (grit - 0.5));
		float vein = cleft + 0.19 * (shale - 0.5) + 0.11 * (grit - 0.5);
		float quartz = smoothstep(0.68, 0.81, grit + 0.4 * (shale - 0.5));
		quartz += (1.0 - smoothstep(0.0, 0.046 + fwidth(vein), abs(vein - 0.08))) * smoothstep(0.53, 0.71, shale);
		float weather = 0.57 + 0.22 * smoothstep(0.39, 0.45, rock) + 0.16 * smoothstep(0.58, 0.63, rock) + 0.24 * chip + 0.19 * smoothstep(0.01, 0.08, seam);
		float relief = 0.5 * core + 0.36 * grit + 0.42 * shale;
		paint *= weather * (0.54 + 0.41 * relief + 0.28 * grit + 0.34 * quartz);
		paint *= mix(vec3(1.32, 1.05, 0.74), vec3(1.0), smoothstep(0.0, 0.25, world.y));
		paint *= 0.74 + 0.26 * smoothstep(-0.002, 0.012, world.y);
		paint = mix(paint, vec3(0.295, 0.357, 0.14) * (chip + 0.47), moss);
		vec3 slope = 0.0024 * (dFdx(relief) * dFdy(VERTEX) - dFdy(relief) * dFdx(VERTEX));
		NORMAL = normalize(NORMAL + (1.0 - moss) * cross(NORMAL, slope) / max(0.0000001, length(cross(dFdx(VERTEX), dFdy(VERTEX))) + length(slope)));
		ROUGHNESS = 0.82 + 0.15 * chip;
		SPECULAR = 0.09;
	} else if (COLOR.a < 0.8) {
		vec3 weight = orientation * orientation;
		weight /= dot(weight, vec3(1.0));
		float clump = dot(weight, vec3(texture(grain, world.yz * 0.77).r, texture(grain, world.xz * 0.77).r, texture(grain, world.xy * 0.77).r));
		float spores = dot(weight, vec3(texture(grain, world.yz * 3.43).r, texture(grain, world.xz * 3.43).r, texture(grain, world.xy * 3.43).r));
		float fuzz = dot(weight, vec3(texture(grain, world.yz * 14.9).r, texture(grain, world.xz * 14.9).r, texture(grain, world.xy * 14.9).r));
		paint *= 0.46 + 0.56 * clump + 0.42 * spores + 0.29 * smoothstep(0.65, 0.69, spores) + 0.34 * (fuzz - 0.5);
	} else {
		vec2 point = world.xz + world.y * vec2(0.47, 0.72);
		float brush = texture(grain, point * 0.29).r;
		float fleck = texture(grain, point * 1.35).r;
		float vein = (1.0 - smoothstep(0.015, 0.086, abs(UV.x))) * smoothstep(0.02, 0.24, UV.y);
		float side = UV.y * 7.0 - abs(UV.x) * 1.45 + brush * 0.23;
		float stripes = (1.0 - smoothstep(0.025, 0.12, abs(fract(side) - 0.5))) * (1.0 - smoothstep(0.14, 0.52, fwidth(side)));
		float leaf = smoothstep(0.0, 0.13, paint.g - paint.r);
		paint *= mix(vec3(1.0), vec3(0.96, 0.87, 0.89), leaf);
		paint *= 0.73 + brush * 0.32 + fleck * 0.16 + 0.14 * vein + 0.09 * stripes;
	}
	ALBEDO = pow(clamp(paint, 0.0, 1.0), vec3(2.2));
}
