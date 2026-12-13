shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;

uniform float age;
varying flat float phase;
varying flat float strength;

void vertex() {
	vec3 spot = MODEL_MATRIX[3].xyz;
	vec2 offset = spot.xz - CAMERA_POSITION_WORLD.xz;
	vec2 right = INV_VIEW_MATRIX[0].xz;
	vec2 bearing = vec2(dot(offset, right), dot(offset, vec2(right.y, -right.x))) / max(length(offset), 0.01);
	vec3 target = (MODELVIEW_MATRIX * vec4(0.0, 0.49, 0.0, 1.0)).xyz;
	float focal = abs(PROJECTION_MATRIX[1].y);
	float aspect = focal / PROJECTION_MATRIX[0].x;
	float depth = max(-target.z, abs(target.y) * focal * 0.95);
	vec2 projected = target.xy * focal / max(depth, 0.1);
	float rear = smoothstep(0.0, 1.0, -bearing.y);
	float outside = max(smoothstep(0.8, 1.15, abs(projected.x) / aspect), 1.0 - smoothstep(0.0, 0.55, bearing.y));
	vec2 rim = vec2(aspect * clamp(1.26 * bearing.x, -1.04, 1.04), 0.11 - 1.04 * rear);
	vec2 tip = mix(projected, rim, outside);
	phase = dot(spot.xz, vec2(2.31, 0.72));
	strength = 1.0 - smoothstep(2.0, 13.0, length(offset));
	float low = smoothstep(0.21, 0.81, -tip.y);
	vec2 start = vec2(0.23 * tip.x + 0.11 * sin(phase), -0.81 + 0.81 * low);
	vec2 axis = tip - start;
	float along = UV.x;
	float wind = along * 7.8 - age * 2.35 + phase;
	float swell = sin(PI * along);
	float close = 1.0 - smoothstep(0.0, 0.62, length(axis));
	vec2 curl = vec2(sin(wind), cos(wind));
	vec2 tangent = axis + close * vec2(curl.y, -curl.x);
	vec2 across = vec2(-tangent.y, tangent.x) / max(length(tangent), 0.01);
	vec2 drift = mix(0.069 * across * curl.x, 0.21 * curl, close);
	drift.y += 0.23 * outside * abs(bearing.x);
	vec2 center = mix(start, tip, along) + swell * drift;
	float width = (0.061 + 0.042 * strength) * (0.57 + 0.5 * swell);
	vec2 point = center + across * (UV.y * 2.0 - 1.0) * width;
	VERTEX = vec3(point / focal, -1.0) * mix(0.15, depth, (1.0 - outside) * along * along * along);
}

void fragment() {
	float along = UV.x;
	float across = UV.y * 2.0 - 1.0;
	float flow = along * 14.0 - age * 6.3 + phase;
	float fold = sin(flow) * 0.22 + 0.11 * sin(flow * 1.62 + phase);
	float crest = 0.5 + 0.5 * cos(flow * 1.45 + sin(flow * 0.84));
	float mist = 1.0 - smoothstep(0.0, 0.82, abs(across - fold * 0.43));
	float silk = 1.0 - smoothstep(0.0, 0.12 + 0.29 * crest, abs(across - fold));
	float thread = 1.0 - smoothstep(0.0, 0.085, abs(across + fold * 1.68));
	float grain = sin(flow * 3.2 + across * 14.0 + 1.7 * sin(flow - across * 6.0));
	float pollen = along * 6.0 - age * 2.7 + phase;
	vec2 fleck = vec2(fract(pollen) - 0.5, across - 0.61 * sin(5.3 * floor(pollen) + age * 2.3));
	float spark = exp(-dot(fleck, fleck) * 160.0);
	float haze = mist * (0.15 + 0.06 * grain) + silk * 0.26 + thread * (0.1 + 0.33 * crest);
	float life = smoothstep(0.0, 0.22, age * 2.2 - along) * (1.0 - smoothstep(1.73, 2.36, age - 0.14 * along));
	float envelope = smoothstep(0.0, 0.24, along) * (1.0 - smoothstep(0.78, 1.0, along));
	vec3 sage = vec3(0.21, 0.81, 0.62);
	vec3 honey = vec3(1.92, 0.88, 0.22);
	ALBEDO = mix(sage, honey, 0.53 * strength + 0.47 * thread) + vec3(2.1, 1.55, 0.58) * spark;
	ALPHA = life * envelope * (haze * (0.44 + 0.56 * crest) + 0.58 * spark) * (0.62 + 0.38 * strength);
}
