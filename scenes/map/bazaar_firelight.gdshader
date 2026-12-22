shader_type spatial;

uniform bool lantern;
uniform sampler2D coals : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float height = local_position.y;
	float heat;
	if (lantern) {
		float seam = abs(fract(8.0 * UV.x + 0.5) - 0.5);
		float edge = min(0.103 - abs(height), 0.10 * (seam - 0.047));
		float glass = smoothstep(-0.002, 0.004 + fwidth(edge), edge);
		heat = (0.97 + 0.05 * sin(TIME * 4.0)) * (1.0 - 20.0 * height * height);
		ALBEDO = mix(vec3(0.038, 0.022, 0.017), vec3(0.75, 0.37, 0.10), glass);
		EMISSION = heat * glass * vec3(3.2, 1.65, 0.46);
		ROUGHNESS = 0.38;
	} else {
		vec2 ember_uv = (local_position.xz + height * vec2(0.73, -0.51)) * 1.35;
		float ash = texture(coals, ember_uv).b;
		vec2 slope = texture(relief, ember_uv).rg - 0.5;
		float crack = smoothstep(0.06, 0.31, length(slope));
		float pulse = 0.92 + 0.08 * sin(TIME * 2.3 + ash * 45.0);
		heat = smoothstep(-0.105, 0.01, height) * pulse * (0.045 + 0.78 * crack + 0.78 * (1.0 - smoothstep(0.05, 0.14, ash)));
		ALBEDO = vec3(0.15, 0.095, 0.075) * ash;
		EMISSION = heat * vec3(2.3, 0.11, 0.01) + heat * heat * vec3(2.6, 1.0, 0.095);
		ROUGHNESS = 0.91;
	}
}
