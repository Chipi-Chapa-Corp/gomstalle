const int MOSS_ROGUE = 1;
const int DAWN_KNIGHT = 2;
const int BEAR_BARBARIAN = 3;
const int SUN_ALCHEMIST = 4;
const int STORM_BARD = 5;

float close_lids(float time) {
	return smoothstep(0.0, 0.094, time) * (1.0 - smoothstep(0.114, 0.262, time));
}

float hero_expression(inout vec2 focus, vec3 rest, float clock, bool acting) {
	float time = mod(clock, 13.74);
	float blink = close_lids(time - 2.32) + close_lids(time - 6.11)
		+ close_lids(time - 10.68) + close_lids(time - 11.05);
	float left = smoothstep(1.52, 1.63, time) - smoothstep(2.42, 2.55, time);
	float right = smoothstep(5.9, 6.03, time) - smoothstep(7.7, 7.84, time);
	float arch = smoothstep(1.45, 1.78, time) - smoothstep(2.07, 2.53, time);
	float wary = smoothstep(5.82, 6.32, time) - smoothstep(7.22, 8.07, time);
	float side = step(0.0, rest.x);
	float response = 0.61 * wary + 0.14 * blink;
	float squint = 0.22 * wary;
	float startled = -0.13;
	vec2 glance = vec2(0.32 * left - 0.36 * right, -0.14 * left + 0.1 * right);
	if (adventurer == MOSS_ROGUE) {
		response += arch * (0.73 - side);
		squint += 0.52 * arch * side;
		glance.x *= 1.6;
		startled = -0.35;
	} else if (adventurer == DAWN_KNIGHT) {
		response = 0.61 * arch - 0.44 * wary - 0.34 * blink;
		squint = 0.54 * wary - 0.26 * arch;
		glance.x *= 2.3;
		startled = -0.52;
	} else if (adventurer == BEAR_BARBARIAN) {
		response -= arch * (0.62 - side);
		squint += 0.17 * arch;
		startled = 0.24;
	} else if (adventurer == SUN_ALCHEMIST) {
		response += 0.83 * arch;
		glance.y -= 0.08 * left;
		startled = -0.39;
	} else if (adventurer == STORM_BARD) {
		float wink = smoothstep(1.62, 1.81, time) - smoothstep(2.04, 2.23, time);
		blink = max(blink, wink * side * (1.0 - alert));
		response -= 0.36 * arch;
		squint -= 0.16 * arch;
	} else {
		response -= 0.45 * arch * step(1.38, rest.y) * side;
	}
	if (acting) {
		return mix(response, 1.0, alert);
	}
	focus = (focus + glance * (1.0 - alert)) * (1.0 + 0.14 * alert);
	focus.y = mix(focus.y, -0.45, blink);
	return mix(mix(squint, startled, alert) + 0.21 * crouch_weight, 1.0, blink);
}
