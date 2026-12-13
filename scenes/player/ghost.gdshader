shader_type spatial;
render_mode unshaded, depth_draw_always;

instance uniform int adventurer = -1;
instance uniform float capture_phase = 1.0;

const vec3 SOUL[6] = {vec3(0.44, 0.08, 1.0), vec3(0.03, 1.0, 0.36), vec3(0.1, 0.47, 1.0), vec3(1.0, 0.29, 0.02), vec3(0.08, 1.0, 0.9), vec3(1.0, 0.08, 0.21)};
varying float height;
varying float fold;

void vertex() {
	height = VERTEX.y;
	fold = 0.0;
	if (capture_phase < 1.0) {
		float tide = capture_phase - 0.22 * clamp(height * 0.5, 0.0, 1.0);
		fold = smoothstep(0.09, 0.54, tide);
		float arc = fold * 3.2;
		VERTEX.xz = mat2(vec2(cos(arc), sin(arc)), vec2(-sin(arc), cos(arc))) * VERTEX.xz;
		vec3 ray = VERTEX - vec3(0.0, 1.0, 0.0);
		vec3 facet = ray / max(dot(abs(ray), vec3(1.0)), 0.001);
		float pulse = 1.0 - smoothstep(0.79, 0.98, capture_phase);
		vec3 ember = vec3(0.0, 1.22 + 0.65 * pow(capture_phase, 3.0), 0.0);
		VERTEX = mix(VERTEX, ember + facet * vec3(0.16, 0.32, 0.16) * pulse, fold);
	} else {
		float wake = 1.0 - smoothstep(0.25, 1.25, height);
		VERTEX.x += sin(TIME * 2.4 + height * 3.8) * 0.075 * wake;
		VERTEX.z -= 0.14 * wake;
	}
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.3);
	float glow = 0.5 + 0.5 * sin(TIME * 2.7 - height * 4.0);
	float light = max(0.0, dot(NORMAL, vec3(-0.4, 0.74, 0.54)));
	float dye = dot(COLOR.rgb, vec3(0.25, 0.5, 0.25));
	if (capture_phase < 1.0) {
		vec3 hue = SOUL[clamp(adventurer, 0, 5)];
		float flash = 1.0 - smoothstep(0.0, 0.16, capture_phase);
		float edge = 1.0 - smoothstep(0.0, 0.21, abs(fold - 0.45));
		ALBEDO = COLOR.rgb * (0.25 + light) * (1.0 - smoothstep(0.05, 0.36, capture_phase));
		ALBEDO += hue * (rim * 1.4 + flash * 0.66 + 2.3 * edge + fold * fold * 1.45) + vec3(flash * 0.14 + edge * 0.42 + fold * light * 0.23);
		ALPHA = 1.0;
	} else {
		ALBEDO = mix(vec3(0.01, 0.07, 0.18), vec3(0.42, 0.93, 1.0), dye) * (0.55 + light);
		EMISSION = vec3(0.35, 0.91, 1.0) * (1.8 * rim + 0.14 * glow + 0.35 * dye);
		ALPHA = (0.62 + 0.28 * rim + 0.08 * glow) * smoothstep(0.17, 1.50, height);
	}
}
