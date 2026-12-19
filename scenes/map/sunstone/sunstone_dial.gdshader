shader_type spatial;

uniform float charge : hint_range(0.0, 1.0);
uniform bool disturbed;

varying vec2 dial_position;

const int TRACK = 1;
const int GEM = 2;
const int HAND = 3;
const int TIP = 4;
const int SUN = 5;
const int ENAMEL = 6;

void vertex() {
	dial_position = VERTEX.xy;
	int part = int(round(UV.y));
	if (part == HAND || part == TIP) {
		float angle = radians(115.0) * (1.0 - 2.0 * charge);
		mat2 turn = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
		VERTEX.xy = turn * VERTEX.xy;
		NORMAL.xy = turn * NORMAL.xy;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	METALLIC = COLOR.a;
	ROUGHNESS = mix(0.64, 0.31, COLOR.a);
	SPECULAR = 0.24;
	int part = int(round(UV.y));
	float radius = length(dial_position);
	vec3 cold = vec3(0.004, 0.32, 0.64);
	vec3 glow = vec3(1.0, 0.36, 0.009);
	if (disturbed) {
		glow = vec3(1.0, 0.014, 0.004) * (0.85 + 0.15 * sin(TIME * 8.0));
	}
	if (part == ENAMEL) {
		float rim = smoothstep(0.17, 0.30, radius);
		ALBEDO *= mix(0.43, 0.12, rim);
		EMISSION = COLOR.rgb * 0.12;
	} else if (part == TRACK) {
		float edge = max(fwidth(UV.x) * 0.5, 0.0001);
		float fill = 1.0 - smoothstep(charge - edge, charge + edge, UV.x);
		float arc = 1.0 - smoothstep(0.025, 0.048, abs(radius - 0.252));
		EMISSION = mix(cold * 0.42, glow * 1.92, fill) * mix(0.5, 1.0, arc);
		ALBEDO = EMISSION * 0.06;
		if (disturbed) {
			float notch = abs(fract(UV.x * 5.0 + 0.5) - 0.5);
			EMISSION *= smoothstep(0.055, 0.125, notch);
		}
	} else if (part == SUN && charge >= 1.0) {
		EMISSION = vec3(1.7, 0.61, 0.03);
	} else if (part == GEM) {
		EMISSION = mix(cold, glow, float(charge >= 1.0 || disturbed)) * 1.9;
		ALBEDO = EMISSION * 0.09;
	} else if (part == TIP) {
		EMISSION = vec3(2.25, 2.0, 1.53);
	}
}

void light() {
	vec3 radiance = LIGHT_COLOR * ATTENUATION / PI;
	float peak = max(max(radiance.r, radiance.g), radiance.b);
	radiance /= 1.0 + peak * 0.7;
	float facing = max(dot(NORMAL, LIGHT), 0.0);
	float glint = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(76.0, 14.0, ROUGHNESS));
	DIFFUSE_LIGHT += radiance * facing;
	SPECULAR_LIGHT += radiance * glint * mix(vec3(0.012), ALBEDO * 0.63, METALLIC);
}
