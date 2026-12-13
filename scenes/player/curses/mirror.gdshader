shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

#include "res://scenes/player/curses/spell.gdshaderinc"

uniform float reach;
varying flat vec4 shard;
varying float strength;
varying float shine;
varying float edge;

void vertex() {
	shard = INSTANCE_CUSTOM;
	float awaken = smoothstep(0.0, 0.62, age - 0.12 * shard.z);
	float fracture = smoothstep(4.7, 5.19, age);
	float orbit = shard.x * 2.4 + age * (0.44 + 0.19 * shard.z);
	float offset = 1.0 - awaken + fracture;
	float ripple = sin(age * 2.5 + shard.w * TAU);
	float flicker = line(age - 0.7, 7.5);
	float across = UV.x * 2.0 - 1.0;
	strength = smoothstep(0.0, 0.23, age) * (1.0 - fracture);
	vec3 center;
	vec3 facet;
	if (shard.x < 13.0) {
		float piece = (shard.x + 0.5) / 13.0;
		float slant = across * (0.1 * cos(shard.x * PI) + 0.04);
		float along = piece + (UV.y * 0.91 - 0.455 + slant) / 13.0;
		float angle = -2.35 + along * 4.26;
		float breadth = 0.235 * pow(bell_curve(along), 1.4);
		float bevel = 1.0 - abs(across);
		vec2 rim = vec2(cos(angle), sin(angle));
		float shift = 0.042 * ripple + 0.075 * flicker;
		center = vec3(rim * vec2(1.16 + shift, 1.29 + shift), 0.35 + 0.5 * sin(angle * 2.0));
		center.y += 1.46;
		facet = vec3(rim * across * breadth, 0.098 * bevel + 0.05 * across * ripple);
		edge = bevel;
		shine = 0.44 + 0.29 * ripple + 0.23 * across;
	} else {
		float high = 0.18 + 2.46 * shard.y;
		float distance_out = 1.52 + 0.105 * ripple;
		center = vec3(radial(orbit) * distance_out, high + 0.17 * ripple).xzy;
		float size = 0.12 + 0.19 * shard.z;
		float width = 1.0 - abs(UV.y * 2.0 - 1.0);
		facet = vec3(across * width * 0.46, 2.0 * UV.y - 1.0, 0.28 * width * (1.0 - abs(across)));
		facet.xy = turn(ripple * 0.52) * facet.xy;
		facet.xz = turn(orbit + age * 0.93) * facet.xz;
		facet *= size * (0.71 + flicker);
		shine = 0.5 + 0.5 * cos(orbit * 2.0 + age * 1.66 + sign(across) * 0.82);
		edge = (1.0 - abs(across)) * width;
	}
	vec3 start = vec3(radial(orbit + age * 5.0) * (0.24 + 1.56 * awaken), 1.15 + ripple * 0.79).xzy;
	start.z -= reach;
	center = mix(start, center, awaken);
	center.xz += radial(orbit) * (0.37 * flicker + fracture * 0.87);
	center.y += fracture * (0.68 - 1.76 * shard.w);
	facet.xy = turn(offset * 4.8) * facet.xy;
	VERTEX = center + facet;
}

void fragment() {
	float gilt = line(edge - 0.14, 21.0) + line(edge, 25.0);
	float flash = line(age - 0.7, 8.0) + line(age - 4.73, 9.0);
	float sparkle = pow(max(0.0, shine), 7.0);
	vec3 amethyst = mix(vec3(0.081, 0.012, 0.14), vec3(0.64, 0.4, 0.57), shine);
	vec3 glass = mix(vec3(0.011, 0.005, 0.036), vec3(0.28, 0.105, 0.46), shine);
	vec3 porcelain = mix(amethyst, vec3(0.67, 0.62, 0.57), 0.39);
	ALBEDO = shard.x < 13.0 ? porcelain : glass;
	ALBEDO += vec3(1.17, 0.43, 0.12) * gilt + vec3(0.66, 0.28, 0.94) * (flash + 1.14 * sparkle);
	ALPHA = strength * (0.81 + 0.19 * sparkle);
}
