shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;

uniform float age;
uniform float reach;
uniform float duration;

varying float strength;
varying float crest;

void vertex() {
	float index = float(INSTANCE_ID);
	float side = mod(index, 2.0) * 2.0 - 1.0;
	float along = UV.x;
	float across = UV.y - 0.5;
	float seed = fract(index * 0.618034);
	if (reach == 0.0) {
		float phase = age * 4.7 + index * 2.0944 + along * 4.6;
		float radius = 0.55 + 0.095 * sin(phase * 2.0) + across * 0.13;
		VERTEX = vec3(cos(phase) * radius, 0.17 + along * 0.86 + seed * 0.34 + across * 0.18, sin(phase) * radius);
		strength = smoothstep(0.0, 0.18, age) * smoothstep(0.0, 0.37, duration - age);
		crest = 0.34;
	} else {
		float travel = smoothstep(0.0, 0.42, age);
		float span = min(1.0, travel * 1.6);
		float phase = index * 2.4 + along * 7.7 - age * 8.6;
		float width = (0.09 + seed * 0.16) * sin(PI * along);
		float arc = sin(PI * along * 0.88);
		float lift = smoothstep(0.33, 0.83, age);
		VERTEX.x = side * (0.34 + 0.96 * seed) * arc + cos(phase) * width + across * 0.16;
		VERTEX.y = 1.05 * (1.0 - along) + arc * (0.12 + seed * 0.76 + lift * 0.7) + 0.19 * sin(phase) + across * 0.28;
		VERTEX.z = along * span * reach;
		crest = exp(-abs(along - travel) * 9.0);
		strength = smoothstep(0.0, 0.13, age) * (1.0 - smoothstep(0.42, 0.78, age));
		strength *= smoothstep(-0.15, 0.05, travel - along) * (1.0 - smoothstep(0.22, 0.53, age - along * 0.23));
	}
}

void fragment() {
	float taper = smoothstep(0.0, 0.23, UV.x) * (1.0 - smoothstep(0.74, 1.0, UV.x));
	float distance_to_center = abs(UV.y - 0.5);
	float spine = exp(-distance_to_center * 29.0);
	float glow = exp(-distance_to_center * 7.8);
	float fork = exp(-abs(UV.y - 0.66 + 0.16 * cos(UV.x * 11.0)) * 64.0);
	ALBEDO = vec3(0.015, 0.19, 0.87) * glow + vec3(0.42, 0.97, 1.67) * (spine + fork * 0.35);
	ALPHA = strength * taper * (0.57 + crest * 1.35);
}
