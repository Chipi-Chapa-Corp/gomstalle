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
