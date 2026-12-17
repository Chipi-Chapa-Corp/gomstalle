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

vec3 girdle(vec3 point, vec3 normal, float turn) {
	vec3 right = dFdx(point);
	vec3 up = dFdy(point);
	vec3 slope = cross(up, normal) * dFdx(turn) + cross(normal, right) * dFdy(turn);
	return slope * sign(dot(right, cross(up, normal))) / max(length(slope), 1e-12);
}

vec4 wrapped(vec3 point, vec3 weight) {
	return texture(noise, point.zy) * weight.x + texture(noise, point.xz) * weight.y + texture(noise, point.xy) * weight.z;
}

float grit(vec3 point, vec3 weight) {
	return wrapped(point * 2.1, weight).g * 0.6 + wrapped(point * 6.5, weight).g * 0.3;
}

vec3 hewn(vec3 tint, vec3 point, float fade, inout vec3 normal) {
	vec3 weight = pow(abs(normal), vec3(4.0));
	weight /= weight.x + weight.y + weight.z;
	float broad = wrapped(point * 0.6, weight).r;
	float crumb = wrapped(point * 2.1, weight).g;
	float fine = wrapped(point * 6.5, weight).g;
	vec3 along = normalize(cross(normal, vec3(0.31, 0.87, 0.23)));
	vec3 across = cross(normal, along);
	float height = crumb * 0.6 + fine * 0.3;
	const float STEP = 0.011;
	normal = normalize(normal - (along * (grit(point + along * STEP, weight) - height) + across * (grit(point + across * STEP, weight) - height)) / STEP * 0.034 * fade);
	vec3 color = tint * (0.42 + 0.7 * broad + 0.5 * crumb) * (0.84 + 0.3 * fine) * (0.9 + 0.2 * wrapped(point * 9.0, weight).a);
	color = mix(color, color * vec3(1.16, 1.0, 0.78), smoothstep(0.5, 0.75, broad));
	color *= 1.0 - 0.55 * smoothstep(0.035, 0.0, abs(broad - 0.47)) * smoothstep(0.35, 0.6, crumb);
	return mix(color, vec3(0.3, 0.32, 0.22), 0.55 * smoothstep(0.64, 0.72, wrapped(point * 1.3, weight).r) * smoothstep(0.4, 0.6, fine));
}

const vec2 PLATES = vec2(4.6, 0.95);

vec3 barked(vec3 color, vec2 around, vec3 world, float amount, vec3 across, inout vec3 normal) {
	float broad = texture(noise, around * vec2(1.0, 0.55)).r;
	float fine = texture(noise, around * vec2(2.3, 1.1) + 0.2).g;
	float beside = texture(noise, (around + vec2(0.012, 0.0)) * vec2(1.0, 0.55)).r;
	color *= mix(0.34, 1.14, smoothstep(0.02, 0.34, abs(broad - 0.5) * 2.6 + 0.45 * abs(fine - 0.5))) * (0.8 + 0.5 * fine);
	normal = normalize(normal + across * (abs(beside - 0.5) - abs(broad - 0.5)) * 9.0);
	vec2 along_x = dFdx(around) * PLATES;
	vec2 along_y = dFdy(around) * PLATES;
	float closeness = 1.0 - smoothstep(0.002, 0.009, max(length(along_x), length(along_y)));
	if (closeness > 0.0) {
		vec2 plate = around * PLATES + 0.09 * vec2(fine, broad);
		float crack = abs(textureGrad(noise, plate, along_x, along_y).r - 0.5);
		float flank = abs(textureGrad(noise, plate + vec2(0.011, 0.0), along_x, along_y).r - 0.5);
		float flake = textureGrad(noise, plate * vec2(3.1, 2.2), along_x * 3.1, along_y * 3.1).g;
		color *= mix(1.0, mix(0.14, 1.1, smoothstep(0.004, 0.09, crack)) * (0.45 + 1.1 * flake), closeness);
		normal = normalize(normal + across * (flank - crack) * 14.0 * closeness);
	}
	mossed(color, normalize(normal + vec3(0.0, 0.55, 0.0)), world, amount);
	return color;
}
