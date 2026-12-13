shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float age;
uniform float reach;
uniform float duration;

varying float altitude;
varying float coverage;
varying float gleam;

void vertex() {
	float index = float(INSTANCE_ID);
	bool attached = reach == 0.0;
	float count = attached ? 5.0 : 7.0;
	float cluster = floor(index / count);
	float blade = mod(index, count);
	float seed = fract(index * 0.618034 + 0.31);
	float noise = fract(cluster * 0.618034 + 0.41);
	float side = mod(cluster, 2.0) * 2.0 - 1.0;
	float impact = age - (attached ? 0.0 : 0.42);
	float growth = smoothstep(0.0, 0.135, impact + 0.038 - seed * 0.086);
	float thaw = smoothstep(0.0, 0.52, duration - age - seed * 0.42);
	float opening = growth * thaw;
	float angle = index * 2.4 + (attached ? age * 0.63 : 0.0);
	vec2 radial = vec2(cos(angle), sin(angle));
	float size = (0.27 + 0.86 * noise) * (blade == 0.0 ? 1.0 : mix(0.18, 0.78, seed));
	vec2 root;
	vec2 slant;
	if (attached) {
		root = radial * (0.38 + seed * 0.09);
		slant = radial * 0.21;
		size *= 0.76;
	} else {
		float along = (cluster + 0.46) / ceil(reach * 2.0);
		root = vec2(side * (0.73 + 0.41 * noise), reach * along);
		root += radial * (0.05 + seed * 0.12);
		slant = vec2(side * 0.07, 0.51) + radial * 0.64;
		size *= min(1.0, reach * 0.62);
	}
	altitude = VERTEX.y * 0.5 + 0.5;
	float profile = altitude < 0.1 ? 0.0 : (altitude < 0.5 ? 1.0 : (altitude < 0.9 ? 0.76 : 0.0));
	float scale = size * opening;
	vec2 lateral = VERTEX.xz * (0.39 * profile);
	float bevel = dot(lateral, radial);
	VERTEX.xz = root + (lateral + slant * altitude) * scale;
	VERTEX.y = -0.05 + (altitude + bevel * 0.77) * scale * (1.0 + 0.21 * exp(-abs(impact - 0.15) * 14.0));
	if (blade >= 5.0) {
		float span = 0.17 + 0.69 * noise;
		float tip = (altitude - 0.5) * span;
		if (blade < 6.0) {
			float travel = clamp((age - seed * 0.18) * 2.49, 0.0, 1.0);
			float lift = sin(PI * travel);
			float pitch = cos(PI * travel) * (noise * 0.57 + 0.14);
			opening = smoothstep(0.0, 0.29, travel) * (1.0 - smoothstep(0.54, 1.0, travel));
			VERTEX.x = side * lift * (0.32 + seed * 1.02) + lateral.x * span * 0.45;
			VERTEX.y = 1.09 * (1.0 - travel) + lift * (0.18 + noise * 0.83) + lateral.y * span * 0.45;
			VERTEX.z = travel * reach;
			VERTEX += vec3(side * 0.19 * pitch, pitch - 0.15, 1.0) * tip;
		} else {
			float spray = max(impact, 0.0);
			float spin = angle + spray * 11.0;
			opening = smoothstep(0.0, 0.1, spray) * (1.0 - smoothstep(0.21, 0.66, spray));
			VERTEX = vec3(root.x * 0.66, 0.12 + spray * (2.1 + 4.9 * seed - 8.5 * spray), root.y);
			VERTEX += vec3(radial.x, 0.0, radial.y) * spray;
			VERTEX += vec3(lateral.x * span, tip * cos(spin), tip * sin(spin) + lateral.y * span) * 0.34;
		}
		altitude = 0.38 + altitude * 0.62;
	}
	if (!attached) {
		VERTEX.xz = clamp(VERTEX.xz, vec2(-1.59, 0.0), vec2(1.59, reach));
	}
	coverage = opening;
	gleam = 0.5 + 0.5 * cos(seed * 26.0 + age * 6.0);
}

void fragment() {
	vec3 normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float facet = dot(normal, vec3(-0.45, 0.82, 0.36)) * 0.5 + 0.5;
	float ridge = abs(fract(UV.x * 5.0) - 0.5);
	float glint = smoothstep(0.43, 0.5, ridge) * (0.21 + gleam);
	float core = smoothstep(0.02, 0.98, altitude) * (0.21 + facet * 0.83);
	float cut = smoothstep(0.65, 0.68, altitude) * 0.26;
	vec3 glass = mix(vec3(0.003, 0.012, 0.08), vec3(0.017, 0.29, 0.83), core);
	glass += vec3(0.39, 0.87, 1.08) * (glint + core * core + cut * facet + pow(altitude, 8.0));
	ALBEDO = glass;
	ALPHA = coverage * (0.82 + 0.16 * altitude);
}
