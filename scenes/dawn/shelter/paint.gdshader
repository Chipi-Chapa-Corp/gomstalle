shader_type spatial;
render_mode diffuse_burley, cull_disabled;

instance uniform float wake = 0.0;
instance uniform vec4 flex = vec4(0.0);
instance uniform vec3 pivots;
instance uniform vec4 profile0;
instance uniform vec4 profile1;
instance uniform vec4 profile2;
instance uniform vec4 profile3;
instance uniform vec3 left_foot = vec3(0.0, 10.0, 0.0);
instance uniform vec3 right_foot = vec3(0.0, 10.0, 0.0);
instance uniform vec3 palm = vec3(0.0, 10.0, 0.0);

varying vec3 local;
varying float slope;
varying vec3 habitat;
varying float barrel;

float grain(vec2 point) {
	vec3 seed = fract(vec3(point.xyx) * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.x + seed.y) * seed.z);
}

float brush(vec2 point) {
	vec2 cell = floor(point);
	vec2 offset = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(grain(cell), grain(cell + vec2(1.0, 0.0)), offset.x),
		mix(grain(cell + vec2(0.0, 1.0)), grain(cell + 1.0), offset.x), offset.y);
}

float pile(vec3 point) {
	vec2 step_uv = vec2(37.0, 17.0);
	vec2 slice = point.xz + step_uv * floor(point.y);
	return mix(brush(slice), brush(slice + step_uv), smoothstep(0.0, 1.0, fract(point.y)));
}

float groove(float position, float width) {
	float distance = abs(fract(position + 0.5) - 0.5);
	float pixel = fwidth(position);
	float edge = width * 0.36 + pixel * 0.5;
	return (1.0 - smoothstep(-edge, edge, distance - width * 0.7)) * (1.0 - smoothstep(0.13, 0.49, pixel));
}

float bend_grain(inout vec2 timber, float sweep, float ripple, float broad) {
	vec2 cell = timber * vec2(1.0, 0.79);
	cell.y += grain(vec2(floor(cell.x), 1.26));
	float bud = grain(floor(cell) + 2.51);
	float size = grain(floor(cell) + 8.53);
	vec2 scar = fract(cell) - vec2(0.46 + 0.09 * size, 0.4 + 0.19 * size);
	scar *= vec2(5.1, 6.2) * (1.22 - 0.32 * size);
	scar.x += 0.41 * ripple + scar.y * (0.53 * size - 0.29);
	float eye = length(vec2(scar.x * (1.0 + 0.29 * scar.y), scar.y)) + 0.16 * (broad - 0.5);
	float knot = smoothstep(0.73, 0.81, bud) * (1.0 - smoothstep(0.71, 1.58, eye));
	float whorl = groove(eye * 1.51 + 0.41 * ripple, 0.122);
	float pith = 1.0 - smoothstep(0.25, 0.51, eye + 0.2 * scar.x);
	timber.x += sweep - knot * (0.23 * scar.x + sweep);
	return knot * (0.46 * whorl + 0.56 * pith);
}

vec3 bark_piece(vec2 point) {
	vec2 tile = floor(point);
	vec2 position = fract(point);
	vec2 nearest = vec2(5.0);
	vec2 flake = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = vec2(float(x), float(y));
			float age = grain(tile + cell);
			vec2 seed = 0.095 + 0.81 * fract(age * vec2(10.47, 21.93));
			vec2 delta = cell + seed - position;
			float distance = dot(delta, delta);
			if (distance < nearest.x) {
				nearest = vec2(distance, nearest.x);
				flake = vec2(age, delta.x - delta.y * 0.48);
			} else {
				nearest.y = min(nearest.y, distance);
			}
		}
	}
	return vec3(nearest.y - nearest.x, flake);
}

float line(vec2 point, vec2 start, vec2 end) {
	vec2 direction = end - start;
	vec2 offset = point - start;
	return length(offset - direction * clamp(dot(direction, offset) / dot(direction, direction), 0.0, 1.0));
}

float tread(vec3 point, vec3 foot) {
	float weight = 1.0 - smoothstep(0.72, 0.99, distance(point.xz, foot.xz));
	return weight * (1.0 - smoothstep(0.55, 0.87, foot.y));
}

float limit_at(int i) {
	if (i < 4) return profile0[i];
	if (i < 8) return profile1[i - 4];
	if (i < 12) return profile2[i - 8];
	return profile3[i - 12];
}

void fold(inout vec3 point, inout vec3 normal) {
	vec3 direction = vec3(flex.x, 0.0, flex.y);
	vec3 across = vec3(-flex.y, 0.0, flex.x);
	float sample_index = clamp(dot(point, across) / 0.25 + 7.5, 0.0, 14.999);
	int index = int(sample_index);
	float phase = fract(sample_index);
	float first = limit_at(index);
	float second = limit_at(index + 1);
	float limit = mix(first, second, smoothstep(0.0, 1.0, phase));
	float incline = (second - first) * 24.0 * phase * (1.0 - phase);
	float side = dot(point, across);
	float reach = dot(point, direction);
	float overlap = limit + sqrt(max(0.0, 2.25 - side * side));
	float nominal = clamp(overlap, 0.02, 0.42);
	float hinge = min(limit + 0.1 + nominal, 0.05);
	float run = max(0.0, hinge - reach);
	float radius = min(nominal, max(hinge - limit - 0.1, 0.08));
	float loose = radius / max(flex.w, 0.001);
	float angle = min(run / loose, 2.4);
	float c = cos(angle);
	float s = sin(angle);
	float layer = local.y - 1.52;
	float furled = mix(layer, layer * loose / (loose + max(layer, 0.0)), smoothstep(0.0, 1.0, angle));
	if (run > 0.0) {
		float straight = max(0.0, run - angle * loose);
		point += direction * (hinge - reach + s * (furled - loose) - c * straight);
		point.y += loose * (1.0 - c) + furled * c - layer + s * straight;
	}
	float along = dot(normal, direction);
	float face = c * along + s * normal.y;
	normal.y = c * normal.y - s * along;
	normal += direction * (face - along);
	normal = normalize(normal + across * (incline * (along - face)));
}

void arch(inout vec3 point, inout vec3 normal) {
	vec3 levels = vec3(0.19, 0.57, 0.97);
	float angle = flex.z / 3.0;
	mat2 turn = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle)));
	float start = dot(point.xz, flex.xy);
	float face = dot(normal.xz, flex.xy);
	vec2 section = vec2(start, point.y);
	vec2 surface = vec2(face, normal.y);
	for (int i = 2; i >= 0; i--) {
		if (point.y > levels[i]) {
			vec2 joint = vec2(pivots[i], levels[i]);
			section = joint + turn * (section - joint);
			surface = turn * surface;
		}
	}
	point.xz += flex.xy * (section.x - start);
	point.y = section.y;
	normal.xz += flex.xy * (surface.x - face);
	normal.y = surface.y;
}

void vertex() {
	barrel = 0.0;
	if (UV2.x == 1.0) {
		barrel = float(UV.y == VERTEX.x);
		UV.y += grain(MODEL_MATRIX[3].xz) * 4.0;
	} else if (UV2.x == 5.0) {
		VERTEX.xz += vec2(0.10, 0.04) * sin(TIME * 1.37 + VERTEX.y * 1.42 + VERTEX.z);
	} else if (UV2.x == 12.0) {
		float age = TIME * 0.79 + dot(VERTEX, vec3(13.0, 3.0, 1.0));
		VERTEX.xyz += vec3(cos(age), sin(age * 0.7), sin(age)) * 0.042;
	}
	local = VERTEX;
	slope = NORMAL.y;
	bool stalk = UV2.x == 8.0 && UV.y == local.y;
	if (local.y < 0.42 && !stalk && left_foot.y < 1.0) {
		float step_weight = max(tread(local, left_foot), tread(local, right_foot));
		VERTEX.y = mix(local.y, -0.07, max(step_weight, tread(local, palm)));
	} else if (flex != vec4(0.0)) {
		arch(VERTEX, NORMAL);
		if (local.y > 1.2 && !stalk) {
			fold(VERTEX, NORMAL);
		}
	}
	habitat = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#include "res://scenes/dawn/cutaway.gdshaderinc"
void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec2 plane = local.xy + vec2(0.48, 0.82) * local.z;
	float broad = brush(plane * 5.3);
	float strokes = brush(plane * vec2(32.0, 19.0) + broad);
	float near_detail = 1.0 - smoothstep(4.0, 11.0, length(VERTEX));
	float stipple = mix(0.5, brush(plane * 157.0 + strokes * 1.3), near_detail);
	float value = 0.64 + smoothstep(0.33, 0.48, broad) * 0.24 + strokes * 0.24 + 0.19 * stipple;
	vec3 tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.84;
	SPECULAR = 0.23;
	float relief = 0.0015 * strokes + 0.00031 * stipple;
	float light = max(0.0, UV2.y);
	int style = int(round(UV2.x));
	float individual = grain(MODEL_MATRIX[3].xz * 3.7);
	if (style == 11) {
		vec3 hue = mix(vec3(1.0, 0.36, 0.07), vec3(0.74, 0.08, 0.035), individual) * max(tint.r, max(tint.g, tint.b));
		tint = mix(tint, hue, 0.6);
	}
	if (style == 1) {
		vec3 wood = tint;
		float turn = barrel > 0.5 ? 0.75 + atan(local.z, local.y - 0.74) / TAU : UV.x;
		float rib = 15.0 * turn;
		vec2 timber = vec2(rib, 2.3 * UV.y);
		float swell = brush(timber * vec2(1.41, 1.63) + 0.78) - 0.5;
		float ripple = brush(timber * vec2(2.31, 4.32) + 0.65 * swell) - 0.5;
		float sweep = (barrel > 0.5 ? 0.13 : 0.4) * swell + 0.165 * ripple + 0.063 * (broad - 0.5) + 0.021 * (strokes - 0.5);
		float knot = bend_grain(timber, sweep, ripple, broad);
		float plate = brush(timber * vec2(3.6, 1.61));
		float fiber = brush(timber * vec2(13.7, 5.8) + 1.21 * plate);
		float detail = 1.0 - smoothstep(0.012, 0.034, fwidth(timber.x));
		float bristle = mix(0.5, brush(timber * vec2(39.0, 13.9) + 0.84 * fiber), detail);
		float split = timber.x * 2.38 + 0.86 * plate + 0.14 * fiber + 0.048 * bristle;
		float taper = smoothstep(0.26, 0.78, plate - ripple * 0.47);
		float crack = groove(split, (0.03 + 0.1 * taper) * (1.0 + 0.9 * barrel)) * (0.42 + 0.58 * taper);
		float lip = groove(split - 0.116, 0.054) * smoothstep(0.21, 0.7, fiber);
		float splinter = groove(timber.x * 8.71 + 0.67 * plate + 0.46 * fiber, 0.074);
		float fissure = max(max(crack, knot), 0.63 * splinter * smoothstep(0.31, 0.7, bristle));
		float scrape = smoothstep(0.59, 0.67, fiber * 0.38 + bristle * 0.46 + strokes * 0.16);
		float ridge = 0.4 * plate + 0.34 * fiber + 0.26 * bristle;
		float dry = smoothstep(0.46, 0.79, ridge + swell * 0.28);
		tint = mix(tint, vec3(0.186, 0.152, 0.142), 0.51 * dry);
		tint = mix(tint, vec3(0.32, 0.182, 0.086), 0.31 * scrape + 0.23 * lip);
		tint = mix(tint, vec3(0.72, 0.24, 0.048), min(0.76, light * 0.74));
		value = (0.34 + 1.03 * ridge + 0.52 * lip + 0.24 * strokes + 0.19 * stipple) * (1.0 - 0.87 * fissure);
		relief = 0.016 * plate + 0.0038 * fiber + 0.0011 * bristle - 0.007 * max(crack, knot) + 0.0012 * lip + 0.0004 * stipple;
		ROUGHNESS = 0.9 - 0.12 * ridge + 0.08 * fissure;
		SPECULAR = 0.16;
		if (COLOR.a > 0.0 && near_detail > 0.0) {
			vec2 trunk = vec2(mix(rib, timber.x, 0.64) * 0.434, timber.y);
			float pixel = max(length(dFdx(trunk)), length(dFdy(trunk)));
			float micro = 1.0 - smoothstep(0.00052, 0.0026, pixel);
			float close = 1.0 - smoothstep(0.002, 0.009, pixel);
			float chip = brush(trunk * vec2(64.0, 27.0) + fiber * 1.7);
			float splint = brush(trunk * vec2(277.0, 87.0) + vec2(1.13 * chip, 0.76 * bristle));
			splint = mix(0.5, splint, close);
			vec2 rind = vec2(rib * 0.438, UV.y);
			float pores = mix(0.5, brush(rind * vec2(952.0, 599.0) + 1.38 * splint), micro);
			float grit = mix(0.5, brush(rind * vec2(2143.0, 1272.0) + 1.3 * pores), 1.0 - smoothstep(0.00016, 0.0007, pixel));
			vec2 shear = vec2(0.42 * fiber + 0.16 * chip + 0.055 * splint, 0.44 * bristle + 0.27 * chip + 0.084 * pores);
			vec2 patch = trunk * vec2(54.3, 9.18) + shear;
			vec3 piece = bark_piece(patch);
			float fade = max(0.014, pixel * 28.0);
			float margin = piece.x + 0.138 * (splint - 0.5) + 0.096 * (pores - 0.5) + 0.039 * (grit - 0.5);
			float block = smoothstep(0.01 - fade, 0.17 + fade, margin);
			float husk = smoothstep(0.024 - fade, 0.059 + fade, margin);
			float accent = smoothstep(-0.54, 0.36, piece.z);
			float raised = husk * (1.0 - block) * (0.41 + 0.79 * accent);
			float cut = (1.0 - husk) * (0.46 + 0.54 * chip);
			float fiber_line = trunk.x * 164.7 + 0.77 * chip + 0.24 * splint + 0.043 * pores;
			float strip = groove(fiber_line, 0.118) + 0.55 * groove(fiber_line * 2.71, 0.095);
			float split_lip = groove(fiber_line - 0.18, 0.102);
			float torn = smoothstep(0.48, 0.69, 0.56 * splint + 0.44 * chip);
			float flake = block * ((piece.y - 0.5) * 0.71 + (accent - 0.5) * 0.32) + 0.82 * raised - 0.84 * cut;
			float exposure = smoothstep(0.11, 0.88, 0.62 * dry + 0.26 * chip + 0.12 * strokes);
			float coat = close * near_detail * smoothstep(0.0, 0.8, COLOR.a);
			float fleck = 0.72 * (splint - 0.5) + 0.61 * (pores - 0.5) + 0.49 * (grit - 0.5);
			fleck += (0.25 * split_lip - 0.49 * strip) * (0.33 + 0.67 * torn);
			float growth = brush(rind * 31.7 + chip) * 0.48 + 0.28 * splint + 0.16 * pores + 0.08 * grit;
			float lichens = smoothstep(0.71, 0.79, growth) * smoothstep(0.32, 0.62, broad + 0.25 * plate);
			tint = mix(tint, vec3(0.267, 0.126, 0.066), coat * (0.19 * torn + 0.42 * raised));
			tint = mix(tint, vec3(0.23, 0.247, 0.139), coat * lichens * 0.87);
			value *= max(0.16, 1.0 + coat * (0.31 + flake + fleck));
			float scale = (0.24 + 0.48 * piece.y + 0.28 * accent) * block;
			relief += coat * (0.0041 * scale + 0.00062 * raised + 0.00058 * fleck + 0.00077 * lichens);
			ROUGHNESS = mix(ROUGHNESS, 0.76 + 0.17 * exposure + 0.06 * cut, coat);
			SPECULAR = mix(SPECULAR, 0.18 - 0.12 * exposure, coat);
		}
		if (UV2.y < 0.0) {
			float end = smoothstep(0.0, 1.0, -UV2.y);
			float radius = barrel > 0.5 ? length(vec2(local.z, local.y - 0.74)) : length(vec2(local.z + 0.016, max(0.0, local.y - 0.69)));
			float year = barrel > 0.5 ? radius * 46.0 + 0.22 * broad + 0.08 * strokes : radius * 38.0 + 0.67 * broad + 0.17 * strokes + 0.48 * sin(radius * 55.0 + rib);
			float latewood = groove(year, 0.13 + 0.064 * sin(year * 1.7));
			float ray = rib * 2.32 + 0.21 * broad + 0.086 * strokes;
			float depth = smoothstep(0.34, 0.87, brush(vec2(floor(ray + 0.5), radius * 5.4)));
			float check = groove(ray, 0.014 + 0.027 * depth) * depth;
			float rings = 0.78 + 0.27 * broad + 0.27 * strokes + 0.25 * stipple;
			rings += 0.15 * sin(year * TAU) * (1.0 - smoothstep(0.15, 0.5, fwidth(year)));
			tint = mix(tint, wood * vec3(1.17, 1.08, 0.94), end);
			value = mix(value, rings * (1.0 - 0.49 * latewood) * (1.0 - 0.68 * check), end);
			relief = mix(relief, 0.001 * strokes + 0.00045 * stipple - 0.0008 * latewood - 0.002 * check, end);
			ROUGHNESS = mix(ROUGHNESS, 0.76 + 0.11 * latewood, end);
		}
	} else if (style == 2) {
		float row = clamp(floor((UV.y - 0.11) / 0.48), 0.0, 2.0);
		float count = 9.0 + floor(4.0 * COLOR.a) - 3.0 * row;
		float column = UV.x * count + row * (0.21 + 0.67 * COLOR.a);
		vec2 cell = vec2(mod(floor(column), count), row) + COLOR.a + 9.1 * individual;
		float shift = grain(cell + 0.74) - 0.5;
		vec2 offset = vec2((fract(column) - 0.5 + shift * 0.31) * 0.76,
			(UV.y - (0.36 + row * 0.48 + 0.108 * shift)) * (1.0 + 0.26 * row));
		float radius = 0.058 + 0.114 * grain(cell + 3.2) + 0.048 * (strokes - 0.5);
		float edge = radius - length(offset);
		float fade = max(0.008, fwidth(UV.y) + fwidth(UV.x) * count);
		float spots = smoothstep(-fade, fade, edge);
		tint = mix(tint, vec3(0.98, 0.81, 0.58), spots);
		ROUGHNESS = 0.72 + spots * 0.14;
		value *= 1.0 + 0.09 * sin(UV.x * TAU * 42.0 + 2.0 * strokes);
		value *= 1.0 - 0.22 * smoothstep(0.0, 0.02, edge + 0.038) * (1.0 - spots);
	} else if (style == 3) {
		float rib = max(0.0, cos(UV.x * TAU * 36.0 + 0.19 * sin(UV.y * TAU)));
		float minor = max(0.0, cos(UV.x * TAU * 72.0 + 0.47 * strokes));
		value *= 1.03 - 0.31 * rib - minor * smoothstep(0.25, 1.0, UV.y) * 0.33;
		tint = mix(tint, vec3(1.0, 0.32, 0.045), 0.33 + 0.25 * rib);
	} else if (style == 5) {
		vec2 spray = local.xz * vec2(4.3, 5.6) + local.y * vec2(1.7, 3.2);
		float shade = brush(spray + 0.47 * broad);
		float tips = brush(plane * vec2(19.0, 9.7) + vec2(1.17 * shade, 0.24 * strokes));
		float leaves = smoothstep(0.47, 0.57, 0.61 * tips + 0.39 * broad);
		value *= 0.66 + 0.38 * smoothstep(0.22, 0.67, shade) + 0.32 * leaves;
		tint = mix(tint, vec3(0.151, 0.169, 0.037), 0.38 * shade * leaves);
	} else if (style == 6 || style == 7) {
		vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)) + NORMAL * 0.000000001);
		NORMAL = normalize(mix(NORMAL, facet * sign(dot(facet, NORMAL)), 0.52));
		float patches = brush(plane * 9.0 + broad + 0.14 * strokes);
		tint = mix(tint, vec3(0.078, 0.094, 0.134), smoothstep(0.64, 0.74, patches) * 0.55);
		float mica = brush(plane * vec2(31.0, 147.0) + broad * 9.0 + 1.2 * strokes);
		float fissure = (1.0 - smoothstep(0.006, 0.042, abs(patches - 0.312))) * smoothstep(0.32, 0.63, broad);
		value *= 0.69 + 0.47 * mica + 0.26 * smoothstep(0.37, 0.51, strokes) - 0.38 * fissure;
		relief += 0.003 * patches - 0.004 * fissure + 0.002 * mica;
		if (style == 6 && abs(local.z) > 0.465) {
			vec2 point = vec2(abs(local.x), local.y);
			float stem = line(point, vec2(0.0, 0.445), vec2(0.0, 1.647));
			float crown = line(point, vec2(0.0, 1.17), vec2(0.29, 1.46));
			float bough = line(point, vec2(0.0, 0.82), vec2(0.25, 1.038));
			float stroke = min(stem, min(crown, bough)) + 0.009 * (stipple - 0.5) + 0.012 * (strokes - 0.5);
			float groove = 1.0 - smoothstep(0.039, 0.061, stroke);
			float inlay = 1.0 - smoothstep(0.021, 0.033, stroke);
			relief -= groove * 0.02;
			tint *= 1.0 - groove * 0.72;
			float filled = smoothstep(-0.05, 0.0, mix(0.4, 1.7, wake) - point.y);
			tint = mix(tint, mix(vec3(0.19, 0.29, 0.45), vec3(1.0, 0.43, 0.082), filled), inlay);
			light = inlay * mix(0.11, 3.82, filled) + 0.86 * exp(-11.0 * stroke) * step(1.0, wake);
		}
	} else if (style == 8 || style == 9) {
		vec2 grain_uv = vec2(137.0 * UV.x + 0.57 * broad + 0.31 * strokes, UV.y * 4.65);
		float thread = brush(grain_uv);
		float fine = brush(grain_uv * vec2(2.6, 3.57));
		float veil = smoothstep(0.66, 0.84, thread + 0.25 * (fine - 0.5));
		float dust = smoothstep(0.77, 0.81, stipple * 0.71 + strokes * 0.61);
		value *= 0.84 + 0.195 * thread + 0.21 * fine - 0.31 * veil - 0.17 * dust;
		relief += 0.0024 * thread - 0.004 * veil;
		if (style == 8) {
			float dirt = 1.0 - smoothstep(0.04, 0.42, UV.y + 0.26 * (broad - 0.5) + 0.15 * (fine - 0.5));
			tint = mix(tint, vec3(0.102, 0.043, 0.023), dirt * 0.81);
		}
	} else if (style == 10) {
		value *= 0.74 + 0.29 * smoothstep(0.32, 0.58, strokes) + 0.25 * stipple;
		relief += 0.0014 * stipple;
	} else if (style == 11) {
		vec2 radial = vec2(UV.x * 184.0 + 0.79 * broad + strokes * 0.36, UV.y * 11.0);
		float line = brush(radial);
		float scrapes = smoothstep(0.72, 0.86, line + 0.14 * strokes);
		float flakes = brush(radial * vec2(0.38, 0.69));
		float fleck = smoothstep(0.82, 1.01, stipple * 0.66 + 0.24 * broad + 0.21 * flakes) * near_detail;
		float weather = smoothstep(0.59, 0.78, broad + 0.23 * (strokes - 0.5));
		tint = mix(tint, vec3(0.42, 0.127, 0.025), 0.24 * weather + 0.23 * scrapes);
		tint = mix(tint, vec3(0.52, 0.202, 0.064), fleck * 0.39);
		value *= 0.68 + 0.29 * line + 0.37 * flakes - 0.22 * scrapes;
		relief = 0.0019 * flakes + 0.0007 * line - 0.001 * scrapes;
		light += 0.12 * (1.0 - smoothstep(0.0, 0.38, UV.y));
		ROUGHNESS = 0.66 + 0.14 * weather;
	} else if (style == 12) {
		light = 2.63 + 1.81 * sin(TIME * 1.93 + 13.0 * local.x);
	} else if (style == 13) {
		float wobble = brush(vec2(UV.x * 23.0, UV.y * 3.0) + broad) + 0.5 * brush(vec2(UV.x * 61.0, UV.y * 9.0));
		float zone = UV.y * 6.5 + 1.1 * wobble + 0.6 * broad;
		float ring = groove(zone, 0.1) * smoothstep(0.35, 0.75, brush(vec2(UV.x * 9.0, zone)));
		float velvet = brush(plane * vec2(173.0, 151.0) + 2.0 * strokes);
		float margin = smoothstep(0.78, 0.97, UV.y + 0.06 * wobble);
		tint = mix(tint, tint * vec3(1.18, 1.1, 0.94), 0.3 * margin);
		value *= 0.86 + 0.16 * velvet + 0.12 * stipple + 0.08 * (wobble - 0.75) - 0.1 * ring;
		relief += 0.0014 * ring + 0.0009 * velvet + 0.0011 * wobble;
		ROUGHNESS = 0.94;
		SPECULAR = 0.1;
	} else if (style == 14) {
		float across = abs(UV.x);
		float taper = smoothstep(0.02, 0.25, UV.y) * (1.0 - smoothstep(0.71, 1.0, UV.y));
		float vein = (1.0 - smoothstep(0.0, 0.091 + fwidth(UV.x), across)) * (1.0 - smoothstep(0.09, 0.42, fwidth(UV.x)));
		float rib = groove((UV.y - 0.25 * across - 0.108 * across * across) * 7.0 + 0.1 * broad, 0.108);
		tint = mix(tint, vec3(0.66, 0.73, 0.189), taper * (0.42 * vein + 0.13 * rib));
		value *= 0.82 + 0.25 * broad + 0.18 * smoothstep(0.67, 0.99, across);
		relief = (0.0011 * vein + 0.00036 * rib) * taper + 0.00017 * stipple;
		ROUGHNESS = 0.62 + 0.16 * strokes;
	}
	if (style == 1 || style == 4) {
		vec2 spot = habitat.xz + vec2(0.62, -0.75) * habitat.y;
		float shade = brush(spot * 1.64 + broad * 0.38);
		float damp = 0.48 * shade + 0.21 * slope + 0.16 * (1.0 - smoothstep(0.07, 0.94, local.y));
		float pixel = max(length(dFdx(local)), length(dFdy(local)));
		float pads = pile(local * 17.3 + 1.61 * broad + shade);
		float velvet = pile(local * vec3(78.1, 51.4, 76.8) + 1.61 * pads + 1.13 * strokes);
		velvet = mix(velvet, 0.5, smoothstep(0.007, 0.018, pixel));
		float nap = 0.34 * pads + 0.38 * velvet + 0.28 * stipple;
		float clump = pile(local * 2.3 + 0.5 * broad);
		float edge = 0.5 * clump + 0.42 * slope + 0.2 * damp + 0.05 * nap;
		float cover = style == 4 ? 1.0 : smoothstep(0.62, 0.68, edge) * COLOR.a * (1.0 - smoothstep(0.0, 0.26, abs(UV2.y)));
		vec3 moss = mix(vec3(0.181, 0.171, 0.049), vec3(0.059, 0.109, 0.037), smoothstep(0.12, 0.75, damp));
		moss = mix(moss, tint, style == 4 ? 0.29 : 0.17);
		float buds = smoothstep(0.59, 0.78, nap) * smoothstep(0.32, 0.68, strokes);
		tint = mix(tint, mix(moss, vec3(0.46, 0.431, 0.096), buds * 0.55), cover);
		value = mix(value, 0.13 + 0.27 * broad + 0.97 * nap + 0.55 * smoothstep(0.34, 0.68, nap) + 0.31 * buds, cover);
		relief = mix(relief, 0.006 * pads + 0.0028 * velvet + 0.0007 * stipple + 0.0015 * buds, cover);
		ROUGHNESS = mix(ROUGHNESS, 0.93 - 0.22 * damp * velvet, cover);
	}
	vec3 edge_x = dFdx(VERTEX);
	vec3 edge_y = dFdy(VERTEX);
	vec3 screen_x = cross(edge_y, NORMAL);
	vec3 screen_y = cross(NORMAL, edge_x);
	float determinant = dot(edge_x, screen_x);
	vec3 gradient = dFdx(relief) * screen_x + dFdy(relief) * screen_y;
	NORMAL = normalize(NORMAL - sign(determinant) * gradient / max(abs(determinant), 0.000002));
	ALBEDO = tint * value;
	EMISSION = tint * light * value;
}
