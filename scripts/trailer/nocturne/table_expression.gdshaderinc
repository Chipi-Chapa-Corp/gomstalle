instance uniform vec4 eyeline;
instance uniform vec4 brows;
instance uniform float smile;
instance uniform vec2 articulation;

float hero_expression(inout vec2 focus, vec3 rest, float clock, bool acting) {
	bool left = rest.x > 0.0;
	if (acting) {
		return left ? brows.y : brows.x;
	}
	focus -= eyeline.xy;
	float blink = left ? eyeline.w : eyeline.z;
	return mix(left ? brows.w : brows.z, 1.0, blink);
}

void portrait(vec3 rest, vec4 pigment, inout vec3 dye, inout vec3 light) {
	if (adventurer == 3 && articulation.x > 0.0 && rest.z > 0.28 && abs(rest.y - 1.28) < 0.1) {
		float open = articulation.x;
		vec2 lip = vec2(rest.x / (0.034 + 0.022 * open), (rest.y - 1.326 + 0.032 * open) / (0.008 + 0.049 * open));
		float edge = 1.0 - smoothstep(0.87, 1.13, length(lip));
		vec3 inside = mix(vec3(0.035, 0.003, 0.008), vec3(0.49, 0.056, 0.056), smoothstep(0.39, 0.77, -lip.y));
		inside = mix(inside, vec3(0.69, 0.49, 0.34), smoothstep(0.43, 0.58, lip.y - 0.22 * lip.x * lip.x) * smoothstep(0.45, 0.82, open));
		edge *= 1.0 - smoothstep(1.321, 1.332, rest.y);
		dye = mix(dye, inside, edge);
		light = mix(light, inside * 0.27, edge);
	}
	if (adventurer == 0 && abs(pigment.a - 0.75) < 0.08 && rest.z > 0.25 && abs(rest.x) < 0.09 && abs(rest.y - 1.32) < 0.055) {
		float open = articulation.x;
		float roundness = articulation.y;
		float lip = (rest.x - 0.003) / (0.055 + 0.013 * smile - 0.022 * roundness);
		float height = rest.y - 1.321 - (0.004 + 0.008 * smile) * lip * lip - 0.005 * lip;
		float bottom = 0.004 + open * 0.032;
		float top = 0.003 + open * 0.008;
		float arc = height / (height < 0.0 ? bottom : top);
		float radius = length(vec2(lip, arc));
		float edge = clamp(fwidth(radius), 0.03, 0.28);
		vec3 inside = mix(vec3(0.081, 0.009, 0.017), vec3(0.58, 0.078, 0.096), smoothstep(0.4, 0.95, -arc));
		float teeth = smoothstep(0.15, 0.38, arc - 0.31 * lip * lip) * smoothstep(0.19, 0.50, open);
		inside = mix(inside, vec3(0.95, 0.73, 0.55), teeth * (1.0 - roundness));
		float lipstick = 1.0 - smoothstep(0.89, 1.17, length(vec2(lip, height / (height < 0.0 ? bottom + 0.009 : top + 0.002))));
		vec3 tint = mix(dye, vec3(0.57, 0.069, 0.091), lipstick);
		dye = mix(inside, tint, smoothstep(1.0 - edge, 1.0 + edge, radius));
		light = dye * vec3(0.29, 0.21, 0.2);
	}
}
