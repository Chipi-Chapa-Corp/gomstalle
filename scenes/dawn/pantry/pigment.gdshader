shader_type spatial;
render_mode cull_disabled, fog_disabled;

const int OAK = 0;
const int IRON = 1;
const int BRASS = 2;
const int CLAY = 3;
const int IVORY = 4;
const int COBALT = 5;
const int HONEY = 6;
const int LINEN = 7;
const int LEAF = 8;
const int CRUMB = 10;
const int NIGHT = 11;
const int FIR = 12;
const int MOTE = 13;
const int APPLE = 15;
const int SALAMI = 17;

varying vec3 local;
varying vec3 eye;
varying flat int kind;

void vertex() {
	kind = int(round(COLOR.a * 25.5));
	if (kind == MOTE) {
		VERTEX += vec3(0.046, 0.092, 0.067) * sin(UV.x * vec3(2.42, 4.7, 1.1) + TIME * vec3(0.59, 0.89, 0.47));
	}
	local = VERTEX;
	eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
}

float fleck(vec2 cell) {
	vec3 seed = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.x + seed.y) * seed.z);
}

float brush(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(fleck(cell), fleck(cell + vec2(1, 0)), blend.x),
		mix(fleck(cell + vec2(0, 1)), fleck(cell + 1.0), blend.x), blend.y);
}

float stripe(float distance_to_ink, float weight, float soften) {
	return 1.0 - smoothstep(weight - soften, weight + soften, abs(distance_to_ink));
}

float rosemaling(vec2 point, float wear, bool blossom) {
	float soften = clamp(fwidth(point.x) * 0.42, 0.007, 0.06);
	vec2 fold = abs(vec2(fract(point.x + 0.5) - 0.5, point.y - 0.487));
	float band = stripe(fold.y - 0.266, 0.017, soften);
	band += stripe(fold.y - 0.312, 0.006, soften);
	band += stripe(fold.y - 0.225 + 0.033 * abs(fract(point.x * 3.0) - 0.5) * 2.0, 0.012, soften);
	float motif = 0.0;
	if (blossom) {
		vec2 petal = vec2(fold.x * 0.78, fold.y);
		vec2 diagonal = vec2(petal.x + petal.y, abs(petal.x - petal.y)) * 0.7071;
		float tip = max(max(petal.x, petal.y), diagonal.x);
		float stalk = min(min(petal.x, petal.y), diagonal.y);
		motif = stripe(abs(tip - 0.103) + stalk * 1.94 - 0.063, 0.013, soften);
		motif += stripe(length(petal), 0.021, soften);
	} else {
		motif = stripe(fold.x, 0.024, soften) * step(fold.y, 0.177);
		for (int limb = 0; limb < 3; limb++) {
			float stem = float(limb) * 0.082;
			motif += stripe(point.y - 0.646 + stem + fold.x * 0.64, 0.019, soften) * step(fold.x, 0.105 + 0.40 * stem);
		}
	}
	float lozenge = (0.50 - fold.x) * 0.86 + fold.y;
	motif += stripe(lozenge - 0.14, 0.023, soften) + stripe(lozenge - 0.049, 0.019, soften);
	motif += stripe(length(vec2(fold.x - 0.253, fold.y)), 0.029, soften);
	return min(1.0, motif + band) * (1.0 - smoothstep(0.76, 0.92, wear));
}

vec3 moonlight(vec2 point) {
	float sky = brush(point * 1.37 + vec2(TIME * 0.017, 0.0));
	float cloud = brush(point * vec2(1.27, 4.12) + sky * 1.5);
	float distance_to_moon = length(point);
	vec3 color = mix(vec3(0.004, 0.022, 0.061), vec3(0.035, 0.135, 0.295), smoothstep(-0.2, 1.6, -point.y + sky));
	color += 0.085 * vec3(0.29, 0.49, 0.88) * smoothstep(0.40, 0.86, cloud);
	color += vec3(0.13, 0.41, 0.89) * exp(-distance_to_moon * 1.33);
	float mare = brush(point * 6.0 + brush(point * 14.0));
	color += vec3(0.92, 1.43, 2.02) * (1.0 - smoothstep(0.65, 0.682, distance_to_moon)) * (0.46 + 0.54 * smoothstep(0.22, 0.52, mare));
	vec2 stars = point * 5.3;
	float gleam = fleck(floor(stars));
	color += smoothstep(0.914, 0.972, gleam) * (1.0 - smoothstep(0.02, 0.107, length(fract(stars) - 0.5)));
	return color;
}

float window_haze(vec3 point) {
	vec3 reveal = vec3(-4.22, 3.8, -5.15);
	vec2 slope = vec2(0.60, -0.52);
	vec2 at_eye = eye.xy - reveal.xy - slope * (eye.z - reveal.z);
	vec2 at_wall = point.xy - reveal.xy - slope * (point.z - reveal.z);
	vec2 ray = at_wall - at_eye;
	float along = clamp(-dot(ray, at_eye) / max(0.001, dot(ray, ray)), 0.0, 1.0);
	vec2 witness = at_eye + ray * along;
	float reach = mix(eye.z, point.z, along) - reveal.z;
	float density = 1.0 - smoothstep(0.41, 1.51, length(witness));
	float panes = 0.54 + 0.46 * smoothstep(0.024, 0.24, abs(abs(witness.x) - 0.61));
	return density * panes * smoothstep(0.0, 0.65, reach) * exp(-0.27 * max(reach, 0.0));
}

void fragment() {
	vec2 plane = local.xy + local.z * vec2(0.714, 0.59);
	float wash = brush(plane * 4.7);
	float daub = brush(plane * vec2(16.2, 22.1) + wash * 1.9);
	float grit = brush(plane * 121.0);
	float dry = smoothstep(0.39, 0.53, daub);
	float shade = 0.66 + 0.32 * wash + 0.19 * dry + 0.15 * grit;
	vec3 tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.86;
	SPECULAR = 0.27;
	if (kind == OAK) {
		vec2 foot = vec2(abs(local.x) - 0.68, local.z - 0.095) * vec2(1.37, 1.03);
		shade *= 0.21 + 0.79 * smoothstep(0.07, 1.14, dot(foot, foot) + local.y);
		vec2 grain = UV * vec2(1.75, 12.0);
		float swirl = brush(grain * vec2(0.86, 0.53));
		grain.y += 1.77 * swirl + 0.41 * wash + 0.12 * daub;
		float ribbon = brush(grain);
		float cut = brush(grain * vec2(1.68, 3.1));
		float line = smoothstep(0.67, 0.74, cut + ribbon * 0.17);
		float scar = smoothstep(0.81, 0.9, brush(grain * vec2(1.18, 8.2)));
		shade *= 0.67 + 0.51 * ribbon + 0.32 * cut - 0.48 * line - 0.32 * scar;
		tint = mix(tint, tint * vec3(1.45, 1.32, 1.16), dry * smoothstep(0.43, 0.65, swirl));
		ROUGHNESS = 0.76 + 0.18 * cut;
	} else if (kind == IRON || kind == BRASS) {
		METALLIC = 0.66;
		ROUGHNESS = 0.38 + 0.26 * daub;
	} else if (kind == CLAY || kind == IVORY || kind == COBALT) {
		ROUGHNESS = 0.45 + 0.16 * wash;
		SPECULAR = 0.28;
		if (kind != CLAY) {
			vec2 coords = UV * vec2(5.0, 1.0) + vec2(0.015, 0.008) * (daub - 0.5);
			vec3 ink = kind == IVORY ? vec3(0.032, 0.046, 0.099) : vec3(0.78, 0.55, 0.31);
			tint = mix(tint, ink, rosemaling(coords, grit, kind == COBALT) * 0.92);
		}
		shade *= 0.99 + 0.045 * sin(UV.y * 183.0 + 1.81 * wash);
	} else if (kind == HONEY) {
		float edge = pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 2.5);
		float bubble = smoothstep(0.86, 0.94, brush(plane * 57.0));
		float amber = 1.0 - smoothstep(0.05, 0.74, UV.y);
		EMISSION = tint * vec3(1.0, 0.56, 0.4) * (0.32 + amber * 1.45 + edge + 1.98 * bubble) * shade;
		ROUGHNESS = 0.26;
		SPECULAR = 0.25;
	} else if (kind == LINEN) {
		vec2 weave = sin(plane * 328.0 + wash);
		shade *= 0.95 + 0.16 * weave.x * weave.y + 0.11 * grit;
	} else if (kind == LEAF) {
		float midrib = stripe(UV.x - 0.5, 0.016, 0.026);
		float veins = sin(UV.y * 54.0 - abs(UV.x - 0.5) * 5.0);
		shade *= 1.0 + 0.34 * midrib + 0.17 * veins;
	} else if (kind == CRUMB) {
		shade *= 1.18 - 0.51 * smoothstep(0.71, 0.85, brush(plane * 71.0));
		EMISSION = tint * 0.065 * shade;
	} else if (kind == NIGHT) {
		EMISSION = moonlight(UV);
		tint = vec3(0.0);
	} else if (kind == FIR) {
		EMISSION = tint * 0.56;
		tint *= 0.01;
	} else if (kind == MOTE) {
		EMISSION = tint * (0.21 + 0.18 * sin(TIME * 1.18 + UV.x));
		tint = vec3(0.0);
		SPECULAR = 0.0;
	} else if (kind == APPLE || kind == SALAMI) {
		ROUGHNESS = 0.41;
		shade *= 1.0 + 0.43 * smoothstep(0.73, 0.85, grit);
	}
	ALBEDO = tint * shade * vec3(0.6, 0.64, 0.66);
	EMISSION += vec3(0.007, 0.01, 0.022) * smoothstep(3.0, 13.0, length(eye - local));
	EMISSION += vec3(0.032, 0.074, 0.15) * window_haze(local);
}
