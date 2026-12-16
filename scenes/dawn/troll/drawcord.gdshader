shader_type spatial;
render_mode cull_disabled;

uniform mat4 bag;
uniform vec3 seat;
uniform vec3 fall;
uniform vec3 drop;
uniform float pull;
uniform float spread;
uniform float tension;
varying float gauge;

void vertex() {
	float mount = CUSTOM1.w;
	float ease = mount < 0.0 ? pull : spread;
	vec3 center = mix(VERTEX, CUSTOM0.xyz, ease);
	vec3 riding = (bag * vec4(center, 1.0)).xyz;
	vec3 squeeze = vec3(-0.036 * center.x, -0.011, -0.038 * center.z);
	vec3 tied = mix(riding, center + seat + squeeze * tension, max(0.0, mount) * (1.0 - spread));
	tied = mix(tied, center + fall, max(0.0, -mount));
	gauge = CUSTOM0.w;
	vec3 radial = mix(NORMAL, CUSTOM1.xyz, ease);
	NORMAL = normalize(mix(radial, mat3(bag) * radial, 1.0 - abs(mount) + max(mount, 0.0) * spread));
	UV.y = mix(UV.y, UV2.x, ease) * (1.0 + min(UV2.y, 0.0) * spread * 0.67);
	tied += drop * max(0.0, UV2.y);
	float strand = 0.5 - 0.5 * cos(3.0 * UV.x - 4.9 * UV.y);
	VERTEX = tied + NORMAL * gauge * (1.0 - 0.13 * strand * strand * COLOR.a);
}

void fragment() {
	vec3 fiber = COLOR.rgb;
	bool metal = COLOR.a < 0.25;
	float twist = UV.x - 1.63 * UV.y;
	float phase = 3.0 * twist + 0.097 * sin(5.0 * twist + UV.y);
	float detail = 1.0 - smoothstep(0.65, 3.5, fwidth(phase));
	float crest = 0.5 + 0.5 * cos(phase);
	float groove = (1.0 - smoothstep(0.0, 0.24, crest)) * detail;
	float thread = sin(phase * 6.0 + 2.3 * sin(UV.y * 1.6) + sin(3.0 * UV.x)) * (1.0 - smoothstep(0.08, 0.66, fwidth(phase)));
	float wear = sin(2.0 * twist + sin(UV.y)) * sin(0.84 * UV.y) * detail;
	float height = gauge * (0.2 * sqrt(crest) * detail + 0.013 * thread);
	if (gauge == 0.0) {
		vec2 grid = vec2(UV.x * 148.0, UV.y * 10.0 - 4.7 * max(0.0, UV.y - 8.0));
		float tooth = sin(grid.x + 0.23 * sin(grid.y)) * sin(grid.y) * (1.0 - smoothstep(0.85, 4.3, length(fwidth(grid))));
		float line = min(abs(UV.y - 8.67), abs(UV.y - 14.35));
		vec2 stitch = vec2(fract(UV.x * 70.0 / TAU) - 0.5, line);
		float thread_line = length(stitch * vec2(2.84, 5.2));
		float seam = 1.0 - smoothstep(0.69, 1.0, thread_line);
		fiber *= 0.96 + 0.18 * tooth + 0.06 * sin(grid.x * 0.37 + sin(grid.y * 0.44));
		fiber *= 1.0 - 0.43 * (1.0 - smoothstep(0.12, 0.61, line));
		fiber = mix(fiber, vec3(0.74, 0.45, 0.21), seam);
		height = 0.00094 * tooth + 0.0017 * seam;
		crest = 0.5;
		thread = 0.0;
		groove = 0.0;
		wear = 0.0;
	}
	vec3 face = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)) + NORMAL * 0.000000001);
	face *= sign(dot(face, NORMAL));
	vec3 normal = normalize(mix(NORMAL, face, 0.28));
	vec3 across = dFdx(VERTEX);
	vec3 along = dFdy(VERTEX);
	vec3 relief = cross(dFdx(height) * along - dFdy(height) * across, normal) / dot(cross(across, along), normal);
	NORMAL = metal ? normal : normalize(normal - relief * inversesqrt(1.0 + dot(relief, relief)));
	ALBEDO = metal ? fiber : fiber * (0.88 + 0.13 * crest * detail - 0.34 * groove + 0.1 * thread + 0.12 * wear);
	METALLIC = metal ? 0.64 : 0.0;
	ROUGHNESS = metal ? 0.34 : 0.83;
	RIM = 0.16;
	RIM_TINT = 0.66;
}
