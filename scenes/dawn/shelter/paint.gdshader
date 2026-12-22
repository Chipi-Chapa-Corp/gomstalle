shader_type spatial;
render_mode diffuse_burley, cull_disabled;

#include "res://scenes/dawn/flora/flora.gdshaderinc"
#include "res://scenes/dawn/materials/bark.gdshaderinc"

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
	float side = dot(point, across);
	float reach = dot(point, direction);
	float overlap = limit + sqrt(max(0.0, 2.25 - side * side));
	float give = clamp(overlap, 0.02, 0.42) + 0.1;
	float hinge = min(limit + give, 0.05);
	give = max(hinge - limit, 0.08);
	float run = max(0.0, hinge - reach);
	float crush = give * (1.0 - exp(-run / give));
	float bulge = (run - crush) * flex.w;
	point += direction * bulge;
	point.y += 0.34 * bulge * smoothstep(-0.1, 0.5, local.y - 1.52);
	float along = dot(normal, direction);
	normal += direction * along * (1.0 / mix(1.0, max(exp(-run / give), 0.12), flex.w) - 1.0);
	normal = normalize(normal);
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
	vec3 facing = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 tilt = vec3(0.0);
	float crust = 1.0;
	if (style == 1) {
		vec3 sawn = tint;
		float turn = UV.x;
		if (barrel > 0.5) {
			turn = atan(local.z, local.y - 0.74) / TAU;
		}
		bool rind = COLOR.a > 0.5;
		vec3 skin = facing;
		if (rind) {
			float shade = clamp(dot(tint, vec3(0.3, 0.6, 0.1)) * (barrel > 0.5 ? 25.0 : 6.4), 0.5, 1.5);
			tint = barked((barrel > 0.5 ? vec3(0.2, 0.086, 0.036) : vec3(0.19, 0.118, 0.066)) * shade, barrel > 0.5 ? vec2(turn * 9.0, UV.y * 0.5) : vec2(turn * 3.0, UV.y * 1.1), habitat, 0.1 * COLOR.a * (1.0 - smoothstep(0.0, 0.26, light)), skin);
			tint = mix(tint, vec3(0.72, 0.24, 0.048), min(0.4, light * 0.4));
			value = 1.0;
			ROUGHNESS = 0.8;
		} else {
			Stain wood = stain_along(STAIN_WOOD, vec2(turn * (barrel > 0.5 ? 3.0 : 1.0), UV.y * 0.6), VERTEX, NORMAL);
			tint = mix(wood.color * clamp(dot(tint, vec3(0.3, 0.6, 0.1)) * 6.4, 0.42, 1.7), vec3(0.72, 0.24, 0.048), min(0.5, light * 0.5) * wood.height);
			tilt = wood.tilt;
			value = wood.open;
			ROUGHNESS = wood.rough;
		}
		NORMAL = normalize((VIEW_MATRIX * vec4(skin, 0.0)).xyz);
		relief = 0.0;
		SPECULAR = 0.15;
		float rib = 15.0 * turn;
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
			tint = mix(tint, sawn * vec3(1.17, 1.08, 0.94), end);
			value = mix(value, rings * (1.0 - 0.49 * latewood) * (1.0 - 0.68 * check), end);
			tilt *= 1.0 - end;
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
		float wander = 0.012 * sin(UV.x * TAU * 5.0) * UV.y;
		float span = fwidth(UV.x) * 108.0;
		float blade = mix(pow(abs(cos((UV.x + wander) * TAU * 54.0)), 1.6), 0.5, smoothstep(0.3, 1.0, span));
		float heat = exp(-1.7 * UV.y);
		tint = vec3(0.3, 0.16, 0.065) * (0.3 + 0.7 * blade);
		value = 1.0;
		light = 0.0;
		EMISSION = mix(vec3(1.0, 0.3, 0.055), vec3(1.0, 0.56, 0.2), heat) * (0.2 + 1.15 * blade) * (0.35 + 1.1 * heat) * 0.62;
	} else if (style == 6 || style == 7) {
		vec3 skin = facing;
		tint = hewn(vec3(0.22, 0.21, 0.19) * clamp(dot(tint, vec3(0.3, 0.6, 0.1)) * 4.0, 0.6, 1.3), habitat * 0.7, 0.4 * near_detail, skin);
		NORMAL = normalize((VIEW_MATRIX * vec4(skin, 0.0)).xyz);
		value = 1.0;
		relief = 0.0;
		ROUGHNESS = 0.7;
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
		float turn = UV.x * (style == 8 ? 34.0 : 58.0) + 1.3 * brush(vec2(UV.x * 21.0, UV.y * 3.4));
		float fiber = ink_strokes(turn, 1.0 - fract(UV.y * 0.9 + 0.5 * ink_seed(vec2(floor(turn), 3.0)).x), 0.17, 1.0);
		float thread = ink_strokes(turn * 3.0, fract(UV.y * 2.3 + ink_seed(vec2(floor(turn * 3.0), 5.0)).y), 0.2, 1.0);
		float crumb = ink_grain(vec2(UV.x * 90.0, UV.y * 19.0));
		tint *= vec3(1.1, 1.0, 0.82);
		value = (1.0 + 0.7 * crumb) * (1.0 - 0.42 * fiber) * (1.0 + 0.2 * thread);
		tint = mix(tint, tint * vec3(0.78, 0.46, 0.34), 0.75 * fiber);
		relief = 0.004 * crumb - 0.003 * fiber;
		ROUGHNESS = 0.68;
		if (style == 8) {
			vec3 fleck = ink_spots(vec2(UV.x * 26.0, UV.y * 9.0), 0.3);
			tint = mix(tint, vec3(0.16, 0.085, 0.045), 0.55 * ink_edge(fleck.x * step(UV.y, 0.2 + 0.7 * fleck.y)));
			tint *= 1.0 - 0.45 * smoothstep(0.75, 1.45, UV.y);
		}
	} else if (style == 10) {
		float crumb = ink_grain((local.xz + local.y * vec2(0.7, 0.4)) * 23.0);
		tint *= vec3(1.12, 1.0, 0.8);
		value = 0.96 + 0.8 * crumb;
		relief = 0.004 * crumb;
		ROUGHNESS = 0.7;
	} else if (style == 11) {
		float crumb = ink_grain((local.xz + local.y * vec2(0.6, 0.35)) * 17.0);
		float height = UV.y + 0.05 * (broad - 0.5);
		float margin = 1.0 - smoothstep(0.0, 0.62, height);
		float ribs = ink_strokes(UV.x * 74.0, height, 0.3, 0.62);
		float veins = ink_strokes(UV.x * 197.0 + 0.37, height, 0.27, 1.25);
		vec3 freckle = ink_spots(vec2(UV.x * 62.0, UV.y * 7.4), 0.2);
		tint *= mix(vec3(0.62, 0.5, 0.72), vec3(1.15, 1.35, 1.1), 1.0 - smoothstep(0.1, 1.35, height)) * mix(vec3(0.9, 0.8, 0.95), vec3(1.08, 1.3, 0.95), individual);
		tint = mix(tint, tint * vec3(0.5, 0.32, 0.42), 0.8 * ribs * margin);
		tint = mix(tint, tint * vec3(1.35, 1.9, 1.3), 0.5 * veins * (1.0 - ribs));
		float bead = ink_edge(freckle.x);
		tint = mix(tint, vec3(0.86, 0.6, 0.34) * (0.78 + 1.6 * clamp(freckle.x, 0.0, 0.2)), 0.85 * bead);
		tint *= 1.0 - 0.4 * (1.0 - bead) * smoothstep(-0.09, 0.0, freckle.x);
		value = 1.0 + 0.75 * crumb;
		relief = 0.005 * crumb - 0.004 * ribs * margin + 0.05 * bead * sqrt(clamp(freckle.x, 0.0, 0.2));
		ROUGHNESS = 0.42 - 0.3 * crumb;
		SPECULAR = 0.5;
		light = 0.03 + 0.2 * margin * margin;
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
	if (style == 4 || style == 7) {
		float shade = brush((habitat.xz + vec2(0.62, -0.75) * habitat.y) * 1.64 + broad * 0.38);
		float damp = 0.48 * shade + 0.21 * slope + 0.16 * (1.0 - smoothstep(0.07, 0.94, local.y));
		float clump = pile(local * 2.3 + 0.5 * broad);
		float amount = style == 4 ? 2.0 : smoothstep(0.46, 0.86, 0.5 * clump + 0.42 * facing.y + 0.2 * damp) * COLOR.a * 1.0;
		if (amount > 0.0) {
			Stain moss = stain_around(STAIN_MOSS, habitat * 0.9, facing);
			float cover = grown(amount, crust, moss.height);
			vec3 hue = moss.color * mix(vec3(1.28, 1.1, 0.8), vec3(0.72, 0.9, 0.95), smoothstep(0.15, 0.7, damp));
			hue *= style == 4 ? clamp(dot(tint, vec3(0.3, 0.6, 0.1)) * 6.5, 0.45, 1.5) : 1.0;
			tint = mix(tint, hue, cover);
			value = mix(value, moss.open, cover);
			tilt = mix(tilt, (VIEW_MATRIX * vec4(moss.tilt, 0.0)).xyz * 1.2, cover);
			relief *= 1.0 - cover;
			light *= 1.0 - cover;
			ROUGHNESS = mix(ROUGHNESS, moss.rough, cover);
		}
	}
	NORMAL = lean(NORMAL, tilt, 1.0);
	vec3 edge_x = dFdx(VERTEX);
	vec3 edge_y = dFdy(VERTEX);
	vec3 screen_x = cross(edge_y, NORMAL);
	vec3 screen_y = cross(NORMAL, edge_x);
	float determinant = dot(edge_x, screen_x);
	vec3 gradient = dFdx(relief) * screen_x + dFdy(relief) * screen_y;
	NORMAL = normalize(NORMAL - sign(determinant) * gradient / max(abs(determinant), 0.000002));
	ALBEDO = tint * value;
	if (style != 3) {
		EMISSION = tint * light * value * (style == 8 || style == 9 ? 0.6 : 1.0);
	}
}
