shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

instance uniform float progress;
instance uniform float sweep;
instance uniform int outfit;

const int BONE_LORD = 1;
const int FROST_REGENT = 2;
const int HARVEST_FIEND = 3;
const int PLAGUE_CROW = 4;
const int VEIL_WITCH = 5;

void vertex() {
	float along = UV.x * sweep;
	float taper = sqrt(max(0.0, sin(PI * UV.x)));
	float spread = (UV.y - 0.68) * taper;
	float arch = sin(PI * along);
	if (outfit == BONE_LORD) {
		float angle = mix(-1.32, 0.86, along);
		vec2 echo = vec2(sin(angle), cos(angle)) * (1.3 + 0.31 * arch + 0.98 * spread);
		VERTEX = vec3(echo.x - 0.18, 1.67 - 0.48 * arch + 0.42 * spread, echo.y + 0.04);
	} else if (outfit == FROST_REGENT) {
		float thrust = smoothstep(0.0, 0.68, sweep);
		float ridge = (UV.y - 0.5) * taper;
		VERTEX = vec3(1.42 * ridge, 0.93 + 0.28 * abs(ridge) + 0.09 * UV.x, 0.48 + 1.34 * UV.x * thrust);
	} else if (outfit == HARVEST_FIEND) {
		float angle = mix(0.94, -1.51, along);
		vec2 hook = vec2(sin(angle), cos(angle)) * (1.47 + 0.76 * spread);
		VERTEX = vec3(hook.x - 0.07, 0.57 + 0.85 * along - 0.53 * spread, hook.y + 0.12);
	} else if (outfit == PLAGUE_CROW) {
		float angle = mix(-1.46, 0.89, along) + 0.32 * spread;
		vec2 fan = vec2(sin(angle), cos(angle)) * (1.41 + 0.15 * arch + 1.03 * spread);
		VERTEX = vec3(fan.x - 0.12, 0.94 - 0.32 * along + 0.37 * spread, fan.y + 0.11);
	} else if (outfit == VEIL_WITCH) {
		float angle = mix(-1.13, 0.97, along);
		vec2 veil = vec2(sin(angle), cos(angle)) * (1.32 + 0.54 * spread);
		VERTEX = vec3(veil.x - 0.27, 0.54 + 1.1 * along + 1.07 * spread, veil.y + 0.22);
	} else {
		float angle = mix(1.05, -0.62, along);
		vec2 chop = vec2(sin(angle), cos(angle)) * (1.21 + 0.96 * spread);
		VERTEX = vec3(-0.49 + 0.77 * along + 0.31 * spread, 1.06 + chop.x, 0.38 + chop.y);
	}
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
		float tide = sin(phase * 2.0 - progress * 5.0) * 0.14;
		float voice = abs(UV.y - 0.39 + tide);
		accent = exp(-voice * 24.0) + exp(-abs(UV.y - 0.31 - tide) * 26.0)
			+ exp(-abs(UV.y - 0.86 - 0.5 * tide) * 41.0);
		accent += 2.3 * exp(-voice * 9.0) * pow(max(0.0, cos(phase * 7.0)), 19.0);
	} else if (outfit == FROST_REGENT) {
		tint = vec3(0.04, 0.39, 1.0);
		tip = vec3(0.52, 0.94, 1.0);
		float side = abs(UV.y - 0.5);
		float spear = side + abs(UV.x - 0.4) * 0.24;
		float shard = abs(UV.x - 0.52 + side * 0.47) + abs(side - 0.31) * 2.4;
		core = exp(-side * 42.0) + exp(-abs(shard - 0.34) * 76.0);
		glow = exp(-side * 4.0);
		accent = (1.0 - smoothstep(0.15, 0.16, spear)) * (1.6 - 6.0 * side)
			+ (1.0 - smoothstep(0.32, 0.34, shard)) * (0.32 + step(0.31, side));
	} else if (outfit == HARVEST_FIEND) {
		tint = vec3(1.0, 0.16, 0.006);
		tip = vec3(1.0, 0.87, 0.12);
		float flame = 0.39 + 0.19 * sin(phase * 6.0 + progress * 8.0 + UV.y * 5.0) + 0.12 * sin(phase * 13.0);
		accent = 1.18 * smoothstep(flame - 0.05, flame + 0.02, UV.y) * (1.0 - smoothstep(0.57, 0.68, UV.y)) + spark;
	} else if (outfit == PLAGUE_CROW) {
		tint = vec3(0.39, 0.75, 0.026);
		tip = vec3(1.0, 0.97, 0.27);
		float quill = abs(fract(9.0 * UV.x + 1.4 * UV.y) - 0.5);
		float vane = 0.35 * sin(PI * clamp(UV.y * 1.4, 0.0, 1.0));
		float barbs = fract(12.0 * UV.y - 2.6 * quill);
		accent = (1.0 - smoothstep(vane, vane + 0.03, quill)) * (1.2 * exp(-quill * 15.0) + 0.72 * barbs);
		core *= 0.64;
		glow *= 0.55;
	} else if (outfit == VEIL_WITCH) {
		tint = vec3(0.48, 0.09, 1.0);
		tip = vec3(1.0, 0.55, 0.97);
		float orbit = 0.31 * sin(phase - progress * 3.0);
		float strand = abs(UV.y - 0.5 - orbit);
		float twin = abs(UV.y - 0.5 + orbit);
		float star = abs(fract(UV.x * 5.0) - 0.5) * 0.62 + strand;
		core = exp(-strand * 37.0) + exp(-twin * 37.0);
		glow = exp(-min(strand, twin) * 9.0);
		accent = 2.7 * (1.0 - smoothstep(0.088, 0.11, star));
	}
	ALBEDO = mix(tint, tip, core * UV.x) * (core * 2.1 + glow * 0.75 + accent);
	ALPHA = life * tail * smoothstep(0.0, 0.18, UV.x) * (1.0 - smoothstep(0.92, 1.0, UV.x));
}
