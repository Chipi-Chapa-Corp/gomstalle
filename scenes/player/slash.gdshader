shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

instance uniform float progress;
instance uniform int outfit;

const int BONE_LORD = 1;
const int FROST_REGENT = 2;
const int HARVEST_FIEND = 3;
const int PLAGUE_CROW = 4;
const int VEIL_WITCH = 5;

void vertex() {
	float head = smoothstep(0.03, 0.79, progress);
	float along = UV.x * head;
	float angle = mix(1.23, -1.49, along);
	float taper = pow(max(0.0, sin(PI * UV.x)), 0.58);
	float radius = 1.63 + (UV.y - 0.58) * taper * 0.83 + 0.08 * along;
	VERTEX = vec3(sin(angle) * radius - 0.36, 0.15 - along * 0.24, cos(angle) * radius + 0.06);
}

void fragment() {
	float radial = UV.y - 0.68;
	float core = exp(-radial * radial * 295.0);
	float glow = exp(-radial * radial * 39.0);
	float wake = exp(-abs(UV.y - 0.35 - UV.x * 0.17) * 32.0);
	float spark = exp(-abs(UV.y - 0.86 + UV.x * 0.11) * 78.0);
	float life = smoothstep(0.0, 0.23, progress) * (1.0 - smoothstep(0.64, 1.0, progress));
	float tail = smoothstep(progress * 1.1 - 0.83, progress * 1.1 - 0.31, UV.x);
	vec3 tint = vec3(1.0, 0.034, 0.007);
	vec3 tip = vec3(1.0, 0.43, 0.11);
	float accent = wake * 0.58 + spark * 0.9;
	float phase = UV.x * TAU;
	if (outfit == BONE_LORD) {
		tint = vec3(0.019, 0.77, 0.61);
		tip = vec3(0.6, 1.0, 0.86);
		float tide = sin(phase * 2.0 - progress * 5.0) * 0.11;
		accent = exp(-abs(UV.y - 0.43 + tide) * 21.0) + exp(-abs(UV.y - 0.31 - tide) * 27.0);
	} else if (outfit == FROST_REGENT) {
		tint = vec3(0.04, 0.39, 1.0);
		tip = vec3(0.52, 0.94, 1.0);
		float facet = abs(fract(UV.x * 11.0) - 0.5) + abs(UV.y - 0.47) * 0.84;
		accent = spark + 1.1 * (1.0 - smoothstep(0.18, 0.22, facet));
	} else if (outfit == HARVEST_FIEND) {
		tint = vec3(1.0, 0.16, 0.006);
		tip = vec3(1.0, 0.87, 0.12);
		float flame = 0.43 + 0.19 * sin(phase * 6.0 + progress * 8.0) + 0.08 * sin(phase * 13.0);
		accent = 0.84 * smoothstep(flame - 0.05, flame + 0.02, UV.y) * (1.0 - smoothstep(0.57, 0.68, UV.y));
	} else if (outfit == PLAGUE_CROW) {
		tint = vec3(0.39, 0.75, 0.026);
		tip = vec3(1.0, 0.97, 0.27);
		float barbs = fract(16.0 * UV.x + 2.7 * UV.y);
		accent = spark + smoothstep(0.62, 1.0, barbs) * smoothstep(0.09, 0.59, UV.y) * step(UV.y, 0.65);
	} else if (outfit == VEIL_WITCH) {
		tint = vec3(0.48, 0.09, 1.0);
		tip = vec3(1.0, 0.55, 0.97);
		float orbit = abs(UV.y - 0.43 + 0.23 * sin(phase - progress * 3.0));
		accent = spark + exp(-orbit * 45.0) * (0.92 + 1.8 * pow(max(0.0, cos(phase * 4.0)), 12.0));
	}
	ALBEDO = mix(tint, tip, core * UV.x) * (core * 2.1 + glow * 0.75 + accent);
	ALPHA = life * tail * smoothstep(0.0, 0.18, UV.x) * (1.0 - smoothstep(0.92, 1.0, UV.x));
}
