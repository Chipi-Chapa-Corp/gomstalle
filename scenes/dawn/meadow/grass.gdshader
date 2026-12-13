shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;

uniform vec4 contacts[6];
uniform vec4 trails[6];
varying vec3 tint;

void vertex() {
	vec3 base = (MODEL_MATRIX * vec4(UV.x, 0.0, UV.y, 1.0)).xyz;
	float along = COLOR.a;
	float sway = sin(dot(base.xz, vec2(0.92, 0.57)) - TIME * 1.41);
	float ripple = sin(dot(base.xz, vec2(-3.1, 2.7)) - TIME * 2.7 + INSTANCE_CUSTOM.x);
	vec3 offset = VERTEX - base;
	float variation = fract(dot(UV, vec2(8.121, 24.79)) + INSTANCE_CUSTOM.x);
	offset.y *= 0.83 + variation * 0.33;
	offset.xz += vec2(0.78, 0.33) * offset.y * along * (0.2 * sway + 0.11 * ripple);
	float force = 0.0;
	vec2 direction = vec2(0.0);
	for (int index = 0; index < 6; index++) {
		vec4 foot = contacts[index];
		vec2 delta = base.xz - foot.xy;
		if (dot(delta, delta) < 5.0 && foot.z > 0.0) {
			vec4 wake = trails[index];
			float behind = clamp(dot(delta, wake.xy) * wake.z, 0.0, 1.0);
			delta -= wake.xy * behind;
			float weight = (1.0 - dot(delta, delta) * foot.w) * (1.0 - 0.59 * behind) * foot.z;
			if (weight > force) {
				direction = delta - wake.xy * 0.18;
				force = weight;
			}
		}
	}
	float bend = smoothstep(0.0, 0.96, force);
	if (bend > 0.0 && along > 0.0) {
		vec2 away = direction * inversesqrt(dot(direction, direction) + 0.00001);
		vec3 folded = vec3(away.x, 0.13 + 0.21 * (1.0 - along), away.y) * length(offset);
		offset = mix(offset, folded, bend * (0.77 + along * 0.23));
		NORMAL = mix(NORMAL, vec3(0.0, 1.0, 0.0), bend);
	}
	VERTEX = base + offset;
	float gold = smoothstep(0.67, 1.0, INSTANCE_CUSTOM.z + variation * 0.092);
	vec3 tone = mix(vec3(0.82, 0.98, 0.94), vec3(1.16, 0.94, 0.73), gold);
	vec3 paint = COLOR.rgb * tone * (0.87 + INSTANCE_CUSTOM.y * 0.3 + 0.04 * sway);
	tint = pow(clamp(paint, 0.0, 1.0), vec3(2.2)) * (1.0 - 0.28 * bend);
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 0.96;
	SPECULAR = 0.0;
}
