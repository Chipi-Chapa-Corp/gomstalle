shader_type spatial;

uniform vec4 dye : source_color;
uniform float bustle;
uniform float beat;

void vertex() {
	float drop = clamp((UV.y - 0.12) / 0.712, 0.0, 1.0);
	float width = (UV.x - 0.4) / mix(0.168, 0.344, drop);
	float arc = width * 10.0 + 0.35 * sin(beat - 3.0 * drop);
	float fold = (0.008 + 0.027 * drop) * smoothstep(0.0, 0.23, drop);
	VERTEX.z -= fold * cos(arc) + bustle * drop * drop;
	VERTEX.y += bustle * bustle * drop * 0.54;
	NORMAL.x += sin(arc) * 0.55 * drop * sign(NORMAL.z);
	NORMAL = normalize(NORMAL);
}

void fragment() {
	float drop = clamp((UV.y - 0.12) / 0.712, 0.0, 1.0);
	float width = abs(UV.x - 0.4) / mix(0.168, 0.344, drop);
	float edge = min(0.35 * (1.0 - width), 1.0 - drop);
	float line = max(fwidth(edge), 0.001);
	float trim = 1.0 - smoothstep(0.007, 0.007 + line, abs(edge - 0.033));
	trim += 1.0 - smoothstep(0.003, 0.003 + line, abs(edge - 0.060));
	float diamond = abs(abs(UV.x - 0.4) + abs(drop - 0.4) * 0.61 - 0.091);
	float crest = 1.0 - smoothstep(0.008, 0.008 + fwidth(diamond), diamond);
	float jewel = abs(UV.x - 0.4) + abs(drop - 0.4) * 0.54;
	crest += 1.0 - smoothstep(0.031, 0.031 + fwidth(jewel), jewel);
	vec3 wool = dye.rgb * mix(0.35, 0.93, smoothstep(0.0, 0.5, drop));
	wool *= mix(0.27, 1.0, smoothstep(0.055, 0.07, edge));
	vec3 thread = mix(dye.rgb * 0.30, vec3(0.86, 0.50, 0.15), 0.86);
	ALBEDO = mix(wool, thread, clamp(crest + trim, 0.0, 1.0));
	ROUGHNESS = 0.87;
	SPECULAR = 0.24;
}
