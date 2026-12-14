shader_type spatial;

uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float random_stone(vec2 block) {
	vec3 value = fract(block.xyx * vec3(0.1031, 0.1030, 0.0973));
	value += dot(value, value.yzx + 33.33);
	return fract((value.x + value.y) * value.z);
}

void fragment() {
	vec2 point = world.xz;
	float mist = texture(clouds, point / 33.0 + vec2(TIME * 0.004, -TIME * 0.002)).r;
	if (world.y < -1.0) {
		float tide = texture(clouds, point * vec2(0.028, 0.23) - vec2(TIME * 0.004, 0.0)).r;
		float silver = smoothstep(0.67, 1.02, tide + 0.24 * (mist - 0.5));
		ALBEDO = vec3(0.004, 0.008, 0.019);
		float cloud = texture(clouds, point.yx / 16.0 - vec2(TIME * 0.003, TIME * 0.002)).r;
		EMISSION = vec3(0.025, 0.065, 0.119) * (0.11 + 0.74 * mist + 0.28 * cloud + silver * 0.48);
		ROUGHNESS = 0.58;
	} else {
		vec2 paving = UV.y > 0.5 ? point.yx : point;
		float grain = texture(clouds, point / 3.2).r;
		float grit = texture(clouds, point / 0.79).r;
		paving += 0.028 * vec2(grit - 0.5, grain - 0.5);
		float course = floor(paving.y / 0.32);
		float width = mix(0.38, 0.62, random_stone(vec2(course, 29.5)));
		vec2 size = vec2(width, 0.32);
		vec2 cell = paving / size + vec2(fract(course * 0.53), 0.0);
		float shade = random_stone(floor(cell));
		vec2 offset = fract(cell) - 0.5;
		vec2 inset = (0.5 - abs(offset)) * size;
		vec2 corner = max(vec2(0.053) - inset, vec2(0.0));
		float rim = 0.053 - length(corner) + 0.013 * (grit - 0.5);
		float wet = smoothstep(0.26, 0.60, 0.59 * grain + 0.41 * mist);
		float facet = smoothstep(0.0, 0.044, rim);
		float joint = smoothstep(0.0, 0.019, rim);
		vec3 rock = mix(vec3(0.034, 0.043, 0.061), vec3(0.109, 0.126, 0.162), shade);
		vec2 slope = sign(offset) * corner * (1.0 - facet) * (11.0 - wet * 5.0);
		vec3 tilt = vec3(slope.x, 0.0, slope.y);
		tilt = UV.y > 0.5 ? tilt.zyx : tilt;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(tilt, 0.0)).xyz);
		ALBEDO = mix(vec3(0.012, 0.015, 0.022), rock * (0.61 + 0.49 * grit), joint);
		ROUGHNESS = mix(0.77, 0.27, wet);
		float moon = (0.34 + 0.56 * wet) * (0.39 + 0.41 * facet + 0.3 * grit);
		EMISSION = vec3(0.009, 0.021, 0.036) * moon;
	}
}
