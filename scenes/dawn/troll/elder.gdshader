shader_type spatial;

uniform float stone;
uniform float ground;
uniform vec3 sack_travel;
uniform float charge;
uniform int kin;
varying vec3 local;
varying vec3 world;

const int SKIN = 7;
const int LEATHER = 13;
const int APRON = 15;
const int LEAD = 16;
const int COIL = 25;
const int BARK = 17;
const int HEMP = 23;
const int MOSS = 28;
const int BRONZE = 38;
const int BONE = 46;
const int FUR = 53;
const int HEARTWOOD = 58;
const int NAIL = 62;
const int EYE = 78;
const int EMBER = 84;
const int CRYSTAL = 88;
const int FIRE = 96;
const int ELDER_KIN = 0;
const int CRAG_KIN = 1;
const vec3 SKYLIGHT = vec3(0.02, 0.06, 0.16);

vec3 scatter(vec3 cell) {
	vec3 seed = fract(cell * vec3(0.1031, 0.11369, 0.13787));
	seed += dot(seed, seed.yxz + 31.71);
	return fract((seed.xxy + seed.yxx) * seed.zyx);
}

vec3 facets(vec3 point) {
	vec3 cell = floor(point);
	vec3 offset = fract(point);
	vec3 rank = step(offset.yzx, offset);
	vec3 first = rank * (1.0 - rank.zxy);
	vec3 second = max(rank, 1.0 - rank.zxy);
	float high = max(offset.x, max(offset.y, offset.z));
	float low = min(offset.x, min(offset.y, offset.z));
	float middle = offset.x + offset.y + offset.z - high - low;
	return (1.0 - high) * scatter(cell) + (high - middle) * scatter(cell + first)
		+ (middle - low) * scatter(cell + second) + low * scatter(cell + 1.0);
}

vec4 fracture(vec3 point) {
	vec3 cell = floor(point);
	vec3 offset = fract(point);
	vec3 closest = vec3(0.0);
	vec3 neighbor = vec3(0.0);
	vec2 distances = vec2(20.0);
	vec2 tones = vec2(0.0);
	for (int index = 0; index < 27; index++) {
		vec3 step_cell = vec3(float(index % 3), float((index / 3) % 3), float(index / 9)) - 1.0;
		vec3 seed = scatter(cell + step_cell);
		vec3 direction = step_cell + 0.11 + 0.78 * seed - offset;
		float radius = dot(direction, direction);
		if (radius < distances.x) {
			neighbor = closest;
			closest = direction;
			distances = vec2(radius, distances.x);
			tones = vec2(seed.z, tones.x);
		} else if (radius < distances.y) {
			neighbor = direction;
			distances.y = radius;
			tones.y = seed.z;
		}
	}
	vec3 direction = closest - neighbor;
	float gap = 0.5 * (distances.y - distances.x) / length(direction);
	float exposure = dot(normalize(direction), vec3(-0.28, 0.93, -0.22));
	return vec4(gap, tones.x, abs(tones.y - tones.x), exposure);
}

float blister(vec3 point, float crowd) {
	vec3 cell = floor(point);
	vec3 offset = fract(point);
	float dome = 0.0;
	for (int index = 0; index < 27; index++) {
		vec3 step_cell = vec3(float(index % 3), float((index / 3) % 3), float(index / 9)) - 1.0;
		vec3 seed = scatter(cell + step_cell);
		float radius = (0.2 + 0.42 * seed.y) * step(1.0 - crowd, seed.x);
		float reach = length(step_cell + 0.2 + 0.6 * seed.zxy - offset);
		dome = max(dome, sqrt(max(0.0, 1.0 - reach * reach / max(radius * radius, 0.0001))) * radius);
	}
	return dome;
}

vec3 relief(vec3 point, vec3 smooth_normal, float cut, float angularity) {
	vec3 horizontal = dFdx(point);
	vec3 vertical = dFdy(point);
	vec3 plane = cross(horizontal, vertical) + smooth_normal * 1e-14;
	vec3 face = normalize(plane) * sign(dot(plane, smooth_normal));
	vec3 base = normalize(mix(smooth_normal, face, angularity));
	vec3 slope = cross(dFdx(cut) * vertical - dFdy(cut) * horizontal, base) / dot(plane, base);
	return normalize(base - slope * inversesqrt(1.0 + 0.28 * dot(slope, slope)));
}

void vertex() {
	int material = int(round(100.0 * COLOR.a));
	if (material == FUR && VERTEX.z < -0.78) {
		float shoulder = 1.0 - smoothstep(0.36, 0.73, abs(VERTEX.x - 0.54));
		float tuck = shoulder * (1.0 - smoothstep(1.05, 1.92, VERTEX.y));
		VERTEX.z = mix(VERTEX.z, -0.78, tuck);
	}
	local = VERTEX;
	if (material == LEAD) {
		VERTEX += (1.0 - smoothstep(0.31, 0.43, VERTEX.y)) * sack_travel;
	}
	if (material == APRON || material == COIL) {
		vec2 up = vec2(MODEL_MATRIX[1].y, MODEL_MATRIX[2].y);
		vec2 forward = vec2(-up.y, up.x);
		float radius = 0.103;
		float height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - ground;
		float travel = max(0.0, radius + 0.031 - height);
		float angle = min(travel / radius, PI * 0.5);
		float lift = travel - radius * sin(angle);
		float advance = travel - radius * angle + radius * (1.0 - cos(angle));
		VERTEX.yz += (up * lift + forward * advance) / dot(up, up);
		NORMAL.yz = mat2(vec2(cos(angle), -sin(angle)), vec2(sin(angle), cos(angle))) * NORMAL.yz;
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world.y -= ground;
}

void fragment() {
	vec3 pigment = clamp(COLOR.rgb, vec3(0.0), vec3(1.0));
	vec3 surface = pigment;
	int material = int(round(100.0 * COLOR.a));
	float pixel = length(fwidth(world)) * 0.42;
	float detail = 1.0 - smoothstep(0.003, 0.015, pixel);
	float cut = 0.0;
	float angularity = 0.17;
	float roughness = 0.84;
	float metal = 0.0;
	vec3 glow = vec3(0.0);
	if (stone < 1.0) {
		vec3 stain = facets(4.4 * local + vec3(0.53, 1.3, 0.68));
		vec3 hide = facets(local * 17.0 + stain * 0.92);
		vec3 tooth = mix(vec3(0.5), facets(local * 105.0 + hide), detail);
		float weather = 0.7 + 0.29 * stain.x + 0.18 * hide.y + 0.13 * tooth.z;
		surface *= weather;
		cut = 0.00072 * (tooth.x - 0.5);
		if (material == SKIN) {
			float vein = abs(stain.y + 0.14 * hide.z + 0.037 * tooth.x - 0.63);
			float pulse = (1.0 - smoothstep(0.004, 0.037, vein)) * smoothstep(0.33, 0.68, stain.z);
			float spots = smoothstep(0.62, 0.91, tooth.y + 0.16 * hide.x);
			surface *= vec3(1.09, 1.03, 0.97) * (1.0 - 0.18 * spots);
			surface *= mix(vec3(1.0), vec3(0.48, 0.71, 0.72), pulse);
			cut += 0.0038 * hide.x + 0.0013 * pulse - 0.00053 * spots;
			roughness = 0.59 + 0.19 * hide.z;
			angularity = 0.42;
			if (kin == ELDER_KIN) {
				vec4 grain = fracture(local * vec3(11.0, 2.6, 11.0) + 0.3 * stain);
				float furrow = 1.0 - smoothstep(0.01, 0.07, grain.x);
				surface *= 0.9 + 0.2 * grain.y - 0.3 * furrow;
				cut -= 0.004 * furrow;
				roughness = 0.78;
			} else if (kin == CRAG_KIN) {
				vec4 slab = fracture(local * 8.5 + 0.45 * stain);
				float crack = 1.0 - smoothstep(0.006, 0.035, slab.x);
				surface *= (0.88 + 0.22 * slab.y) * (1.0 - 0.32 * crack) + 0.08 * smoothstep(0.7, 0.95, tooth.x);
				cut += 0.004 * slab.y - 0.006 * crack;
				roughness = 0.86;
				angularity = 0.6;
			} else {
				float blotch = smoothstep(0.35, 0.95, stain.x + 0.25 * hide.y);
				float wart = blister(local * 7.5 + 0.2 * stain, 0.55 * smoothstep(0.3, 0.62, stain.z) + 0.12);
				float pimple = blister(local * 24.0, 0.5) * detail;
				float speck = smoothstep(0.0, 0.16, blister(local * 15.0 + 7.3, 0.34));
				surface *= mix(vec3(1.2, 1.12, 0.9), vec3(0.62, 0.72, 0.5), blotch);
				surface *= 1.0 - 0.55 * speck * (1.0 - smoothstep(0.0, 0.1, wart));
				surface = mix(surface, surface * vec3(1.9, 1.5, 0.9) + vec3(0.02, 0.014, 0.0), smoothstep(0.08, 0.5, wart));
				cut += 0.05 * wart + 0.006 * pimple;
				angularity = 0.08;
				roughness = 0.24 + 0.2 * hide.z;
			}
		} else if (material == LEATHER || material == APRON || material == LEAD) {
			float crease = 1.0 - smoothstep(0.0, 0.038, abs(hide.x + tooth.y * 0.12 - 0.65));
			float wear = smoothstep(0.55, 0.94, 0.52 * stain.z + 0.23 * hide.z + 0.38 * tooth.z);
			surface *= 0.72 + 0.56 * hide.y - 0.36 * crease;
			surface += vec3(0.063, 0.033, 0.011) * wear;
			cut += 0.0032 * hide.y - 0.0012 * crease;
			roughness = 0.64 - 0.24 * wear;
		} else if (material == HEARTWOOD) {
			vec4 flake = fracture(local * vec3(7.5, 1.1, 7.5) + vec3(0.35, 0.05, 0.35) * stain + 0.1 * hide);
			float fibre = facets(local * vec3(58.0, 5.0, 58.0) + 2.4 * stain).y;
			float groove = 1.0 - smoothstep(0.008, 0.075, flake.x);
			float lip = 1.0 - smoothstep(0.03, 0.12, abs(flake.x - 0.11));
			float sap = (1.0 - smoothstep(0.0, 0.022, flake.x)) * smoothstep(0.64, 0.86, stain.y + 0.2 * flake.y);
			float pulse = 0.5 + 0.5 * sin(TIME * 1.3 + 7.0 * stain.z);
			surface *= 0.6 + 0.52 * flake.y + 0.42 * lip - 0.7 * groove + 0.22 * (fibre - 0.5) * detail;
			glow = vec3(1.2, 0.46, 0.09) * sap * (0.6 + 0.3 * pulse) * charge;
			cut += 0.006 * hide.x - 0.011 * groove + 0.005 * lip + 0.0016 * fibre * detail;
			roughness = 0.78;
			angularity = 0.5;
		} else if (material == BARK) {
			vec4 flake = fracture(local * vec3(9.4, 2.82, 9.4) + 0.39 * stain + 0.24 * hide);
			float groove = 1.0 - smoothstep(0.01, 0.085, flake.x);
			float lip = 1.0 - smoothstep(0.035, 0.14, abs(flake.x - 0.114));
			float moss = smoothstep(0.61, 0.8, 0.64 * stain.y + 0.2 * hide.x + 0.29 * tooth.z);
			surface *= 0.62 + 0.59 * flake.y + 0.41 * lip - 0.54 * groove;
			surface = mix(surface, vec3(0.094, 0.124, 0.039) * (0.31 + tooth.y), moss);
			cut += 0.01 * hide.x - 0.012 * groove + 0.006 * lip + moss * 0.01;
			angularity = 0.54;
		} else if (material == HEMP || material == COIL) {
			vec3 thread = sin(local * 287.0 + hide * 2.5);
			float weave = dot(thread * thread.yzx, vec3(0.35, 0.35, 0.3)) * detail;
			surface *= 0.88 + 0.31 * weave + 0.25 * tooth.x;
			cut += weave * 0.0021 + 0.002 * hide.z;
		} else if (material == MOSS) {
			float tuft = smoothstep(0.28, 0.81, 0.64 * hide.z + 0.42 * tooth.y);
			surface *= mix(vec3(0.36, 0.48, 0.36), vec3(1.56, 1.32, 0.72), tuft);
			surface += vec3(0.095, 0.104, 0.043) * smoothstep(0.69, 0.87, tooth.z);
			cut += 0.0043 * tuft + 0.001 * tooth.y;
			roughness = 0.97;
		} else if (material == BRONZE) {
			float patina = smoothstep(0.43, 0.83, 0.54 * stain.x + 0.28 * hide.z + 0.33 * tooth.x);
			surface = mix(surface, vec3(0.028, 0.064, 0.051), 0.87 * patina);
			metal = 0.71 - patina * 0.4;
			roughness = 0.29 + patina * 0.42;
		} else if (material == BONE) {
			float ring = sin(local.y * 157.0 + 6.0 * stain.y + 2.0 * hide.z);
			surface *= 0.94 + 0.066 * ring;
			cut += 0.00048 * ring;
			roughness = 0.52;
		} else if (material == FUR) {
			float lock = facets(local * vec3(72.0, 9.0, 72.0) + stain * 3.9 + hide).y;
			surface *= 0.43 + 0.92 * lock + 0.23 * tooth.z;
			cut += 0.0027 * lock;
		} else if (material == NAIL) {
			surface *= 0.69 + 0.42 * hide.x;
			roughness = 0.48;
		} else if (material == FIRE) {
			float flame = 1.0 - smoothstep(0.0, 0.23, abs(local.y + 0.64 + 0.038 * (hide.z - 0.5)));
			glow = mix(vec3(1.25, 0.23, 0.019), vec3(3.34, 1.32, 0.13), flame) * weather;
			surface *= 0.19;
			cut = 0.0;
		} else if (material == CRYSTAL) {
			float facet = smoothstep(0.2, 0.9, hide.x + 0.35 * tooth.y);
			float pulse = 0.55 + 0.45 * sin(TIME * 2.3 + 9.0 * stain.x);
			glow = surface * vec3(0.55, 0.9, 1.15) * (0.3 + 0.22 * pulse + 2.3 * charge) * (0.6 + 0.6 * facet);
			surface *= 0.42 + 0.3 * facet;
			roughness = 0.12;
			cut = 0.0;
		} else if (material == EMBER) {
			float flicker = 0.85 + 0.15 * sin(TIME * 9.3 + 5.0 * stain.y) * sin(TIME * 5.1);
			glow = surface * vec3(2.3, 1.35, 0.55) * (flicker + 0.6 * charge);
			roughness = 0.2;
			cut = 0.0;
		} else if (material == EYE) {
			glow = surface * vec3(0.79, 0.53, 0.34);
			roughness = 0.22;
			cut = 0.0;
		}
	}
	if (stone > 0.0) {
		vec3 bed = world + vec3(0.34, 3.87, 0.92);
		vec3 strata = facets(bed * vec3(2.4, 4.6, 2.8));
		vec3 grit = facets(bed * 14.3 + strata);
		vec3 crystal = facets(bed * 48.6 + grit);
		vec3 dust = mix(vec3(0.5), facets(bed * 157.0 + crystal), detail);
		vec3 warped = bed + 0.137 * strata + 0.031 * grit + 0.008 * crystal;
		vec4 blocks = fracture(warped * vec3(0.91, 0.83, 0.95));
		vec4 cracks = fracture(warped.yzx * vec3(3.41, 4.18, 3.17) + 0.06 * grit);
		float opening = 0.006 + 0.014 * blocks.z + 0.007 * (grit.x - 0.5);
		float primary = blocks.x * 1.1 - opening + 0.008 * (crystal.y - 0.5);
		float spread = 1.0 - smoothstep(0.067, 0.29, blocks.x + 0.16 * (strata.y - 0.5));
		float secondary = cracks.x * 0.28 - 0.0047 * spread;
		float core = 1.0 - smoothstep(-pixel, pixel + 0.003, primary);
		float hairline = spread * (1.0 - smoothstep(-pixel, pixel + 0.002, secondary));
		float seam = max(core, hairline * 0.86);
		float depth = 1.0 - smoothstep(-0.006, 0.022, primary);
		float split = spread * (1.0 - smoothstep(-0.003, 0.009, secondary));
		float lip = (1.0 - seam) * (1.0 - smoothstep(0.004, 0.025 + pixel, primary) + 0.54 * split);
		float vein = abs(strata.z + 0.23 * grit.x + 0.091 * crystal.y - 0.74);
		float quartz = 1.0 - smoothstep(0.003, 0.041, vein);
		float mineral = 0.34 * crystal.x + 0.48 * dust.x + 0.18 * grit.z;
		vec3 rock = mix(vec3(0.036, 0.055, 0.075), vec3(0.218, 0.285, 0.349), 0.45 * strata.x + 0.55 * blocks.y);
		rock *= 0.5 + 0.48 * grit.y + 0.46 * crystal.y + 0.19 * dust.z;
		rock += vec3(0.24, 0.22, 0.185) * (smoothstep(0.56, 0.86, mineral) + 0.16 * quartz);
		rock *= 0.51 + 0.49 * smoothstep(0.19, 0.39, mineral);
		float facing = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
		float lichen = smoothstep(0.65, 0.85, 0.54 * strata.y + 0.21 * grit.y + 0.22 * crystal.x + 0.27 * facing);
		rock = mix(rock, vec3(0.093, 0.121, 0.058) * (0.48 + 0.97 * dust.x), lichen);
		float value = dot(pigment, vec3(0.24, 0.61, 0.15));
		rock *= (0.36 + 0.98 * sqrt(value)) * (0.53 + 0.76 * smoothstep(-0.5, 0.69, facing));
		float exposure = smoothstep(-0.6, 0.87, blocks.w + 0.65 * (dust.x - 0.5));
		rock += vec3(0.37, 0.35, 0.312) * lip * (0.19 + crystal.x) * (0.22 + exposure);
		float wall = smoothstep(-0.016, 0.001, primary) * (0.24 + 0.76 * exposure);
		vec3 recess = vec3(0.002, 0.003, 0.005) + wall * vec3(0.057, 0.061, 0.063) * grit.z;
		rock = mix(rock, recess, seam);
		float front = stone * 6.1 - 0.43 - world.y + (strata.x - 0.5) * 0.48 + (grit.y - 0.5) * 0.135;
		float frozen = smoothstep(-0.03, 0.045, front);
		float rim = 1.0 - smoothstep(0.0, 0.106, abs(front));
		float ember = exp(-abs(front) * 4.3) * (0.13 + seam * 1.6) * (1.0 - smoothstep(0.88, 1.0, stone));
		surface = mix(surface, rock, frozen);
		metal *= 1.0 - frozen;
		roughness = mix(roughness, 0.73 + 0.18 * crystal.y, frozen);
		glow = glow * (1.0 - frozen) + vec3(2.35, 0.83, 0.19) * (rim + ember);
		cut = mix(cut, 0.007 * grit.y + 0.0027 * crystal.y + 0.0007 * dust.z - 0.032 * depth - 0.007 * split, frozen);
		angularity = mix(angularity, 0.84, frozen);
		AO = 1.0 - 0.84 * seam * frozen;
	}
	ALBEDO = surface;
	NORMAL = relief(VERTEX, NORMAL, cut, angularity);
	float open_sky = 0.5 + 0.5 * (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float graze = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 3.0);
	vec3 sheen = SKYLIGHT * open_sky * (1.0 - stone) * (0.9 * surface + (1.0 - roughness) * (0.16 + 0.6 * graze));
	SPECULAR = 0.35;
	RIM = 0.14 * (1.0 - stone);
	RIM_TINT = 0.74;
	ROUGHNESS = roughness;
	METALLIC = metal;
	EMISSION = glow + sheen;
}
