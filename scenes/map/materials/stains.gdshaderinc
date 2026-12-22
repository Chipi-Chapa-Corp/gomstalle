uniform sampler2DArray pigments : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray reliefs : repeat_enable, filter_linear_mipmap_anisotropic;

const float STAIN_BARK = 0.0;
const float STAIN_WOOD = 1.0;
const float STAIN_MOSS = 2.0;
const float STAIN_ROCK = 3.0;
const float STAIN_STROKE = 4.0;
const float STAIN_EARTH = 5.0;
const float STAIN_LEAF = 6.0;
const float STAIN_FROND = 7.0;

const vec3 STAIN_TONES[4] = {vec3(0.098, 0.063, 0.042), vec3(0.381, 0.15, 0.05), vec3(0.074, 0.1, 0.015), vec3(0.165, 0.172, 0.165)};

struct Stain {
	vec3 color;
	float height;
	vec3 tilt;
	float rough;
	float open;
};

Stain mix_stain(Stain first, Stain second, float weight) {
	first.color = mix(first.color, second.color, weight);
	first.height = mix(first.height, second.height, weight);
	first.tilt = mix(first.tilt, second.tilt, weight);
	first.rough = mix(first.rough, second.rough, weight);
	first.open = mix(first.open, second.open, weight);
	return first;
}

Stain stain_along(float layer, vec2 uv, vec3 position, vec3 normal) {
	vec4 pigment = texture(pigments, vec3(uv, layer));
	vec4 relief = texture(reliefs, vec3(uv, layer));
	vec2 slope = relief.xy * 2.0 - 1.0;
	vec3 across = cross(dFdy(position), normal);
	vec3 along = cross(normal, dFdx(position));
	vec3 east = across * dFdx(uv.x) + along * dFdy(uv.x);
	vec3 south = across * dFdx(uv.y) + along * dFdy(uv.y);
	float scale = inversesqrt(max(max(dot(east, east), dot(south, south)), 1e-16));
	return Stain(pigment.rgb, pigment.a, (east * slope.x + south * slope.y) * scale, relief.b, relief.a);
}

Stain stain_flat(float layer, vec2 uv) {
	vec4 pigment = texture(pigments, vec3(uv, layer));
	vec4 relief = texture(reliefs, vec3(uv, layer));
	vec2 slope = relief.xy * 2.0 - 1.0;
	return Stain(pigment.rgb, pigment.a, vec3(slope.x, 0.0, slope.y), relief.b, relief.a);
}

Stain stain_around(float layer, vec3 point, vec3 facing) {
	vec3 weight = max(abs(facing), vec3(0.0001));
	weight = max(pow(weight / max(weight.x, max(weight.y, weight.z)), vec3(5.0)) - 0.1, vec3(0.0));
	weight /= weight.x + weight.y + weight.z;
	vec4 pigment = vec4(0.0);
	vec4 relief = vec4(0.0);
	vec3 tilt = vec3(0.0);
	vec3 right = dFdx(point);
	vec3 down = dFdy(point);
	vec2 spots[3] = {point.zy, point.xz, point.xy};
	vec2 wide[3] = {right.zy, right.xz, right.xy};
	vec2 tall[3] = {down.zy, down.xz, down.xy};
	for (int side = 0; side < 3; side++) {
		if (weight[side] == 0.0) {
			continue;
		}
		pigment += textureGrad(pigments, vec3(spots[side], layer), wide[side], tall[side]) * weight[side];
		vec4 part = textureGrad(reliefs, vec3(spots[side], layer), wide[side], tall[side]) * weight[side];
		vec2 slope = part.xy * 2.0 - weight[side];
		tilt += side == 0 ? vec3(0.0, slope.y, slope.x) : side == 1 ? vec3(slope.x, 0.0, slope.y) : vec3(slope, 0.0);
		relief += part;
	}
	return Stain(pigment.rgb, pigment.a, tilt, relief.b, relief.a);
}

vec3 dyed(vec3 tint, float layer, Stain stain) {
	vec3 tone = STAIN_TONES[int(layer)];
	const vec3 LUMA = vec3(0.25, 0.6, 0.15);
	return tint * mix(vec3(dot(stain.color, LUMA) / dot(tone, LUMA)), stain.color / tone, 0.4) * stain.open;
}

float grown(float amount, float under, float over) {
	return smoothstep(0.42, 0.58, amount + 0.34 * (over - under));
}

vec3 lean(vec3 normal, vec3 tilt, float strength) {
	return normalize(normal + (tilt - normal * dot(tilt, normal)) * strength + vec3(0.0, 0.0, 0.00001));
}
