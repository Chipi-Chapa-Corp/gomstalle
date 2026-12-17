vec3 owl_lin(vec3 c) {
	return pow(clamp(c, 0.0, 1.0), vec3(2.2));
}

// High-contrast, multi-scale 3D object-space directional feather barbs (Elder FUR craft — 100% C0-continuous, ZERO grid rows!)
void owl_plumage_strands(vec3 local, float seed, float detail, out float clumps, out float locks, out float fine_barbs) {
	vec3 warp = owl_facets(local * 10.5 + vec3(seed, seed * 0.63, 1.4));
	vec3 clump_v = owl_facets(local * vec3(32.0, 8.0, 32.0) + warp * 2.4);
	vec3 lock_v = owl_facets(local * vec3(92.0, 13.0, 92.0) + warp * 3.3 + clump_v * 1.9);
	vec3 barb_v = mix(vec3(0.5), owl_facets(local * vec3(195.0, 25.0, 195.0) + lock_v * 2.1), detail);
	clumps = clump_v.x - 0.5;
	locks = (lock_v.y - 0.5) * 0.94 + (clump_v.y - 0.5) * 0.36;
	fine_barbs = (barb_v.x - 0.5) * 0.68 + (barb_v.z - 0.5) * 0.32;
}

// Lush, shaggy 3D downy under-plumage & leg fluff (strong directional vertical strands!)
void owl_down_fluff(vec3 local, float detail, out float d_shade, out float d_strands, out float d_cut) {
	float clumps, locks, fine_barbs;
	owl_plumage_strands(local * vec3(1.15, 1.05, 1.15), 7.3, detail, clumps, locks, fine_barbs);
	vec3 deep = owl_facets(local * vec3(22.0, 11.0, 22.0) + vec3(1.2, 2.4, 0.8));
	d_strands = locks * 0.96 + fine_barbs * 0.38 + clumps * 0.30;
	d_shade = 0.80 + 0.30 * (deep.x - 0.5) + 0.48 * locks + 0.18 * fine_barbs;
	d_cut = (0.0032 * locks + 0.00065 * fine_barbs + 0.0014 * clumps) * detail;
}

// Soft recessed downy under-coat (visible only inside deep crevices between sculpted 3D overlapping feathers)
vec3 feather_undercoat(vec3 base_col, vec3 local, float detail, out float cut, out float ao) {
	float down_sh, down_st, down_cut;
	owl_down_fluff(local, detail, down_sh, down_st, down_cut);
	vec3 stain = owl_facets(local * 7.5 + vec3(0.4, 1.3, 0.9));
	vec3 col = base_col * (0.82 + 0.24 * stain.x) * clamp(down_sh + 0.44 * down_st, 0.38, 1.38);
	cut = down_cut * 0.90;
	ao = mix(0.76, 1.0, smoothstep(0.60, 0.96, down_sh));
	return col;
}

// Shaggy warm buff-taupe downy leg core (AW & AE underneath sculpted 3D trouser plumes)
vec3 feather_shank(vec3 base_col, vec3 local, vec2 uv, float detail, out float cut, out float ao) {
	float down_sh, down_st, down_cut;
	owl_down_fluff(local * vec3(1.12, 1.04, 1.12), detail, down_sh, down_st, down_cut);
	vec3 stain = owl_facets(local * 9.5 + vec3(0.4, 1.3, 0.9));
	vec3 streak = owl_facets(local * vec3(62.0, 10.5, 62.0) + stain * 1.8);

	float rear_w = smoothstep(0.030, -0.035, local.z);
	float outer_w = smoothstep(0.056, 0.098, abs(local.x));
	float upper_w = smoothstep(0.030, 0.072, local.y);
	vec3 front_down = owl_lin(vec3(0.55, 0.43, 0.30));
	vec3 rear_down = owl_lin(vec3(0.32, 0.22, 0.14));
	vec3 flank_shadow = owl_lin(vec3(0.20, 0.115, 0.070));
	vec3 down_col = mix(front_down, rear_down, clamp(rear_w * 0.74 + upper_w * 0.28, 0.0, 1.0));
	down_col = mix(down_col, flank_shadow, outer_w * (0.60 + 0.40 * upper_w));

	float ao_hint = clamp(dot(base_col, vec3(0.3, 0.59, 0.11)) / max(dot(down_col, vec3(0.3, 0.59, 0.11)), 0.025), 0.60, 1.15);
	vec3 col = down_col * mix(1.0, ao_hint, 0.50) * (0.86 + 0.24 * stain.x) * clamp(down_sh + 0.50 * down_st, 0.38, 1.44);
	cut = down_cut * 1.08;

	float st_mask = smoothstep(0.62, 0.82, streak.x + 0.22 * down_st) * smoothstep(0.014, 0.034, local.y);
	col = mix(col, owl_lin(vec3(0.18, 0.09, 0.05)), st_mask * 0.52);
	ao = mix(0.80, 1.0, smoothstep(0.60, 0.98, down_sh));
	return col;
}

// Individual sculpted 3D overlapping owl feather plume (breast, flanks, belly, trousers, back, rump, scapulars, wing coverts)!
// UV.x = feather_id * 4.0 + local_u in [-1..+1]; UV.y = base (0) -> tip (1).
vec3 feather_plume(vec3 base, vec3 local, vec2 uv, bool is_mantle, float mark_str, float detail, out float cut, out float ao) {
	float feather_idx = floor((uv.x + 2.0) / 4.0);
	float local_u = uv.x - feather_idx * 4.0;
	float across = abs(local_u);
	float v_along = clamp(uv.y, 0.0, 1.0);

	float h1 = fract(sin(feather_idx * 12.9898 + 1.23) * 43758.5453);
	float h2 = fract(sin(feather_idx * 78.233 + 4.56) * 29143.1721);
	float h3 = fract(sin(feather_idx * 39.425 + 7.89) * 19472.8315);

	// Crisp aperiodic angled vane barbs radiating outward at ~32 deg from each feather's central rachis!
	float barb_coord = v_along - 0.34 * across;
	vec3 warp = owl_facets(vec3(local_u * 4.5 + feather_idx * 2.3, barb_coord * 14.0, local.z * 14.0));
	vec3 barb_c = owl_facets(vec3(local_u * 5.2 + feather_idx * 4.1, barb_coord * 44.0, local.x * 16.0) + warp * 1.5);
	vec3 barb_f = mix(vec3(0.5), owl_facets(vec3(local_u * 10.5 + feather_idx * 6.7, barb_coord * 112.0, local.y * 18.0) + barb_c * 1.3), detail);
	float barbs = (barb_c.y - 0.5) * 0.90 + (barb_f.x - 0.5) * 0.46;

	// Natural subtle barb-splits & soft frayed feather margins
	float split_n = owl_facets(vec3(feather_idx * 5.7 + sign(local_u) * 1.9, barb_coord * 30.0, 2.1)).z;
	float fray_notch = smoothstep(0.74, 0.92, split_n) * smoothstep(0.42, 0.98, across);
	float tip_fray = smoothstep(0.76, 1.0, v_along) * (0.5 + 0.5 * barb_f.z);

	vec3 stain = owl_facets(local * 7.5 + vec3(0.4, 1.3, 0.9));
	vec3 mott = owl_facets(local * vec3(32.0, 18.0, 32.0) + stain * 1.9);

	// Delicate central quill shaft (rachis) & beveled vane shading
	float rachis_w = mix(0.080, 0.024, v_along);
	float rachis = (1.0 - smoothstep(rachis_w * 0.35, rachis_w, across)) * smoothstep(0.92, 0.08, v_along);
	float edge_sh = smoothstep(0.68, 1.0, across) * 0.24;
	float base_sh = (1.0 - smoothstep(0.05, 0.36, v_along)) * 0.22;

	vec3 col = base * (0.86 + 0.22 * stain.x + 0.14 * (h3 - 0.5));
	col *= clamp(1.0 - edge_sh - base_sh - fray_notch * 0.34 + 0.38 * barbs + 0.10 * (mott.x - 0.5), 0.34, 1.44);

	if (!is_mantle) {
		// Breast / belly / trouser plume: crisp, organic, tapered dark-sepia central shaft-streak + warm russet-tawny feather-barb bleed!
		if (mark_str > 0.05) {
			float u_off = (h2 - 0.5) * 0.12 + 0.09 * barbs;
			float v_mid = 0.50 + (h3 - 0.5) * 0.14;
			float v_len = 0.34 + 0.12 * h1;
			float dv = (v_along - v_mid) / v_len;
			// Slender spear-like quill streak (broadest near mid-shaft, tapering sharply to wispy ends + subtle tawny cross-barb)
			float half_w = (0.11 + 0.11 * h2) * (1.0 - 0.62 * clamp(abs(dv), 0.0, 1.0)) * (1.0 + 0.25 * smoothstep(-0.7, 0.15, dv));
			float cross_b = 0.12 * exp(-pow((dv + 0.16) * 2.8, 2.0)) * smoothstep(0.32, 0.82, h1);
			float d_m = length(vec2((local_u - u_off) / max(half_w + cross_b, 0.03), dv));

			float core = (1.0 - smoothstep(0.28, 0.94, d_m)) * mark_str;
			float halo = (1.0 - smoothstep(0.64, 1.48, d_m)) * mark_str;
			vec3 russet_bleed = owl_lin(vec3(0.44, 0.20, 0.095)) * (0.90 + 0.22 * barbs);
			vec3 sepia_core = owl_lin(vec3(0.11, 0.052, 0.028)) * (0.88 + 0.18 * barbs);
			col = mix(col, russet_bleed, halo * 0.62);
			col = mix(col, sepia_core, core * 0.92);
		}
		// Soft downy light sheen along frayed outer tip
		col *= mix(vec3(0.95, 0.92, 0.90), vec3(1.05, 1.02, 0.97), tip_fray * 0.45);
	} else {
		// Mantle / wing covert / scapular / rump plume: rich weathered copper-chestnut with dark umber vermiculation & rachis!
		float verm = smoothstep(0.28, 0.78, mott.z * 0.58 + barb_c.x * 0.42);
		col *= mix(0.76, 1.18, verm);
		col = mix(col, owl_lin(vec3(0.14, 0.065, 0.036)), rachis * 0.45);
		// Warm cinnamon-copper highlight along distal margin
		col *= mix(vec3(0.90, 0.85, 0.86), vec3(1.12, 1.02, 0.88), smoothstep(0.55, 0.95, v_along));

		if (mark_str > 0.08) {
			// Authentic irregular weathered pale-parchment outer-vane fleck (barb-frayed along the outer web, NEVER geometric stickers!)
			float side_s = h1 > 0.5 ? 1.0 : -1.0;
			float fu = (local_u - side_s * (0.34 + 0.16 * h2) + 0.12 * barbs) / (0.28 + 0.12 * h3);
			float fv = (v_along - (0.64 + (h2 - 0.5) * 0.18)) / (0.16 + 0.09 * h1);
			float fd = length(vec2(fu, fv));
			float fleck = (1.0 - smoothstep(0.32, 0.96, fd)) * mark_str;
			float dark_rim = (1.0 - smoothstep(0.72, 1.44, fd)) * (1.0 - fleck) * mark_str;
			col = mix(col, owl_lin(vec3(0.11, 0.050, 0.028)), dark_rim * 0.55);
			col = mix(col, owl_lin(vec3(0.74, 0.63, 0.46)) * (0.90 + 0.28 * barbs), fleck * 0.80);
		}
	}

	// Softer, velvety feather barb relief (silky owl plumage, NOT rough tree-leaf veins!)
	cut = (rachis * 0.0011 - fray_notch * 0.0010 + barbs * 0.0014) * detail;
	ao = clamp(1.0 - edge_sh * 0.42 - base_sh * 0.58 - fray_notch * 0.24, 0.54, 1.0);
	return col;
}

// Realistic stiff flight feathers (primaries & 7-rectrix tail) with raised central rachis, angled 3D aperiodic vane barbs, and non-aligned broken barring!
vec3 feather_flight(vec3 base, vec3 local, vec2 uv, float detail, out float cut, out float ao) {
	float feather_idx = floor((uv.x + 2.0) / 4.0);
	float local_u = uv.x - feather_idx * 4.0;
	float across = abs(local_u);
	float v_along = uv.y;

	float barb_coord = v_along - 0.36 * across;
	vec3 vane_p = vec3(local_u * 6.5 + feather_idx * 3.7, barb_coord * 28.0, local.z * 22.0);
	vec3 warp = owl_facets(vane_p * 0.45 + vec3(1.7, 3.2, 0.9));
	vec3 barb_coarse = owl_facets(vec3(local_u * 5.0 + feather_idx * 5.1, barb_coord * 52.0, local.x * 16.0) + warp * 1.4);
	vec3 barb_fine = mix(vec3(0.5), owl_facets(vec3(local_u * 12.0 + feather_idx * 3.3, barb_coord * 124.0, local.y * 20.0) + barb_coarse * 1.3), detail);
	float barbs = (barb_coarse.y - 0.5) * 0.88 + (barb_fine.x - 0.5) * 0.48;

	float split_n = owl_facets(vec3(feather_idx * 7.3 + sign(local_u) * 2.1, barb_coord * 36.0, 1.4)).z;
	float vane_notch = smoothstep(0.74, 0.92, split_n) * smoothstep(0.42, 0.96, across);

	// Strongly staggered, irregular, broken mottled barring per feather (NEVER aligned bands across a manufactured fan!)
	float h1 = fract(sin(feather_idx * 17.13 + 2.41) * 43758.5453);
	float h2 = fract(sin(feather_idx * 63.71 + 0.87) * 28419.317);
	float phase_shift = h1 * 6.283 + (local_u > 0.0 ? 0.35 : -0.25);
	float freq_var = 16.5 + 8.0 * h2;
	vec3 mottle = owl_facets(local * vec3(42.0, 26.0, 42.0) + vec3(feather_idx * 3.1, h1 * 4.0, 1.7));
	float bar_arg = (v_along * freq_var + phase_shift - 0.78 * across) + 0.85 * (mottle.x - 0.5) + 0.42 * barbs;
	float bar_mask = smoothstep(-0.34, 0.36, sin(bar_arg) + 0.42 * (mottle.y - 0.5));
	float freckle = 0.76 + 0.40 * barb_fine.z + 0.24 * (mottle.z - 0.5);

	vec3 dark_bar = base * vec3(0.24, 0.20, 0.21) * (0.82 + 0.30 * mottle.y);
	vec3 warm_bar = base * vec3(1.06, 0.95, 0.83) * freckle;
	vec3 col = mix(dark_bar, warm_bar, bar_mask);

	float rachis_w = mix(0.085, 0.025, clamp(v_along, 0.0, 1.0));
	float rachis = (1.0 - smoothstep(rachis_w * 0.35, rachis_w, across)) * smoothstep(0.96, 0.08, v_along);
	float rachis_groove = (1.0 - smoothstep(rachis_w * 0.8, rachis_w * 2.1, across)) * (1.0 - rachis) * smoothstep(0.94, 0.08, v_along);
	float edge_sh = smoothstep(0.70, 1.0, across) * 0.32;

	col *= clamp(1.0 - edge_sh - rachis_groove * 0.28 - vane_notch * 0.38 + 0.42 * barbs, 0.28, 1.46);
	col = mix(col, owl_lin(vec3(0.14, 0.08, 0.055)) * (0.9 + 0.2 * barb_coarse.x), rachis * 0.72);

	cut = (rachis * 0.0028 - rachis_groove * 0.0012 - vane_notch * 0.0016 + barbs * 0.0018) * detail;
	ao = clamp(1.0 - edge_sh * 0.65 - rachis_groove * 0.35 - vane_notch * 0.35, 0.45, 1.0);

	// Delicate, irregularly frayed dusky-buff terminal edge wear (varies per feather, NEVER uniform pale thumb-caps!)
	float tip_var = 0.052 * (h1 - 0.5) + 0.036 * barbs + 0.028 * (mottle.z - 0.5);
	float term = smoothstep(0.935 + tip_var, 0.996 + tip_var, v_along);
	vec3 buff_tip = owl_lin(vec3(0.54, 0.42, 0.29)) * (0.84 + 0.30 * barbs);
	col = mix(col, buff_tip, term * (0.20 + 0.28 * h2));
	return col;
}

// Silky radiating facial-disc & pale brow plumage (DW, DE, BW, BE): fine radial filoplume barbules, subtle warm oatmeal mottling, velvety relief!
vec3 feather_disc(vec3 base, vec3 local, vec2 uv, float detail, out float cut, out float ao) {
	float feather_idx = floor((uv.x + 2.0) / 4.0);
	float local_u = uv.x - feather_idx * 4.0;
	float across = abs(local_u);
	float v_along = clamp(uv.y, 0.0, 1.0);

	float h1 = fract(sin(feather_idx * 19.31 + 1.71) * 43758.5453);
	float h2 = fract(sin(feather_idx * 71.19 + 3.42) * 28419.3171);

	float barb_coord = v_along - 0.28 * across;
	vec3 warp = owl_facets(vec3(local_u * 5.0 + feather_idx * 2.1, barb_coord * 18.0, local.z * 16.0));
	vec3 barb_c = owl_facets(vec3(local_u * 7.5 + feather_idx * 3.7, barb_coord * 58.0, local.x * 20.0) + warp * 1.4);
	vec3 barb_f = mix(vec3(0.5), owl_facets(vec3(local_u * 14.0 + feather_idx * 5.3, barb_coord * 140.0, local.y * 22.0) + barb_c * 1.2), detail);
	float barbs = (barb_c.y - 0.5) * 0.85 + (barb_f.x - 0.5) * 0.48;

	// Subtle concentric tawny-sepia owl facial-disc ring whisper (organic, NEVER stark cartoon lines!)
	vec3 mottle = owl_facets(local * vec3(28.0, 28.0, 28.0) + vec3(0.8, 1.9, 0.5));
	float rad_ring = sin(v_along * 18.0 + (mottle.x - 0.5) * 2.6 + h1 * 1.4);
	float ring_tint = smoothstep(0.15, 0.85, rad_ring) * smoothstep(0.18, 0.65, v_along) * (1.0 - smoothstep(0.82, 0.98, v_along));

	float rachis_w = mix(0.068, 0.020, v_along);
	float rachis = (1.0 - smoothstep(rachis_w * 0.35, rachis_w, across)) * smoothstep(0.90, 0.06, v_along);
	float edge_sh = smoothstep(0.70, 1.0, across) * 0.18;
	float base_sh = (1.0 - smoothstep(0.04, 0.30, v_along)) * 0.18;

	vec3 col = base * (0.90 + 0.16 * (mottle.y - 0.5) + 0.10 * (h2 - 0.5));
	col = mix(col, col * vec3(0.76, 0.65, 0.54), ring_tint * 0.24);
	col *= clamp(1.0 - edge_sh - base_sh + 0.32 * barbs, 0.42, 1.34);

	cut = (rachis * 0.0008 + barbs * 0.0011) * detail;
	ao = clamp(1.0 - edge_sh * 0.40 - base_sh * 0.52, 0.62, 1.0);
	return col;
}

// Realistic woodland owl amber eye (IW, IE): recessed feathered-down socket integration, restrained natural honey iris, single soft catchlight, and tactile feathered-skin blink with crisp curved closure seam!
void eye_surface(vec3 local, vec2 uv_unused, float blink, float detail, out vec3 albedo, out vec3 emission, out float roughness, out float specular, out float cut, out float ao) {
	float side_s = local.x >= 0.0 ? 1.0 : -1.0;
	float pitch_s = side_s < 0.0 ? 0.022 : -0.016;
	float dx = local.x - side_s * 0.074;
	float dy = local.y - 0.062;
	float dz = local.z - 0.106;
	float dy_p = dy * cos(pitch_s) + (dz - 0.040) * sin(pitch_s);
	vec2 uv = dz >= -0.005 ? vec2(dx, dy_p) / 0.0365 : vec2(1.45, 1.45);

	float radius = length(uv);
	float angle = atan(uv.y, uv.x);

	// Fine organic radial collagen iris fibers & natural crypts
	vec3 crypt_c = owl_facets(vec3(uv * 5.8 + vec2(side_s * 1.7, 0.9), radius * 7.8));
	vec3 crypt_f = mix(vec3(0.5), owl_facets(vec3(uv * 16.5 + crypt_c.xy * 1.3, radius * 19.0)), detail);
	float fib1 = cos(angle * 31.0 + (crypt_c.x - 0.5) * 2.4);
	float fib2 = cos(angle * 63.0 - (crypt_c.y - 0.5) * 3.1 + radius * 4.5);
	float fib3 = mix(0.0, cos(angle * 113.0 + (crypt_f.x - 0.5) * 2.5), detail);
	float stroma = 0.46 * fib1 + 0.34 * fib2 + 0.20 * fib3;
	float crypt = smoothstep(0.24, 0.80, crypt_c.z * 0.65 + crypt_f.y * 0.35);

	// Alert woodland owl pupil (~0.50 radius) -> grounded woodland honey-ochre iris -> soft shadowed outer limbus
	float pupil_r = 0.50 + 0.008 * fib1;
	float pupil_edge = smoothstep(pupil_r - 0.016, pupil_r + 0.022, radius);
	float limbus = 1.0 - smoothstep(0.75, 0.92, radius);
	float iris = pupil_edge * limbus;

	// Natural, grounded honey-ochre tones (NO neon backlit orange ring!)
	float rad_t = clamp((radius - pupil_r) / max(0.84 - pupil_r, 0.1), 0.0, 1.0);
	vec3 honey_inner = owl_lin(vec3(0.84, 0.60, 0.19));
	vec3 amber_mid = owl_lin(vec3(0.64, 0.35, 0.085));
	vec3 sienna_outer = owl_lin(vec3(0.24, 0.10, 0.024));
	vec3 iris_col = mix(honey_inner, amber_mid, smoothstep(0.06, 0.56, rad_t));
	iris_col = mix(iris_col, sienna_outer, smoothstep(0.54, 0.94, rad_t));
	iris_col *= (0.70 + 0.36 * crypt + 0.24 * stroma);

	// Deep natural brow & upper-eyelid shadow across upper half; calmed lower-iris brightness
	float upper_sh = mix(0.92, 0.18, smoothstep(-0.32, 0.38, uv.y));
	iris_col *= upper_sh;

	vec3 pupil_col = owl_lin(vec3(0.018, 0.014, 0.022));
	vec3 sclera_rim = owl_lin(vec3(0.055, 0.036, 0.026));
	vec3 eye_col = mix(pupil_col, iris_col, pupil_edge);
	eye_col = mix(sclera_rim, eye_col, limbus);

	// ONE subtle restrained soft catchlight (NO competing triple specular blobs!)
	float glint_main = 1.0 - smoothstep(0.028, 0.062, length(uv - vec2(-0.22, 0.18)));

	// Natural almond-hooded feathered eyelids blending directly into surrounding facial down (ZERO smooth brown button insert!)
	float arc = uv.x * uv.x;
	float seam = -0.12 + arc * 0.20 + side_s * uv.x * 0.09;
	float lid_top = mix(0.58 - 0.24 * arc + side_s * uv.x * 0.22, seam, blink);
	float lid_bot = mix(-0.78 + 0.24 * arc - side_s * uv.x * 0.06, seam, blink);
	float open = (1.0 - smoothstep(lid_top - 0.042, lid_top, uv.y)) * smoothstep(lid_bot, lid_bot + 0.050, uv.y);

	// Strong, tactile directional feathered down on eyelids matching the surrounding warm oatmeal-parchment facial disc!
	float curved_y = uv.y - 0.22 * arc;
	vec3 lid_warp = owl_facets(vec3(uv.x * 7.5 + side_s * 1.9, curved_y * 12.0, local.z * 28.0));
	vec3 lid_barb_c = owl_facets(vec3(uv.x * 16.0, curved_y * 58.0, local.x * 32.0) + lid_warp * 1.8);
	vec3 lid_barb_f = mix(vec3(0.5), owl_facets(vec3(uv.x * 34.0, curved_y * 138.0, local.y * 40.0) + lid_barb_c * 1.4), detail);
	float lid_f = (lid_barb_c.x - 0.5) * 0.92 + (lid_barb_f.y - 0.5) * 0.54;
	float lid_speck = smoothstep(0.64, 0.86, lid_barb_c.z);

	float d_top_edge = abs(uv.y - lid_top);
	float d_bot_edge = abs(uv.y - lid_bot);
	float d_seam = min(d_top_edge, d_bot_edge);
	float lash_margin = 1.0 - smoothstep(0.012, 0.11, d_seam);
	float fold_crease = 1.0 - smoothstep(0.018, 0.11, abs(uv.y - (lid_top + 0.24)));
	float outer_down = smoothstep(0.32, 0.88, radius);

	// Perimeter of closed lid matches warm oatmeal facial down seamlessly, darkening gently toward the feathered lash crease!
	vec3 lid_outer_col = owl_lin(vec3(0.75, 0.66, 0.51));
	vec3 lid_mid_col = owl_lin(vec3(0.46, 0.34, 0.24));
	vec3 lid_lash_col = owl_lin(vec3(0.12, 0.072, 0.048));
	vec3 lid_col = mix(lid_mid_col, lid_outer_col, outer_down * 0.88);
	lid_col = mix(lid_col, lid_col * vec3(0.72, 0.62, 0.52), lid_speck * 0.42);
	lid_col *= clamp(0.84 + 0.56 * lid_f + 0.12 * uv.y - 0.34 * fold_crease, 0.32, 1.38);
	lid_col = mix(lid_col, lid_lash_col, lash_margin * 0.86);
	float closed_slit = smoothstep(0.55, 0.98, blink) * (1.0 - smoothstep(0.006, 0.052, abs(uv.y - seam)));
	lid_col *= (1.0 - 0.76 * closed_slit);

	// Deep upper-lid cast shadow onto upper cornea
	float lid_shadow = 0.28 + 0.72 * smoothstep(0.012, 0.22, lid_top - uv.y);
	eye_col *= lid_shadow;

	albedo = mix(lid_col, eye_col, open);
	// Restrained nocturnal honey glow (two warm flecks of honey in darkness, natural & grounded in daylight!)
	vec3 honey_glow = iris_col * (0.18 + 0.10 * smoothstep(0.24, -0.52, uv.y));
	emission = open * (iris * honey_glow * lid_shadow + vec3(0.90, 0.94, 1.00) * glint_main * 0.38);
	// Calmer specular/roughness on open cornea prevents glaring double studio-light blobs!
	roughness = mix(0.90, 0.30, open);
	specular = mix(0.12, 0.32, open);
	cut = mix((0.0038 * lid_f - 0.0028 * closed_slit - 0.0018 * fold_crease) * detail, 0.0, open);
	ao = mix(clamp(0.96 - 0.48 * closed_slit - 0.24 * fold_crease + 0.12 * lid_f, 0.40, 1.0), 0.62 + 0.38 * limbus, open);
}
