#include "res://scenes/player/curses/spell.gdshaderinc"

uniform vec3 path[41];

vec3 trace(float time) {
	float slot = clamp(time * 60.0, 0.0, min(39.0, round(age * 60.0)));
	int index = int(slot);
	return mix(path[index], path[index + 1], fract(slot));
}
