shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float flight;
varying flat float opacity;
varying flat float shimmer;
varying flat float awake;

mat2 turn(float angle) {
	return mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
}

void vertex() {
	float index = float(INSTANCE_ID);
	vec3 seed = fract(vec3(0.618, 0.414, 0.754) * (index + 0.7));
	float time = max(0.0, flight - INSTANCE_CUSTOM.z);
	float air = max(0.0, time - 0.16 - 0.2 * seed.y);
	float beat = time * (31.0 + 15.0 * seed.z) + index * 3.4;
	float dart = seed.x * TAU + air * (2.1 + 1.4 * seed.z);
	float rise = 1.0 - exp(-1.9 * air);
	float lifted = smoothstep(0.0, 0.3, air);
	vec2 away = normalize(INSTANCE_CUSTOM.xy + vec2(0.001));
	vec3 center = vec3(0.0, 0.03, 0.0);
	center.xz += away * (rise * (0.15 + 0.45 * seed.y) + air * 0.13) + vec2(sin(dart), cos(dart * 1.5)) * (0.2 * rise);
	center.y += rise * (0.22 + 0.55 * seed.x + 0.1 * sin(dart * 1.84)) + air * 0.07 + 0.022 * sin(beat) * lifted;
	float distance_to_eye = length((MODELVIEW_MATRIX * vec4(center, 1.0)).xyz);
	opacity = smoothstep(0.0, 0.12, time) * (1.0 - smoothstep(2.3 + 0.4 * seed.x, 3.45, flight)) * smoothstep(0.6, 1.4, distance_to_eye);
	awake = 0.22 + 0.78 * smoothstep(0.0, 0.35, air);
	shimmer = 0.93 + 0.29 * cos(beat) + 0.29 * sin(dart);
	if (COLOR.a > 0.5) {
		float flap = mix(1.4, 0.26 + 0.96 * sin(beat + UV.x * 0.35), lifted);
		VERTEX.z += abs(VERTEX.x) * sin(flap);
		VERTEX.x *= cos(flap);
	}
	if (COLOR.a > 0.2 && COLOR.a < 0.5) {
		VERTEX = transpose(mat3(MODELVIEW_MATRIX)) * VERTEX;
	} else {
		VERTEX.yz = turn(mix(-PI * 0.5, 0.48 * sin(air * 4.3 + index) - 0.3, lifted)) * VERTEX.yz;
		VERTEX.xy = turn(0.47 * cos(dart) * lifted) * VERTEX.xy;
		VERTEX.xz = turn(seed.y * TAU * (1.0 - lifted) + 0.65 * sin(dart + 0.8) * lifted) * VERTEX.xz;
	}
	VERTEX = center + VERTEX * (0.56 + seed.z * 0.42);
}

void fragment() {
	if (COLOR.a < 0.2) {
		ALBEDO = vec3(1.45, 0.57, 0.075);
		ALPHA = opacity;
	} else if (COLOR.a < 0.5) {
		ALBEDO = vec3(1.0, 0.48, 0.075);
		ALPHA = opacity * awake * awake * 0.33 * shimmer * exp(-4.8 * dot(UV, UV));
	} else {
		float rim = smoothstep(0.75, 0.98, abs(UV.y)) + smoothstep(0.81, 0.97, UV.x);
		float veins = smoothstep(0.85, 1.0, cos(12.0 * UV.y + 2.4 * UV.x));
		float eye = length((UV - vec2(0.69, 0.08)) * vec2(5.1, 1.5));
		vec3 gold = mix(vec3(1.2, 0.31, 0.036), vec3(2.4, 1.73, 0.57), UV.x);
		gold *= (1.0 - 0.68 * min(rim, 1.0)) * (1.0 - 0.37 * veins);
		gold = mix(vec3(0.35, 0.074, 0.021), gold, smoothstep(0.40, 0.67, eye));
		gold += vec3(2.5, 1.8, 0.83) * (1.0 - smoothstep(0.13, 0.32, eye));
		ALBEDO = gold * shimmer * awake * COLOR.a;
		ALPHA = opacity;
	}
}
