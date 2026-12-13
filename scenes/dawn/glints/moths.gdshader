shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float flight;
varying flat float opacity;
varying flat float shimmer;

mat2 turn(float angle) {
	return mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
}

void vertex() {
	float index = float(INSTANCE_ID);
	vec3 seed = fract(vec3(0.618, 0.414, 0.754) * (index + 0.7));
	float time = max(0.0, flight - 0.23 * seed.y);
	float beat = time * (35.0 + 17.0 * seed.z) + index * 3.4;
	float dart = seed.x * TAU + time * (2.1 + 1.4 * seed.z);
	float rise = 1.0 - exp(-3.3 * time);
	float settle = smoothstep(1.35 + seed.x * 0.89, 3.22, time);
	float lift = rise * (1.0 - settle);
	float angle = index * 2.4 + 0.74 * sin(1.9 * time + seed.z * 5.0);
	vec3 center = vec3(cos(angle), 0.0, sin(angle)) * (0.43 + lift * (0.57 + 1.24 * seed.y));
	center.xz += vec2(sin(dart), cos(dart * 1.5)) * (0.38 * lift);
	center.y = 0.53 + lift * (0.62 + 1.35 * seed.x + 0.23 * sin(dart * 1.84)) + 0.026 * sin(beat);
	float distance_to_eye = length((MODELVIEW_MATRIX * vec4(center, 1.0)).xyz);
	opacity = smoothstep(0.0, 0.09, time) * (1.0 - smoothstep(0.62, 1.0, settle)) * smoothstep(0.31, 0.73, distance_to_eye);
	shimmer = 0.93 + 0.29 * cos(beat) + 0.29 * sin(dart);
	if (COLOR.a > 0.5) {
		float flap = 0.26 + 0.96 * sin(beat + UV.x * 0.35);
		VERTEX.z += abs(VERTEX.x) * sin(flap);
		VERTEX.x *= cos(flap);
	}
	if (COLOR.a > 0.2 && COLOR.a < 0.5) {
		VERTEX = transpose(mat3(MODELVIEW_MATRIX)) * VERTEX;
	} else {
		VERTEX.xy = turn(0.47 * cos(dart) - 0.38 * cos(angle)) * VERTEX.xy;
		VERTEX.xz = turn(0.65 * sin(dart + 0.8)) * VERTEX.xz;
		VERTEX.yz = turn(0.48 * sin(time * 4.3 + index)) * VERTEX.yz;
	}
	VERTEX = center + VERTEX * (0.68 + seed.z * 0.56);
}

void fragment() {
	if (COLOR.a < 0.2) {
		ALBEDO = vec3(1.45, 0.57, 0.075);
		ALPHA = opacity;
	} else if (COLOR.a < 0.5) {
		ALBEDO = vec3(1.0, 0.48, 0.075);
		ALPHA = opacity * 0.33 * shimmer * exp(-4.8 * dot(UV, UV));
	} else {
		float rim = smoothstep(0.75, 0.98, abs(UV.y)) + smoothstep(0.81, 0.97, UV.x);
		float veins = smoothstep(0.85, 1.0, cos(12.0 * UV.y + 2.4 * UV.x));
		float eye = length((UV - vec2(0.69, 0.08)) * vec2(5.1, 1.5));
		vec3 gold = mix(vec3(1.2, 0.31, 0.036), vec3(2.4, 1.73, 0.57), UV.x);
		gold *= (1.0 - 0.68 * min(rim, 1.0)) * (1.0 - 0.37 * veins);
		gold = mix(vec3(0.35, 0.074, 0.021), gold, smoothstep(0.40, 0.67, eye));
		gold += vec3(2.5, 1.8, 0.83) * (1.0 - smoothstep(0.13, 0.32, eye));
		ALBEDO = gold * shimmer * COLOR.a;
		ALPHA = opacity;
	}
}
