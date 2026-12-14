shader_type canvas_item;

uniform float fraction;
uniform float divisions = 1.0;
uniform vec4 tint : source_color;

void fragment() {
	vec2 point = abs(UV - 0.5) * 2.0;
	float edge = max(point.y, point.x * 12.0 - 11.0 + point.y * 0.72);
	float along = (UV.x - 0.024) / 0.952;
	float seam = abs(fract(along * divisions + 0.5) - 0.5) / divisions;
	float light = 1.02 - 0.72 * UV.y + 0.35 * (1.0 - smoothstep(0.39, 0.52, UV.y));
	vec3 enamel = vec3(0.17, 0.21, 0.28) * light;
	vec3 glass = tint.rgb * light + vec3(0.21) * (1.0 - smoothstep(0.26, 0.45, UV.y));
	glass += 0.33 * smoothstep(fraction - 0.018, fraction, along);
	vec3 fill = mix(enamel, glass, step(along, fraction));
	float inner = max(edge, 0.78 - seam * 24.0);
	vec3 base = mix(fill, vec3(0.024, 0.031, 0.06), smoothstep(0.43, 0.56, inner));
	vec3 bronze = mix(vec3(0.53, 0.41, 0.28), vec3(0.94, 0.78, 0.48), UV.y);
	base = mix(base, bronze, smoothstep(0.59, 0.69, edge));
	base = mix(base, vec3(0.02), smoothstep(0.79, 0.92, edge));
	COLOR = vec4(base, 1.0 - smoothstep(0.92, 1.0, edge));
}
