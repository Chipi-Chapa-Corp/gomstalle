shader_type spatial;
render_mode world_vertex_coords;

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D finish : filter_linear_mipmap, repeat_enable;
uniform sampler2D weathering : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D lining : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D lining_relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color;
uniform float tiles_per_meter;
uniform float roughness;
uniform bool timber;
uniform bool plaster;
uniform bool paving;

varying float underside;

void vertex() {
	underside = float(paving && NORMAL.y < -0.95);
	vec3 axis = abs(NORMAL);
	if (axis.y > max(axis.x, axis.z)) {
		TANGENT = normalize(cross(NORMAL, vec3(0.0, 0.0, 1.0)));
	} else {
		TANGENT = normalize(cross(vec3(0.0, 1.0, 0.0), NORMAL));
	}
	BINORMAL = normalize(cross(NORMAL, TANGENT));
	vec3 offset = VERTEX - MODEL_MATRIX[3].xyz;
	if (timber && abs(dot(offset, BINORMAL)) > abs(dot(offset, TANGENT)) + 0.001) {
		TANGENT = BINORMAL;
		BINORMAL = cross(NORMAL, TANGENT);
	}
	if (axis.y < 0.5 && abs(dot(offset, TANGENT)) < 0.0001) {
		float repeats = max(1.0, floor(TAU * length(offset.xz) * tiles_per_meter));
		UV = vec2(UV.x * repeats / tiles_per_meter, -VERTEX.y);
	} else {
		UV = vec2(dot(VERTEX, TANGENT), -dot(VERTEX, BINORMAL));
	}
}

void fragment() {
	vec2 sample_uv = UV * tiles_per_meter;
	float wear = texture(weathering, UV * 0.087 + UV.yx * vec2(-0.027, 0.027)).r;
	float dry = smoothstep(0.31, 0.65, wear);
	float pigment_scale = 1.0;
	vec2 frequency = vec2(tiles_per_meter);
	if (timber) {
		vec2 board = vec2(sample_uv.x, UV.y * 3.8);
		float stagger = fract(floor(board.y) * 0.618);
		board.x += stagger;
		vec2 margin = (0.5 - abs(fract(board) - 0.5)) / vec2(tiles_per_meter, 3.8);
		vec2 pixel = max(fwidth(UV), vec2(0.0001));
		vec2 joint = clamp(0.5 + (0.005 - margin) / pixel, 0.0, 1.0) * min(0.01 / pixel, vec2(1.0));
		pigment_scale = (0.88 + 0.24 * stagger) * (1.0 - 0.73 * max(joint.x, joint.y));
		sample_uv = vec2(board.x, 0.02 + stagger * 0.09 + fract(board.y) * 0.18);
		frequency.y = 3.8 * 0.18;
	}
	vec2 across = dFdx(UV) * frequency;
	vec2 down = dFdy(UV) * frequency;
	vec3 albedo;
	vec3 normal_map;
	float grain;
	if (underside > 0.5) {
		albedo = textureGrad(lining, sample_uv, across, down).rgb;
		normal_map = textureGrad(lining_relief, sample_uv, across, down).rgb;
		grain = 0.93;
	} else {
		albedo = textureGrad(pigment, sample_uv, across, down).rgb;
		normal_map = textureGrad(relief, sample_uv, across, down).rgb;
		vec2 surface = textureGrad(finish, sample_uv, across, down).rg;
		grain = surface.r;
		if (plaster) {
			AO = surface.r;
			grain = surface.g;
		}
	}
	ALBEDO = albedo * tint * mix(vec3(0.65, 0.75, 0.70), vec3(1.10, 1.06, 1.02), dry) * pigment_scale;
	NORMAL_MAP = normal_map;
	NORMAL_MAP_DEPTH = 0.62;
	ROUGHNESS = clamp(roughness + 0.42 * (grain - 0.65) - 0.10 * (1.0 - dry), 0.46, 1.0);
	if (paving || timber) {
		NORMAL_MAP_DEPTH = 0.46;
	}
	if (paving) {
		ROUGHNESS = max(ROUGHNESS, 0.64);
	}
}
