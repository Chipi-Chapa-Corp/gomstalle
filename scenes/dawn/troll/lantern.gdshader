shader_type spatial;

uniform float heat;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

float grain(vec3 point) {
	vec3 waves = sin(point + 1.6 * sin(point.zxy * 1.7 + 4.2 * point.yzx));
	return dot(waves, vec3(0.16, 0.13, 0.19)) + 0.5;
}

void fragment() {
	float stain = grain(local * 17.0);
	float wear = grain(local * 63.0 + 2.0 * stain);
	vec3 fire = vec3(1.15, 0.308, 0.028) * heat;
	if (COLOR.a > 0.9) {
		vec2 pane = vec2(min(abs(local.x), abs(local.z)), local.y + 0.61);
		vec2 spread = pane / vec2(0.15, 0.19);
		float light = 1.0 - smoothstep(0.07, 1.28, length(spread) + 0.22 * (stain - 0.5));
		float etching = 1.0;
		if (abs(local.x) > abs(local.z)) {
			float edge = max(pane.x, abs(pane.y) - 0.105);
			edge = min(edge, max(abs(pane.y - 0.86 * pane.x - 0.021), pane.x - 0.05));
			edge = min(edge, max(abs(pane.y - 0.86 * pane.x + 0.043), pane.x - 0.072));
			etching = mix(0.21, 1.0, smoothstep(0.002, 0.01, edge));
		}
		ALBEDO = vec3(0.039, 0.014, 0.002);
		EMISSION = fire * mix(vec3(0.38, 0.2, 0.1), vec3(1.24, 1.69, 2.3), light) * (0.87 + 0.23 * wear) * etching;
		ROUGHNESS = 0.36;
	} else {
		vec3 bronze = COLOR.rgb * (0.66 + 0.7 * stain + 0.51 * wear);
		float pin = abs(local.z);
		float collar = smoothstep(0.442, 0.455, pin) - smoothstep(0.496, 0.508, pin);
		bronze *= 1.0 - 0.68 * collar - 0.53 * smoothstep(0.532, 0.54, pin);
		vec3 patina = vec3(0.047, 0.086, 0.063) * smoothstep(0.53, 0.82, stain);
		float vent = 0.0;
		if (abs(local.y + 0.293) < 0.021 && length(local.xz) < 0.2) {
			vent = smoothstep(0.48, 0.85, cos(atan(local.z, local.x) * 16.0));
			vent *= 1.0 - smoothstep(0.012, 0.021, abs(local.y + 0.293));
		}
		ALBEDO = bronze + patina;
		EMISSION = bronze * vec3(0.23, 0.16, 0.12) + fire * vent * 0.51;
		ROUGHNESS = 0.39 + 0.32 * wear;
		METALLIC = 0.53;
	}
	SPECULAR = 0.27;
}
