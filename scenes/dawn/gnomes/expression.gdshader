shader_type spatial;

uniform int identity;
uniform vec4 gaze;
uniform vec3 mood;
varying vec3 point;

void vertex() {
	point = VERTEX;
}

float ink(float edge, float smoothing) {
	return 1.0 - smoothstep(-smoothing, smoothing, edge);
}

#include "zoom.gdshaderinc"
#include "style.gdshaderinc"
void fragment() {
	fade_near_camera(INV_VIEW_MATRIX[3].xyz, FRAGCOORD.xy);
	vec3 dye = COLOR.rgb;
	float shine = 0.0;
	vec2 face = point.xy;
	float aa = max(0.035, length(fwidth(face)) * 0.5);
	if (point.z > 3.0) {
		bool elder = identity == 0;
		bool tracker = identity == 1;
		bool scout = identity == 2;
		bool logger = identity == 3;
		bool witch = identity == 4;
		float side = sign(face.x);
		vec3 dark = vec3(0.11, 0.045, 0.066);
		float span = elder ? 5.65 : tracker ? 5.22 : scout ? 5.83 : logger ? 6.01 : 5.72;
		vec2 eye = vec2(abs(face.x) - span, face.y - (tracker ? 0.72 : logger ? 1.06 : 1.38));
		float width = elder ? 2.62 : tracker ? 2.54 : scout ? 3.34 : logger ? 2.93 : 3.57;
		float aperture = elder ? 1.04 : tracker ? 1.55 : scout ? 1.72 : logger ? 1.32 : 1.39;
		float angle = elder ? 0.05 : tracker ? -0.13 : scout ? 0.39 : logger ? -0.12 : 0.58;
		float along = eye.x / width;
		float tilt = (angle + 0.23 * gaze.w - 0.39 * mood.x) * along + 0.08 * side;
		float arch = pow(max(0.0, 1.0 - along * along), scout || witch ? 0.72 : 0.56);
		float peak = elder ? min(1.0 + 0.12 * along, arch * 1.28) : arch * (1.0 + 0.14 * along);
		float low = -arch * (aperture + 0.17 * mood.x - 0.39 * mood.y - (logger ? 0.26 : 0.0));
		float high = peak * aperture * (1.0 + 0.53 * mood.x - 0.32 * gaze.w);
		float upper = eye.y - tilt - mix(low, high, gaze.z);
		float lower = low + tilt - eye.y;
		float edge = abs(eye.x) - width;
		float opening = ink(max(edge, max(upper, lower)), aa);
		float size = elder ? 1.06 : tracker ? 1.51 : scout ? 1.72 : logger ? 1.47 : 1.54;
		vec2 pupil = (vec2(eye.x * side, eye.y) - gaze.xy + vec2(side * 0.25, 0.06)) / size;
		float radius = length(pupil * vec2(1.08, 0.91));
		vec3 hue = elder ? vec3(0.38, 0.69, 0.78) : tracker ? vec3(0.97, 0.61, 0.26) : scout ? vec3(0.28, 0.76, 0.55)
			: logger ? vec3(0.79, 0.56, 0.34) : vec3(0.83, 0.54, 0.92);
		float iris = ink(radius - 1.0, aa / size);
		float jewel = smoothstep(0.48, 0.69, radius) * ink(radius - 0.86, 0.17) * smoothstep(-0.25, 0.58, -pupil.y);
		vec3 sclera = mix(elder ? vec3(0.86, 0.79, 0.7) : vec3(0.96, 0.89, 0.79), vec3(0.54, 0.4, 0.37), smoothstep(-1.08, 0.12, upper));
		vec3 eye_paint = mix(sclera, mix(dark, hue, jewel), iris);
		float spark = ink(length(pupil - vec2(-0.31, 0.28)) - 0.17, aa / size);
		spark *= min(1.0, 0.17 * size / aa);
		eye_paint = mix(eye_paint, vec3(1.0, 0.97, 0.91), spark);
		shine = opening * (0.34 * spark + 0.024 * jewel);
		float weight = scout || witch ? 0.18 : 0.08;
		float lash = ink(max(abs(upper - 0.12) - (0.13 + weight * arch + 0.074 * along), edge), aa);
		float lid = ink(max(abs(lower - 0.08) - 0.114, edge), aa);
		float crease = ink(max(abs(upper - 0.79) - 0.11, edge + 0.48), aa + 0.04);
		dye *= 1.0 - 0.26 * crease;
		dye = mix(dye, eye_paint, opening);
		dye = mix(dye, dark, max(lash, lid * 0.72));
		if ((scout || witch) && eye.x > 0.0) {
			float wing = ink(max(abs(eye.y - tilt - 0.27 - 0.54 * edge) - 0.26 + 0.16 * edge, abs(edge - 0.48) - 0.91), aa);
			dye = mix(dye, dark, wing);
		}
		if (elder) {
			float hood = (1.0 - smoothstep(0.0, 1.6, upper)) * step(0.0, upper) * ink(edge - 0.4, aa + 0.3);
			dye *= 1.0 - 0.24 * hood;
			vec2 corner = vec2(abs(face.x) - span - width - 0.25, face.y - 1.38);
			float feet = 0.0;
			for (int line = 0; line < 3; line++) {
				float turn = -0.42 + 0.4 * float(line);
				vec2 axis = vec2(cos(turn), sin(turn));
				float reach = dot(corner, axis);
				float across = abs(dot(corner, vec2(-axis.y, axis.x)) - 0.04 * reach * reach);
				feet = max(feet, ink(max(across - 0.055, abs(reach - 1.05) - 0.85), aa + 0.03) * (1.0 - 0.5 * smoothstep(0.6, 1.9, reach)));
			}
			float forehead = 0.0;
			for (int line = 0; line < 2; line++) {
				float height = 6.45 + 0.85 * float(line) + 0.02 * face.x * face.x + 0.12 * sin(face.x * 0.9 + float(line));
				forehead = max(forehead, ink(abs(face.y - height) - 0.06, aa + 0.05) * (1.0 - smoothstep(2.5, 5.6, abs(face.x))));
			}
			dye *= 1.0 - 0.3 * feet - 0.22 * forehead;
		}
		if (elder || logger) {
			float wrinkle = ink(max(abs(eye.y + (elder ? 1.62 : 1.93) - 0.094 * eye.x * eye.x - 0.085 * eye.x) - 0.128, abs(eye.x - 0.52) - 2.34), aa);
			dye *= 1.0 - (elder ? 0.17 : 0.34) * wrinkle;
		}
		if (scout || tracker) {
			vec2 spots = vec2(abs(face.x) - 7.62, face.y + 2.92 + side * 0.28);
			float cluster = min(length(spots), min(length(spots - vec2(1.58, 0.24)), length(spots - vec2(0.88, -0.87))));
			dye *= 1.0 - 0.38 * ink(cluster - 0.21, aa);
		}
		if (witch) {
			dye = mix(dye, dark, ink(length(face - vec2(7.19, -3.84)) - 0.36, aa));
		}
		float corners = (tracker ? 3.03 : witch ? 3.59 : 3.13) + 0.72 * mood.y;
		float lip = face.x / corners;
		float volume = max(0.0, 1.0 - lip * lip);
		float slant = tracker ? 0.42 : scout ? -0.29 : witch ? 0.47 : 0.06;
		float smile = mood.y * (0.77 + 0.86 * mood.y);
		float curve = lip * lip * (0.07 + smile - 1.05 * mood.x) + slant * lip - 0.29 * gaze.w;
		float mouth = face.y + (scout ? 7.05 : tracker ? 7.22 : 7.82) - curve;
		float gap = 0.1 + 0.86 * mood.x + (tracker ? 0.54 : 0.32) * mood.y * mood.y + 0.32 * mood.z;
		float bow = 0.22 * smoothstep(0.0, 0.29, abs(lip)) * (1.0 - smoothstep(0.29, 0.64, abs(lip)));
		float fullness = scout || witch ? 0.53 + bow * 0.58 : 0.36;
		vec3 rouge = witch ? vec3(0.59, 0.13, 0.23) : vec3(0.66, 0.22, 0.18);
		float surround = ink(max(abs(mouth + 0.14 - bow * 0.57) - (gap + fullness) * volume, abs(face.x) - corners), aa + 0.08);
		dye = mix(dye, rouge, 0.66 * surround);
		float part = ink(max(abs(mouth) - gap * volume - 0.063, abs(face.x) - corners), aa);
		dye = mix(dye, vec3(0.25, 0.073, 0.078), part);
		if (tracker) {
			float teeth = max(abs(face.x + 0.27) - 1.36, abs(mouth - gap * volume + 0.16) - 0.23);
			dye = mix(dye, vec3(1.0, 0.93, 0.78), part * ink(teeth, aa));
		}
	}
	ALBEDO = restyle(pow(dye, vec3(2.2)));
	ROUGHNESS = 0.81;
	SPECULAR = 0.14;
	EMISSION = vec3(0.94, 0.93, 0.89) * shine;
}
