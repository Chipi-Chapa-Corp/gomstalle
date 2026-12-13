shader_type spatial;
render_mode diffuse_burley, cull_disabled;

instance uniform bool lit = false;

varying vec3 local;
varying vec3 axis;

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

float line(vec2 point, vec2 start, vec2 end) {
	vec2 direction = end - start;
	vec2 offset = point - start;
	return length(offset - direction * clamp(dot(direction, offset) / dot(direction, direction), 0.0, 1.0));
}

void vertex() {
	if (UV2.x == 5.0) {
		VERTEX.xz += vec2(0.10, 0.04) * sin(TIME * 1.37 + VERTEX.y * 1.42 + VERTEX.z);
	} else if (UV2.x == 12.0) {
		float age = TIME * 0.79 + dot(VERTEX, vec3(13.0, 3.0, 1.0));
		VERTEX.xyz += vec3(cos(age), sin(age * 0.7), sin(age)) * 0.042;
	}
	local = VERTEX;
	axis = NORMAL;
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
	if (style == 1) {
		vec2 knots = UV * vec2(13.0, 1.31);
		vec2 bend = fract(knots) - 0.5;
		float eye = length(bend * vec2(1.63, 1.4));
		float whorl = (1.0 - smoothstep(0.06, 0.53, eye)) * smoothstep(0.42, 0.78, grain(floor(knots)));
		vec2 grain_uv = UV * vec2(49.0, 3.6);
		grain_uv.x += (bend.y * 3.12 - bend.x * 5.38) * whorl;
		grain_uv.x += broad * 0.84 + 0.16 * strokes + 0.41 * sin(1.7 * grain_uv.y);
		float furrow = brush(grain_uv * vec2(1.3, 0.84));
		float slivers = brush(grain_uv * vec2(3.21, 3.8) + furrow * 2.7);
		vec2 cell = grain_uv + vec2(0.19 * slivers, 0.37 * furrow);
		cell.y += 0.74 * sin(6.76 * floor(cell.x));
		vec2 fracture = abs(fract(cell) - 0.5);
		float fissure = smoothstep(0.385, 0.49, max(fracture.x, fracture.y * 0.91));
		float crack = fissure * (0.25 + 0.75 * smoothstep(0.17, 0.46, furrow));
		float fiber = brush(grain_uv * vec2(6.39, 3.19) + furrow);
		float cut = smoothstep(0.69, 0.86, 0.53 * fiber + 0.29 * slivers + 0.32 * stipple);
		float bark = 0.38 + 0.46 * furrow + 0.59 * slivers + 0.38 * fiber - 0.52 * crack + 0.32 * cut;
		bark *= 1.0 - (0.32 + 0.29 * cos(eye * 88.0 + 1.94 * fiber)) * whorl;
		float radius = length(vec2(max(0.0, local.y - 0.74), local.z));
		float shaft = radius * 139.0 + 2.1 * broad + 1.1 * strokes + 0.37 * stipple;
		float checks = smoothstep(0.82, 0.94, brush(vec2(UV.x * 91.0 + 0.19 * strokes, radius * 4.68)));
		float rings = 0.98 + 0.13 * sin(shaft) + 0.121 * sin(shaft * 0.418) - 0.56 * checks;
		value *= mix(bark, rings, max(-UV2.y, 0.0));
		float lichen = smoothstep(0.57, 0.78, 0.44 * broad + 0.21 * slivers + 0.26 * stipple + 0.32 * axis.y);
		vec3 silvery = vec3(0.19, 0.161, 0.13) * (0.63 + 0.44 * slivers);
		tint = mix(tint, silvery, smoothstep(0.46, 0.86, furrow + strokes * 0.23) * 0.38);
		tint = mix(tint, vec3(0.133, 0.157, 0.027) * (0.57 + 0.98 * slivers), lichen);
		relief += mix(0.004 * furrow + 0.0016 * slivers - 0.0043 * crack, 0.0025 * rings - 0.002 * checks, max(-UV2.y, 0.0));
		ROUGHNESS = 0.67 + 0.18 * slivers;
		SPECULAR = 0.41;
		tint = mix(tint, vec3(0.75, 0.271, 0.042), min(0.78, light * 0.76));
	} else if (style == 2) {
		float row = clamp(floor((UV.y - 0.11) / 0.48), 0.0, 2.0);
		float count = 13.0 - 4.0 * row;
		float column = UV.x * count + row * 0.38;
		vec2 cell = vec2(mod(floor(column), count), row);
		float shift = grain(cell + 0.74) - 0.5;
		vec2 offset = vec2((fract(column) - 0.5 + shift * 0.31) * 0.76,
			(UV.y - (0.36 + row * 0.48 + 0.108 * shift)) * (1.0 + 0.26 * row));
		float radius = 0.094 + 0.092 * grain(cell + 3.2) + 0.043 * (strokes - 0.5);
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
	} else if (style == 4) {
		float moss = mix(0.52, brush(plane * vec2(64.0, 41.0) + 2.4 * strokes + broad), near_detail);
		float freckles = smoothstep(0.71, 0.87, stipple * 0.56 + moss * 0.72);
		value *= 0.78 + 0.41 * moss + 0.22 * freckles;
		tint = mix(tint, vec3(0.305, 0.38, 0.087), freckles * 0.16);
		relief += 0.003 * moss + 0.001 * freckles;
		ROUGHNESS = 0.96;
	} else if (style == 5) {
		vec2 spray = local.xz * vec2(4.3, 5.6) + local.y * vec2(1.7, 3.2);
		float shade = brush(spray + 0.47 * broad);
		float tips = brush(plane * vec2(19.0, 9.7) + vec2(1.17 * shade, 0.24 * strokes));
		float leaves = smoothstep(0.47, 0.57, 0.61 * tips + 0.39 * broad);
		value *= 0.66 + 0.38 * smoothstep(0.22, 0.67, shade) + 0.32 * leaves;
		tint = mix(tint, vec3(0.151, 0.169, 0.037), 0.38 * shade * leaves);
	} else if (style == 6 || style == 7) {
		vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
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
			tint = mix(tint, lit ? vec3(1.0, 0.43, 0.082) : vec3(0.28, 0.43, 0.69), inlay);
			light = lit ? inlay * 3.82 + 0.86 * exp(-11.0 * stroke) : inlay * 0.23;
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
		float fleck = smoothstep(0.89, 0.94, stipple * 0.81 + 0.23 * broad + 0.17 * line);
		float weather = smoothstep(0.59, 0.78, broad + 0.23 * (strokes - 0.5));
		tint = mix(tint, vec3(0.42, 0.127, 0.025), 0.24 * weather + 0.23 * scrapes);
		tint = mix(tint, vec3(0.63, 0.365, 0.144), fleck * 0.51);
		value *= 0.68 + 0.29 * line + 0.37 * flakes - 0.22 * scrapes;
		relief += 0.0041 * flakes + 0.0029 * line - 0.002 * scrapes;
		ROUGHNESS = 0.72 + 0.13 * weather;
	} else if (style == 12) {
		light = 2.63 + 1.81 * sin(TIME * 1.93 + 13.0 * local.x);
	} else if (style == 13) {
		float bands = sin(UV.y * 32.7 + 2.5 * broad + 0.57 * stipple);
		value *= 0.92 + 0.16 * bands;
		relief += 0.002 * bands;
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
