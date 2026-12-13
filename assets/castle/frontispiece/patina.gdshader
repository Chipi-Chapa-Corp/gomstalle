shader_type spatial;

uniform sampler2D wash : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (UV.y > 4.0) {
		float flutter = sin(TIME * 6.5 + world.x * 17.0) + 0.6 * sin(TIME * 12.0 + world.z * 12.0);
		VERTEX.x += (UV.y - 4.0) * flutter * 0.005;
	}
}

void fragment() {
	vec2 surface = world.xy + world.z * vec2(0.52, -0.83);
	float veins = texture(wash, surface * vec2(0.45, 2.4)).r - 0.5;
	float grain = texture(wash, surface * vec2(1.7, 9.0)).r - 0.5;
	float patina = 0.57 * veins + 0.31 * grain;
	float gilding = UV.x;
	float luminous = smoothstep(0.16, 0.8, UV.y);
	vec3 dye = COLOR.rgb * (1.0 + patina * vec3(1.25, 1.0, 0.63));
	float horizon = dot(reflect(-VIEW, NORMAL), VIEW_MATRIX[1].xyz) + patina * 0.38;
	float sheen = smoothstep(-0.2, 0.4, horizon) + 1.3 * exp(-abs(horizon - 0.3) * 11.0);
	ALBEDO = dye * (1.0 - luminous) * (1.0 + gilding * (sheen - 0.6));
	ROUGHNESS = 0.82 - gilding * 0.52 + patina * 0.25;
	METALLIC = gilding * 0.52;
	float radiance = UV.y;
	if (radiance > 3.9) {
		radiance *= 1.15 + 0.08 * sin(world.x * 27.0 + TIME * 8.0) + 0.06 * sin(TIME * 13.0);
	}
	EMISSION = dye * (0.008 + gilding * sheen * 0.07 + radiance);
}
