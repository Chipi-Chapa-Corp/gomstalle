#[compute]
#version 450

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(rgba16f, set = 0, binding = 0) uniform restrict writeonly image2D canvas;
layout(set = 0, binding = 1) uniform sampler2D photo;
layout(set = 0, binding = 2) uniform sampler2D depths;

layout(push_constant, std430) uniform Params {
	vec4 cold;
	vec4 warm;
	vec2 size;
	float near;
	float exposure;
	float unify;
	float brush;
	float focus;
	float grading;
} look;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

vec3 squeeze(vec3 light) {
	return light / (1.0 + dot(light, LUMA));
}

vec3 release(vec3 light) {
	return light / max(1.0 - dot(light, LUMA), 0.002);
}

vec3 paint(vec2 at, float reach) {
	vec2 texel = 1.0 / look.size;
	vec3 left = squeeze(texture(photo, at - vec2(texel.x * 1.5, 0.0)).rgb);
	vec3 right = squeeze(texture(photo, at + vec2(texel.x * 1.5, 0.0)).rgb);
	vec3 above = squeeze(texture(photo, at - vec2(0.0, texel.y * 1.5)).rgb);
	vec3 below = squeeze(texture(photo, at + vec2(0.0, texel.y * 1.5)).rgb);
	vec3 across = right - left;
	vec3 down = below - above;
	float e = dot(across, across);
	float g = dot(down, down);
	float f = dot(across, down);
	float spread = sqrt(max((e - g) * (e - g) + 4.0 * f * f, 0.0));
	float angle = 0.5 * atan(2.0 * f, e - g) + 1.5707963;
	float stretch = spread / (e + g + 0.0004);
	vec2 along = vec2(cos(angle), sin(angle));
	mat2 stroke = mat2(along * (1.0 + 0.9 * stretch), vec2(-along.y, along.x) / (1.0 + 0.9 * stretch)) * reach;
	vec3 total = vec3(0.0);
	float weight = 0.0;
	for (int sector = 0; sector < 8; sector++) {
		vec3 mean = vec3(0.0);
		vec3 square = vec3(0.0);
		float count = 0.0;
		for (int ring = 0; ring < 3; ring++) {
			float radius = (float(ring) + 0.6) / 3.0;
			int samples = ring + 1;
			for (int step_index = 0; step_index < samples; step_index++) {
				float turn = (float(sector) + (float(step_index) + 0.5) / float(samples)) * 0.78539816;
				vec2 offset = stroke * (vec2(cos(turn), sin(turn)) * radius);
				vec3 tone = squeeze(textureLod(photo, at + offset * texel, 0.0).rgb);
				float share = exp(-1.6 * radius * radius);
				mean += tone * share;
				square += tone * tone * share;
				count += share;
			}
		}
		mean /= count;
		vec3 variance = abs(square / count - mean * mean);
		float calm = 1.0 / (1.0 + pow(900.0 * (variance.r + variance.g + variance.b), 3.0));
		total += mean * calm;
		weight += calm;
	}
	return release(total / max(weight, 0.00001));
}

vec3 settle(ivec2 pixel) {
	vec3 near[8];
	vec3 low = vec3(1.0);
	vec3 high = vec3(0.0);
	ivec2 limit = ivec2(look.size) - 1;
	for (int index = 0; index < 8; index++) {
		int cell = index < 4 ? index : index + 1;
		near[index] = squeeze(texelFetch(photo, clamp(pixel + ivec2(cell % 3, cell / 3) - 1, ivec2(0), limit), 0).rgb);
		low = min(low, near[index]);
		high = max(high, near[index]);
	}
	vec3 center = clamp(squeeze(texelFetch(photo, pixel, 0).rgb), low, high);
	vec3 total = center;
	float weight = 1.0;
	float bright = dot(center, LUMA);
	for (int index = 0; index < 8; index++) {
		float contrast = (dot(near[index], LUMA) - bright) / (bright + 0.02);
		float share = exp(-9.0 * contrast * contrast);
		total += near[index] * share;
		weight += share;
	}
	return release(total / weight);
}

vec3 grade(vec3 light) {
	float glow = dot(light, LUMA) * look.exposure;
	float heat = (light.r - light.b) / max(max(light.r, max(light.g, light.b)), 0.0001);
	float lit = smoothstep(0.012, 0.12, glow) * smoothstep(0.16, 0.5, heat);
	vec3 night = look.cold.rgb / dot(look.cold.rgb, LUMA);
	vec3 pale = mix(night, vec3(0.8, 1.02, 1.25), smoothstep(0.12, 1.6, glow) * 0.8);
	vec3 ember = look.warm.rgb / dot(look.warm.rgb, LUMA);
	vec3 cream = mix(ember, vec3(1.3, 0.98, 0.5), smoothstep(0.08, 2.2, glow));
	vec3 cool = mix(light, pale * dot(light, LUMA), look.unify);
	vec3 hot = mix(light, cream * dot(light, LUMA), look.unify);
	return mix(cool, hot, lit);
}

void main() {
	ivec2 pixel = ivec2(gl_GlobalInvocationID.xy);
	if (any(greaterThanEqual(pixel, ivec2(look.size)))) {
		return;
	}
	if (look.grading > 0.5) {
		imageStore(canvas, pixel, vec4(grade(texelFetch(photo, pixel, 0).rgb), 1.0));
		return;
	}
	vec2 at = (vec2(pixel) + 0.5) / look.size;
	float distance_seen = look.near / max(texelFetch(depths, pixel, 0).r, 0.00001);
	float reach = look.brush * smoothstep(look.focus, look.focus * 5.0, distance_seen);
	if (reach < 0.5) {
		imageStore(canvas, pixel, vec4(settle(pixel), 1.0));
		return;
	}
	imageStore(canvas, pixel, vec4(paint(at, reach), 1.0));
}
