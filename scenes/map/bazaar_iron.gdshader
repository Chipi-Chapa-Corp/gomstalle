shader_type spatial;

uniform sampler2D patina : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float cellar_y;

varying float rim_distance;
varying vec4 plate;
varying flat float first_riser;

void vertex() {
	rim_distance = abs(VERTEX.y) - VERTEX.y + abs(NORMAL.y);
	plate = vec4(VERTEX.xy, abs(VERTEX.xy) * step(0.99, abs(NORMAL.z)));
	first_riser = step(MODEL_MATRIX[3].y - abs(VERTEX.y), cellar_y);
	UV = (VERTEX.xz + VERTEX.y * vec2(0.7, -0.85)) * 0.62 + MODEL_MATRIX[3].xz * 0.19;
}

void fragment() {
	float flecks = texture(patina, UV).r;
	float rust = smoothstep(0.47, 0.61, flecks);
	float footprint = max(fwidth(rim_distance), 0.001);
	float rim_width = mix(0.037, 0.048, first_riser);
	float rim = clamp((rim_width - rim_distance) / footprint + 0.5, 0.0, 1.0);
	rim *= min(rim_width / footprint, 1.0);
	vec3 steel = mix(vec3(0.086, 0.116, 0.159), vec3(0.15, 0.073, 0.041), rust);
	vec3 normal_map = texture(relief, UV).rgb;
	vec2 pixel = max(fwidth(plate.xy), vec2(0.001));
	if (plate.z > 0.38 && plate.w > 0.1) {
		vec2 edge = plate.zw - abs(plate.xy);
		vec2 offset = vec2((edge.x - 0.11) * -sign(plate.x), plate.y - mix(0.022, 0.075, first_riser));
		float distance_to_pin = length(offset);
		float half_pixel = 0.5 * max(pixel.x, pixel.y);
		float outer = 1.0 - smoothstep(0.044 - half_pixel, 0.044 + half_pixel, distance_to_pin);
		float bolt = 1.0 - smoothstep(0.027 - half_pixel, 0.027 + half_pixel, distance_to_pin);
		float panel = smoothstep(0.047, 0.047 + pixel.x, edge.x) * smoothstep(0.052, 0.052 + pixel.y, edge.y);
		float seam = 1.0 - smoothstep(0.006, 0.006 + pixel.x, abs(edge.x - 0.185));
		steel *= 0.61 + 0.39 * panel - 0.38 * seam - 0.4 * outer;
		steel = mix(steel, vec3(0.31, 0.24, 0.17), bolt);
		normal_map.xy += 9.0 * offset * bolt;
	}
	vec3 worn_edge = mix(vec3(0.49, 0.43, 0.32), vec3(0.85, 0.73, 0.53), first_riser);
	ALBEDO = mix(steel, worn_edge, rim) * (0.53 + flecks);
	NORMAL_MAP = normal_map;
	NORMAL_MAP_DEPTH = 0.76;
	METALLIC = mix(0.52, 0.19, rust);
	ROUGHNESS = 0.63 + 0.16 * rust - 0.22 * rim;
}
