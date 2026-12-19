shader_type spatial;

uniform float charge : hint_range(0.0, 1.0);
uniform bool disturbed;

const int TRACK = 1;
const int GEM = 2;
const int HAND = 3;
const int TIP = 4;

void vertex() {
	if (int(round(UV.y)) >= HAND) {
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
	SPECULAR = 0.3;
	int part = int(round(UV.y));
	vec3 cold = vec3(0.018, 0.31, 0.62);
	vec3 glow = vec3(1.0, 0.31, 0.018);
	if (disturbed) {
		glow = vec3(1.0, 0.014, 0.004) * (0.85 + 0.15 * sin(TIME * 8.0));
	}
	if (part == TRACK) {
		float edge = max(fwidth(UV.x) * 0.5, 0.0001);
		float fill = 1.0 - smoothstep(charge - edge, charge + edge, UV.x);
		EMISSION = mix(cold * 0.39, glow * 2.4, fill);
		ALBEDO = EMISSION * 0.06;
	} else if (part == GEM) {
		EMISSION = mix(cold, glow, float(charge >= 1.0 || disturbed)) * 1.9;
		ALBEDO = EMISSION * 0.09;
	} else if (part == TIP) {
		EMISSION = vec3(1.3, 1.1, 0.7);
	}
}
