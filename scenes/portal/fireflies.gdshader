shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;

instance uniform float clock;
varying flat vec3 glow;
varying flat float side;
varying vec2 arc;

const vec3 SOUL = vec3(0.06, 0.81, 0.68);
const float SPRING = 1.86;
const float RADIUS = 1.335;
const float LENGTH = SPRING + RADIUS * PI * 0.5;

void vertex() {
	float index = float(INSTANCE_ID);
	side = 0.0;
	if (INSTANCE_ID < 4) {
		vec3 offset = vec3((2.0 * index - 1.0) * (RADIUS + 0.043 * sin(clock * 1.82)), -0.39, 0.5);
		vec2 size = vec2(1.48);
		float flicker = 0.94 + 0.09 * sin(clock * 7.7);
		glow = vec3(1.0, 0.42, 0.066) * flicker * smoothstep(0.83, 1.01, clock) * 0.42;
		if (INSTANCE_ID == 2) {
			offset = vec3(0.0, 1.375 + 0.043 * sin(clock * 2.8), 0.53);
			glow = SOUL * (0.32 * smoothstep(1.23, 1.62, clock) + 1.79 * exp(-6.0 * abs(clock - 1.62)));
			size = vec2(1.86, 2.24);
		} else if (INSTANCE_ID == 3) {
			offset = vec3(0.0, -1.72, 0.31);
			glow = SOUL * smoothstep(0.06, 0.55, clock) * (0.36 + 0.09 * sin(clock * 3.12));
			size = vec2(4.0, 0.6);
		}
		arc = vec2(0.0);
		VERTEX = (MODELVIEW_MATRIX * vec4(offset, 1.0)).xyz + VERTEX * vec3(size, 1.0);
	} else {
		side = mod(index, 2.0) * 2.0 - 1.0;
		float run = (floor((index - 4.0) * 0.5) + UV.x) * (LENGTH / 14.0);
		float bend = max(0.0, run - SPRING) / RADIUS;
		float distance = UV.y * 0.93 - 0.09;
		vec2 position = vec2(0.0, min(run, SPRING)) + vec2(side * cos(bend), sin(bend)) * (RADIUS + distance);
		VERTEX = (MODELVIEW_MATRIX * vec4(position.x, position.y - 1.94, 0.02, 1.0)).xyz;
		glow = SOUL;
		arc = vec2(run, distance);
	}
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	if (side == 0.0) {
		float radius = length(UV * 2.0 - 1.0);
		ALBEDO = glow * exp(-5.3 * radius);
		ALPHA = 1.0 - smoothstep(0.73, 1.0, radius);
	} else {
		float front = mix(-0.29, LENGTH + 0.43, smoothstep(0.24, 1.65, clock)) - arc.x;
		float phase = arc.x * 4.0 - clock * 3.5 + side;
		float wake = sin(phase + 2.63 * arc.y + 0.35 * sin(phase * 2.72));
		float ridge = arc.y - 0.32 - 0.089 * wake - 0.047 * sin(phase * 1.85);
		float flame = 0.55 + 0.34 * sin(phase * 0.95 - arc.y * 3.56);
		float trail = exp(-8.1 * abs(ridge)) + 0.91 * exp(-84.0 * abs(ridge));
		float bloom = 1.68 * exp(-5.0 * abs(front));
		ALBEDO = glow * (0.069 * exp(-3.33 * arc.y) + (0.27 * flame + bloom) * trail);
		float edge = smoothstep(-0.09, 0.05, arc.y) * (1.0 - smoothstep(0.48, 0.83, arc.y));
		ALPHA = edge * smoothstep(-0.46, 0.16, front) * smoothstep(0.0, 0.41, arc.x) * (1.0 - smoothstep(3.41, LENGTH, arc.x));
	}
}
