shader_type spatial;
render_mode cull_disabled, world_vertex_coords;

#include "res://scenes/dawn/meadow/pressure.gdshaderinc"
#include "res://scenes/dawn/flora/flora.gdshaderinc"
#include "res://scenes/dawn/forest/pools.gdshaderinc"
#include "res://scenes/dawn/materials/bark.gdshaderinc"

uniform sampler2D litter : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D meadow_shade : hint_default_white, repeat_disable, filter_linear_mipmap;
uniform vec4 player_contact;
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

float ground_height(vec2 point) {
	return surface_height(point, soil_pressure(trail_at(point)), grain);
}

float lateral(float cover) {
	return 0.05 + 2.05 * (0.5 - sin(asin(clamp(2.0 * cover - 1.0, -1.0, 1.0)) / 3.0));
}

vec4 twice(sampler2D sheet, vec2 point, float weight) {
	return mix(texture(sheet, point), texture(sheet, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * point * 0.63 + 0.37), smoothstep(0.35, 0.65, weight));
}

Stain twice_stain(float layer, vec2 point, float weight) {
	return mix_stain(stain_flat(layer, point), stain_flat(layer, point * 0.63 + 0.37), smoothstep(0.42, 0.58, weight));
}

float rutted(float across) {
	float rut = (across - 0.52) / 0.115;
	return exp(-rut * rut);
}

void fragment() {
	vec2 point = world.xz;
	float away = length(VERTEX);
	vec3 slope = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec4 broad = texture(noise, point / 11.0);
	vec4 close = texture(noise, point / 2.7);
	vec4 vast = texture(noise, point / 47.0);
	vec4 imprint = trail_at(point);
	vec2 pressure = soil_pressure(imprint);
	float compact = pressure.x;
	float patch;
	float brim = basin(point, COLOR.r, patch);
	vec2 tilt = vec2(0.0);
	if (imprint.z > 0.0) {
		float span = clamp(away * 0.004, 0.014, 0.08);
		tilt = (vec2(ground_height(point + vec2(span, 0.0)), ground_height(point + vec2(0.0, span))) - ground_height(point)) / span;
	}

	float across = lateral(COLOR.r);
	float road = smoothstep(0.3, -0.24, across - 0.92 + (broad.r - 0.5) * 0.95 + (close.g - 0.5) * 0.5);
	float rut = rutted(across + 0.04 * (close.r - 0.5)) * road;
	float lip = (exp(-pow((across - 0.72) / 0.07, 2.0)) + exp(-pow((across - 0.33) / 0.07, 2.0))) * road;
	Stain earth = twice_stain(STAIN_EARTH, point / 1.7, broad.g);
	vec4 bare = vec4(earth.color * earth.open, earth.height);
	vec4 fallen = twice(litter, point / 1.9, broad.b);
	Stain cushion = twice_stain(STAIN_MOSS, point / 1.05, broad.g);
	vec4 pelt = vec4(cushion.color * cushion.open, cushion.height);
	float growth = smoothstep(0.3, 0.6, broad.g * 0.55 + vast.r * 0.5 + 0.06 - 0.16 * COLOR.b);
	vec4 bed = mix(fallen, pelt, smoothstep(-0.12, 0.12, growth - 0.5 + 0.35 * (pelt.a - fallen.a)));
	bed.rgb = mix(bed.rgb, mix(vec3(0.045, 0.07, 0.02), vec3(0.12, 0.13, 0.04), vast.r) * (0.6 + 0.8 * broad.r), 0.4);
	float crumb = ink_grain(point * 13.0);
	float border = road + (0.7 * (bare.a - bed.a) + 0.5 * crumb) * (1.0 - abs(road * 2.0 - 1.0)) - 0.5;
	float edge = smoothstep(-0.03 - fwidth(border), 0.03 + fwidth(border), border);
	edge = max(edge, compact);
	bare.rgb *= mix(vec3(1.9, 2.1, 1.9), vec3(3.7, 3.9, 2.9), smoothstep(0.35, 0.7, broad.r + 0.2 * (close.g - 0.5))) * (1.0 + 0.7 * crumb);
	vec3 cobble = ink_spots(point * 5.2, 0.3 * step(0.42, close.b));
	float studded = ink_edge(cobble.x) * edge;
	float dome = sqrt(clamp(cobble.x * 3.4, 0.0, 1.0));
	bare.rgb *= 1.0 - 0.55 * (1.0 - studded) * smoothstep(-0.12, 0.0, cobble.x);
	bare.rgb = mix(bare.rgb, mix(vec3(0.15, 0.17, 0.21), vec3(0.4, 0.31, 0.22), cobble.y) * (0.55 + 0.6 * dome) * (1.0 + crumb), studded);
	bare.rgb *= 1.0 - 0.52 * rut * smoothstep(0.2, 0.6, close.r + 0.3) + 0.14 * lip;
	vec3 color = mix(bed.rgb, bare.rgb, edge);
	float height = mix(bed.a * 1.2, bare.a, edge);
	float steep = smoothstep(0.82, 0.62, slope.y + 0.12 * (close.r - 0.5));
	color = mix(color, vec3(0.12, 0.115, 0.11) * (0.5 + broad.r) * (0.9 + 1.2 * crumb), steep);

	float depth = brim - world.y;
	float water = smoothstep(-0.001, 0.004, depth);
	float damp = max(smoothstep(-0.03, 0.0, depth), 0.55 * compact);
	float shadow = texture(meadow_shade, 0.5 + 0.5 * point / FIELD).r;
	shadow = mix(shadow, 1.0, 0.84 * imprint.z);
	vec2 margin = abs(point) - FIELD;
	shadow = mix(shadow, 1.0, smoothstep(-0.05, 0.05, max(margin.x, margin.y)));
	color *= shadow * COLOR.g * (1.0 - 0.38 * COLOR.b) * (1.0 - 0.45 * damp) * (1.0 + 0.45 * pressure.y);

	float fade = smoothstep(18.0, 5.0, away) * (1.0 - 0.6 * damp);
	vec3 relief = vec3(0.0);
	if (fade > 0.01) {
		if (edge > 0.5) {
			relief = earth.tilt;
		} else if (growth > 0.5) {
			relief = cushion.tilt;
		} else {
			const vec2 NUDGE = vec2(0.006, 0.0);
			float rise = texture(litter, point / 1.9).a;
			relief.xz = (rise - vec2(texture(litter, (point + NUDGE.xy) / 1.9).a, texture(litter, (point + NUDGE.yx) / 1.9).a)) / NUDGE.x * 0.022;
		}
		relief *= fade * abs(edge * 2.0 - 1.0);
	}
	float groove = (rutted(across + 0.05) - rutted(across - 0.05)) * 0.5;
	vec2 outward = vec2(dFdx(across), dFdy(across));
	vec3 rightward = dFdx(VERTEX), downward = dFdy(VERTEX);
	vec3 bank = (rightward * outward.x / max(dot(rightward, rightward), 0.0000001) + downward * outward.y / max(dot(downward, downward), 0.0000001));
	bank *= min(1.0, 1.0 / max(length(bank), 0.0001));
	vec3 lean = (VIEW_MATRIX * vec4(relief - vec3(tilt.x, 0.0, tilt.y), 0.0)).xyz + bank * groove * road;
	NORMAL = normalize(NORMAL + lean * (1.0 - 0.6 * water));
	ALBEDO = color * (1.0 - 0.45 * water) * contact;
	ROUGHNESS = mix(mix(0.85, 0.42, damp), 0.2, water);
	SPECULAR = 0.15 + 0.27 * damp;
	AO = min(1.0, mix(1.0, 0.55 + 0.6 * height, 0.75 * fade) * mix(0.72, 1.0, edge));
	AO_LIGHT_AFFECT = 0.5;
}
