shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

#include "res://scenes/dawn/meadow/pressure.gdshaderinc"
#include "res://scenes/dawn/materials/stains.gdshaderinc"
#include "res://scenes/dawn/forest/pools.gdshaderinc"

uniform sampler2D meadow_shade : hint_default_white, repeat_disable, filter_linear_mipmap;
varying vec3 world;
varying float contact;

void vertex() {
	if (all(lessThanEqual(abs(VERTEX.xz), FIELD))) {
		vec2 texel = ((VERTEX.xz + FIELD) * 2.0 + 0.5) / (FIELD * 4.0 + 1.0);
		COLOR.rgb = textureLod(cover_map, texel, 0.0).rgb;
		VERTEX.y += surface_height(VERTEX.xz, soil_pressure(trail_at(VERTEX.xz)), grain);
	}
	world = VERTEX;
	vec2 offset = world.xz - player_contact.xy;
	float falloff = max(0.0, 1.0 - dot(offset, offset) * player_contact.w);
	contact = 1.0 - 0.81 * player_contact.z * falloff * falloff * falloff;
}

float ground_height(vec2 point, float fineness) {
	vec2 pressure = soil_pressure(trail_at(point));
	return surface_height(point, pressure, grain) + 0.009 * fineness * clods(point * 15.0) * (1.0 - 0.92 * pressure.x);
}

void fragment() {
	vec2 point = world.xz;
	float footprint = sqrt(abs(determinant(mat2(dFdx(point), dFdy(point)))));
	vec2 crosswise = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * point;
	float broad = texture(grain, point * 0.021).r;
	float patch;
	float brim = basin(point, COLOR.r, patch);
	float tuft = texture(grain, point * 0.363 + 0.073 * patch).r;
	vec4 imprint = trail_at(point);
	vec2 pressure = soil_pressure(imprint);
	float compact = pressure.x;
	float displaced = pressure.y;

	float span = clamp(footprint * 1.5, 0.014, 0.08);
	float fineness = 1.0 - smoothstep(0.008, 0.024, footprint);
	float level = ground_height(point, fineness);
	vec2 tilt = vec2(ground_height(point + vec2(span, 0.0), fineness), ground_height(point + vec2(0.0, span), fineness)) - level;
	tilt /= span;

	float wear = COLOR.r + 0.4 * (patch - 0.5) + 0.34 * (tuft - 0.5);
	Stain bed = stain_flat(STAIN_EARTH, point * 0.43);
	Stain far = stain_flat(STAIN_EARTH, crosswise * 0.137);
	bed.color *= mix(vec3(1.0, 0.96, 1.02), vec3(1.75, 1.66, 1.5), 0.6 * far.height + 0.4 * broad);
	bed.color = mix(bed.color, bed.color * vec3(0.82, 0.74, 0.78), compact);
	bed.tilt *= 1.0 - 0.75 * compact;

	float depth = brim - level - 0.03 * (bed.height - 0.5);
	float water = smoothstep(-0.001, 0.004, depth);
	float damp = max(smoothstep(-0.055, 0.0, depth), 0.55 * compact);

	float growth = smoothstep(-0.12, 0.2, 0.2 + 0.5 * (broad - 0.5) + 0.5 * (tuft - 0.5) - wear) * (1.0 - compact) * (1.0 - damp);
	if (growth > 0.0) {
		Stain moss = stain_flat(STAIN_MOSS, point * 0.71);
		moss.color *= mix(vec3(0.62, 0.8, 0.86), vec3(1.16, 1.06, 0.72), 0.5 * patch + 0.5 * tuft);
		moss.tilt *= 0.6;
		moss.open = mix(moss.open, 1.0, 0.4);
		bed = mix_stain(bed, moss, grown(growth, bed.height, moss.height));
	}
	float shadow = texture(meadow_shade, 0.5 + 0.5 * point / FIELD).r;
	shadow = mix(shadow, 1.0, 0.84 * imprint.z);
	vec2 margin = abs(point) - FIELD;
	shadow = mix(shadow, 1.0, smoothstep(-0.05, 0.05, max(margin.x, margin.y)));
	vec3 ground = bed.color * bed.open * shadow * COLOR.g * (1.0 - 0.38 * COLOR.b);
	ground *= mix(0.8 + 0.3 * smoothstep(-0.03, 0.05, level), 1.0, compact);
	ground *= 1.0 + 0.45 * displaced;
	ground *= mix(vec3(1.0), vec3(0.5, 0.46, 0.5), damp);
	vec3 slope = (bed.tilt - vec3(tilt.x, 0.0, tilt.y)) * (1.0 - 0.6 * water);
	NORMAL = lean(NORMAL, (VIEW_MATRIX * vec4(slope, 0.0)).xyz, 1.0);
	ALBEDO = ground * (1.0 - 0.45 * water);
	ROUGHNESS = mix(mix(bed.rough, 0.42, damp), 0.2, water);
	SPECULAR = 0.22 + 0.2 * damp;
}
