shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled, diffuse_lambert_wrap;

#include "res://scenes/dawn/meadow/pressure.gdshaderinc"
#include "res://scenes/dawn/flora/flora.gdshaderinc"

uniform vec4 contacts[5];
uniform vec4 trails[5];
uniform float tuft_radius;
uniform sampler2D fibres_map : repeat_enable, filter_linear_mipmap;
varying vec3 tint;
varying float shelter;

void vertex() {
	vec3 base = (MODEL_MATRIX * vec4(UV.x, 0.0, UV.y, 1.0)).xyz;
	vec4 imprint = trail_at(base.xz);
	float along = CUSTOM0.z;
	float phase = CUSTOM0.w;
	vec3 offset = VERTEX - base;
	vec2 resting = offset.xz;
	float seed = fract(dot(UV, vec2(8.121, 24.79)) + INSTANCE_CUSTOM.w);
	float curl = phase - 0.5;
	float clearance = smoothstep(0.65, 1.03, distance(base, CAMERA_POSITION_WORLD));
	offset.y *= 0.43 + 0.57 * clearance;
	vec3 breeze = wind_at(base.xz, TIME);
	float flutter = sin(TIME * (4.5 + 3.0 * phase) + phase * 40.0 + dot(MODEL_MATRIX[3].xz, vec2(3.0, 2.0))) * (0.05 + 0.17 * breeze.z) * FORCE;
	vec2 blown = breeze.xy * 0.82 + vec2(-WIND.y, WIND.x) * flutter + WIND * flutter * 0.5;
	blown *= 1.15 / (0.8 + length(blown));
	float height = max(offset.y, 0.0) * COLOR.a;
	offset.xz += blown * height;
	offset.y -= height * (1.0 - inversesqrt(1.0 + dot(blown, blown))) * 1.1;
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
		float length_scale = mix(length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[0].xyz), 0.26);
		float hinge = smoothstep(0.0, 0.27 + 0.16 * seed, along);
		vec3 laid;
		laid.xz = pressed * CUSTOM0.y * length_scale + side * (lateral * (0.12 + 0.85 * hinge) + 0.063 * along * along * curl);
		laid.y = mix(-0.021, 0.016 + 0.024 * seed, hinge) + (0.057 + 0.053 * seed) * along * (1.0 - along);
		vec2 tip = base.xz + laid.xz;
		laid.y += surface_height(tip, soil_pressure(trail_at(tip)), fibres_map) - base.y - imprint.a * (0.004 + 0.018 * seed);
		offset = mix(offset, laid, imprint.z);
		vec2 tilt = side * (0.36 * CUSTOM0.x + 0.14 * curl) + pressed * (0.29 * along - 0.16);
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
	float patch = textureLod(noise, base.xz / 23.0, 0.0).r;
	float dry = textureLod(noise, base.xz / 7.0 + 0.4, 0.0).g;
	vec3 hue = mix(vec3(0.74, 1.0, 0.86), vec3(1.3, 1.1, 0.72), smoothstep(0.3, 0.72, patch + 0.25 * (INSTANCE_CUSTOM.w - 0.5)));
	hue = mix(hue, vec3(1.5, 1.08, 0.62), 0.55 * smoothstep(0.62, 0.8, dry));
	hue *= mix(vec3(1.0), vec3(1.14, 1.01, 0.78) * (0.89 + 0.24 * seed), imprint.z) * mix(vec3(1.0), vec3(0.86, 0.76, 0.6), imprint.a);
	tint = pigment(COLOR.rgb) * hue * 1.6 * (1.0 + 0.35 * breeze.z * COLOR.a) * (1.0 - 0.44 * bend);
	shelter = mix(0.3, 1.0, clamp(COLOR.a * 1.5 + 0.1, 0.0, 1.0));
	NORMAL += vec3(blown.x, 0.0, blown.y) * COLOR.a * 0.45;
}

void fragment() {
	vec3 view = normalize(-VERTEX);
	vec3 normal = FRONT_FACING ? NORMAL : -NORMAL;
	float turned = dot(normal, view);
	normal = normalize(turned < 0.0 ? normal - 1.2 * turned * view : normal);
	NORMAL = normalize(normal + 0.55 * (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = clamp(tint, 0.0, 0.8);
	BACKLIGHT = ALBEDO * vec3(1.15, 1.05, 0.55) * 0.5;
	ROUGHNESS = 0.25;
	SPECULAR = 0.0;
	AO = clamp(shelter, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.5;
}
