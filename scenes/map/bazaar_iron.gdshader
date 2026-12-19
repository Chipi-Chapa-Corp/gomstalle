shader_type spatial;

uniform sampler2D patina : source_color, filter_linear_mipmap, repeat_enable;
varying float rim_distance;

void vertex() {
	rim_distance = abs(VERTEX.y) - VERTEX.y + abs(NORMAL.y);
	UV = (VERTEX.xz + VERTEX.y * vec2(0.7, -0.85)) * 0.84;
}

void fragment() {
	float flecks = texture(patina, UV).r;
	float rust = smoothstep(0.48, 0.66, flecks);
	float footprint = max(fwidth(rim_distance), 0.001);
	float rim = clamp((0.037 - rim_distance) / footprint + 0.5, 0.0, 1.0);
	rim *= min(0.037 / footprint, 1.0);
	vec3 steel = mix(vec3(0.13, 0.17, 0.22), vec3(0.20, 0.113, 0.079), rust);
	ALBEDO = mix(steel, vec3(0.59, 0.54, 0.43), rim) * (0.66 + flecks);
	METALLIC = mix(0.45, 0.17, rust);
	ROUGHNESS = 0.5 + 0.22 * rust - 0.18 * rim;
}
