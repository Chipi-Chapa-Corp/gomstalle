shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;

uniform float clock;
uniform float opening;
uniform sampler2D vapor : repeat_enable, filter_linear_mipmap;

varying vec3 entry;
varying flat vec3 eye;

const vec3 JADE = vec3(0.022, 0.94, 0.7);
const vec3 GOLD = vec3(1.0, 0.5, 0.11);

void vertex() {
	entry = VERTEX;
	eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

float weld(float a, float b, float softness) {
	float h = max(softness - abs(a - b), 0.0);
	return min(a, b) - h * h * (0.25 / softness);
}

vec2 oval(vec3 p) {
	return vec2(p.x, (p.y + 0.52) * 0.805);
}

vec2 meridian(vec3 p) {
	vec2 uv = oval(p);
	float a = atan(uv.x, uv.y);
	float r = length(uv);
	float v = r - 1.315 - 0.044 * cos(5.0 * a + clock * 0.53);
	float wave = a * 4.0 - clock * 0.82;
	vec2 section = vec2(v, p.z);
	vec2 twist = vec2(cos(wave), sin(wave));
	float metal = length(section) - 0.124;
	float vine = length(section - twist * 0.208) - 0.072;
	float inner = length(section + twist * 0.199) - 0.046;
	float gold = weld(vine, inner, 0.105);
	float bud = pow(max(0.0, cos(5.0 * a + clock * 0.31)), 4.0);
	vec2 filigree = section - vec2(0.16 + 0.227 * bud, 0.056 + 0.13 * sin(5.0 * a + clock * 0.31));
	gold = min(gold, length(filigree) - (0.021 + 0.02 * bud));
	float wood = weld(gold, metal, 0.14);
	float floor_y = p.y + 1.94;
	float root = length(vec2(length(p.xz) - 1.62 + 0.09 * p.z, floor_y - 0.101)) - 0.058;
	float flare = abs(p.x) - (1.39 - 0.34 * floor_y - 0.27 * p.z * p.z);
	float foot = length(vec2(flare, p.z * 0.44)) - max(0.0, 0.316 - 0.37 * floor_y);
	wood = weld(wood, min(root, max(foot, floor_y - 0.76)), 0.205);
	float height = opening * 3.93 - 0.16 + 0.14 * sin(a * 4.0);
	float crest = 0.128 + 0.04 * sin(p.x * 5.3 + clock * 1.2) * sin(p.z * 6.7 - clock * 1.8);
	float pool = max(floor_y - crest, length(p.xz) - 1.635 + 0.09 * p.z);
	wood = weld(wood, pool, 0.128);
	return vec2(-weld(-wood, height - floor_y, 0.16), smoothstep(-0.09, 0.08, metal - gold));
}

vec3 metal_light(vec3 p, vec3 ray, float gilding) {
	vec2 e = vec2(0.004, -0.004);
	vec3 n = normalize(e.xyy * meridian(p + e.xyy).x + e.yyx * meridian(p + e.yyx).x
		+ e.yxy * meridian(p + e.yxy).x + e.xxx * meridian(p + e.xxx).x);
	vec3 ref = reflect(ray, n);
	vec2 uv = oval(p);
	float a = atan(uv.x, uv.y);
	float phase = a * 4.0 - clock * 0.82;
	float ridge = length(uv) - 1.315 - 0.044 * cos(5.0 * a + clock * 0.53);
	float fold = atan(p.z, ridge);
	float thread = abs(sin(3.0 * fold - phase * 2.0));
	float sheen = textureLod(vapor, vec2(a * 0.76, fold * 0.31), 0.0).r;
	float gold = max(gilding, 1.0 - smoothstep(0.13, 0.21, thread));
	vec3 bronze = vec3(0.79, 0.355, 0.087);
	vec3 base = mix(vec3(0.025, 0.069, 0.094), bronze, gold);
	float rim = pow(1.0 - clamp(dot(-ray, n), 0.0, 1.0), 3.0);
	vec3 lamp = normalize(vec3(-0.46, 0.75, 0.56));
	float sky = smoothstep(-0.08, 0.13, ref.y);
	float key = pow(max(dot(ref, lamp), 0.0), 18.0);
	float stripe = exp(-12.0 * abs(ref.x + 0.24 * ref.y + 0.3));
	vec3 light = base * (0.14 + 0.94 * sky + 0.22 * n.y) * (0.62 + 0.7 * sheen);
	light += mix(vec3(0.32, 0.67, 0.82), vec3(1.0, 0.72, 0.36), gold) * (2.9 * key + stripe * 0.94 + rim * 0.68);
	float inward = max(0.0, dot(n.xy, -uv * 0.74));
	float vein = exp(-32.0 * abs(ridge + 0.10)) * (0.65 + 0.35 * sin(8.0 * a - 4.0 * clock));
	light += JADE * (inward * 0.32 + vein * 1.25);
	float floor_y = p.y + 1.94;
	float glow = smoothstep(0.0, 0.13, floor_y) * (1.0 - smoothstep(0.17, 0.28, floor_y));
	float pool_radius = length(p.xz);
	float flow = 1.7 * pool_radius + 0.58 * clock;
	vec2 axis = vec2(cos(flow), sin(flow));
	vec2 whirl = mat2(axis, vec2(-axis.y, axis.x)) * p.xz;
	float eddy = textureLod(vapor, whirl * 0.21 + 0.034 * clock, 0.0).r;
	float ripple = sin(17.0 * pool_radius + 6.6 * eddy + 3.2 * clock);
	float channel = exp(-12.0 * abs(p.z + 0.045 * sin(p.x * 11.0 + clock)));
	float border = exp(-44.0 * abs(pool_radius + 0.09 * p.z - 1.6));
	vec3 water = vec3(0.003, 0.016, 0.053) + vec3(0.02, 0.17, 0.23) * (0.32 + ref.y * ref.y) * eddy;
	water += JADE * (0.69 * channel + 0.78 * pow(max(0.0, ripple), 4.0) * eddy * eddy);
	water += GOLD * border * (0.2 + 0.8 * eddy);
	return mix(light * vec3(0.53, 0.43, 0.38), water, glow);
}

vec3 passage(vec2 origin, vec3 ray) {
	float radius = length(origin);
	vec3 radiance = vec3(0.002, 0.001, 0.014);
	float energy = 1.0;
	float time = clock * 0.48;
	for (int i = 0; i < 22; i++) {
		float z = float(i) / 21.0;
		vec2 layer = origin + ray.xy * vec2(0.5, 0.44) * z;
		float twist = time + 4.15 * z + 0.34 * length(layer);
		vec2 axis = vec2(cos(twist), sin(twist));
		vec2 q = mat2(axis, vec2(-axis.y, axis.x)) * layer;
		q -= vec2(0.082, 0.047) * sin(7.0 * z + time);
		float fog = textureLod(vapor, q * 0.25 + vec2(z * 0.34, -time * 0.077), 0.0).r;
		float mist = textureLod(vapor, q * 0.66 + vec2(fog * 0.115, z * 0.62 + time * 0.09), 0.0).r;
		float edge = length(q) + 0.25 * (fog - 0.5) + 0.09 * (mist - 0.5) - 1.13 + z * 0.99;
		float filament = exp(-96.0 * abs(edge));
		float haze = exp(-10.0 * abs(edge));
		float strands = smoothstep(0.42, 0.76, fog * 0.62 + mist * 0.38);
		float whirl = 0.5 + 0.5 * sin(q.y * 8.0 - z * 7.0 + 3.0 * fog + time);
		vec3 hue = mix(vec3(0.17, 0.056, 0.72), vec3(0.025, 0.38, 0.92), whirl);
		hue = mix(hue, JADE, smoothstep(0.26, 0.9, 1.0 - z + 0.27 * (whirl - 0.5)));
		radiance += energy * hue * (haze * 0.084 + filament * 1.13 * strands) * (0.15 + 1.85 * strands);
		energy *= 1.0 - haze * 0.21;
	}
	vec2 spiral = origin + ray.xy * vec2(0.42, 0.36) * (1.0 - min(1.0, radius));
	float r = length(spiral);
	float theta = atan(spiral.y, spiral.x) + 2.93 * log(r + 0.09) - clock * 0.61;
	vec2 stream = vec2(cos(theta), sin(theta)) * (0.4 + r);
	float cloud = textureLod(vapor, stream * 0.31 + clock * 0.017, 0.0).r;
	float hair = sin(theta * 3.0 + cloud * 3.1 + r * 2.7);
	radiance += mix(vec3(0.37, 0.04, 0.73), JADE, smoothstep(0.26, 0.9, r)) * pow(max(0.0, hair), 4.0) * cloud * 0.73;
	vec2 spray = vec2(theta / TAU, r + clock * 0.31) * vec2(74.0, 16.0);
	vec2 cell = floor(spray);
	float seed = fract(sin(dot(vec2(mod(cell.x, 74.0), cell.y), vec2(31.79, 1.7))) * 1732.2);
	vec2 spark = abs(fract(spray) - vec2(0.5));
	radiance += GOLD * step(0.88, seed) * exp(-28.0 * spark.x - 6.0 * spark.y) * 3.8;
	radiance *= smoothstep(0.1, 0.37, r);
	radiance += GOLD * (0.15 + 0.86 * cloud) * exp(-63.0 * abs(r - 0.159 - 0.018 * sin(theta * 3.0)));
	radiance += JADE * (0.88 * exp(-24.0 * abs(radius - 1.14)) + 0.06 * exp(-4.6 * abs(radius - 1.12)));
	return radiance;
}

void fragment() {
	vec3 ray = normalize(entry - eye);
	vec3 p = entry + ray * 0.0005;
	float span = (ray.z * p.z < 0.0) ? -p.z / ray.z : 0.0;
	vec2 center = oval(p + ray * span);
	float aperture = smoothstep(0.39, 0.99, opening);
	bool inside = span > 0.0 && length(center) < 1.31 * aperture && p.y + ray.y * span > -1.94;
	float limit = inside ? span : 6.0;
	float depth = 0.0;
	vec2 hit = vec2(1.0);
	for (int i = 0; i < 64; i++) {
		vec3 point = p + ray * depth;
		if (depth > limit || point.y < -1.94 || abs(point.x) > 2.1 || abs(point.z) > 2.1) {
			break;
		}
		hit = meridian(point);
		if (hit.x < 0.003) {
			break;
		}
		depth += hit.x * 0.65;
	}
	vec3 color;
	if (hit.x < 0.003) {
		p += ray * depth;
		color = metal_light(p, ray, hit.y);
	} else if (inside) {
		p += ray * span;
		color = passage(center / max(aperture, 0.001), ray);
	} else {
		discard;
	}
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(p, 1.0);
	DEPTH = clip.z / clip.w;
	float pulse = exp(-abs(clock - 1.62) * 11.0);
	ALBEDO = color * smoothstep(0.0, 0.1, opening) * (1.0 + pulse * 1.25);
}
