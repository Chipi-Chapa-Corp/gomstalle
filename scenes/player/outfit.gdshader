shader_type spatial;
render_mode cull_disabled;

uniform sampler2D brush : filter_linear_mipmap, repeat_enable;
instance uniform float stature = 1.0;
instance uniform float stride = 0.0;
instance uniform float flare = 0.0;
instance uniform float crouch_weight = 0.0;
instance uniform float blink_phase = 0.0;

varying float skin;
varying float metal;
varying vec2 gaze;

float close_lids(float time) {
	return smoothstep(0.0, 0.094, time) * (1.0 - smoothstep(0.114, 0.262, time));
}

void vertex() {
	gaze = CUSTOM0.zw;
	if (any(notEqual(CUSTOM0, vec4(0.0)))) {
		float time = mod(TIME + blink_phase, 13.74);
		float blink = close_lids(time - 2.32) + close_lids(time - 6.11)
			+ close_lids(time - 10.68) + close_lids(time - 11.05);
		VERTEX += (TANGENT * CUSTOM0.x + NORMAL * CUSTOM0.y) * blink;
		float left = smoothstep(1.52, 1.63, time) - smoothstep(2.42, 2.55, time);
		float right = smoothstep(5.9, 6.03, time) - smoothstep(7.7, 7.84, time);
		gaze += vec2(0.21 * left - 0.18 * right, -0.09 * left + 0.04 * right);
		gaze.y = mix(gaze.y, -0.45, blink);
	}
	float cape = max(0.0, UV.x);
	float wind = sin(4.0 * TIME + VERTEX.x * 5.0 + VERTEX.y * 4.0);
	VERTEX.z -= cape * (0.03 * wind + stride * (0.24 + 0.07 * wind));
	VERTEX.y += cape * stride * 0.08;
	VERTEX.yz += abs(UV.x) * crouch_weight * vec2(-0.32, 0.16);
	VERTEX *= stature;
}

void fragment() {
	skin = 1.0 - step(0.1, abs(COLOR.a - 0.75));
	metal = 1.0 - step(0.1, abs(COLOR.a - 0.5));
	float glow = 1.0 - step(0.1, COLOR.a);
	vec3 dye = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), COLOR.rgb));

	vec3 rest = vec3(UV2.x, UV.y, UV2.y);
	vec2 warp = vec2(rest.x + 0.62 * rest.z, rest.y - 0.39 * rest.x);
	vec2 weft = vec2(rest.z - 0.45 * rest.x, rest.x + 0.72 * rest.y);
	float wash = texture(brush, warp * vec2(0.47, 1.86)).r - 0.5;
	float strokes = texture(brush, weft * vec2(0.95, 4.8)).r - 0.5;
	float paint = (0.38 * wash + 0.21 * strokes) * (1.0 - skin - glow);

	vec3 up = VIEW_MATRIX[1].xyz;
	float tilt = dot(NORMAL, up);
	float reflection = dot(up, reflect(-VIEW, NORMAL)) + 0.42 * paint;
	float horizon = smoothstep(-0.18, 0.23, reflection);
	float gleam = 1.0 - smoothstep(0.03, 0.2, abs(reflection - 0.24));
	vec3 polish = mix(vec3(0.68, 0.58, 0.60), vec3(1.10, 1.17, 1.26), horizon) + 0.38 * gleam;
	vec3 pigment = dye * (1.0 + vec3(1.25, 1.08, 0.8) * paint);
	ALBEDO = pigment * (1.0 - 0.85 * glow) * mix(vec3(1.0), polish, metal);
	ROUGHNESS = mix(0.85, 0.4, metal) + paint * 0.3;
	METALLIC = metal * 0.33;

	float sky = smoothstep(-0.42, 0.86, tilt);
	float value = dot(COLOR.rgb, vec3(0.27, 0.57, 0.16));
	vec3 bounce = pigment * (0.055 + 0.12 * metal * horizon) + COLOR.rgb * 0.025;
	bounce += value * mix(vec3(0.013, 0.012, 0.019), vec3(0.052, 0.063, 0.077), sky);
	EMISSION = mix(bounce, dye * vec3(0.29, 0.21, 0.2), skin);
	if (abs(COLOR.a - 0.25) < 0.1) {
		float radius = length(gaze);
		float edge = clamp(fwidth(radius) * 0.57, 0.01, 0.3);
		vec3 iris = vec3(0.011, 0.006, 0.024) + 0.74 * dye * smoothstep(0.35, 0.84, -gaze.y);
		vec3 eye = mix(iris, vec3(0.95, 0.83, 0.68), smoothstep(1.0 - edge, 1.0 + edge, radius));
		float glint = length(gaze - vec2(-0.3, 0.18));
		ALBEDO = eye;
		EMISSION = eye * 0.32 + vec3(1.45, 1.28, 1.02) * (1.0 - smoothstep(0.12, 0.25, glint));
	}
	float facet = clamp(0.7 * dot(NORMAL, VIEW) + 0.44 * tilt, 0.0, 1.0);
	float pulse = 1.0 + 0.09 * sin(TIME * 3.5) + flare * 1.25;
	EMISSION += dye * glow * (0.26 + 2.75 * facet * facet) * pulse;
}

void light() {
	vec3 radiance = LIGHT_COLOR * (ATTENUATION / PI);
	float incidence = dot(NORMAL, LIGHT);
	vec3 wrap = mix(vec3(0.12), vec3(0.41, 0.28, 0.23), skin);
	vec3 diffuse = max(vec3(0.0), (incidence + wrap) / (1.0 + wrap));
	DIFFUSE_LIGHT += radiance * diffuse;

	float halfway = max(0.0, dot(NORMAL, normalize(VIEW + LIGHT)));
	float grazing = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float broad = smoothstep(0.78, 1.0, halfway);
	float glint = smoothstep(0.982, 0.999, halfway);
	vec3 temper = mix(vec3(0.34), ALBEDO, 0.66);
	float satin = 0.019 * broad + 0.042 * grazing * grazing;
	vec3 shine = mix(vec3(satin), temper * (0.51 * broad + 2.45 * glint), metal);
	SPECULAR_LIGHT += radiance * SPECULAR_AMOUNT * smoothstep(0.0, 0.34, incidence) * shine;
}
