shader_type spatial;

uniform vec4 dye : source_color;
uniform float bustle;
uniform float beat;
uniform vec3 sack_origin;
varying float pleat;

void vertex() {
	float drop = clamp((UV.y - 0.12) / 0.712, 0.0, 1.0);
	float width = (UV.x - 0.4) / mix(0.168, 0.344, drop);
	float arc = width * 10.0 + 0.32 * sin(beat - 3.0 * drop);
	pleat = cos(arc) * smoothstep(0.0, 0.23, drop);
	float sweep = bustle * drop * drop;
	float drift = sin(beat - 2.7 * drop);
	VERTEX.x += 0.093 * drift * sweep;
	VERTEX.y += bustle * bustle * drop * 0.69 + sweep * (0.08 * abs(width) + 0.065 * width * drift);
	VERTEX.z -= (0.009 + 0.032 * drop) * pleat + sweep * (1.0 + 0.075 * sin(beat + width - 3.0 * drop));
	if (sack_origin.y > 0.0) {
		float tuck = smoothstep(0.03, 0.31, drop);
		float trail = smoothstep(0.435, 0.62, drop) * (0.27 + 0.54 * bustle);
		VERTEX.y = mix(VERTEX.y, max(0.42 - 0.36 * drop, min(VERTEX.y, sack_origin.y + 0.128 - drop)), tuck);
		VERTEX.z = mix(VERTEX.z, max(VERTEX.z, sack_origin.z + 0.318 - trail), tuck);
	}
	NORMAL.x += sin(arc) * 0.55 * drop * sign(NORMAL.z);
	NORMAL = normalize(NORMAL);
}

void fragment() {
	float drop = clamp((UV.y - 0.12) / 0.712, 0.0, 1.0);
	float width = abs(UV.x - 0.4) / mix(0.168, 0.344, drop);
	float edge = min(0.35 * (1.0 - width), 1.0 - drop);
	float line = max(fwidth(edge), 0.001);
	float trim = 1.0 - smoothstep(0.007, 0.007 + line, abs(edge - 0.032));
	trim += 1.0 - smoothstep(0.003, 0.003 + line, abs(edge - 0.055));
	vec2 point = abs(vec2(UV.x - 0.4, (drop - 0.41) * 0.60));
	float diamond = point.x + point.y;
	float stitch = max(fwidth(diamond), 0.001);
	float crest = 1.0 - smoothstep(0.006, 0.006 + stitch, abs(diamond - 0.09));
	float star = diamond + min(point.x, point.y) * 1.25;
	crest += 1.0 - smoothstep(0.058, 0.058 + stitch, star);
	vec3 wool = dye.rgb * mix(0.32, 0.71, smoothstep(0.0, 0.48, drop));
	wool *= mix(0.18, 1.0, smoothstep(0.055, 0.065, edge));
	wool *= mix(0.13, 1.0, smoothstep(0.104, 0.104 + stitch, diamond));
	vec3 thread = vec3(0.91, 0.60, 0.18);
	ALBEDO = mix(wool, thread, clamp(crest + trim, 0.0, 1.0)) * (0.87 + pleat * 0.23);
	ROUGHNESS = 0.87;
	SPECULAR = 0.24;
}
