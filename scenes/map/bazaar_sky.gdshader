shader_type sky;

uniform sampler2D panorama : filter_linear, repeat_enable;
uniform sampler2D mist : source_color, filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 night = texture(panorama, SKY_COORDS).rgb;
	float altitude = max(0.0, EYEDIR.y);
	vec2 cloud_uv = EYEDIR.xz * vec2(0.52, 0.26) / (altitude + 0.16);
	float cloud = texture(mist, cloud_uv).r;
	float veil = texture(mist, cloud_uv.yx * 0.37 + 0.26).r;
	float cover = smoothstep(0.46, 0.60, mix(cloud, veil, 0.37)) * smoothstep(0.03, 0.23, altitude);
	float stars = smoothstep(0.50, 1.5, max(night.r, night.b));
	vec3 haze = mix(vec3(0.045, 0.071, 0.11), vec3(0.018, 0.032, 0.062), altitude);
	COLOR = night * vec3(0.044, 0.095, 0.18) + haze * cover + night * stars * (0.20 - 0.16 * cover);
}
