shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled, diffuse_lambert_wrap;

#include "res://scenes/dawn/meadow/pressure.gdshaderinc"

uniform vec4 contacts[5];
uniform vec4 trails[5];
uniform float tuft_radius;
uniform sampler2D fibres_map : repeat_enable, filter_linear_mipmap;
varying vec3 tint;
varying float thinness;
varying float seed;

void vertex() {
	vec3 base = (MODEL_MATRIX * vec4(UV.x, 0.0, UV.y, 1.0)).xyz;
	vec4 imprint = trail_at(base.xz);
	float along = COLOR.a;
	float sway = sin(dot(base.xz, vec2(0.92, 0.57)) - TIME * 1.41);
	float ripple = sin(dot(base.xz, vec2(-3.1, 2.7)) - TIME * 2.7 + INSTANCE_CUSTOM.w);
	vec3 offset = VERTEX - base;
	vec2 resting = offset.xz;
	seed = fract(dot(UV, vec2(8.121, 24.79)) + INSTANCE_CUSTOM.w);
	float curl = fract(dot(UV, vec2(29.35, -13.46)) + INSTANCE_CUSTOM.w * 5.3) - 0.5;
	float clearance = smoothstep(0.65, 1.03, distance(base, CAMERA_POSITION_WORLD));
	float growth = 0.69 + seed * 0.57;
	offset.y *= growth * (0.43 + 0.57 * clearance);
	vec2 lean = INSTANCE_CUSTOM.xy - 0.5;
	offset.xz += lean * offset.y * (0.78 + 0.53 * along + curl);
	offset.xz += along * along * (lean * 0.103 + vec2(curl, 0.5 - seed) * 0.105);
	offset.xz += vec2(0.78, 0.33) * offset.y * along * (0.24 * sway + 0.13 * ripple);
	float force = 0.0;
	vec2 direction = vec2(0.0);
	for (int index = 0; index < contacts.length(); index++) {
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
	float bend = (1.0 - imprint.z) * smoothstep(0.0, 0.96, force);
	if (imprint.z > 0.0) {
		base.y += surface_height(base.xz, soil_pressure(imprint), fibres_map);
		vec2 radial = normalize(base.xz - MODEL_MATRIX[3].xz);
		vec2 pressed = imprint.xy + 0.21 * radial + vec2(-imprint.y, imprint.x) * (0.62 * curl + 0.18 * (seed - 0.5));
		pressed *= inversesqrt(dot(pressed, pressed) + 0.00001);
		vec2 side = vec2(-pressed.y, pressed.x);
		float lateral = dot(resting, vec2(-radial.y, radial.x));
		float length_scale = mix(length(MODEL_MATRIX[1].xyz) * growth, length(MODEL_MATRIX[0].xyz), 0.26);
		float hinge = smoothstep(0.0, 0.27 + 0.16 * seed, along);
		vec3 laid;
		laid.xz = pressed * UV2.y * length_scale + side * (lateral * (0.12 + 0.85 * hinge) + 0.063 * along * along * curl);
		laid.y = mix(-0.021, 0.016 + 0.024 * seed, hinge) + (0.057 + 0.053 * seed) * along * (1.0 - along);
		vec2 tip = base.xz + laid.xz;
		laid.y += surface_height(tip, soil_pressure(trail_at(tip)), fibres_map) - base.y - imprint.a * (0.004 + 0.018 * seed);
		offset = mix(offset, laid, imprint.z);
		vec2 tilt = side * (0.36 * UV2.x + 0.14 * curl) + pressed * (0.29 * along - 0.16);
		NORMAL = normalize(mix(NORMAL, vec3(tilt.x, 1.0, tilt.y), imprint.z));
	}
	if (bend > 0.0 && along > 0.0) {
		vec2 away = direction * inversesqrt(dot(direction, direction) + 0.00001);
		vec2 radial = normalize((MODEL_MATRIX * vec4(UV.x, 0.0, UV.y, 0.0)).xz);
		float lateral = dot(offset.xz, vec2(-radial.y, radial.x));
		float reach = length(vec2(offset.y, dot(offset.xz, radial)));
		vec3 folded = vec3(away.x, 0.12 + 0.22 * (1.0 - along), away.y) * reach;
		folded.xz += vec2(-away.y, away.x) * lateral;
		offset = mix(offset, folded, bend * (0.75 + along * 0.25));
		NORMAL = mix(NORMAL, vec3(0.0, 1.0, 0.0), bend);
	}
	VERTEX = base + offset;
	vec2 reach = VERTEX.xz - MODEL_MATRIX[3].xz;
	float span = length(reach);
	float excess = span - 0.75 * tuft_radius;
	if (excess > 0.0) {
		VERTEX.xz -= reach * (excess * excess / ((excess + 0.25 * tuft_radius) * span));
	}
	thinness = (0.59 + 0.41 * seed) * smoothstep(0.06, 0.96, along) * (1.0 - 0.39 * imprint.z);
	float gold = smoothstep(0.19, 0.86, INSTANCE_CUSTOM.z * 0.87 + seed * 0.13);
	vec3 tone = mix(vec3(0.79, 0.95, 0.92), vec3(1.04, 0.97, 0.7), gold);
	vec3 paint = COLOR.rgb * tone * (0.96 + 0.22 * curl + 0.03 * sway);
	paint = mix(paint, vec3(0.69, 0.76, 0.46), 0.23 * thinness);
	paint *= mix(vec3(0.70, 0.78, 0.83), vec3(1.0), smoothstep(0.08, 0.77, along));
	paint *= mix(vec3(1.0), vec3(1.14, 1.01, 0.78) * (0.89 + 0.24 * seed), imprint.z);
	paint *= mix(vec3(1.0), vec3(0.86, 0.76, 0.6), imprint.a);
	tint = pow(clamp(paint, 0.0, 1.0), vec3(2.2)) * (1.0 - 0.44 * bend);
}

void fragment() {
	float across = abs(UV2.x);
	float span = fwidth(UV2.x);
	float detail = 1.0 - smoothstep(0.06, 0.52, span);
	float coverage = 1.0 - smoothstep(0.65, 2.5, span);
	float vein = 1.0 - smoothstep(0.0, 0.18, across);
	float edge = smoothstep(0.66, 1.0, across);
	float fibres = texture(fibres_map, vec2(UV2.x, COLOR.a) * vec2(0.29, 0.13) + seed).r;
	ALBEDO = max(tint, 0.0) * (1.0 + detail * (vein * 0.11 + edge * 0.18 + (fibres - 0.5) * 0.69));
	BACKLIGHT = sqrt(ALBEDO) * vec3(0.68, 0.53, 0.18) * (0.21 + 0.96 * thinness + 0.19 * edge) * (0.42 + 0.58 * coverage);
	ROUGHNESS = 0.96;
	SPECULAR = 0.0;
}
