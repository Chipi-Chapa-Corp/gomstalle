shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color;
uniform float energy;
uniform bool disturbed;
instance uniform bool on_step;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float fade;
	if (on_step) {
		float radius = length(local_position.xz);
		fade = smoothstep(1.17, 1.26, radius) * (1.0 - smoothstep(1.30, 1.46, radius));
	} else {
		float height = local_position.y + 18.5;
		fade = smoothstep(0.0, 0.45, height);
		if (disturbed) {
			float gap = min(abs(height - 0.95), abs(height - 1.95));
			fade *= smoothstep(0.17, 0.25, gap);
		}
	}
	ALBEDO = tint.rgb;
	EMISSION = tint.rgb * energy;
	ALPHA = tint.a * fade;
}
