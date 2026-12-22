uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
const vec2 WIND = vec2(0.82, 0.57);
const float FORCE = 0.5;

float chance(vec2 cell) {
	vec3 seed = fract(cell.xyx * 0.1031);
	seed += dot(seed, seed.yzx + 33.33);
	return fract((seed.x + seed.y) * seed.z);
}

vec3 wind_at(vec2 point, float time) {
	vec2 front = point - WIND * time * 6.2;
	float gust = smoothstep(0.36, 0.7, 0.62 * textureLod(noise, front / 96.0, 0.0).r + 0.38 * textureLod(noise, front / 33.0 + 0.3, 0.0).r);
	vec2 eddy = textureLod(noise, (front - WIND * time * 1.2) / 15.0, 0.0).rg - 0.5;
	return vec3((WIND * (0.16 + 1.05 * gust) + eddy * (0.35 + 0.8 * gust)) * FORCE, gust);
}

vec3 pigment(vec3 powder) {
	return 2.0 * pow(max(powder, 0.0), vec3(2.2));
}

vec3 facing(vec3 normal, vec3 toward) {
	return dot(normal, toward) < 0.0 ? -normal : normal;
}

float mossed(inout vec3 color, vec3 normal, vec3 world, float amount) {
	float patch = texture(noise, world.xz * 0.23 + vec2(world.y * 0.17, 0.0)).r * 0.8 + texture(noise, world.xz * 1.1 + world.y * 0.4).g * 0.35;
	float cover = smoothstep(0.62, 0.86, normal.y * 0.72 + patch * 0.62 + amount - 0.34);
	float tuft = texture(noise, world.xz * 3.7 + world.y * 2.1).g * 0.7 + texture(noise, world.xz * 9.1 + world.y * 5.0).a * 0.5;
	color = mix(color, mix(vec3(0.033, 0.053, 0.013), vec3(0.176, 0.22, 0.05), tuft), cover);
	return cover;
}
