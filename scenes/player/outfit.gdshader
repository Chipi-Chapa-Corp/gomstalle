shader_type spatial;
render_mode cull_disabled;

#include "res://scenes/player/winter_harvest.gdshaderinc"

uniform sampler2D brush : filter_linear_mipmap, repeat_enable;
instance uniform int hunter = -1;
instance uniform int adventurer = -1;
instance uniform float stature = 1.0;
instance uniform vec4 finger_flex = vec4(0.0);
instance uniform float stride = 0.0;
instance uniform float flare = 0.0;
instance uniform float crouch_weight = 0.0;
instance uniform float blink_phase = 0.0;
instance uniform float alert = 0.0;

varying float skin;
varying float metal;
varying vec2 gaze;
varying float glacier;

const int WARDEN = 0;
const int BONE_LORD = 1;
const int FROST_REGENT = 2;
const int HARVEST_FIEND = 3;
const int PLAGUE_CROW = 4;
const int VEIL_WITCH = 5;

float inhale(float clock) {
	return smoothstep(-0.7, 0.95, sin(clock * 1.51 - 1.1));
}

float summons(float clock) {
	return smoothstep(-0.76, 0.84, sin(clock * 1.04 - 0.84));
}

float visor_line(vec3 rest) {
	return rest.y - 1.502 - 0.29 * abs(rest.x) - 0.32 * rest.x * rest.x;
}

#include "res://scenes/player/hero_expression.gdshaderinc"

void vertex() {
	vec3 rest = vec3(UV2.x, UV.y, UV2.y);
	float clock = TIME + blink_phase;
	vec3 expression = TANGENT * CUSTOM0.x + NORMAL * CUSTOM0.y;
	gaze = vec2(0.0);
	glacier = 0.0;
	if (hunter == WARDEN) {
		float slit = visor_line(rest);
		float hinge = smoothstep(0.16, 0.34, rest.z) * (1.0 - smoothstep(0.065, 0.2, abs(slit)));
		float open = 0.024 * inhale(clock) - 0.009 + 0.017 * flare;
		VERTEX.y += hinge * open * (smoothstep(-0.033, 0.033, slit) * 2.0 - 1.0);
	} else if (hunter == BONE_LORD) {
		float vibrato = 0.88 + 0.12 * sin(clock * 25.0 + 1.3 * sin(clock * 4.1));
		VERTEX += expression * mix(summons(clock) * vibrato, 1.0, flare);
	} else if (hunter == FROST_REGENT || hunter == HARVEST_FIEND) {
		if (hunter == FROST_REGENT && rest.y > 1.0 && rest.z > 0.0 && any(notEqual(CUSTOM0.xy, vec2(0.0)))) {
			glacier = 1.0;
		}
		winter_harvest(VERTEX, rest, vec4(expression, 0.0), hunter, clock, flare, stride);
	} else if (hunter == PLAGUE_CROW) {
		float squint = smoothstep(0.12, 0.76, sin(clock * 1.42 + rest.x * 0.9));
		VERTEX += expression * mix(0.72 * squint - 0.19, -0.53, flare);
	} else if (hunter == VEIL_WITCH) {
		float trance = smoothstep(0.25, 1.0, cos(clock * 1.25 - rest.x * 1.4));
		VERTEX += expression * mix(0.89 * trance - 0.24, -0.64, flare);
	} else if (hunter < 0 && any(notEqual(CUSTOM0, vec4(0.0)))) {
		bool acting = all(equal(CUSTOM0.xy, vec2(0.0))) && COLOR.a > 0.35;
		gaze = CUSTOM0.zw;
		vec3 shift = acting ? TANGENT * CUSTOM0.z + NORMAL * CUSTOM0.w : expression;
		VERTEX += shift * hero_expression(gaze, rest, clock, acting);
	}
	float cape = max(0.0, UV.x);
	if (hunter < 0 && cape > 0.0) {
		float wind = sin(4.0 * TIME + VERTEX.x * 5.0 + VERTEX.y * 4.0);
		VERTEX.z -= cape * (0.03 * wind + stride * (0.24 + 0.07 * wind));
		VERTEX.y += cape * stride * 0.08;
	}
	VERTEX.yz += abs(UV.x) * crouch_weight * vec2(-0.32, 0.16);
	float billow = hunter == WARDEN ? cape : cape + 0.33 * max(0.0, -UV.x);
	bool hem = rest.y < 0.75 && any(notEqual(CUSTOM0.xy, vec2(0.0)));
	if (hunter >= 0 && (billow > 0.0 || hem)) {
		float wave = sin(2.8 * clock + rest.x * 4.0 + rest.y * 4.5);
		float beat = sin(8.7 * clock + rest.y * 6.0 - rest.x * 2.0);
		VERTEX.x += billow * (0.063 * wave + 0.051 * stride * beat + 0.09 * flare);
		VERTEX.z -= billow * (0.052 + 0.045 * wave + stride * (0.21 + 0.066 * beat) + 0.13 * flare);
		VERTEX.y += billow * (0.024 * wave + stride * (0.082 + 0.045 * beat) + 0.10 * flare);
		float lift = 0.5 * (length(vec2(VERTEX.y, 0.05)) - VERTEX.y);
		VERTEX.yz += vec2(lift, -0.75 * lift);
	}
	VERTEX *= stature;
	if (rest.x < -0.934 && abs(rest.z) < 0.1 && abs(rest.y - 1.05) < 0.1) {
		int digit = clamp(int(1.96 - rest.z * 20.0), 0, 3);
		VERTEX.y += finger_flex[digit] * smoothstep(0.934, 0.955, -rest.x);
	}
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
	if (hunter < 0 && abs(COLOR.a - 0.125) < 0.02) {
		float spark = abs(gaze.x) + 0.6 * abs(gaze.y);
		float halo = exp(-1.85 * dot(gaze, gaze));
		ALBEDO = vec3(0.19, 0.034, 0.004);
		EMISSION = dye * (0.34 + 2.1 * halo + 0.54 * alert) + vec3(4.0, 3.6, 1.84) * (1.0 - smoothstep(0.43, 0.77, spark));
	} else if (hunter < 0 && abs(COLOR.a - 0.25) < 0.1) {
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
	float clock = TIME + blink_phase;
	if (hunter == WARDEN) {
		float heat = inhale(clock);
		float seam = exp(-abs(visor_line(rest)) * 27.0) * smoothstep(0.21, 0.35, rest.z);
		EMISSION += vec3(1.0, 0.085, 0.008) * seam * (0.14 + 0.82 * heat + flare);
		pulse = 0.65 + heat + 0.35 * sin(18.0 * abs(rest.x) - clock * 4.0) + 1.7 * flare;
	} else if (hunter == BONE_LORD) {
		float summon = summons(clock);
		pulse = 0.65 + summon + 0.28 * sin(clock * 4.1 - rest.y * 12.0) + 1.4 * flare;
		if (rest.z > 0.16 && rest.y > 1.38 && value < 0.18) {
			vec2 specter = vec2(abs(rest.x - 0.022 * sin(clock * 1.68)) - 0.137, rest.y - 1.513 - 0.018 * summon);
			specter.x += 0.007 * sin(59.0 * specter.y - clock * 4.5);
			float flame = length(specter * vec2(1.0, 0.75 - 0.35 * summon)) / (1.0 + 0.55 * flare);
			EMISSION += vec3(0.12, 1.0, 0.74) * (0.34 + summon + flare) * (4.1 * exp(-flame * 106.0) + 0.08 * exp(-flame * 27.0));
		}
	} else if (hunter == FROST_REGENT) {
		float glint = sin(clock * 2.2 - abs(rest.x) * 17.0 - rest.y * 5.0);
		pulse = 0.94 + 0.74 * glint + 1.6 * flare;
		if (glacier > 0.0) {
			float surge = frost_surge(clock, flare);
			EMISSION += glacier * frost_light(rest, clock, surge, glow);
			pulse += surge;
		}
	} else if (hunter == HARVEST_FIEND) {
		pulse = 0.95 + 0.32 * sin(clock * 5.6 + rest.x * 11.0) + 0.22 * sin(clock * 9.4 - rest.y * 18.0) + 1.2 * flare;
	} else if (hunter == PLAGUE_CROW) {
		float flicker = sin(clock * 4.25 + 0.6 * sin(clock * 7.7));
		pulse = 1.0 + 0.5 * flicker + 0.25 * sin(clock * 6.4 - rest.z * 25.0) + 1.3 * flare;
		vec3 lens = vec3(abs(rest.x), rest.yz) - vec3(0.191, 1.495, 0.44);
		EMISSION += vec3(0.06, 0.68, 0.5) * exp(-dot(lens, lens) * 370.0) * (0.24 + 0.12 * flicker + 0.54 * flare);
	} else if (hunter == VEIL_WITCH) {
		float spell = sin(clock * 2.5 - rest.y * 9.0 + rest.x * 4.0);
		pulse = 1.1 + 0.58 * spell + 1.7 * flare;
		dye *= mix(vec3(0.63, 0.24, 1.0), vec3(1.8, 0.92, 1.5), 0.5 + 0.5 * spell);
		if (rest.z > 0.25 && value < 0.14) {
			vec2 eyes = vec2(abs(rest.x) - 0.128, rest.y - 1.48);
			eyes.y -= 0.35 * eyes.x;
			float veil = exp(-dot(eyes, eyes * vec2(120.0, 480.0)));
			EMISSION += vec3(0.42, 0.07, 0.7) * veil * (0.19 + 0.10 * spell + 0.34 * flare);
		}
	}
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
