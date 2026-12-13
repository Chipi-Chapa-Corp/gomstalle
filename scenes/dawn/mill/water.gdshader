shader_type spatial;
render_mode cull_disabled, depth_draw_always;

uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 impact;

varying vec3 local;
varying vec3 span;
varying float spray;
varying float jet;
varying float surge;

#include "res://scenes/dawn/cutaway.gdshaderinc"

void vertex() {
	spray = float(COLOR.r > 0.1 && COLOR.r < 0.5);
	jet = float(COLOR.r > 0.5 && COLOR.r < 0.8);
	surge = 1.0;
	float heading = (COLOR.b - 0.5) * TAU;
	span = vec3(cos(heading), 0.0, sin(heading));
	if (spray > 0.5) {
		float age = fract(TIME / COLOR.b + COLOR.g);
		float t = COLOR.b * age;
		float speed = (COLOR.a - 0.5) / 0.18;
		VERTEX.xz += UV * t;
		VERTEX.y += (speed - 4.905 * t) * t;
		vec3 velocity = vec3(UV.x, speed - 9.81 * t, UV.y);
		VERTEX += velocity * dot(velocity, NORMAL) * 0.00095;
		surge = smoothstep(0.0, 0.09, age) * (1.0 - smoothstep(0.87, 1.0, age));
	} else if (jet > 0.5) {
		vec2 trail = vec2(COLOR.g, UV.y - TIME);
		float pulse = textureLod(ripples, trail * vec2(0.78, 0.29), 1.0).r;
		float split = textureLod(ripples, trail * vec2(1.37, 0.73), 1.0).r;
		float bead = sin((trail.y + 0.085 * COLOR.g) * 11.4);
		float stretch = smoothstep(0.0, 0.58, COLOR.a);
		surge = mix(0.92, smoothstep(0.29, 0.69, pulse * 0.57 + split * 0.43 + bead * 0.16), stretch);
		VERTEX += NORMAL * COLOR.b * 0.1 * (surge * 1.36 - 1.0);
		VERTEX.xz += (vec2(pulse, split) - 0.5) * stretch * vec2(0.12, 0.14);
		span = vec3(1.0, 0.0, 0.0);
	} else {
		vec2 uv = vec2(UV.x, UV.y - TIME);
		float wave = textureLod(ripples, uv * vec2(0.31, 0.16), 1.0).r - 0.5;
		float eddy = textureLod(ripples, uv * vec2(0.73, 0.52), 1.0).r - 0.5;
		float plunge = COLOR.r * smoothstep(0.0, 0.42, VERTEX.z);
		float chop = COLOR.g * (1.0 - COLOR.r);
		float bank = smoothstep(0.73, 1.0, COLOR.a) * (1.0 - COLOR.r);
		VERTEX += NORMAL * (wave + eddy * 0.55) * (0.038 + plunge * 0.11 + chop * 0.16) * (1.0 - bank);
		VERTEX.x += (wave * 0.17 + eddy * 0.19) * sign(UV.x) * COLOR.a * plunge * (1.0 - smoothstep(0.89, 1.58, VERTEX.y));
	}
	local = VERTEX;
}

float distance_to_bed(vec2 uv, mat4 inverse_projection) {
	float depth = textureLod(scene_depth, uv, 0.0).r;
	vec4 point = inverse_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return -point.z / point.w;
}

vec3 surface_reflection(vec3 point, vec3 ray, mat4 projection, mat4 inverse_projection) {
	vec3 sky = vec3(0.038, 0.098, 0.146);
	float reach = 0.16;
	float previous = 0.0;
	float clearance = 0.0;
	for (int step = 0; step < 10; step++) {
		vec3 sample_point = point + ray * reach;
		vec4 clip = projection * vec4(sample_point, 1.0);
		vec2 uv = clip.xy / max(0.01, clip.w) * 0.5 + 0.5;
		float border = max(abs(uv.x - 0.5), abs(uv.y - 0.5));
		if (clip.w < 0.01 || border > 0.5) {
			break;
		}
		float gap = -sample_point.z - distance_to_bed(uv, inverse_projection);
		if (gap > 0.0) {
			float contact = mix(previous, reach, clearance / (clearance + gap));
			clip = projection * vec4(point + ray * contact, 1.0);
			uv = clip.xy / clip.w * 0.5 + 0.5;
			float error = abs(clip.w - distance_to_bed(uv, inverse_projection));
			float confidence = 1.0 - smoothstep(0.08, 0.4 + reach * 0.19, error);
			confidence *= (1.0 - smoothstep(0.39, 0.5, border)) * (1.0 - smoothstep(3.1, 5.2, reach));
			vec3 sample_color = textureLod(scene, uv, 0.0).rgb;
			sample_color /= 1.0 + 0.19 * max(max(sample_color.r, sample_color.g), sample_color.b);
			return mix(sky, sample_color, confidence);
		}
		previous = reach;
		clearance = -gap;
		reach = reach * 1.29 + 0.105;
	}
	return sky;
}

void fragment() {
	clear_sight(VERTEX, VIEW_MATRIX, FRAGCOORD.xy);
	float fall = max(COLOR.r, jet) * smoothstep(0.13, 0.49, local.y);
	float along = UV.y - TIME + jet * COLOR.g;
	vec2 flow = vec2(UV.x + jet * (local.z - impact.z) * 0.78, along);
	float swell = texture(ripples, flow * vec2(0.124, 0.12)).r - 0.5;
	flow.x += 0.085 * swell + 0.023 * sin(along * 5.1 + UV.x * 4.1);
	float curl = texture(ripples, flow * vec2(0.31, 0.19) + swell * 0.12).r - 0.5;
	vec2 grain = flow + vec2(curl, swell) * 0.054;
	float ribbon = texture(ripples, grain * vec2(3.47, 0.26) + TIME * vec2(0.0, 0.036)).r;
	float exposed = (1.0 - smoothstep(1.18, 1.72, local.y)) + smoothstep(2.42, 2.91, local.y);
	float fringe = fall * exposed * (1.0 - jet) * smoothstep(0.01, 0.25, local.z);
	float tears = COLOR.a + 0.38 * curl + 0.25 * (ribbon - 0.5);
	float opacity = 1.0 - smoothstep(0.63, 1.0, tears) * fringe;
	opacity *= mix(1.0, smoothstep(0.05, 0.52, surge), jet + spray);
	float rim = abs(dot(NORMAL, VIEW));
	opacity *= 1.0 - jet * (0.44 * smoothstep(0.35, 0.7, ribbon) + 0.45 * (1.0 - smoothstep(0.05, 0.43, rim)));
	if (opacity < 0.06) {
		discard;
	}
	float wave = texture(ripples, grain * vec2(0.24, 0.46)).r - 0.5;
	float wind = texture(ripples, grain * vec2(0.45, 0.84) + TIME * vec2(0.023, 0.16)).r - 0.5;
	float froth = texture(ripples, grain * vec2(1.63, 1.38)).r;
	float pearls = texture(ripples, grain * vec2(3.2, 2.67)).r;
	float thread = texture(ripples, grain * vec2(1.12, 0.13)).r;
	vec2 plunge = local.xz - impact.xz;
	float radius = length(plunge) + 0.17 * curl;
	float splash = (1.0 - smoothstep(0.24, 0.88, radius)) * (1.0 - fall);
	float pulse = sin(radius * 29.0 - TIME * 11.8) * (1.0 - smoothstep(0.2, 1.78, radius));
	vec3 rippling = vec3(plunge.x, 0.0, plunge.y) * pulse * (1.0 - fall) * 0.18;
	vec3 lateral = mat3(VIEW_MATRIX) * span;
	vec3 downstream = cross(lateral, NORMAL);
	vec2 slope = vec2(curl * 0.26 + wind * 0.09, swell * 0.17 + wave * 0.29 + wind * 0.15);
	slope += vec2(thread - 0.5, wave) * fall * 0.57;
	vec3 normal = normalize(NORMAL + (lateral * slope.x + downstream * slope.y) * (1.0 + splash) + mat3(VIEW_MATRIX) * rippling);
	float depth = max(0.0, distance_to_bed(SCREEN_UV, INV_PROJECTION_MATRIX) + VERTEX.z);
	vec2 bend = (normal.xy - NORMAL.xy * 0.89) * min(depth, 0.26) * 0.87;
	vec2 uv = SCREEN_UV + bend / max(0.4, -VERTEX.z) * vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]);
	float behind = distance_to_bed(uv, INV_PROJECTION_MATRIX) + VERTEX.z;
	uv = mix(SCREEN_UV, uv, smoothstep(0.0, 0.022, behind));
	vec3 bed = texture(scene, uv).rgb;
	float distance = mix(min(depth, 0.42), 0.09 + 0.055 * thread, fall);
	float coverage = 1.0 - exp(-distance * 15.0);
	float contact = (1.0 - smoothstep(0.0, 0.055, depth)) * (1.0 - fall);
	float crest = smoothstep(0.22, 0.48, wave + wind * 0.56 + swell * 0.38);
	float wake = exp(-0.46 * radius) * (1.0 - smoothstep(0.26, 0.63, abs(UV.x + 0.44 * swell)));
	float aeration = splash * 0.185 + 0.14 * contact + wake * 0.17 + 0.055 * pulse;
	float density = froth * 0.38 + pearls * 0.29 + thread * 0.33 + curl * 0.21 + wave * 0.14;
	float foam = smoothstep(0.68, 0.81, density + aeration);
	float air = mix(COLOR.g, 0.31 + 0.61 * COLOR.a, jet);
	float streamer = smoothstep(0.39, 0.86, thread * 0.27 + 0.13 * froth + 0.31 * air + 0.23 * ribbon + 0.18 * wave);
	float breaking = (1.0 - smoothstep(0.0, 0.088, depth)) * smoothstep(0.24, 0.47, local.z);
	streamer = max(streamer, breaking * smoothstep(0.28, 0.77, density));
	foam = mix(mix(foam, streamer, fall), 0.65, spray);
	vec3 reflection = surface_reflection(VERTEX, reflect(-VIEW, normal), PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
	float grazing = 1.0 - abs(dot(VIEW, normal));
	float fresnel = 0.15 + 0.48 * grazing * grazing;
	vec3 transmission = bed * exp(-vec3(7.7, 4.35, 3.58) * distance);
	vec3 water = vec3(0.006, 0.064, 0.083) * (0.72 + swell * 0.75 + wave * 0.46);
	vec3 bubbles = vec3(0.36, 0.588, 0.686) * (0.4 + 0.38 * froth + 0.47 * pearls);
	float light = 0.16 + 0.84 * smoothstep(-10.92, -9.28, local.x);
	ALBEDO = mix(water * coverage, bubbles, foam) * light;
	ALPHA = opacity;
	EMISSION = light * (mix(transmission, reflection, fresnel * coverage) * (1.0 - foam) + ALBEDO * 0.19 + crest * vec3(0.055, 0.103, 0.16));
	NORMAL = faceforward(normal, -VIEW, normal);
	SPECULAR = mix(0.23, 0.12, foam);
	ROUGHNESS = mix(0.29, 0.56, foam);
}
