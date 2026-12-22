import math
import os
import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree


OUTPUT_GLB_PATH = "/var/home/kitkat/Projects/Games/gomstalle/assets/characters/knight_hero.glb"


def clear_scene():
	bpy.ops.wm.read_factory_settings(use_empty=True)


def tileable_value_noise(grid_size, cells, seed_value):
	rng = np.random.default_rng(seed_value)
	lattice = rng.random((cells, cells), dtype=np.float32)
	coords = np.linspace(0.0, float(cells), grid_size, endpoint=False, dtype=np.float32)
	index_low = np.floor(coords).astype(np.int32) % cells
	index_high = (index_low + 1) % cells
	frac = coords - np.floor(coords)
	smooth_frac = frac * frac * (3.0 - 2.0 * frac)
	row_low = index_low[:, None]
	row_high = index_high[:, None]
	col_low = index_low[None, :]
	col_high = index_high[None, :]
	weight_y = smooth_frac[:, None]
	weight_x = smooth_frac[None, :]
	corner_00 = lattice[row_low, col_low]
	corner_01 = lattice[row_low, col_high]
	corner_10 = lattice[row_high, col_low]
	corner_11 = lattice[row_high, col_high]
	interp_top = corner_00 * (1.0 - weight_x) + corner_01 * weight_x
	interp_bot = corner_10 * (1.0 - weight_x) + corner_11 * weight_x
	return interp_top * (1.0 - weight_y) + interp_bot * weight_y


def compute_fbm_noise(grid_size, octave_specs, seed_value):
	result = np.zeros((grid_size, grid_size), dtype=np.float32)
	weight_sum = 0.0
	for octave_idx, (cells, amp) in enumerate(octave_specs):
		layer = tileable_value_noise(grid_size, max(2, int(cells)), seed_value + octave_idx * 97)
		result += layer * float(amp)
		weight_sum += float(amp)
	if weight_sum > 0.0:
		result /= weight_sum
	return np.clip(result, 0.0, 1.0)


def compute_scratch_map(grid_size, scratch_count, seed_value):
	rng = np.random.default_rng(seed_value)
	scratch_canvas = np.zeros((grid_size, grid_size), dtype=np.float32)
	for _ in range(scratch_count):
		start_x = float(rng.uniform(0.0, grid_size))
		start_y = float(rng.uniform(0.0, grid_size))
		angle = float(rng.uniform(0.0, 2.0 * math.pi))
		length = int(rng.integers(12, max(16, grid_size // 12)))
		intensity = float(rng.uniform(0.30, 0.95))
		cos_ang = math.cos(angle)
		sin_ang = math.sin(angle)
		steps = np.arange(length, dtype=np.float32)
		px = np.round(start_x + steps * cos_ang).astype(np.int32) % grid_size
		py = np.round(start_y + steps * sin_ang).astype(np.int32) % grid_size
		taper = np.sin(np.linspace(0.0, math.pi, length, dtype=np.float32)) * intensity
		np.maximum.at(scratch_canvas, (py, px), taper)
	return np.clip(scratch_canvas, 0.0, 1.0)


def height_to_normal_rgba(height_map, strength):
	grad_x = np.roll(height_map, -1, axis=1) - np.roll(height_map, 1, axis=1)
	grad_y = np.roll(height_map, -1, axis=0) - np.roll(height_map, 1, axis=0)
	normal_x = -grad_x * strength
	normal_y = -grad_y * strength
	normal_z = np.ones_like(height_map, dtype=np.float32)
	length = np.sqrt(normal_x * normal_x + normal_y * normal_y + normal_z * normal_z) + 1e-6
	rgba = np.empty((height_map.shape[0], height_map.shape[1], 4), dtype=np.float32)
	rgba[:, :, 0] = (normal_x / length) * 0.5 + 0.5
	rgba[:, :, 1] = (normal_y / length) * 0.5 + 0.5
	rgba[:, :, 2] = (normal_z / length) * 0.5 + 0.5
	rgba[:, :, 3] = 1.0
	return np.clip(rgba, 0.0, 1.0)


def create_packed_image(image_name, rgba_array, is_non_color=False):
	height, width, _ = rgba_array.shape
	image = bpy.data.images.new(image_name, width=width, height=height, alpha=True, float_buffer=False)
	image.colorspace_settings.name = "Non-Color" if is_non_color else "sRGB"
	flat_pixels = np.ascontiguousarray(np.clip(rgba_array, 0.0, 1.0), dtype=np.float32).ravel()
	image.pixels.foreach_set(flat_pixels)
	image.update()
	image.pack()
	verify_sample = float(np.mean(image.pixels[: min(256, len(image.pixels))]))
	if verify_sample <= 0.0:
		raise RuntimeError(f"Packed image {image_name} produced empty buffer")
	return image


def build_pbr_material(
	mat_name,
	albedo_rgba,
	roughness_map,
	metallic_map,
	normal_rgba,
	normal_strength=1.0,
	use_vertex_ao=True,
	emission_color=None,
	emission_rgba=None,
	emission_strength=0.0,
	coat_weight=0.0,
	coat_roughness=0.18,
	sheen_weight=0.0,
	sheen_roughness=0.48,
	sheen_tint=(1.0, 1.0, 1.0),
):
	mat = bpy.data.materials.new(mat_name)
	mat.use_nodes = True
	nodes = mat.node_tree.nodes
	links = mat.node_tree.links
	bsdf = nodes["Principled BSDF"]

	albedo_img = create_packed_image(f"{mat_name}_albedo", albedo_rgba, is_non_color=False)
	albedo_node = nodes.new("ShaderNodeTexImage")
	albedo_node.image = albedo_img
	albedo_node.location = (-720, 320)

	if use_vertex_ao:
		vcol_node = nodes.new("ShaderNodeVertexColor")
		vcol_node.layer_name = "Col"
		vcol_node.location = (-720, 40)
		mix_node = nodes.new("ShaderNodeMix")
		mix_node.data_type = "RGBA"
		mix_node.blend_type = "MULTIPLY"
		mix_node.inputs["Factor"].default_value = 1.0
		mix_node.location = (-360, 220)
		links.new(albedo_node.outputs["Color"], mix_node.inputs[6])
		links.new(vcol_node.outputs["Color"], mix_node.inputs[7])
		links.new(mix_node.outputs[2], bsdf.inputs["Base Color"])
	else:
		links.new(albedo_node.outputs["Color"], bsdf.inputs["Base Color"])

	orm_rgba = np.zeros((roughness_map.shape[0], roughness_map.shape[1], 4), dtype=np.float32)
	orm_rgba[:, :, 0] = 1.0
	orm_rgba[:, :, 1] = np.clip(roughness_map, 0.05, 0.98)
	orm_rgba[:, :, 2] = np.clip(metallic_map, 0.0, 1.0)
	orm_rgba[:, :, 3] = 1.0
	orm_img = create_packed_image(f"{mat_name}_orm", orm_rgba, is_non_color=True)
	orm_node = nodes.new("ShaderNodeTexImage")
	orm_node.image = orm_img
	orm_node.location = (-720, -180)
	sep_node = nodes.new("ShaderNodeSeparateColor")
	sep_node.location = (-380, -180)
	links.new(orm_node.outputs["Color"], sep_node.inputs["Color"])
	links.new(sep_node.outputs["Green"], bsdf.inputs["Roughness"])
	links.new(sep_node.outputs["Blue"], bsdf.inputs["Metallic"])

	if normal_rgba is not None:
		norm_img = create_packed_image(f"{mat_name}_normal", normal_rgba, is_non_color=True)
		norm_tex = nodes.new("ShaderNodeTexImage")
		norm_tex.image = norm_img
		norm_tex.location = (-720, -480)
		norm_map = nodes.new("ShaderNodeNormalMap")
		norm_map.inputs["Strength"].default_value = normal_strength
		norm_map.location = (-380, -480)
		links.new(norm_tex.outputs["Color"], norm_map.inputs["Color"])
		links.new(norm_map.outputs["Normal"], bsdf.inputs["Normal"])

	if coat_weight > 0.0:
		bsdf.inputs["Coat Weight"].default_value = coat_weight
		bsdf.inputs["Coat Roughness"].default_value = coat_roughness

	if sheen_weight > 0.0:
		bsdf.inputs["Sheen Weight"].default_value = sheen_weight
		bsdf.inputs["Sheen Roughness"].default_value = sheen_roughness
		bsdf.inputs["Sheen Tint"].default_value = (
			sheen_tint[0],
			sheen_tint[1],
			sheen_tint[2],
			1.0,
		)

	if emission_rgba is not None and emission_strength > 0.0:
		emit_img = create_packed_image(f"{mat_name}_emission", emission_rgba, is_non_color=False)
		emit_node = nodes.new("ShaderNodeTexImage")
		emit_node.image = emit_img
		emit_node.location = (-720, -760)
		links.new(emit_node.outputs["Color"], bsdf.inputs["Emission Color"])
		bsdf.inputs["Emission Strength"].default_value = emission_strength
	elif emission_color is not None and emission_strength > 0.0:
		bsdf.inputs["Emission Color"].default_value = (
			emission_color[0],
			emission_color[1],
			emission_color[2],
			1.0,
		)
		bsdf.inputs["Emission Strength"].default_value = emission_strength

	return mat


def generate_materials():
	tex_size = 512
	hi_size = 1024
	coord_hi = np.linspace(0.0, 1.0, hi_size, endpoint=False, dtype=np.float32)
	grid_u_hi, grid_v_hi = np.meshgrid(coord_hi, coord_hi)
	coord = np.linspace(0.0, 1.0, tex_size, endpoint=False, dtype=np.float32)
	grid_u, grid_v = np.meshgrid(coord, coord)
	materials = {}

	steel_broad = compute_fbm_noise(hi_size, [(3, 1.0), (7, 0.55), (15, 0.25)], 101)
	steel_hammer = compute_fbm_noise(hi_size, [(10, 1.0), (22, 0.48), (44, 0.20)], 202)
	steel_brush = tileable_value_noise(hi_size, 96, 233) * 0.55 + tileable_value_noise(hi_size, 192, 244) * 0.45
	steel_brush = (
		np.roll(steel_brush, 2, axis=1) * 0.20
		+ np.roll(steel_brush, 1, axis=1) * 0.22
		+ steel_brush * 0.16
		+ np.roll(steel_brush, -1, axis=1) * 0.22
		+ np.roll(steel_brush, -2, axis=1) * 0.20
	)
	steel_scratches = compute_scratch_map(hi_size, 175, 267)
	steel_height = steel_hammer * 0.44 + steel_broad * 0.14 + steel_brush * 0.24 - steel_scratches * 0.30
	steel_albedo = np.ones((hi_size, hi_size, 4), dtype=np.float32)
	steel_albedo[:, :, 0] = np.clip(0.28 + 0.17 * steel_broad + 0.07 * steel_hammer + 0.22 * steel_scratches, 0.0, 1.0)
	steel_albedo[:, :, 1] = np.clip(0.37 + 0.18 * steel_broad + 0.07 * steel_hammer + 0.21 * steel_scratches, 0.0, 1.0)
	steel_albedo[:, :, 2] = np.clip(0.52 + 0.18 * steel_broad + 0.07 * steel_hammer + 0.18 * steel_scratches, 0.0, 1.0)
	steel_rough = np.clip(0.16 + 0.20 * (1.0 - steel_broad) + 0.07 * (1.0 - steel_hammer) - 0.10 * steel_scratches, 0.10, 0.42)
	steel_metal = np.full((hi_size, hi_size), 0.92, dtype=np.float32)
	materials["SteelArmor"] = build_pbr_material(
		"SteelArmor",
		steel_albedo,
		steel_rough,
		steel_metal,
		height_to_normal_rgba(steel_height, 1.35),
		normal_strength=0.30,
		coat_weight=0.28,
		coat_roughness=0.12,
	)

	blade_broad = compute_fbm_noise(tex_size, [(4, 1.0), (10, 0.42)], 145)
	blade_fine = compute_fbm_noise(tex_size, [(20, 0.6), (52, 0.35)], 156)
	blade_scratches = compute_scratch_map(tex_size, 95, 169)
	blade_albedo = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	blade_albedo[:, :, 0] = np.clip(0.76 + 0.12 * blade_broad + 0.10 * blade_scratches, 0.0, 1.0)
	blade_albedo[:, :, 1] = np.clip(0.81 + 0.11 * blade_broad + 0.09 * blade_scratches, 0.0, 1.0)
	blade_albedo[:, :, 2] = np.clip(0.89 + 0.08 * blade_broad + 0.07 * blade_scratches, 0.0, 1.0)
	blade_rough = np.clip(0.11 + 0.09 * (1.0 - blade_fine) - 0.05 * blade_scratches, 0.06, 0.28)
	blade_metal = np.full((tex_size, tex_size), 0.96, dtype=np.float32)
	materials["BladeSteel"] = build_pbr_material(
		"BladeSteel",
		blade_albedo,
		blade_rough,
		blade_metal,
		height_to_normal_rgba(blade_fine * 0.50 - blade_scratches * 0.45, 0.90),
		normal_strength=0.16,
		coat_weight=0.34,
		coat_roughness=0.08,
	)

	dark_hammer = compute_fbm_noise(tex_size, [(10, 1.0), (24, 0.55), (48, 0.25)], 188)
	dark_broad = compute_fbm_noise(tex_size, [(4, 1.0), (10, 0.45)], 193)
	dark_albedo = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	dark_albedo[:, :, 0] = 0.10 + 0.06 * dark_hammer + 0.04 * dark_broad
	dark_albedo[:, :, 1] = 0.12 + 0.07 * dark_hammer + 0.04 * dark_broad
	dark_albedo[:, :, 2] = 0.17 + 0.08 * dark_hammer + 0.05 * dark_broad
	dark_rough = 0.36 + 0.18 * (1.0 - dark_hammer)
	dark_metal = np.full((tex_size, tex_size), 0.84, dtype=np.float32)
	materials["DarkSteel"] = build_pbr_material(
		"DarkSteel",
		dark_albedo,
		dark_rough,
		dark_metal,
		height_to_normal_rgba(dark_hammer, 1.5),
		normal_strength=0.36,
		coat_weight=0.12,
	)

	enamel_noise = compute_fbm_noise(tex_size, [(5, 1.0), (14, 0.35)], 288)
	enamel_albedo = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	enamel_albedo[:, :, 0] = 0.025 + 0.020 * enamel_noise
	enamel_albedo[:, :, 1] = 0.075 + 0.045 * enamel_noise
	enamel_albedo[:, :, 2] = 0.230 + 0.100 * enamel_noise
	enamel_rough = 0.12 + 0.07 * (1.0 - enamel_noise)
	enamel_metal = np.full((tex_size, tex_size), 0.22, dtype=np.float32)
	materials["RoyalEnamel"] = build_pbr_material(
		"RoyalEnamel",
		enamel_albedo,
		enamel_rough,
		enamel_metal,
		height_to_normal_rgba(enamel_noise, 0.45),
		normal_strength=0.10,
		coat_weight=0.92,
		coat_roughness=0.05,
	)

	void_albedo = np.ones((64, 64, 4), dtype=np.float32)
	void_albedo[:, :, 0] = 0.008
	void_albedo[:, :, 1] = 0.010
	void_albedo[:, :, 2] = 0.018
	void_rough = np.full((64, 64), 0.98, dtype=np.float32)
	void_metal = np.zeros((64, 64), dtype=np.float32)
	materials["VisorShadow"] = build_pbr_material(
		"VisorShadow",
		void_albedo,
		void_rough,
		void_metal,
		None,
		use_vertex_ao=False,
	)

	brass_broad = compute_fbm_noise(tex_size, [(4, 1.0), (12, 0.52), (28, 0.24)], 303)
	brass_fine = compute_fbm_noise(tex_size, [(22, 0.65), (52, 0.30)], 317)
	brass_scratches = compute_scratch_map(tex_size, 90, 331)
	brass_albedo = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	brass_albedo[:, :, 0] = np.clip(0.84 + 0.13 * brass_broad + 0.05 * brass_scratches, 0.0, 1.0)
	brass_albedo[:, :, 1] = np.clip(0.59 + 0.15 * brass_broad + 0.05 * brass_scratches, 0.0, 1.0)
	brass_albedo[:, :, 2] = np.clip(0.15 + 0.07 * brass_broad + 0.03 * brass_scratches, 0.0, 1.0)
	brass_rough = np.clip(0.14 + 0.17 * (1.0 - brass_broad) + 0.05 * brass_fine - 0.07 * brass_scratches, 0.08, 0.36)
	brass_metal = np.full((tex_size, tex_size), 0.95, dtype=np.float32)
	materials["RoyalBrass"] = build_pbr_material(
		"RoyalBrass",
		brass_albedo,
		brass_rough,
		brass_metal,
		height_to_normal_rgba(brass_broad * 0.52 + brass_fine * 0.30 - brass_scratches * 0.22, 1.35),
		normal_strength=0.28,
		coat_weight=0.32,
		coat_roughness=0.10,
	)

	diag_a = np.abs(np.sin((grid_u + grid_v) * math.pi * 14.0))
	diag_b = np.abs(np.sin((grid_u - grid_v) * math.pi * 14.0))
	quilt_puff = np.minimum(diag_a, diag_b) ** 0.55
	cloth_weave = (np.sin(grid_u * 2.0 * math.pi * 96.0) * np.sin(grid_v * 2.0 * math.pi * 96.0)) * 0.5 + 0.5
	gamb_noise = compute_fbm_noise(tex_size, [(4, 1.0), (12, 0.45)], 404)
	gamb_height = quilt_puff * 0.78 + cloth_weave * 0.14 + gamb_noise * 0.08
	gamb_albedo = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	gamb_albedo[:, :, 0] = 0.08 + 0.055 * quilt_puff + 0.025 * gamb_noise
	gamb_albedo[:, :, 1] = 0.11 + 0.065 * quilt_puff + 0.025 * gamb_noise
	gamb_albedo[:, :, 2] = 0.19 + 0.100 * quilt_puff + 0.035 * gamb_noise
	gamb_rough = 0.86 + 0.09 * (1.0 - quilt_puff)
	gamb_metal = np.zeros((tex_size, tex_size), dtype=np.float32)
	materials["Gambeson"] = build_pbr_material(
		"Gambeson",
		gamb_albedo,
		gamb_rough,
		gamb_metal,
		height_to_normal_rgba(gamb_height, 4.2),
		normal_strength=0.82,
	)

	ring_freq = 22.0
	ring_u = (grid_u * ring_freq) % 1.0 - 0.5
	ring_v = (grid_v * ring_freq) % 1.0 - 0.5
	ring_u_shift = ((grid_u * ring_freq + 0.5) % 1.0) - 0.5
	ring_v_shift = ((grid_v * ring_freq + 0.5) % 1.0) - 0.5
	dist_a = np.abs(np.sqrt(ring_u * ring_u + ring_v * ring_v) - 0.34)
	dist_b = np.abs(np.sqrt(ring_u_shift * ring_u_shift + ring_v_shift * ring_v_shift) - 0.34)
	ring_mask = np.clip(1.0 - np.minimum(dist_a, dist_b) / 0.135, 0.0, 1.0)
	mail_albedo = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	mail_albedo[:, :, 0] = 0.04 + 0.28 * ring_mask
	mail_albedo[:, :, 1] = 0.06 + 0.32 * ring_mask
	mail_albedo[:, :, 2] = 0.09 + 0.39 * ring_mask
	mail_rough = 0.78 - 0.42 * ring_mask
	mail_metal = 0.14 + 0.78 * ring_mask
	materials["Chainmail"] = build_pbr_material(
		"Chainmail",
		mail_albedo,
		mail_rough,
		mail_metal,
		height_to_normal_rgba(ring_mask, 4.6),
		normal_strength=0.78,
	)

	cloth_noise = compute_fbm_noise(hi_size, [(4, 1.0), (14, 0.45), (36, 0.22)], 505)
	fine_weave = (np.sin(grid_u_hi * 2.0 * math.pi * 180.0) * 0.5 + 0.5) * 0.5 + (
		np.sin(grid_v_hi * 2.0 * math.pi * 180.0) * 0.5 + 0.5
	) * 0.5
	damask_u = np.abs(((grid_u_hi * 10.0) % 1.0) - 0.5)
	damask_v = np.abs(((grid_v_hi * 10.0) % 1.0) - 0.5)
	damask_pattern = np.clip(1.0 - np.abs((damask_u + damask_v) - 0.34) / 0.042, 0.0, 1.0) * 0.14
	border_outer = (grid_v_hi > 0.016) & (grid_v_hi < 0.030)
	border_mid = (grid_v_hi > 0.040) & (grid_v_hi < 0.094)
	border_inner = (grid_v_hi > 0.106) & (grid_v_hi < 0.118)
	side_outer = (grid_u_hi < 0.022) | (grid_u_hi > 0.978)
	side_inner = ((grid_u_hi > 0.034) & (grid_u_hi < 0.043)) | ((grid_u_hi > 0.957) & (grid_u_hi < 0.966))
	motif_phase_u = ((grid_u_hi * 24.0) % 1.0) - 0.5
	motif_phase_v = (grid_v_hi - 0.067) / 0.024
	diamond_motif = (np.abs(motif_phase_u) + np.abs(motif_phase_v) < 0.60) & (
		np.abs(motif_phase_u) + np.abs(motif_phase_v) > 0.26
	)
	dot_motif = (motif_phase_u * motif_phase_u + motif_phase_v * motif_phase_v * 0.24) < 0.020
	gold_trim = (
		border_outer
		| border_inner
		| (border_mid & (diamond_motif | dot_motif))
		| side_outer
		| side_inner
	)
	gold_mask = gold_trim.astype(np.float32)
	hem_mud = np.clip((grid_v_hi - 0.004) / 0.12, 0.0, 1.0)
	cape_albedo = np.ones((hi_size, hi_size, 4), dtype=np.float32)
	crimson_r = (0.34 + 0.12 * cloth_noise + 0.05 * damask_pattern) * (0.56 + 0.44 * hem_mud)
	crimson_g = (0.016 + 0.014 * cloth_noise + 0.009 * damask_pattern) * (0.62 + 0.38 * hem_mud)
	crimson_b = (0.028 + 0.016 * cloth_noise + 0.010 * damask_pattern) * (0.58 + 0.42 * hem_mud)
	cape_albedo[:, :, 0] = crimson_r * (1.0 - gold_mask) + (0.86 + 0.07 * cloth_noise) * gold_mask
	cape_albedo[:, :, 1] = crimson_g * (1.0 - gold_mask) + (0.62 + 0.06 * cloth_noise) * gold_mask
	cape_albedo[:, :, 2] = crimson_b * (1.0 - gold_mask) + (0.15 + 0.04 * cloth_noise) * gold_mask
	cape_rough = 0.92 * (1.0 - gold_mask) + 0.25 * gold_mask
	cape_metal = 0.0 * (1.0 - gold_mask) + 0.88 * gold_mask
	cape_height = fine_weave * 0.24 + cloth_noise * 0.26 + damask_pattern * 0.32 + gold_mask * 0.56
	materials["RoyalCloth"] = build_pbr_material(
		"RoyalCloth",
		cape_albedo,
		cape_rough,
		cape_metal,
		height_to_normal_rgba(cape_height, 3.0),
		normal_strength=0.66,
		sheen_weight=0.76,
		sheen_roughness=0.42,
		sheen_tint=(1.0, 0.34, 0.38),
	)

	mantle_albedo = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	mantle_noise = compute_fbm_noise(tex_size, [(4, 1.0), (14, 0.45)], 531)
	mantle_weave = (np.sin(grid_u * 2.0 * math.pi * 120.0) * 0.5 + 0.5) * 0.5 + (
		np.sin(grid_v * 2.0 * math.pi * 120.0) * 0.5 + 0.5
	) * 0.5
	mantle_albedo[:, :, 0] = 0.32 + 0.11 * mantle_noise
	mantle_albedo[:, :, 1] = 0.016 + 0.012 * mantle_noise
	mantle_albedo[:, :, 2] = 0.028 + 0.014 * mantle_noise
	mantle_rough = np.full((tex_size, tex_size), 0.92, dtype=np.float32)
	mantle_metal = np.zeros((tex_size, tex_size), dtype=np.float32)
	materials["RoyalVelvet"] = build_pbr_material(
		"RoyalVelvet",
		mantle_albedo,
		mantle_rough,
		mantle_metal,
		height_to_normal_rgba(mantle_weave * 0.35 + mantle_noise * 0.30, 2.4),
		normal_strength=0.56,
		sheen_weight=0.80,
		sheen_roughness=0.40,
		sheen_tint=(1.0, 0.32, 0.38),
	)

	tabard_dx = (grid_u_hi - 0.50) * 0.56
	tabard_dy = (grid_v_hi - 0.54) * 1.12
	tabard_dist = np.sqrt(tabard_dx * tabard_dx + tabard_dy * tabard_dy)
	tabard_angle = np.arctan2(tabard_dy, tabard_dx)
	star_wave = np.abs(np.cos(tabard_angle * 4.0)) ** 3.6
	star_radius = 0.036 + 0.112 * star_wave
	tabard_star = (tabard_dist < star_radius) | ((tabard_dist > 0.132) & (tabard_dist < 0.146))
	tabard_border = (
		(grid_u_hi < 0.068)
		| (grid_u_hi > 0.932)
		| ((grid_v_hi > 0.024) & (grid_v_hi < 0.062))
		| ((grid_v_hi > 0.082) & (grid_v_hi < 0.098))
	)
	tabard_gold = (tabard_border | tabard_star).astype(np.float32)
	tabard_albedo = np.ones((hi_size, hi_size, 4), dtype=np.float32)
	tabard_albedo[:, :, 0] = crimson_r * (1.0 - tabard_gold) + (0.86 + 0.07 * cloth_noise) * tabard_gold
	tabard_albedo[:, :, 1] = crimson_g * (1.0 - tabard_gold) + (0.62 + 0.06 * cloth_noise) * tabard_gold
	tabard_albedo[:, :, 2] = crimson_b * (1.0 - tabard_gold) + (0.15 + 0.04 * cloth_noise) * tabard_gold
	tabard_rough = 0.88 * (1.0 - tabard_gold) + 0.26 * tabard_gold
	tabard_metal = 0.0 * (1.0 - tabard_gold) + 0.88 * tabard_gold
	tabard_height = fine_weave * 0.24 + cloth_noise * 0.24 + damask_pattern * 0.28 + tabard_gold * 0.58
	materials["TabardCloth"] = build_pbr_material(
		"TabardCloth",
		tabard_albedo,
		tabard_rough,
		tabard_metal,
		height_to_normal_rgba(tabard_height, 3.0),
		normal_strength=0.66,
		sheen_weight=0.72,
		sheen_roughness=0.44,
		sheen_tint=(1.0, 0.35, 0.40),
	)

	strand_noise = compute_fbm_noise(tex_size, [(6, 1.0), (18, 0.5)], 606)
	hair_fibers = np.sin(grid_u * 2.0 * math.pi * 64.0 + strand_noise * 3.8) * 0.5 + 0.5
	hair_fine = np.sin(grid_u * 2.0 * math.pi * 136.0 + strand_noise * 2.2) * 0.5 + 0.5
	tip_grad = np.clip(0.10 + 0.90 * (grid_v ** 0.78), 0.0, 1.0)
	plume_albedo = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	plume_albedo[:, :, 0] = np.clip(0.24 + 0.58 * tip_grad + 0.08 * hair_fibers, 0.0, 1.0)
	plume_albedo[:, :, 1] = np.clip(0.010 + 0.055 * (tip_grad ** 1.6) + 0.018 * hair_fibers, 0.0, 1.0)
	plume_albedo[:, :, 2] = np.clip(0.022 + 0.014 * tip_grad + 0.010 * hair_fibers, 0.0, 1.0)
	plume_rough = np.clip(0.32 + 0.32 * (1.0 - hair_fibers) + 0.08 * (1.0 - hair_fine), 0.24, 0.78)
	plume_metal = np.zeros((tex_size, tex_size), dtype=np.float32)
	materials["PlumeCloth"] = build_pbr_material(
		"PlumeCloth",
		plume_albedo,
		plume_rough,
		plume_metal,
		height_to_normal_rgba(hair_fibers * 0.58 + hair_fine * 0.26 + strand_noise * 0.16, 3.8),
		normal_strength=0.72,
		coat_weight=0.22,
		coat_roughness=0.24,
		sheen_weight=0.48,
		sheen_roughness=0.38,
		sheen_tint=(1.0, 0.42, 0.30),
	)

	leather_pebble = compute_fbm_noise(tex_size, [(14, 1.0), (34, 0.62), (72, 0.32)], 707)
	leather_broad = compute_fbm_noise(tex_size, [(4, 1.0), (10, 0.45)], 719)
	edge_burnish = np.clip(np.minimum(grid_v, 1.0 - grid_v) / 0.14, 0.48, 1.0)
	stitch_edge = ((np.abs(grid_v - 0.13) < 0.016) | (np.abs(grid_v - 0.87) < 0.016)) & (
		np.sin(grid_u * 2.0 * math.pi * 28.0) > 0.18
	)
	stitch_mask = stitch_edge.astype(np.float32)
	leather_albedo = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	leather_albedo[:, :, 0] = (0.24 + 0.13 * leather_broad + 0.05 * leather_pebble) * edge_burnish * (1.0 - stitch_mask) + 0.74 * stitch_mask
	leather_albedo[:, :, 1] = (0.11 + 0.07 * leather_broad + 0.03 * leather_pebble) * edge_burnish * (1.0 - stitch_mask) + 0.60 * stitch_mask
	leather_albedo[:, :, 2] = (0.05 + 0.03 * leather_broad + 0.02 * leather_pebble) * edge_burnish * (1.0 - stitch_mask) + 0.36 * stitch_mask
	leather_rough = 0.48 + 0.20 * (1.0 - leather_pebble)
	leather_metal = np.zeros((tex_size, tex_size), dtype=np.float32)
	materials["SaddleLeather"] = build_pbr_material(
		"SaddleLeather",
		leather_albedo,
		leather_rough,
		leather_metal,
		height_to_normal_rgba(leather_pebble * 0.62 + leather_broad * 0.20 + stitch_mask * 0.48, 3.4),
		normal_strength=0.72,
		coat_weight=0.10,
	)

	burlap_noise = compute_fbm_noise(tex_size, [(5, 1.0), (16, 0.55)], 808)
	warp_thread = np.sin(grid_u * 2.0 * math.pi * 68.0 + burlap_noise * 1.6) * 0.5 + 0.5
	weft_thread = np.sin(grid_v * 2.0 * math.pi * 68.0 + burlap_noise * 1.6) * 0.5 + 0.5
	burlap_weave = np.maximum(warp_thread, weft_thread) * 0.70 + (warp_thread * weft_thread) * 0.30
	burlap_albedo = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	burlap_albedo[:, :, 0] = 0.48 + 0.18 * burlap_weave + 0.10 * burlap_noise
	burlap_albedo[:, :, 1] = 0.35 + 0.14 * burlap_weave + 0.08 * burlap_noise
	burlap_albedo[:, :, 2] = 0.19 + 0.09 * burlap_weave + 0.05 * burlap_noise
	burlap_rough = 0.90 + 0.08 * (1.0 - burlap_weave)
	burlap_metal = np.zeros((tex_size, tex_size), dtype=np.float32)
	materials["BurlapSack"] = build_pbr_material(
		"BurlapSack",
		burlap_albedo,
		burlap_rough,
		burlap_metal,
		height_to_normal_rgba(burlap_weave * 0.80 + burlap_noise * 0.20, 5.2),
		normal_strength=0.92,
	)

	patch_albedo = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	patch_albedo[:, :, 0] = 0.34 + 0.13 * burlap_weave + 0.07 * burlap_noise
	patch_albedo[:, :, 1] = 0.24 + 0.10 * burlap_weave + 0.05 * burlap_noise
	patch_albedo[:, :, 2] = 0.14 + 0.06 * burlap_weave + 0.04 * burlap_noise
	materials["BurlapPatch"] = build_pbr_material(
		"BurlapPatch",
		patch_albedo,
		burlap_rough,
		burlap_metal,
		height_to_normal_rgba(burlap_weave * 0.80 + burlap_noise * 0.20, 5.2),
		normal_strength=0.92,
	)

	rope_twist = np.sin((grid_u * 28.0 + grid_v * 12.0) * 2.0 * math.pi) * 0.5 + 0.5
	rope_fiber = compute_fbm_noise(tex_size, [(16, 0.7), (48, 0.4)], 842)
	rope_albedo = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	rope_albedo[:, :, 0] = 0.56 + 0.18 * rope_twist + 0.06 * rope_fiber
	rope_albedo[:, :, 1] = 0.42 + 0.15 * rope_twist + 0.05 * rope_fiber
	rope_albedo[:, :, 2] = 0.21 + 0.09 * rope_twist + 0.03 * rope_fiber
	rope_rough = 0.88 - 0.08 * rope_twist
	rope_metal = np.zeros((tex_size, tex_size), dtype=np.float32)
	materials["HempRope"] = build_pbr_material(
		"HempRope",
		rope_albedo,
		rope_rough,
		rope_metal,
		height_to_normal_rgba(rope_twist * 0.75 + rope_fiber * 0.25, 5.0),
		normal_strength=0.88,
	)

	glass_noise = compute_fbm_noise(tex_size, [(6, 1.0), (18, 0.45)], 909)
	flame_wave = np.sin(grid_u * 2.0 * math.pi * 4.0 + glass_noise * 2.4) * 0.055
	core_vertical = np.exp(-(((grid_v - (0.42 + flame_wave)) / 0.25) ** 2))
	flame_heart = np.exp(-(((grid_v - (0.40 + flame_wave * 0.65)) / 0.12) ** 2)) * (0.78 + 0.22 * np.sin(grid_u * 2.0 * math.pi * 4.0) ** 2)
	soot_top = np.clip((1.0 - grid_v) / 0.28, 0.12, 1.0)
	base_warmth = np.clip(grid_v / 0.16, 0.24, 1.0)
	pane_seam = np.abs(np.sin(grid_u * 2.0 * math.pi * 2.0)) ** 0.28
	warm_intensity = np.clip(core_vertical * soot_top * base_warmth * (0.76 + 0.24 * pane_seam), 0.0, 1.0)
	glass_albedo = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	glass_albedo[:, :, 0] = np.clip(0.42 + 0.58 * (warm_intensity ** 0.58), 0.0, 1.0)
	glass_albedo[:, :, 1] = np.clip(0.09 + 0.56 * (warm_intensity ** 1.25) + 0.34 * flame_heart, 0.0, 1.0)
	glass_albedo[:, :, 2] = np.clip(0.002 + 0.06 * (warm_intensity ** 2.2) + 0.32 * (flame_heart ** 1.8), 0.0, 1.0)
	glass_emit = np.ones((tex_size, tex_size, 4), dtype=np.float32)
	glass_emit[:, :, 0] = np.clip(0.34 + 0.66 * (warm_intensity ** 0.62), 0.0, 1.0)
	glass_emit[:, :, 1] = np.clip(0.05 + 0.52 * (warm_intensity ** 1.32) + 0.42 * flame_heart, 0.0, 1.0)
	glass_emit[:, :, 2] = np.clip(0.001 + 0.04 * (warm_intensity ** 2.4) + 0.34 * (flame_heart ** 2.0), 0.0, 1.0)
	glass_rough = 0.07 + 0.10 * glass_noise
	glass_metal = np.zeros((tex_size, tex_size), dtype=np.float32)
	materials["LanternGlass"] = build_pbr_material(
		"LanternGlass",
		glass_albedo,
		glass_rough,
		glass_metal,
		height_to_normal_rgba(glass_noise * 0.55 + np.sin(grid_u * 2.0 * math.pi * 16.0) * 0.22, 1.1),
		normal_strength=0.18,
		use_vertex_ao=False,
		emission_rgba=glass_emit,
		emission_strength=4.6,
		coat_weight=0.96,
		coat_roughness=0.04,
	)

	glow_albedo = np.ones((128, 128, 4), dtype=np.float32)
	glow_coord = np.linspace(0.0, 1.0, 128, endpoint=False, dtype=np.float32)
	glow_u, glow_v = np.meshgrid(glow_coord, glow_coord)
	eye_radial = np.sqrt(((glow_u - 0.5) * 1.44) ** 2 + ((glow_v - 0.5) * 2.08) ** 2)
	eye_hot = np.exp(-((eye_radial / 0.38) ** 2))
	eye_mid = np.exp(-((eye_radial / 0.78) ** 2))
	glow_albedo[:, :, 0] = np.clip(0.72 + 0.28 * eye_mid, 0.0, 1.0)
	glow_albedo[:, :, 1] = np.clip(0.20 + 0.36 * eye_mid + 0.44 * eye_hot, 0.0, 1.0)
	glow_albedo[:, :, 2] = np.clip(0.004 + 0.05 * eye_mid + 0.36 * (eye_hot ** 1.8), 0.0, 1.0)
	glow_rough = np.full((128, 128), 0.06, dtype=np.float32)
	glow_metal = np.zeros((128, 128), dtype=np.float32)
	materials["AmberGlow"] = build_pbr_material(
		"AmberGlow",
		glow_albedo,
		glow_rough,
		glow_metal,
		None,
		use_vertex_ao=False,
		emission_rgba=glow_albedo,
		emission_strength=5.2,
	)

	return materials


def create_mesh_object(obj_name, bm_data, material, smooth=True):
	mesh = bpy.data.meshes.new(obj_name)
	bm_data.normal_update()
	bm_data.to_mesh(mesh)
	bm_data.free()
	obj = bpy.data.objects.new(obj_name, mesh)
	bpy.context.collection.objects.link(obj)
	if material is not None:
		obj.data.materials.append(material)
	if smooth:
		poly_count = len(mesh.polygons)
		if poly_count > 0:
			mesh.polygons.foreach_set("use_smooth", [True] * poly_count)
	return obj


def apply_subdiv_and_modifiers(
	obj,
	subdiv_levels=0,
	solidify_thickness=0.0,
	solidify_offset=0.0,
	bevel_width=0.0,
	bevel_segments=2,
	edge_split_angle_deg=0.0,
):
	bpy.context.view_layer.objects.active = obj
	obj.select_set(True)
	if solidify_thickness != 0.0:
		mod_solid = obj.modifiers.new("Solidify", "SOLIDIFY")
		mod_solid.thickness = solidify_thickness
		mod_solid.offset = solidify_offset
		mod_solid.use_even_offset = True
		bpy.ops.object.modifier_apply(modifier=mod_solid.name)
	if bevel_width > 0.0:
		mod_bevel = obj.modifiers.new("Bevel", "BEVEL")
		mod_bevel.width = bevel_width
		mod_bevel.segments = bevel_segments
		mod_bevel.limit_method = "ANGLE"
		mod_bevel.angle_limit = math.radians(30.0)
		bpy.ops.object.modifier_apply(modifier=mod_bevel.name)
	if subdiv_levels > 0:
		mod_sub = obj.modifiers.new("Subsurf", "SUBSURF")
		mod_sub.levels = subdiv_levels
		mod_sub.render_levels = subdiv_levels
		bpy.ops.object.modifier_apply(modifier=mod_sub.name)
	poly_count = len(obj.data.polygons)
	if poly_count > 0:
		obj.data.polygons.foreach_set("use_smooth", [True] * poly_count)
	if edge_split_angle_deg > 0.0:
		mod_split = obj.modifiers.new("EdgeSplit", "EDGE_SPLIT")
		mod_split.use_edge_angle = True
		mod_split.split_angle = math.radians(edge_split_angle_deg)
		bpy.ops.object.modifier_apply(modifier=mod_split.name)
	obj.select_set(False)
	return obj


def generate_box_uvs(obj, uv_scale=2.2):
	mesh = obj.data
	if len(mesh.uv_layers) == 0:
		mesh.uv_layers.new(name="UVMap")
	uv_layer = mesh.uv_layers.active.data
	verts = mesh.vertices
	for poly in mesh.polygons:
		norm = poly.normal
		abs_x = abs(norm.x)
		abs_y = abs(norm.y)
		abs_z = abs(norm.z)
		for loop_idx in poly.loop_indices:
			pos = verts[mesh.loops[loop_idx].vertex_index].co
			if abs_z >= abs_x and abs_z >= abs_y:
				uv_coord = (pos.x * uv_scale, pos.y * uv_scale)
			elif abs_x >= abs_y:
				uv_coord = (pos.y * uv_scale, pos.z * uv_scale)
			else:
				uv_coord = (pos.x * uv_scale, pos.z * uv_scale)
			uv_layer[loop_idx].uv = uv_coord


def build_lofted_shell(
	obj_name,
	rings,
	material,
	cap_start=True,
	cap_end=True,
	subdiv=1,
	bevel_width=0.0,
	solidify=0.0,
	uv_mode="box",
	uv_scale=2.4,
	edge_split_angle_deg=0.0,
):
	bm_data = bmesh.new()
	vert_rings = []
	for ring_points in rings:
		vert_ring = [bm_data.verts.new(Vector(point)) for point in ring_points]
		vert_rings.append(vert_ring)

	ring_len = len(vert_rings[0])
	for ring_idx in range(len(vert_rings) - 1):
		lower = vert_rings[ring_idx]
		upper = vert_rings[ring_idx + 1]
		for seg_idx in range(ring_len):
			next_seg = (seg_idx + 1) % ring_len
			bm_data.faces.new((lower[seg_idx], lower[next_seg], upper[next_seg], upper[seg_idx]))

	if cap_start:
		center_start = sum((vert.co for vert in vert_rings[0]), Vector()) / float(ring_len)
		cap_vert = bm_data.verts.new(center_start)
		for seg_idx in range(ring_len):
			next_seg = (seg_idx + 1) % ring_len
			bm_data.faces.new((vert_rings[0][next_seg], vert_rings[0][seg_idx], cap_vert))

	if cap_end:
		center_end = sum((vert.co for vert in vert_rings[-1]), Vector()) / float(ring_len)
		cap_vert = bm_data.verts.new(center_end)
		for seg_idx in range(ring_len):
			next_seg = (seg_idx + 1) % ring_len
			bm_data.faces.new((vert_rings[-1][seg_idx], vert_rings[-1][next_seg], cap_vert))

	bmesh.ops.recalc_face_normals(bm_data, faces=bm_data.faces)
	obj = create_mesh_object(obj_name, bm_data, material, smooth=True)
	if uv_mode == "strip":
		mesh = obj.data
		uv_layer = mesh.uv_layers.new(name="UVMap").data
		num_rings = max(1, len(rings) - 1)
		for poly in mesh.polygons:
			for loop_idx in poly.loop_indices:
				vert_idx = mesh.loops[loop_idx].vertex_index
				ring_i = min(num_rings, vert_idx // ring_len)
				seg_i = vert_idx % ring_len
				uv_layer[loop_idx].uv = (float(seg_i) / float(ring_len), float(ring_i) / float(num_rings))
	apply_subdiv_and_modifiers(
		obj,
		subdiv_levels=subdiv,
		solidify_thickness=solidify,
		bevel_width=bevel_width,
		edge_split_angle_deg=edge_split_angle_deg,
	)
	if uv_mode == "box":
		generate_box_uvs(obj, uv_scale=uv_scale)
	return obj


def build_grid_surface(
	obj_name,
	grid_points,
	material,
	solidify=0.0,
	subdiv=1,
	uv_direct=True,
	solidify_offset=-0.5,
	bevel_width=0.0,
	edge_split_angle_deg=0.0,
):
	bm_data = bmesh.new()
	rows = len(grid_points)
	cols = len(grid_points[0])
	vert_grid = []
	for row_idx in range(rows):
		row_verts = [bm_data.verts.new(Vector(grid_points[row_idx][col_idx])) for col_idx in range(cols)]
		vert_grid.append(row_verts)
	for row_idx in range(rows - 1):
		for col_idx in range(cols - 1):
			bm_data.faces.new(
				(
					vert_grid[row_idx][col_idx],
					vert_grid[row_idx][col_idx + 1],
					vert_grid[row_idx + 1][col_idx + 1],
					vert_grid[row_idx + 1][col_idx],
				)
			)
	bmesh.ops.recalc_face_normals(bm_data, faces=bm_data.faces)
	obj = create_mesh_object(obj_name, bm_data, material, smooth=True)
	if uv_direct:
		mesh = obj.data
		uv_layer = mesh.uv_layers.new(name="UVMap").data
		for poly in mesh.polygons:
			for loop_idx in poly.loop_indices:
				vert_idx = mesh.loops[loop_idx].vertex_index
				row_i = vert_idx // cols
				col_i = vert_idx % cols
				u_val = float(col_i) / float(max(1, cols - 1))
				v_val = 1.0 - float(row_i) / float(max(1, rows - 1))
				uv_layer[loop_idx].uv = (u_val, v_val)
	apply_subdiv_and_modifiers(
		obj,
		subdiv_levels=subdiv,
		solidify_thickness=solidify,
		solidify_offset=solidify_offset,
		bevel_width=bevel_width,
		edge_split_angle_deg=edge_split_angle_deg,
	)
	if not uv_direct:
		generate_box_uvs(obj, uv_scale=2.2)
	return obj


def make_ellipse_ring(
	center,
	rx,
	ry,
	segments=24,
	front_keel=0.0,
	back_keel=0.0,
	flatten_back=0.0,
	pec_shelf=0.0,
	flute_amp=0.0,
	flute_freq=8.0,
	tilt_x=0.0,
	tilt_y=0.0,
	rot_z=0.0,
):
	ring = []
	center_vec = Vector(center)
	rot_mat = Euler((tilt_x, tilt_y, rot_z), "XYZ").to_matrix()
	for seg_idx in range(segments):
		angle = (2.0 * math.pi * seg_idx) / float(segments)
		sin_a = math.sin(angle)
		cos_a = math.cos(angle)
		local_x = rx * sin_a
		local_y = ry * cos_a
		if cos_a > 0.0 and front_keel > 0.0:
			local_y += front_keel * (cos_a ** 3.6)
		if cos_a > 0.12 and pec_shelf > 0.0:
			local_y += pec_shelf * (math.sin(angle * 2.0) ** 2) * cos_a
		if cos_a < 0.0 and back_keel > 0.0:
			local_y -= back_keel * ((-cos_a) ** 2.8)
		if cos_a < 0.0 and flatten_back > 0.0:
			local_y *= 1.0 - flatten_back * (-cos_a)
		if flute_amp > 0.0:
			flute_wave = math.cos(angle * flute_freq) * flute_amp
			local_x += sin_a * flute_wave
			local_y += cos_a * flute_wave
		point = center_vec + rot_mat @ Vector((local_x, local_y, 0.0))
		ring.append(point)
	return ring


def make_tube_along_path(
	obj_name,
	path_points,
	radii,
	material,
	segments=10,
	cap_ends=True,
	subdiv=0,
	elliptic_y=1.0,
	uv_mode="box",
	edge_split_angle_deg=0.0,
):
	rings = []
	num_pts = len(path_points)
	prev_up = Vector((0.0, 0.0, 1.0))
	for idx, pt in enumerate(path_points):
		pos = Vector(pt)
		if idx == 0:
			tangent = (Vector(path_points[1]) - pos).normalized()
		elif idx == num_pts - 1:
			tangent = (pos - Vector(path_points[idx - 1])).normalized()
		else:
			tangent = (Vector(path_points[idx + 1]) - Vector(path_points[idx - 1])).normalized()
		if abs(tangent.dot(prev_up)) > 0.94:
			ref = Vector((1.0, 0.0, 0.0))
		else:
			ref = prev_up
		side_a = tangent.cross(ref).normalized()
		side_b = side_a.cross(tangent).normalized()
		prev_up = side_b
		rad = radii[idx] if isinstance(radii, (list, tuple)) else radii
		ring = []
		for seg_idx in range(segments):
			angle = (2.0 * math.pi * seg_idx) / float(segments)
			offset = side_a * (math.cos(angle) * rad) + side_b * (math.sin(angle) * rad * elliptic_y)
			ring.append(pos + offset)
		rings.append(ring)
	return build_lofted_shell(
		obj_name,
		rings,
		material,
		cap_start=cap_ends,
		cap_end=cap_ends,
		subdiv=subdiv,
		uv_mode=uv_mode,
		edge_split_angle_deg=edge_split_angle_deg,
	)


def make_strap_ribbon(obj_name, path_points, width, thickness, material, subdiv=1, outward_hint=None):
	rings = []
	num_pts = len(path_points)
	half_w = width * 0.5
	half_t = thickness * 0.5
	for idx, pt in enumerate(path_points):
		pos = Vector(pt)
		if idx == 0:
			tangent = (Vector(path_points[1]) - pos).normalized()
		elif idx == num_pts - 1:
			tangent = (pos - Vector(path_points[idx - 1])).normalized()
		else:
			tangent = (Vector(path_points[idx + 1]) - Vector(path_points[idx - 1])).normalized()
		if outward_hint is not None:
			outward = Vector(outward_hint).normalized()
		else:
			outward = Vector((pos.x, pos.y, 0.0))
			if outward.length < 1e-4:
				outward = Vector((0.0, 1.0, 0.0))
			outward.normalize()
		side = tangent.cross(outward)
		if side.length < 1e-4:
			side = Vector((1.0, 0.0, 0.0))
		side.normalize()
		normal = side.cross(tangent).normalized()
		ring = [
			pos - side * half_w - normal * half_t,
			pos + side * half_w - normal * half_t,
			pos + side * half_w + normal * half_t,
			pos - side * half_w + normal * half_t,
		]
		rings.append(ring)
	return build_lofted_shell(obj_name, rings, material, cap_start=True, cap_end=True, subdiv=subdiv, bevel_width=0.002)


def make_rivet_batch(obj_name, positions_normals, radius, material):
	bm_data = bmesh.new()
	for pos, normal in positions_normals:
		pos_vec = Vector(pos)
		norm_vec = Vector(normal).normalized()
		quat = Vector((0.0, 0.0, 1.0)).rotation_difference(norm_vec)
		mat_transform = Matrix.Translation(pos_vec) @ quat.to_matrix().to_4x4() @ Matrix.Scale(0.48, 4, (0.0, 0.0, 1.0))
		bmesh.ops.create_icosphere(bm_data, subdivisions=2, radius=radius, matrix=mat_transform)
	obj = create_mesh_object(obj_name, bm_data, material, smooth=True)
	generate_box_uvs(obj, uv_scale=8.0)
	return obj


def make_brass_buckle(obj_name, center, normal_dir, up_dir, width, height, thickness, material):
	norm_vec = Vector(normal_dir).normalized()
	up_vec = Vector(up_dir).normalized()
	right_vec = up_vec.cross(norm_vec).normalized()
	up_vec = norm_vec.cross(right_vec).normalized()
	frame_mat = Matrix((right_vec, up_vec, norm_vec)).transposed().to_4x4()
	frame_mat.translation = Vector(center)

	bm_data = bmesh.new()
	half_w = width * 0.5
	half_h = height * 0.5
	bar_w = thickness
	segments_spec = [
		((0.0, half_h - bar_w * 0.5, 0.0), (width, bar_w, thickness * 1.08)),
		((0.0, -half_h + bar_w * 0.5, 0.0), (width, bar_w, thickness * 1.08)),
		((half_w - bar_w * 0.5, 0.0, 0.0), (bar_w, height, thickness * 1.08)),
		((-half_w + bar_w * 0.5, 0.0, 0.0), (bar_w, height, thickness * 1.08)),
		((0.0, 0.0, thickness * 0.22), (width * 0.84, bar_w * 0.48, thickness * 0.62)),
	]
	for offset, size in segments_spec:
		sub_mat = frame_mat @ Matrix.Translation(Vector(offset)) @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
		bmesh.ops.create_cube(bm_data, size=1.0, matrix=sub_mat)
	obj = create_mesh_object(obj_name, bm_data, material, smooth=True)
	apply_subdiv_and_modifiers(obj, subdiv_levels=0, bevel_width=thickness * 0.26, bevel_segments=2, edge_split_angle_deg=42.0)
	generate_box_uvs(obj, uv_scale=6.0)
	return obj


def make_chain_link(obj_name, center, major_r, minor_r, wire_r, rot_euler, material):
	bm_data = bmesh.new()
	ring_steps = 18
	wire_steps = 8
	rot_mat = Euler(rot_euler, "XYZ").to_matrix()
	center_vec = Vector(center)
	vert_rings = []
	for ring_idx in range(ring_steps):
		theta = (2.0 * math.pi * ring_idx) / float(ring_steps)
		local_pt = Vector((minor_r * math.cos(theta), 0.0, major_r * math.sin(theta)))
		radial = Vector((major_r * math.cos(theta), 0.0, minor_r * math.sin(theta))).normalized()
		binormal = Vector((0.0, 1.0, 0.0))
		wire_ring = []
		for wire_idx in range(wire_steps):
			phi = (2.0 * math.pi * wire_idx) / float(wire_steps)
			offset = radial * (math.cos(phi) * wire_r) + binormal * (math.sin(phi) * wire_r)
			world_pt = center_vec + rot_mat @ (local_pt + offset)
			wire_ring.append(bm_data.verts.new(world_pt))
		vert_rings.append(wire_ring)
	for ring_idx in range(ring_steps):
		next_ring = (ring_idx + 1) % ring_steps
		for wire_idx in range(wire_steps):
			next_wire = (wire_idx + 1) % wire_steps
			bm_data.faces.new(
				(
					vert_rings[ring_idx][wire_idx],
					vert_rings[ring_idx][next_wire],
					vert_rings[next_ring][next_wire],
					vert_rings[next_ring][wire_idx],
				)
			)
	bmesh.ops.recalc_face_normals(bm_data, faces=bm_data.faces)
	obj = create_mesh_object(obj_name, bm_data, material, smooth=True)
	generate_box_uvs(obj, uv_scale=8.0)
	return obj


def make_ornate_medallion(obj_name, center, normal_dir, radius, thickness, brass_mat, enamel_mat):
	norm_vec = Vector(normal_dir).normalized()
	ref_up = Vector((0.0, 0.0, 1.0)) if abs(norm_vec.z) < 0.92 else Vector((1.0, 0.0, 0.0))
	right_vec = ref_up.cross(norm_vec).normalized()
	up_vec = norm_vec.cross(right_vec).normalized()
	frame_mat = Matrix((right_vec, up_vec, norm_vec)).transposed().to_4x4()
	frame_mat.translation = Vector(center)

	brass_bm = bmesh.new()
	bmesh.ops.create_cone(
		brass_bm,
		cap_ends=True,
		cap_tris=False,
		segments=24,
		radius1=radius,
		radius2=radius * 0.86,
		depth=thickness,
		matrix=frame_mat,
	)
	bmesh.ops.create_cone(
		brass_bm,
		cap_ends=True,
		cap_tris=False,
		segments=24,
		radius1=radius * 0.84,
		radius2=radius * 0.72,
		depth=thickness * 0.55,
		matrix=frame_mat @ Matrix.Translation(Vector((0.0, 0.0, thickness * 0.36))),
	)
	for petal_idx in range(8):
		petal_ang = (2.0 * math.pi * petal_idx) / 8.0
		petal_pos = Vector((math.cos(petal_ang) * radius * 0.76, math.sin(petal_ang) * radius * 0.76, thickness * 0.42))
		bmesh.ops.create_icosphere(
			brass_bm,
			subdivisions=2,
			radius=radius * 0.14,
			matrix=frame_mat @ Matrix.Translation(petal_pos) @ Matrix.Diagonal((1.0, 1.0, 0.55, 1.0)),
		)
	bmesh.ops.create_icosphere(
		brass_bm,
		subdivisions=2,
		radius=radius * 0.28,
		matrix=frame_mat @ Matrix.Translation(Vector((0.0, 0.0, thickness * 0.54))) @ Matrix.Diagonal((1.0, 1.0, 0.54, 1.0)),
	)
	brass_obj = create_mesh_object(f"{obj_name}_Brass", brass_bm, brass_mat, smooth=True)
	apply_subdiv_and_modifiers(brass_obj, subdiv_levels=0, edge_split_angle_deg=42.0)
	generate_box_uvs(brass_obj, uv_scale=8.0)

	enamel_bm = bmesh.new()
	bmesh.ops.create_icosphere(
		enamel_bm,
		subdivisions=2,
		radius=radius * 0.56,
		matrix=frame_mat @ Matrix.Translation(Vector((0.0, 0.0, thickness * 0.38))) @ Matrix.Diagonal((1.0, 1.0, 0.34, 1.0)),
	)
	enamel_obj = create_mesh_object(f"{obj_name}_Enamel", enamel_bm, enamel_mat, smooth=True)
	generate_box_uvs(enamel_obj, uv_scale=8.0)
	return [brass_obj, enamel_obj]


def join_objects_with_weights(part_specs, final_name):
	mesh_objs = []
	for obj, weight_map in part_specs:
		for bone_name, weight_fn in weight_map.items():
			vgroup = obj.vertex_groups.get(bone_name)
			if vgroup is None:
				vgroup = obj.vertex_groups.new(name=bone_name)
			if isinstance(weight_fn, (int, float)):
				all_indices = [vert.index for vert in obj.data.vertices]
				if len(all_indices) > 0:
					vgroup.add(all_indices, float(weight_fn), "REPLACE")
			else:
				for vert in obj.data.vertices:
					weight_val = float(weight_fn(vert.co))
					if weight_val > 1e-4:
						vgroup.add([vert.index], weight_val, "REPLACE")
		mesh_objs.append(obj)

	bpy.ops.object.select_all(action="DESELECT")
	for obj in mesh_objs:
		obj.select_set(True)
	bpy.context.view_layer.objects.active = mesh_objs[0]
	if len(mesh_objs) > 1:
		bpy.ops.object.join()
	joined = bpy.context.view_layer.objects.active
	joined.name = final_name
	joined.data.name = f"{final_name}_Mesh"
	joined.select_set(False)
	return joined


def build_torso_and_armor(materials):
	parts = []

	gamb_rings = [
		make_ellipse_ring((0.0, -0.010, 0.92), 0.166, 0.126, 22),
		make_ellipse_ring((0.0, -0.008, 1.08), 0.160, 0.124, 22),
		make_ellipse_ring((0.0, 0.004, 1.24), 0.194, 0.148, 22),
		make_ellipse_ring((0.0, 0.018, 1.44), 0.288, 0.196, 22),
		make_ellipse_ring((0.0, 0.016, 1.60), 0.302, 0.190, 22),
		make_ellipse_ring((0.0, 0.008, 1.70), 0.184, 0.148, 22),
		make_ellipse_ring((0.0, 0.006, 1.79), 0.104, 0.102, 22),
	]
	gamb_torso = build_lofted_shell("GambesonTorso", gamb_rings, materials["Gambeson"], subdiv=1)
	parts.append(
		(
			gamb_torso,
			{
				"Hips": lambda co: max(0.0, min(1.0, (1.18 - co.z) / 0.22)),
				"Spine": lambda co: max(0.0, 1.0 - abs(co.z - 1.26) / 0.24),
				"Chest": lambda co: max(0.0, min(1.0, (co.z - 1.30) / 0.24)) * max(0.0, min(1.0, (1.78 - co.z) / 0.14)),
				"Neck": lambda co: max(0.0, min(1.0, (co.z - 1.66) / 0.12)),
			},
		)
	)

	mail_collar_rings = [
		make_ellipse_ring((0.0, 0.006, 1.66), 0.172, 0.148, 28),
		make_ellipse_ring((0.0, 0.005, 1.74), 0.142, 0.134, 28),
		make_ellipse_ring((0.0, 0.002, 1.81), 0.132, 0.128, 28),
		make_ellipse_ring((0.0, -0.002, 1.87), 0.128, 0.126, 28),
	]
	mail_collar = build_lofted_shell("ChainmailCollar", mail_collar_rings, materials["Chainmail"], subdiv=1, uv_scale=4.2)
	parts.append((mail_collar, {"Neck": 0.72, "Chest": 0.28}))

	mail_skirt_rings = [
		make_ellipse_ring((0.0, -0.006, 0.79), 0.218, 0.160, 24),
		make_ellipse_ring((0.0, -0.008, 0.93), 0.194, 0.148, 24),
		make_ellipse_ring((0.0, -0.006, 1.06), 0.180, 0.138, 24),
	]
	mail_skirt = build_lofted_shell(
		"ChainmailSkirt",
		mail_skirt_rings,
		materials["Chainmail"],
		cap_start=False,
		subdiv=1,
		solidify=0.008,
		uv_scale=4.8,
	)
	parts.append((mail_skirt, {"Hips": 1.0}))

	cuirass_rings = [
		make_ellipse_ring((0.0, -0.004, 1.08), 0.174, 0.142, 36, front_keel=0.036, back_keel=0.012, flute_amp=0.0035, flute_freq=10.0),
		make_ellipse_ring((0.0, 0.008, 1.21), 0.196, 0.156, 36, front_keel=0.056, back_keel=0.016, flute_amp=0.0045, flute_freq=10.0),
		make_ellipse_ring((0.0, 0.022, 1.36), 0.278, 0.204, 36, front_keel=0.074, back_keel=0.018, pec_shelf=0.028, flute_amp=0.003, flute_freq=10.0),
		make_ellipse_ring((0.0, 0.026, 1.52), 0.344, 0.222, 36, front_keel=0.082, back_keel=0.020, pec_shelf=0.036),
		make_ellipse_ring((0.0, 0.016, 1.63), 0.312, 0.198, 36, front_keel=0.048, back_keel=0.014, pec_shelf=0.014),
		make_ellipse_ring((0.0, 0.008, 1.70), 0.206, 0.154, 36, front_keel=0.022, back_keel=0.008),
	]
	cuirass = build_lofted_shell("Cuirass", cuirass_rings, materials["SteelArmor"], cap_start=True, cap_end=True, subdiv=1)
	parts.append(
		(
			cuirass,
			{
				"Spine": lambda co: max(0.0, min(1.0, (1.28 - co.z) / 0.18)),
				"Chest": lambda co: max(0.0, min(1.0, (co.z - 1.12) / 0.18)),
			},
		)
	)

	plackart_grid = []
	for row_idx in range(8):
		t_row = float(row_idx) / 7.0
		z_val = 1.078 + t_row * 0.242
		row_pts = []
		for col_idx in range(17):
			t_col = (float(col_idx) / 16.0) * 2.0 - 1.0
			angle = t_col * 1.24
			cusp_lift = 0.056 * ((1.0 - abs(t_col)) ** 1.40) if row_idx == 7 else 0.022 * t_row * (1.0 - abs(t_col))
			rx = 0.186 + t_row * 0.088
			ry = 0.156 + t_row * 0.062
			keel = (0.044 + 0.046 * t_row) * (math.cos(angle) ** 3.2)
			flute_rib = 0.006 * math.cos(t_col * math.pi * 6.0) * (1.0 - abs(t_col) * 0.45) * math.sin(t_row * math.pi * 0.85)
			pt = Vector((rx * math.sin(angle), 0.012 + ry * math.cos(angle) + keel + flute_rib, z_val + cusp_lift))
			row_pts.append(pt)
		plackart_grid.append(row_pts)
	plackart = build_grid_surface(
		"PlackartPlate",
		plackart_grid,
		materials["SteelArmor"],
		solidify=0.011,
		subdiv=1,
		uv_direct=False,
	)
	parts.append((plackart, {"Spine": 0.65, "Chest": 0.35}))

	plackart_trim_pts = [pt + Vector((0.0, 0.005, 0.002)) for pt in plackart_grid[-1]]
	plackart_trim = make_tube_along_path("PlackartTrim", plackart_trim_pts, 0.0074, materials["RoyalBrass"], segments=10, subdiv=1)
	parts.append((plackart_trim, {"Spine": 0.50, "Chest": 0.50}))

	chest_rivets = []
	for col_idx in range(1, 16, 2):
		pt = plackart_grid[-1][col_idx] + Vector((0.0, 0.007, -0.020))
		chest_rivets.append((pt, Vector((pt.x, pt.y, 0.0)).normalized()))
	chest_rivets_obj = make_rivet_batch("ChestRivets", chest_rivets, 0.0065, materials["RoyalBrass"])
	parts.append((chest_rivets_obj, {"Chest": 0.55, "Spine": 0.45}))

	shield_center_z = 1.466
	shield_grid = []
	for row_i in range(11):
		t_r = (float(row_i) / 10.0) * 2.0 - 1.0
		shield_z = t_r * 0.104
		if t_r >= 0.0:
			half_w = 0.090 * (1.0 - 0.14 * (t_r ** 2.2))
		else:
			half_w = 0.090 * max(0.06, (1.0 + t_r) ** 0.72)
		row_pts = []
		for col_i in range(11):
			t_c = (float(col_i) / 10.0) * 2.0 - 1.0
			shield_x = t_c * half_w
			crown_z = 0.011 * (1.0 - t_c * t_c) * max(0.0, t_r)
			dome_swell = 0.018 * (1.0 - t_c * t_c) * (1.0 - t_r * t_r)
			curve_y = 0.336 - 1.24 * (shield_x * shield_x) - 0.18 * abs(shield_z) + dome_swell
			row_pts.append(Vector((shield_x, curve_y, shield_center_z + shield_z + crown_z)))
		shield_grid.append(row_pts)
	crest_plate = build_grid_surface(
		"HeraldicShieldBack",
		shield_grid,
		materials["RoyalEnamel"],
		solidify=0.016,
		subdiv=1,
		uv_direct=False,
		solidify_offset=-0.8,
		edge_split_angle_deg=44.0,
	)
	parts.append((crest_plate, {"Chest": 1.0}))

	shield_rim_pts = (
		[pt + Vector((0.0, 0.006, 0.0)) for pt in shield_grid[0]]
		+ [shield_grid[row_i][-1] + Vector((0.0, 0.006, 0.0)) for row_i in range(1, 11)]
		+ [pt + Vector((0.0, 0.006, 0.0)) for pt in reversed(shield_grid[-1][:-1])]
		+ [shield_grid[row_i][0] + Vector((0.0, 0.006, 0.0)) for row_i in range(9, -1, -1)]
	)
	crest_rim = make_tube_along_path("HeraldicShieldRim", shield_rim_pts, 0.0076, materials["RoyalBrass"], segments=10, cap_ends=False, subdiv=1)
	parts.append((crest_rim, {"Chest": 1.0}))

	shield_pins = make_rivet_batch(
		"HeraldicShieldPins",
		[
			(shield_grid[-2][1] + Vector((0.002, 0.010, -0.002)), (-0.25, 0.96, 0.10)),
			(shield_grid[-2][-2] + Vector((-0.002, 0.010, -0.002)), (0.25, 0.96, 0.10)),
			(shield_grid[1][5] + Vector((0.0, 0.010, 0.004)), (0.0, 0.96, -0.15)),
		],
		0.0062,
		materials["RoyalBrass"],
	)
	parts.append((shield_pins, {"Chest": 1.0}))

	sun_bm = bmesh.new()
	bmesh.ops.create_icosphere(
		sun_bm,
		subdivisions=2,
		radius=1.0,
		matrix=Matrix.Translation(Vector((0.0, 0.362, shield_center_z + 0.006))) @ Matrix.Diagonal((0.023, 0.011, 0.023, 1.0)),
	)
	for ray_idx in range(8):
		ray_ang = (2.0 * math.pi * ray_idx) / 8.0
		ray_len = 0.072 if ray_idx % 2 == 0 else 0.048
		ray_w = 0.0105 if ray_idx % 2 == 0 else 0.0076
		mid_x = math.sin(ray_ang) * ray_len * 0.48
		mid_z = math.cos(ray_ang) * ray_len * 0.48
		ray_mid = Vector((mid_x, 0.360 - 1.15 * (mid_x * mid_x) - 0.10 * abs(mid_z), shield_center_z + 0.006 + mid_z))
		ray_rot = Euler((0.0, ray_ang, 0.0), "XYZ").to_matrix().to_4x4()
		bmesh.ops.create_cone(
			sun_bm,
			cap_ends=True,
			cap_tris=False,
			segments=4,
			radius1=ray_w,
			radius2=0.0014,
			depth=ray_len,
			matrix=Matrix.Translation(ray_mid) @ ray_rot,
		)
	bmesh.ops.recalc_face_normals(sun_bm, faces=sun_bm.faces)
	sun_obj = create_mesh_object("HeraldicSunEmblem", sun_bm, materials["RoyalBrass"], smooth=True)
	apply_subdiv_and_modifiers(sun_obj, subdiv_levels=0, edge_split_angle_deg=36.0)
	generate_box_uvs(sun_obj, uv_scale=6.0)
	parts.append((sun_obj, {"Chest": 1.0}))

	gorget_collar_rings = [
		make_ellipse_ring((0.0, 0.014, 1.644), 0.278, 0.208, 36, front_keel=0.046, back_keel=0.016),
		make_ellipse_ring((0.0, 0.013, 1.686), 0.236, 0.184, 36, front_keel=0.038, back_keel=0.012),
		make_ellipse_ring((0.0, 0.011, 1.724), 0.186, 0.158, 36, front_keel=0.026, back_keel=0.010),
		make_ellipse_ring((0.0, 0.009, 1.758), 0.158, 0.144, 36, front_keel=0.018, back_keel=0.008),
		make_ellipse_ring((0.0, 0.008, 1.788), 0.148, 0.140, 36, front_keel=0.014, back_keel=0.006),
	]
	gorget_shell = build_lofted_shell(
		"GorgetSculpted",
		gorget_collar_rings,
		materials["SteelArmor"],
		cap_start=False,
		cap_end=False,
		subdiv=1,
		solidify=0.011,
	)
	parts.append(
		(
			gorget_shell,
			{
				"Chest": lambda vert_co: max(0.25, min(1.0, (1.79 - vert_co.z) / 0.14)),
				"Neck": lambda vert_co: max(0.0, min(0.75, (vert_co.z - 1.66) / 0.13)),
			},
		)
	)
	for rim_idx, rim_ring in ((0, gorget_collar_rings[0]), (1, gorget_collar_rings[-1])):
		seam_shift = len(rim_ring) // 2
		rotated_rim = rim_ring[seam_shift:] + rim_ring[: seam_shift + 1]
		gorget_rim = make_tube_along_path(
			f"GorgetRim_{rim_idx}",
			[pt + Vector((0.0, 0.0, 0.002)) for pt in rotated_rim],
			0.0074 if rim_idx == 0 else 0.0068,
			materials["RoyalBrass"],
			segments=10,
			cap_ends=False,
			subdiv=1,
		)
		neck_w = 0.18 if rim_idx == 0 else 0.62
		parts.append((gorget_rim, {"Chest": 1.0 - neck_w, "Neck": neck_w}))

	for fauld_idx in range(3):
		z_top = 1.072 - fauld_idx * 0.058
		z_bot = z_top - 0.066
		flare = 0.011 * fauld_idx
		fauld_rings = [
			make_ellipse_ring((0.0, -0.004, z_bot), 0.198 + flare, 0.156 + flare, 28, front_keel=0.022),
			make_ellipse_ring((0.0, -0.004, z_top), 0.184 + flare, 0.146 + flare, 28, front_keel=0.020),
		]
		fauld_plate = build_lofted_shell(
			f"FauldLame_{fauld_idx}",
			fauld_rings,
			materials["SteelArmor"],
			cap_start=False,
			cap_end=False,
			subdiv=1,
			solidify=0.009,
		)
		parts.append((fauld_plate, {"Hips": 1.0}))

	belt_rings = [
		make_ellipse_ring((0.0, -0.002, 1.036), 0.194, 0.156, 36, front_keel=0.022),
		make_ellipse_ring((0.0, -0.002, 1.052), 0.198, 0.160, 36, front_keel=0.024),
		make_ellipse_ring((0.0, -0.002, 1.098), 0.198, 0.160, 36, front_keel=0.024),
		make_ellipse_ring((0.0, -0.002, 1.114), 0.193, 0.155, 36, front_keel=0.022),
	]
	belt = build_lofted_shell("UtilityBelt", belt_rings, materials["SaddleLeather"], cap_start=True, cap_end=True, subdiv=1)
	parts.append((belt, {"Hips": 1.0}))

	belt_buckle = make_brass_buckle(
		"BeltBuckle",
		center=(0.0, 0.186, 1.075),
		normal_dir=(0.0, 1.0, 0.0),
		up_dir=(0.0, 0.0, 1.0),
		width=0.096,
		height=0.094,
		thickness=0.016,
		material=materials["RoyalBrass"],
	)
	parts.append((belt_buckle, {"Hips": 1.0}))

	belt_studs = []
	for stud_idx in range(14):
		ang = (2.0 * math.pi * stud_idx) / 14.0
		if abs(ang) < 0.34 or abs(ang - 2.0 * math.pi) < 0.34:
			continue
		stud_x = 0.198 * math.sin(ang)
		stud_y = -0.002 + 0.160 * math.cos(ang)
		belt_studs.append(((stud_x, stud_y, 1.075), (math.sin(ang), math.cos(ang), 0.0)))
	belt_studs_obj = make_rivet_batch("BeltStuds", belt_studs, 0.008, materials["RoyalBrass"])
	parts.append((belt_studs_obj, {"Hips": 1.0}))

	pouch_rings = [
		make_ellipse_ring((0.222, 0.036, 0.918), 0.036, 0.056, 18, rot_z=0.22),
		make_ellipse_ring((0.234, 0.038, 0.980), 0.048, 0.068, 18, rot_z=0.22),
		make_ellipse_ring((0.224, 0.036, 1.050), 0.042, 0.060, 18, rot_z=0.22),
	]
	pouch = build_lofted_shell("BeltPouch", pouch_rings, materials["SaddleLeather"], subdiv=1)
	parts.append((pouch, {"Hips": 1.0}))

	pouch_flap_grid = []
	for row_i in range(5):
		t_r = float(row_i) / 4.0
		z_f = 1.056 - t_r * 0.082
		out_f = 0.270 + 0.013 * math.sin(t_r * math.pi * 0.8)
		row_pts = []
		for col_i in range(7):
			t_c = (float(col_i) / 6.0) * 2.0 - 1.0
			v_tip = -0.016 * (1.0 - abs(t_c)) * t_r
			row_pts.append(Vector((out_f - 0.010 * (t_c * t_c), 0.038 + t_c * 0.052, z_f + v_tip)))
		pouch_flap_grid.append(row_pts)
	pouch_flap = build_grid_surface("BeltPouchFlap", pouch_flap_grid, materials["SaddleLeather"], solidify=0.008, subdiv=1, uv_direct=False)
	parts.append((pouch_flap, {"Hips": 1.0}))

	pouch_clasp = make_brass_buckle(
		"BeltPouchClasp",
		center=(0.282, 0.040, 0.974),
		normal_dir=(0.96, 0.16, 0.0),
		up_dir=(0.0, 0.0, 1.0),
		width=0.025,
		height=0.028,
		thickness=0.006,
		material=materials["RoyalBrass"],
	)
	parts.append((pouch_clasp, {"Hips": 1.0}))

	sack_dring = make_chain_link(
		"BeltSackDRing",
		center=(-0.214, -0.008, 1.054),
		major_r=0.026,
		minor_r=0.020,
		wire_r=0.0072,
		rot_euler=(0.0, 0.16, 0.15),
		material=materials["RoyalBrass"],
	)
	parts.append((sack_dring, {"Hips": 1.0}))

	for side_sign, side_tag in ((1.0, "R"), (-1.0, "L")):
		bone_arm = f"UpperArm.{side_tag}"
		bone_sh = f"Shoulder.{side_tag}"
		sh_center = Vector((side_sign * 0.358, 0.008, 1.592))

		shoulder_mail_bm = bmesh.new()
		bmesh.ops.create_icosphere(
			shoulder_mail_bm,
			subdivisions=3,
			radius=1.0,
			matrix=Matrix.Translation(Vector((side_sign * 0.324, 0.008, 1.564))) @ Matrix.Diagonal((0.134, 0.136, 0.122, 1.0)),
		)
		shoulder_mail = create_mesh_object(f"ShoulderMail_{side_tag}", shoulder_mail_bm, materials["Chainmail"], smooth=True)
		generate_box_uvs(shoulder_mail, uv_scale=4.2)
		parts.append((shoulder_mail, {"Chest": 0.45, bone_sh: 0.35, bone_arm: 0.20}))

		for tier_idx, (z_top, z_bot, rad_out, span_y, lame_flare) in enumerate(
			[
				(1.718, 1.556, 0.212, 0.208, 0.020),
				(1.588, 1.484, 0.172, 0.174, 0.012),
				(1.502, 1.412, 0.148, 0.150, 0.010),
			]
		):
			tier_grid = []
			for row_i in range(9):
				t_row = float(row_i) / 8.0
				z_curr = z_top + (z_bot - z_top) * t_row
				dome_arch = math.sin(t_row * math.pi * 0.78)
				row_pts = []
				for col_i in range(19):
					t_col = (float(col_i) / 18.0) * 2.0 - 1.0
					ang = t_col * 1.42
					cos_ang = math.cos(ang)
					sin_ang = math.sin(ang)
					crown_swell = 0.036 * math.sin(t_row * math.pi * 0.85) * (cos_ang ** 1.35) if tier_idx == 0 else 0.0
					haute_guard = 0.022 * ((1.0 - t_row) ** 2.4) * (cos_ang ** 1.6) if tier_idx == 0 else 0.0
					scallop = -0.018 * (math.cos(t_col * math.pi * 0.5) ** 2) if row_i == 8 else 0.0
					flute_wave = 0.0055 * math.cos(t_col * math.pi * 4.0) * math.sin(t_row * math.pi)
					out_r = rad_out + dome_arch * 0.038 + lame_flare * t_row + flute_wave
					if tier_idx == 0:
						inner_tuck = 0.194 + 0.084 * (t_row ** 0.72)
						local_x = side_sign * (
							inner_tuck + out_r * (0.24 + 0.76 * cos_ang) * (0.12 + 0.88 * math.sin(t_row * math.pi * 0.54 + 0.06))
						)
						local_y = sh_center.y + span_y * sin_ang * (0.64 + 0.36 * (t_row ** 0.75))
					else:
						local_x = side_sign * (0.278 + out_r * (0.34 + 0.66 * cos_ang) * (0.66 + 0.34 * t_row))
						local_y = sh_center.y + span_y * sin_ang * (0.80 + 0.20 * t_row)
					local_z = z_curr + crown_swell + haute_guard + scallop - 0.034 * (1.0 - cos_ang)
					row_pts.append(Vector((local_x, local_y, local_z)))
				tier_grid.append(row_pts)
			pauldron_plate = build_grid_surface(
				f"Pauldron_{side_tag}_{tier_idx}",
				tier_grid,
				materials["SteelArmor"],
				solidify=0.014,
				subdiv=1,
				uv_direct=False,
			)
			weight_sh = 0.76 if tier_idx == 0 else (0.48 if tier_idx == 1 else 0.22)
			parts.append((pauldron_plate, {bone_sh: weight_sh, bone_arm: 1.0 - weight_sh}))

			trim_pts = [pt for pt in tier_grid[-1]]
			trim_tube = make_tube_along_path(
				f"PauldronTrim_{side_tag}_{tier_idx}",
				trim_pts,
				0.0084 if tier_idx == 0 else 0.0068,
				materials["RoyalBrass"],
				segments=10,
				subdiv=1,
			)
			parts.append((trim_tube, {bone_sh: weight_sh, bone_arm: 1.0 - weight_sh}))

			if tier_idx == 0:
				top_trim = make_tube_along_path(
					f"PauldronTopTrim_{side_tag}",
					tier_grid[0],
					0.0080,
					materials["RoyalBrass"],
					segments=10,
					subdiv=1,
				)
				parts.append((top_trim, {bone_sh: weight_sh, bone_arm: 1.0 - weight_sh}))

				crest_ridge_pts = [tier_grid[row_i][9] + Vector((side_sign * 0.004, 0.0, 0.004)) for row_i in range(9)]
				crest_ridge = make_tube_along_path(
					f"PauldronRidge_{side_tag}",
					crest_ridge_pts,
					0.0076,
					materials["RoyalBrass"],
					segments=10,
					subdiv=1,
				)
				parts.append((crest_ridge, {bone_sh: weight_sh, bone_arm: 1.0 - weight_sh}))

			rivet_list = []
			for col_i in (2, 7, 11, 16):
				rpt = tier_grid[6][col_i]
				out_norm = Vector((side_sign * 0.85, rpt.y * 2.0, 0.28)).normalized()
				rivet_list.append((rpt + out_norm * 0.0035, out_norm))
			rivet_obj = make_rivet_batch(f"PauldronRivets_{side_tag}_{tier_idx}", rivet_list, 0.0065, materials["RoyalBrass"])
			parts.append((rivet_obj, {bone_sh: weight_sh, bone_arm: 1.0 - weight_sh}))

	for side_sign, side_tag in ((1.0, "R"), (-1.0, "L")):
		bone_leg = f"UpperLeg.{side_tag}"
		ang_max = 1.42 if side_sign > 0.0 else 1.20
		for lame_idx in range(4):
			z_top = 1.028 - lame_idx * 0.068
			z_bot = z_top - 0.078
			tasset_grid = []
			for row_i in range(4):
				t_row = float(row_i) / 3.0
				z_curr = z_top + (z_bot - z_top) * t_row
				flare_out = 0.013 * lame_idx + 0.011 * t_row
				row_pts = []
				for col_i in range(9):
					t_col = float(col_i) / 8.0
					ang = side_sign * (0.42 + t_col * (ang_max - 0.42))
					rx = 0.210 + flare_out
					ry = 0.168 + flare_out
					cusp = -0.020 * math.sin(t_col * math.pi)
					pt = Vector((rx * math.sin(ang), 0.006 + ry * math.cos(ang), z_curr + cusp))
					row_pts.append(pt)
				tasset_grid.append(row_pts)
			tasset_plate = build_grid_surface(
				f"Tasset_{side_tag}_{lame_idx}",
				tasset_grid,
				materials["SteelArmor"],
				solidify=0.010,
				subdiv=1,
				uv_direct=False,
			)
			weight_hips = max(0.15, 0.72 - 0.19 * lame_idx)
			parts.append((tasset_plate, {"Hips": weight_hips, bone_leg: 1.0 - weight_hips}))

			t_trim = make_tube_along_path(
				f"TassetTrim_{side_tag}_{lame_idx}",
				tasset_grid[-1],
				0.0064 if lame_idx == 3 else 0.0050,
				materials["RoyalBrass"],
				segments=10,
				subdiv=1,
			)
			parts.append((t_trim, {"Hips": weight_hips, bone_leg: 1.0 - weight_hips}))

		for strap_u in (0.28, 0.72):
			ang = side_sign * (0.42 + strap_u * (ang_max - 0.42))
			strap_pts = [
				Vector((0.204 * math.sin(ang), 0.006 + 0.166 * math.cos(ang), 1.064)),
				Vector((0.212 * math.sin(ang), 0.006 + 0.172 * math.cos(ang), 1.028)),
				Vector((0.218 * math.sin(ang), 0.006 + 0.178 * math.cos(ang), 0.986)),
			]
			t_strap = make_strap_ribbon(
				f"TassetStrap_{side_tag}_{int(strap_u * 10)}",
				strap_pts,
				0.022,
				0.007,
				materials["SaddleLeather"],
				subdiv=0,
			)
			parts.append((t_strap, {"Hips": 0.85, bone_leg: 0.15}))

	return parts


def make_limb_tube(obj_name, start_pt, end_pt, r_start, r_end, material, flare_mid=1.0, segments=18, subdiv=1, cap_ends=True):
	start_v = Vector(start_pt)
	end_v = Vector(end_pt)
	axis = end_v - start_v
	axis_len = axis.length
	tangent = axis.normalized()
	ref = Vector((0.0, 1.0, 0.0)) if abs(tangent.y) < 0.9 else Vector((1.0, 0.0, 0.0))
	side_a = tangent.cross(ref).normalized()
	side_b = side_a.cross(tangent).normalized()

	rings = []
	for step_idx in range(6):
		t_val = float(step_idx) / 5.0
		pos = start_v + tangent * (axis_len * t_val)
		rad = (r_start * (1.0 - t_val) + r_end * t_val) * (1.0 + (flare_mid - 1.0) * math.sin(t_val * math.pi))
		ring = []
		for seg_idx in range(segments):
			ang = (2.0 * math.pi * seg_idx) / float(segments)
			ring.append(pos + side_a * (math.cos(ang) * rad) + side_b * (math.sin(ang) * rad))
		rings.append(ring)
	return build_lofted_shell(obj_name, rings, material, cap_start=cap_ends, cap_end=cap_ends, subdiv=subdiv)


def build_arms_and_gauntlets(materials):
	parts = []
	arm_configs = {
		"R": {
			"side": 1.0,
			"shoulder": Vector((0.358, 0.006, 1.588)),
			"elbow": Vector((0.464, -0.044, 1.282)),
			"wrist": Vector((0.504, 0.026, 0.996)),
			"hand_dir": Vector((0.14, -0.26, -0.955)).normalized(),
			"back_hint": Vector((0.95, -0.25, 0.16)).normalized(),
		},
		"L": {
			"side": -1.0,
			"shoulder": Vector((-0.358, 0.006, 1.588)),
			"elbow": Vector((-0.474, 0.022, 1.272)),
			"wrist": Vector((-0.468, 0.348, 1.246)),
			"hand_dir": Vector((-0.04, 0.96, -0.26)).normalized(),
			"back_hint": Vector((-0.18, 0.22, 0.96)).normalized(),
		},
	}

	for side_tag, cfg in arm_configs.items():
		side_sign = cfg["side"]
		bone_up = f"UpperArm.{side_tag}"
		bone_lo = f"LowerArm.{side_tag}"
		bone_hd = f"Hand.{side_tag}"
		sh_pt = cfg["shoulder"]
		el_pt = cfg["elbow"]
		wr_pt = cfg["wrist"]

		upper_gamb = make_limb_tube(f"UpperGambeson_{side_tag}", sh_pt, el_pt, 0.082, 0.068, materials["Gambeson"], flare_mid=1.06, subdiv=0)
		parts.append((upper_gamb, {bone_up: 1.0}))

		rere_start = sh_pt.lerp(el_pt, 0.20)
		rere_end = sh_pt.lerp(el_pt, 0.86)
		rerebrace = make_limb_tube(f"Rerebrace_{side_tag}", rere_start, rere_end, 0.092, 0.078, materials["SteelArmor"], flare_mid=1.08, subdiv=1)
		parts.append((rerebrace, {bone_up: 1.0}))

		elbow_mail = make_limb_tube(
			f"ElbowMail_{side_tag}",
			sh_pt.lerp(el_pt, 0.80),
			el_pt.lerp(wr_pt, 0.22),
			0.070,
			0.066,
			materials["Chainmail"],
			flare_mid=1.04,
			subdiv=0,
		)
		parts.append((elbow_mail, {bone_up: 0.5, bone_lo: 0.5}))

		up_dir = (sh_pt - el_pt).normalized()
		lo_dir = (wr_pt - el_pt).normalized()
		out_el = (-(up_dir + lo_dir)).normalized()
		if out_el.length < 0.2:
			out_el = Vector((side_sign * 0.7, -0.7, 0.0)).normalized()
		side_el = up_dir.cross(out_el).normalized()
		couter_center = el_pt + out_el * 0.008
		couter_mat = Matrix((side_el, up_dir, out_el)).transposed().to_4x4()
		couter_mat.translation = couter_center

		couter_grid = []
		for row_i in range(7):
			t_row = (float(row_i) / 6.0) * 2.0 - 1.0
			row_pts = []
			for col_i in range(15):
				t_col = (float(col_i) / 14.0) * 2.0 - 1.0
				ang = t_col * 1.62
				wrap_x = 0.074 * math.sin(ang)
				wrap_z = 0.068 * math.cos(ang) * math.cos(t_row * 0.72) + 0.014 * ((1.0 - abs(t_col)) ** 1.5) * (1.0 - t_row * t_row)
				wing_flare = 0.015 * max(0.0, abs(t_col) - 0.52) * (1.0 - t_row * t_row)
				local_pt = Vector((wrap_x + math.copysign(wing_flare, t_col), 0.076 * t_row, wrap_z))
				row_pts.append(couter_mat @ local_pt)
			couter_grid.append(row_pts)
		couter_obj = build_grid_surface(f"Couter_{side_tag}", couter_grid, materials["SteelArmor"], solidify=0.011, subdiv=1, uv_direct=False)
		parts.append((couter_obj, {bone_up: 0.42, bone_lo: 0.58}))

		couter_top_trim = make_tube_along_path(f"CouterTopTrim_{side_tag}", couter_grid[0], 0.0056, materials["RoyalBrass"], segments=10, subdiv=1)
		couter_bot_trim = make_tube_along_path(f"CouterBotTrim_{side_tag}", couter_grid[-1], 0.0056, materials["RoyalBrass"], segments=10, subdiv=1)
		parts.append((couter_top_trim, {bone_up: 0.55, bone_lo: 0.45}))
		parts.append((couter_bot_trim, {bone_up: 0.30, bone_lo: 0.70}))

		couter_boss = make_rivet_batch(
			f"CouterBoss_{side_tag}",
			[(couter_center + out_el * 0.084, out_el)],
			0.013,
			materials["RoyalBrass"],
		)
		parts.append((couter_boss, {bone_up: 0.42, bone_lo: 0.58}))

		lower_gamb = make_limb_tube(f"LowerGambeson_{side_tag}", el_pt, wr_pt, 0.068, 0.052, materials["Gambeson"], subdiv=0)
		parts.append((lower_gamb, {bone_lo: 1.0}))

		vam_start = el_pt.lerp(wr_pt, 0.14)
		vam_end = el_pt.lerp(wr_pt, 0.98)
		vambrace = make_limb_tube(f"Vambrace_{side_tag}", vam_start, vam_end, 0.084, 0.058, materials["SteelArmor"], flare_mid=1.10, subdiv=1)
		parts.append((vambrace, {bone_lo: 1.0}))

		cuff_start = el_pt.lerp(wr_pt, 0.66)
		cuff_end = el_pt.lerp(wr_pt, 1.03)
		cuff_axis = (wr_pt - el_pt).normalized()
		cuff_ref = Vector((0.0, 1.0, 0.0)) if abs(cuff_axis.y) < 0.9 else Vector((1.0, 0.0, 0.0))
		cuff_sa = cuff_axis.cross(cuff_ref).normalized()
		cuff_sb = cuff_sa.cross(cuff_axis).normalized()
		cuff_rings = []
		for frac_pos, rad_val, point_ext in (
			(0.0, 0.074, 0.022),
			(0.32, 0.068, 0.010),
			(0.68, 0.060, 0.004),
			(1.0, 0.062, 0.000),
		):
			base_pos = cuff_start.lerp(cuff_end, frac_pos)
			ring = []
			for seg_i in range(20):
				ang = (2.0 * math.pi * seg_i) / 20.0
				back_peak = point_ext * (max(0.0, math.cos(ang)) ** 2.0)
				ring.append(
					base_pos
					- cuff_axis * back_peak
					+ cuff_sa * (math.cos(ang) * rad_val)
					+ cuff_sb * (math.sin(ang) * rad_val * 0.92)
				)
			cuff_rings.append(ring)
		wrist_cuff = build_lofted_shell(f"WristCuff_{side_tag}", cuff_rings, materials["SteelArmor"], cap_start=True, cap_end=True, subdiv=1)
		parts.append((wrist_cuff, {bone_lo: 0.62, bone_hd: 0.38}))

		cuff_rim_pts = cuff_rings[0] + [cuff_rings[0][0]]
		cuff_rim = make_tube_along_path(f"WristCuffRim_{side_tag}", cuff_rim_pts, 0.0074, materials["RoyalBrass"], segments=10, cap_ends=False, subdiv=1)
		parts.append((cuff_rim, {bone_lo: 0.72, bone_hd: 0.28}))

		hand_fwd = cfg["hand_dir"]
		back_hint = cfg["back_hint"]
		hand_lat = hand_fwd.cross(back_hint).normalized()
		hand_up = hand_lat.cross(hand_fwd).normalized()
		hand_mat = Matrix((hand_lat, hand_fwd, hand_up)).transposed().to_4x4()
		hand_center = wr_pt + hand_fwd * 0.054
		thumb_side = -side_sign
		cfg["hand_mat"] = hand_mat
		cfg["hand_center"] = hand_center
		cfg["thumb_side"] = thumb_side

		palm_rings = []
		for local_y, half_x, half_z, arch_z in (
			(-0.048, 0.046, 0.033, 0.007),
			(-0.006, 0.054, 0.036, 0.013),
			(0.036, 0.056, 0.034, 0.015),
			(0.060, 0.050, 0.026, 0.008),
		):
			ring = []
			for seg_idx in range(18):
				ang = (2.0 * math.pi * seg_idx) / 18.0
				lx = half_x * math.cos(ang)
				lz = half_z * math.sin(ang) + (arch_z if math.sin(ang) > 0.0 else 0.0)
				ring.append(hand_center + (hand_mat @ Vector((lx, local_y, lz))))
			palm_rings.append(ring)
		palm_obj = build_lofted_shell(f"GauntletPalm_{side_tag}", palm_rings, materials["SteelArmor"], subdiv=1)
		parts.append((palm_obj, {bone_hd: 1.0}))

		knuckle_bar_pts = [
			hand_center + (hand_mat @ Vector((-0.048 + step_i * 0.024, 0.048, 0.032 + 0.008 * math.sin(step_i * math.pi / 4.0))))
			for step_i in range(5)
		]
		knuckle_bar = make_tube_along_path(
			f"GauntletKnuckleGuard_{side_tag}",
			knuckle_bar_pts,
			[0.0085, 0.0115, 0.0125, 0.0115, 0.0085],
			materials["RoyalBrass"],
			segments=10,
			subdiv=1,
		)
		parts.append((knuckle_bar, {bone_hd: 1.0}))

		knuckle_studs = [
			(hand_center + (hand_mat @ Vector((-0.036 + idx * 0.024, 0.050, 0.043))), hand_up)
			for idx in range(4)
		]
		knuckle_studs_obj = make_rivet_batch(f"GauntletKnuckleStuds_{side_tag}", knuckle_studs, 0.0072, materials["RoyalBrass"])
		parts.append((knuckle_studs_obj, {bone_hd: 1.0}))

		finger_inner_bm = bmesh.new()
		bmesh.ops.create_icosphere(
			finger_inner_bm,
			subdivisions=2,
			radius=1.0,
			matrix=Matrix.Translation(hand_center + hand_mat @ Vector((0.0, 0.034, -0.016)))
			@ hand_mat.to_3x3().to_4x4()
			@ Matrix.Diagonal((0.038, 0.026, 0.018, 1.0)),
		)
		finger_inner = create_mesh_object(f"GauntletLeatherInner_{side_tag}", finger_inner_bm, materials["SaddleLeather"], smooth=True)
		generate_box_uvs(finger_inner, uv_scale=6.0)
		parts.append((finger_inner, {bone_hd: 1.0}))

		finger_specs = (
			(0.036, 0.96, 0.0136),
			(0.012, 1.03, 0.0142),
			(-0.012, 0.98, 0.0136),
			(-0.036, 0.86, 0.0124),
		)
		for finger_idx, (lat_base, len_scale, rad_base) in enumerate(finger_specs):
			finger_lat = thumb_side * lat_base
			finger_pts = [
				hand_center + (hand_mat @ Vector((finger_lat, 0.044, 0.016))),
				hand_center + (hand_mat @ Vector((finger_lat, 0.044 + 0.036 * len_scale, 0.002))),
				hand_center + (hand_mat @ Vector((finger_lat, 0.044 + 0.042 * len_scale, -0.028 * len_scale))),
				hand_center + (hand_mat @ Vector((finger_lat, 0.044 + 0.018 * len_scale, -0.052 * len_scale))),
				hand_center + (hand_mat @ Vector((finger_lat, 0.044 - 0.008 * len_scale, -0.044 * len_scale))),
			]
			finger_tube = make_tube_along_path(
				f"GauntletFinger_{side_tag}_{finger_idx}",
				finger_pts,
				[rad_base, rad_base * 0.95, rad_base * 0.88, rad_base * 0.80, rad_base * 0.66],
				materials["SteelArmor"],
				segments=10,
				subdiv=1,
			)
			parts.append((finger_tube, {bone_hd: 1.0}))

		thumb_pts = [
			hand_center + (hand_mat @ Vector((thumb_side * 0.042, 0.004, -0.004))),
			hand_center + (hand_mat @ Vector((thumb_side * 0.056, 0.036, -0.016))),
			hand_center + (hand_mat @ Vector((thumb_side * 0.042, 0.062, -0.036))),
			hand_center + (hand_mat @ Vector((thumb_side * 0.016, 0.060, -0.042))),
		]
		thumb_tube = make_tube_along_path(
			f"GauntletThumb_{side_tag}",
			thumb_pts,
			[0.0160, 0.0145, 0.0128, 0.0108],
			materials["SteelArmor"],
			segments=10,
			subdiv=1,
		)
		parts.append((thumb_tube, {bone_hd: 1.0}))

	return parts, arm_configs


def build_legs_and_sabatons(materials):
	parts = []
	for side_sign, side_tag in ((1.0, "R"), (-1.0, "L")):
		bone_up = f"UpperLeg.{side_tag}"
		bone_lo = f"LowerLeg.{side_tag}"
		bone_ft = f"Foot.{side_tag}"
		hip_x = side_sign * 0.136
		knee_x = side_sign * 0.168
		ankle_x = side_sign * 0.184
		toe_yaw = -side_sign * 0.24

		hip_pt = Vector((hip_x, -0.012, 1.032))
		knee_pt = Vector((knee_x, 0.036, 0.602))
		ankle_pt = Vector((ankle_x, -0.022, 0.146))

		thigh_gamb = make_limb_tube(f"ThighGambeson_{side_tag}", hip_pt, knee_pt, 0.114, 0.088, materials["Gambeson"], flare_mid=1.05, subdiv=0)
		parts.append((thigh_gamb, {bone_up: 1.0}))

		cuisse_rings = [
			make_ellipse_ring(hip_pt.lerp(knee_pt, 0.06), 0.124, 0.120, 26, front_keel=0.030, flute_amp=0.0025, flute_freq=8.0),
			make_ellipse_ring(hip_pt.lerp(knee_pt, 0.44), 0.116, 0.114, 26, front_keel=0.036, flute_amp=0.0030, flute_freq=8.0),
			make_ellipse_ring(hip_pt.lerp(knee_pt, 0.80), 0.098, 0.098, 26, front_keel=0.028),
		]
		cuisse = build_lofted_shell(f"Cuisse_{side_tag}", cuisse_rings, materials["SteelArmor"], subdiv=1)
		parts.append((cuisse, {bone_up: 1.0}))

		cuisse_trim = make_tube_along_path(
			f"CuisseTrim_{side_tag}",
			cuisse_rings[-1] + [cuisse_rings[-1][0]],
			0.0065,
			materials["RoyalBrass"],
			segments=8,
			cap_ends=False,
			subdiv=0,
		)
		parts.append((cuisse_trim, {bone_up: 1.0}))

		poleyn_grid = []
		for row_i in range(7):
			t_row = (float(row_i) / 6.0) * 2.0 - 1.0
			z_curr = knee_pt.z - t_row * 0.104
			row_pts = []
			for col_i in range(13):
				t_col = (float(col_i) / 12.0) * 2.0 - 1.0
				ang = t_col * 1.44
				center_keel = 0.032 * ((1.0 - abs(t_col)) ** 1.45) * (1.0 - t_row * t_row)
				out_rx = 0.098 + 0.012 * (1.0 - t_row * t_row)
				out_ry = 0.096 + 0.022 * (1.0 - t_row * t_row) + center_keel
				wing_extra = 0.036 * max(0.0, side_sign * t_col - 0.34) * (1.0 - 0.35 * abs(t_row))
				pt_x = knee_pt.x + out_rx * math.sin(ang) + side_sign * wing_extra
				pt_y = knee_pt.y + out_ry * math.cos(ang)
				row_pts.append(Vector((pt_x, pt_y, z_curr)))
			poleyn_grid.append(row_pts)
		poleyn_obj = build_grid_surface(f"Poleyn_{side_tag}", poleyn_grid, materials["SteelArmor"], solidify=0.012, subdiv=1, uv_direct=False)
		parts.append((poleyn_obj, {bone_up: 0.45, bone_lo: 0.55}))

		poleyn_top_trim = make_tube_along_path(f"PoleynTopTrim_{side_tag}", poleyn_grid[0], 0.0064, materials["RoyalBrass"], segments=10, subdiv=1)
		poleyn_bot_trim = make_tube_along_path(f"PoleynBotTrim_{side_tag}", poleyn_grid[-1], 0.0064, materials["RoyalBrass"], segments=10, subdiv=1)
		parts.append((poleyn_top_trim, {bone_up: 0.55, bone_lo: 0.45}))
		parts.append((poleyn_bot_trim, {bone_up: 0.35, bone_lo: 0.65}))

		poleyn_rivets = make_rivet_batch(
			f"PoleynRivets_{side_tag}",
			[
				(poleyn_grid[3][6] + Vector((0.0, 0.010, 0.0)), (0.0, 1.0, 0.0)),
				(poleyn_grid[3][2] + Vector((0.0, 0.007, 0.0)), (-0.45, 0.88, 0.0)),
				(poleyn_grid[3][10] + Vector((0.0, 0.007, 0.0)), (0.45, 0.88, 0.0)),
			],
			0.0082,
			materials["RoyalBrass"],
		)
		parts.append((poleyn_rivets, {bone_up: 0.45, bone_lo: 0.55}))

		greave_rings = [
			make_ellipse_ring(ankle_pt + Vector((0.0, 0.004, 0.008)), 0.068, 0.078, 26, front_keel=0.024),
			make_ellipse_ring(ankle_pt.lerp(knee_pt, 0.34) + Vector((0.0, -0.008, 0.0)), 0.088, 0.100, 26, front_keel=0.036, back_keel=0.012),
			make_ellipse_ring(ankle_pt.lerp(knee_pt, 0.68) + Vector((0.0, -0.012, 0.0)), 0.104, 0.114, 26, front_keel=0.038, back_keel=0.018),
			make_ellipse_ring(ankle_pt.lerp(knee_pt, 0.90), 0.094, 0.100, 26, front_keel=0.028),
		]
		greave = build_lofted_shell(f"Greave_{side_tag}", greave_rings, materials["SteelArmor"], subdiv=1)
		parts.append((greave, {bone_lo: 1.0}))

		shin_ridge_pts = [
			ankle_pt + Vector((0.0, 0.102, 0.018)),
			ankle_pt.lerp(knee_pt, 0.34) + Vector((0.0, 0.130, 0.0)),
			ankle_pt.lerp(knee_pt, 0.68) + Vector((0.0, 0.144, 0.0)),
			ankle_pt.lerp(knee_pt, 0.88) + Vector((0.0, 0.128, 0.0)),
		]
		shin_ridge = make_tube_along_path(
			f"GreaveShinRidge_{side_tag}",
			shin_ridge_pts,
			[0.0052, 0.0066, 0.0066, 0.0052],
			materials["RoyalBrass"],
			segments=8,
			subdiv=0,
		)
		parts.append((shin_ridge, {bone_lo: 1.0}))

		for strap_frac, strap_rad, y_shift in ((0.30, 0.096, -0.006), (0.68, 0.112, -0.010)):
			ring_center = ankle_pt.lerp(knee_pt, strap_frac) + Vector((0.0, y_shift, 0.0))
			calf_pts = []
			for seg_idx in range(11):
				ang = math.pi * 0.55 + (float(seg_idx) / 10.0) * math.pi * 0.90
				calf_pts.append(
					Vector(
						(
							ring_center.x + strap_rad * math.sin(ang),
							ring_center.y + strap_rad * math.cos(ang),
							ring_center.z,
						)
					)
				)
			calf_strap = make_strap_ribbon(
				f"CalfStrap_{side_tag}_{int(strap_frac * 10)}",
				calf_pts,
				0.022,
				0.009,
				materials["SaddleLeather"],
				subdiv=0,
			)
			parts.append((calf_strap, {bone_lo: 1.0}))

		foot_rot = Euler((0.0, 0.0, toe_yaw), "XYZ").to_matrix()
		foot_base_pos = Vector((ankle_x, 0.012, 0.0))

		sole_rings = []
		for z_level, scale_xy in ((0.000, 0.98), (0.026, 1.04), (0.044, 0.97)):
			ring = []
			for seg_idx in range(28):
				ang = (2.0 * math.pi * seg_idx) / 28.0
				lx = 0.094 * math.sin(ang) * scale_xy
				ly_raw = math.cos(ang)
				ly = (0.252 * ly_raw if ly_raw >= 0.0 else 0.124 * ly_raw) * scale_xy
				if ly_raw > 0.35:
					lx *= 1.0 - 0.34 * ((ly_raw - 0.35) / 0.65)
				elif abs(ly_raw) < 0.25:
					lx *= 0.88
				world_pt = foot_base_pos + foot_rot @ Vector((lx, ly, z_level))
				ring.append(world_pt)
			sole_rings.append(ring)
		sabaton_sole = build_lofted_shell(f"SabatonSole_{side_tag}", sole_rings, materials["DarkSteel"], subdiv=0, bevel_width=0.004, edge_split_angle_deg=44.0)
		parts.append((sabaton_sole, {bone_ft: 1.0}))

		sabaton_upper_rings = []
		for z_level, rx, ry_fwd, ry_back, y_shift in (
			(0.036, 0.090, 0.242, 0.118, 0.012),
			(0.074, 0.085, 0.202, 0.108, 0.006),
			(0.114, 0.078, 0.136, 0.098, -0.008),
			(0.156, 0.076, 0.090, 0.088, -0.020),
		):
			ring = []
			for seg_idx in range(28):
				ang = (2.0 * math.pi * seg_idx) / 28.0
				lx = rx * math.sin(ang)
				ly_raw = math.cos(ang)
				if ly_raw > 0.35:
					lx *= 1.0 - 0.36 * ((ly_raw - 0.35) / 0.65)
				ly = ry_fwd * ly_raw if ly_raw >= 0.0 else ry_back * ly_raw
				world_pt = Vector((ankle_x, y_shift, 0.0)) + foot_rot @ Vector((lx, ly, z_level))
				ring.append(world_pt)
			sabaton_upper_rings.append(ring)
		sabaton_upper = build_lofted_shell(f"SabatonUpper_{side_tag}", sabaton_upper_rings, materials["SteelArmor"], subdiv=1)
		parts.append((sabaton_upper, {bone_ft: 1.0}))

		for lame_idx, (lame_y_back, lame_y_fwd, z_back, z_fwd, width_val, is_brass) in enumerate(
			(
				(0.034, 0.084, 0.142, 0.122, 0.084, False),
				(0.078, 0.128, 0.122, 0.102, 0.088, False),
				(0.122, 0.174, 0.102, 0.082, 0.084, False),
				(0.168, 0.224, 0.080, 0.056, 0.074, True),
			)
		):
			lame_grid = []
			for row_i in range(3):
				t_r = float(row_i) / 2.0
				y_curr = lame_y_back + (lame_y_fwd - lame_y_back) * t_r
				z_curr = z_back + (z_fwd - z_back) * t_r
				w_curr = width_val * (1.0 - 0.10 * t_r)
				row_pts = []
				for col_i in range(11):
					t_c = (float(col_i) / 10.0) * 2.0 - 1.0
					ang = t_c * 1.38
					arch_z = z_curr - 0.044 * (1.0 - math.cos(ang)) + 0.008 * (1.0 - abs(t_c))
					local_pt = Vector((w_curr * math.sin(ang), y_curr + 0.016 * math.cos(ang), max(0.038, arch_z)))
					row_pts.append(foot_base_pos + foot_rot @ local_pt)
				lame_grid.append(row_pts)
			lame_plate = build_grid_surface(
				f"SabatonLame_{side_tag}_{lame_idx}",
				lame_grid,
				materials["SteelArmor"],
				solidify=0.008,
				subdiv=1,
				uv_direct=False,
			)
			parts.append((lame_plate, {bone_ft: 1.0}))
			if is_brass:
				toe_trim = make_tube_along_path(
					f"SabatonToeTrim_{side_tag}",
					lame_grid[-1],
					0.0068,
					materials["RoyalBrass"],
					segments=10,
					subdiv=1,
				)
				parts.append((toe_trim, {bone_ft: 1.0}))

		ankle_cuff_pts = [
			Vector((ankle_x, -0.020, 0.156)) + foot_rot @ Vector((0.080 * math.sin(ang), 0.090 * math.cos(ang), 0.0))
			for ang in [(2.0 * math.pi * idx) / 20.0 for idx in range(21)]
		]
		ankle_cuff_trim = make_tube_along_path(
			f"AnkleCuffTrim_{side_tag}",
			ankle_cuff_pts,
			0.0068,
			materials["RoyalBrass"],
			segments=10,
			cap_ends=False,
			subdiv=1,
		)
		parts.append((ankle_cuff_trim, {bone_ft: 0.65, bone_lo: 0.35}))

		spur_start = foot_base_pos + foot_rot @ Vector((0.0, -0.104, 0.056))
		spur_end = foot_base_pos + foot_rot @ Vector((0.0, -0.148, 0.062))
		spur_shank = make_tube_along_path(f"HeelSpur_{side_tag}", [spur_start, spur_end], 0.0065, materials["RoyalBrass"], segments=8, subdiv=0)
		parts.append((spur_shank, {bone_ft: 1.0}))
		rowel_bm = bmesh.new()
		for spike_idx in range(6):
			sp_ang = (2.0 * math.pi * spike_idx) / 6.0
			spike_mat = (
				Matrix.Translation(spur_end)
				@ Euler((0.0, 0.0, toe_yaw), "XYZ").to_matrix().to_4x4()
				@ Euler((sp_ang, 0.0, 0.0), "XYZ").to_matrix().to_4x4()
				@ Matrix.Translation(Vector((0.0, 0.0, 0.011)))
			)
			bmesh.ops.create_cone(
				rowel_bm,
				cap_ends=True,
				cap_tris=False,
				segments=4,
				radius1=0.0048,
				radius2=0.001,
				depth=0.020,
				matrix=spike_mat,
			)
		rowel_obj = create_mesh_object(f"HeelRowel_{side_tag}", rowel_bm, materials["RoyalBrass"], smooth=True)
		apply_subdiv_and_modifiers(rowel_obj, subdiv_levels=0, edge_split_angle_deg=35.0)
		generate_box_uvs(rowel_obj, uv_scale=8.0)
		parts.append((rowel_obj, {bone_ft: 1.0}))

	return parts


def build_helmet(materials):
	parts = []
	head_y_bias = 0.016

	skull_rings = [
		make_ellipse_ring((0.0, -0.028 + head_y_bias, 1.786), 0.136, 0.148, 42, front_keel=0.004, back_keel=0.062),
		make_ellipse_ring((0.0, -0.020 + head_y_bias, 1.856), 0.156, 0.164, 42, front_keel=0.006, back_keel=0.046),
		make_ellipse_ring((0.0, -0.014 + head_y_bias, 1.928), 0.172, 0.176, 42, front_keel=0.008, back_keel=0.036),
		make_ellipse_ring((0.0, -0.010 + head_y_bias, 1.992), 0.178, 0.184, 42, front_keel=0.012, back_keel=0.028),
		make_ellipse_ring((0.0, -0.008 + head_y_bias, 2.044), 0.176, 0.188, 42, front_keel=0.022, back_keel=0.022),
		make_ellipse_ring((0.0, -0.009 + head_y_bias, 2.088), 0.162, 0.176, 42, front_keel=0.022, back_keel=0.016),
		make_ellipse_ring((0.0, -0.010 + head_y_bias, 2.124), 0.138, 0.154, 42, front_keel=0.018, back_keel=0.011),
		make_ellipse_ring((0.0, -0.012 + head_y_bias, 2.152), 0.104, 0.118, 42, front_keel=0.012, back_keel=0.006),
		make_ellipse_ring((0.0, -0.014 + head_y_bias, 2.172), 0.062, 0.072, 42, front_keel=0.006),
		make_ellipse_ring((0.0, -0.015 + head_y_bias, 2.184), 0.022, 0.026, 42, front_keel=0.002),
	]
	helm_skull = build_lofted_shell("HelmSkull", skull_rings, materials["SteelArmor"], subdiv=1)
	parts.append((helm_skull, {"Head": 1.0}))

	brow_grid = []
	for row_i in range(9):
		t_row = float(row_i) / 8.0
		z_base = 2.006 + t_row * 0.104
		dome_taper = 1.0 - 0.185 * (t_row ** 1.48)
		row_pts = []
		for col_i in range(23):
			t_col = (float(col_i) / 22.0) * 2.0 - 1.0
			ang = t_col * 1.48
			cos_ang = math.cos(ang)
			sin_ang = math.sin(ang)
			side_blend = max(0.0, math.cos(t_col * math.pi * 0.5)) ** 0.78
			smooth_center = max(0.0, 1.0 - math.sqrt(t_col * t_col + 0.005))
			eye_arch = 0.015 * math.exp(-(((abs(t_col) - 0.36) / 0.21) ** 2)) * (1.0 - t_row)
			brow_v_dip = -0.036 * (smooth_center ** 2.0) * ((1.0 - t_row) ** 1.35)
			peak_top = 0.028 * (smooth_center ** 2.1) * (t_row ** 1.35)
			overhang = 0.024 * ((1.0 - t_row) ** 1.55) * (cos_ang ** 1.35) * side_blend
			rx = (0.176 + 0.006 * side_blend) * dome_taper
			ry = (0.186 + 0.008 * side_blend) * dome_taper + overhang + 0.020 * (cos_ang ** 3.0) * (1.0 - 0.45 * t_row)
			row_pts.append(Vector((rx * sin_ang, -0.006 + head_y_bias + ry * cos_ang, z_base + eye_arch + brow_v_dip + peak_top)))
		brow_grid.append(row_pts)
	helm_brow = build_grid_surface("HelmBrowPlate", brow_grid, materials["SteelArmor"], solidify=0.007, subdiv=1, uv_direct=False)
	parts.append((helm_brow, {"Head": 1.0}))

	brow_trim_pts = [pt + Vector((0.0, 0.004, -0.001)) for pt in brow_grid[0]]
	brow_band = make_tube_along_path(
		"HelmBrowTrim",
		brow_trim_pts,
		[0.0060 + 0.0034 * (1.0 - abs((float(idx) / 22.0) * 2.0 - 1.0)) for idx in range(23)],
		materials["RoyalBrass"],
		segments=10,
		subdiv=1,
	)
	parts.append((brow_band, {"Head": 1.0}))

	brow_upper_trim = make_tube_along_path(
		"HelmBrowUpperTrim",
		[pt + Vector((0.0, 0.002, 0.001)) for pt in brow_grid[-1]],
		[0.0038 + 0.0020 * (1.0 - abs((float(idx) / 22.0) * 2.0 - 1.0)) for idx in range(23)],
		materials["RoyalBrass"],
		segments=8,
		subdiv=1,
	)
	parts.append((brow_upper_trim, {"Head": 1.0}))

	recess_grid = []
	for row_i in range(5):
		t_row = float(row_i) / 4.0
		z_val = 1.922 + t_row * 0.104
		row_pts = []
		for col_i in range(19):
			t_col = (float(col_i) / 18.0) * 2.0 - 1.0
			ang = t_col * 1.40
			dip = -0.020 * ((1.0 - abs(t_col)) ** 1.4)
			row_pts.append(Vector((0.172 * math.sin(ang), -0.004 + head_y_bias + 0.194 * math.cos(ang), z_val + dip)))
		recess_grid.append(row_pts)
	visor_recess = build_grid_surface("VisorDarkRecess", recess_grid, materials["VisorShadow"], solidify=0.008, subdiv=0, uv_direct=False)
	parts.append((visor_recess, {"Head": 1.0}))

	visor_grid = []
	for row_i in range(13):
		t_row = float(row_i) / 12.0
		z_val = 1.776 + t_row * 0.172
		jaw_taper = 0.69 + 0.31 * (t_row ** 0.62)
		prow_jut = (0.044 + 0.062 * math.sin((t_row * 0.84 + 0.10) * math.pi)) * (0.64 + 0.36 * t_row)
		row_pts = []
		for col_i in range(27):
			t_col = (float(col_i) / 26.0) * 2.0 - 1.0
			ang = t_col * 1.46
			cos_ang = math.cos(ang)
			sin_ang = math.sin(ang)
			smooth_center = max(0.0, 1.0 - math.sqrt(t_col * t_col + 0.0045))
			sharp_prow = prow_jut * (smooth_center ** 1.42)
			chin_drop = -0.030 * (smooth_center ** 1.35) * ((1.0 - t_row) ** 1.4)
			nose_peak = 0.017 * (smooth_center ** 2.8) * (t_row ** 2.3)
			eye_lower_dip = -0.019 * math.exp(-(((abs(t_col) - 0.36) / 0.21) ** 2)) * (t_row ** 2.2)
			cheek_sculpt = -0.008 * math.sin(abs(t_col) * math.pi) * (1.0 - abs(t_row - 0.44) * 1.25)
			rx = 0.180 * jaw_taper
			ry = 0.192 * jaw_taper + sharp_prow + cheek_sculpt
			row_pts.append(Vector((rx * sin_ang, -0.002 + head_y_bias + ry * cos_ang, z_val + nose_peak + eye_lower_dip + chin_drop)))
		visor_grid.append(row_pts)
	visor = build_grid_surface("HelmVisor", visor_grid, materials["SteelArmor"], solidify=0.012, subdiv=1, uv_direct=False)
	parts.append((visor, {"Head": 1.0}))

	visor_upper_trim = make_tube_along_path(
		"VisorUpperTrim",
		[pt + Vector((0.0, 0.004, -0.001)) for pt in visor_grid[-1]],
		0.0064,
		materials["RoyalBrass"],
		segments=10,
		subdiv=1,
	)
	parts.append((visor_upper_trim, {"Head": 1.0}))

	visor_keel_pts = [visor_grid[row_i][13] + Vector((0.0, 0.005, 0.0)) for row_i in range(13)]
	visor_keel_trim = make_tube_along_path(
		"VisorKeelTrim",
		visor_keel_pts,
		[0.0056 + 0.0024 * math.sin((float(idx) / 12.0) * math.pi) for idx in range(13)],
		materials["RoyalBrass"],
		segments=10,
		subdiv=1,
	)
	parts.append((visor_keel_trim, {"Head": 1.0}))

	visor_chin_trim = make_tube_along_path(
		"VisorChinTrim",
		[pt + Vector((0.0, 0.004, 0.002)) for pt in visor_grid[0]],
		[0.0062 for _ in visor_grid[0]],
		materials["RoyalBrass"],
		segments=10,
		subdiv=1,
	)
	parts.append((visor_chin_trim, {"Head": 1.0}))

	for side_sign, side_tag in ((1.0, "R"), (-1.0, "L")):
		eye_grid = []
		for row_i in range(7):
			t_v = (float(row_i) / 6.0) * 2.0 - 1.0
			row_pts = []
			for col_i in range(13):
				t_u = (float(col_i) / 12.0) * 2.0 - 1.0
				ang = side_sign * (0.20 + (t_u * 0.5 + 0.5) * 0.44)
				almond_h = 0.0148 * (math.cos(t_u * math.pi * 0.48) ** 0.92)
				slant_z = 0.014 * (t_u * 0.5 + 0.5)
				eye_z = 1.963 + slant_z + t_v * almond_h
				bulge_r = 0.006 * math.cos(t_u * math.pi * 0.48) * math.cos(t_v * math.pi * 0.48)
				eye_x = (0.178 + bulge_r) * math.sin(ang)
				eye_y = -0.002 + head_y_bias + (0.211 + bulge_r) * math.cos(ang)
				row_pts.append(Vector((eye_x, eye_y, eye_z)))
			eye_grid.append(row_pts)
		eye_glow = build_grid_surface(f"VisorEyeGlow_{side_tag}", eye_grid, materials["AmberGlow"], solidify=0.005, subdiv=1, uv_direct=True)
		parts.append((eye_glow, {"Head": 1.0}))

		cheek_rivets = []
		for vent_idx, (row_i, span_bias) in enumerate(((4, 0.24), (6, 0.12), (8, 0.00))):
			col_a = 17 if side_sign > 0.0 else 9
			col_b = 21 if side_sign > 0.0 else 5
			pt_a = visor_grid[row_i][col_a]
			pt_b_full = visor_grid[row_i][col_b]
			pt_b = pt_b_full.lerp(pt_a, span_bias)
			mid_pt = pt_a.lerp(pt_b, 0.5)
			out_a = Vector((pt_a.x, pt_a.y - head_y_bias, 0.0)).normalized()
			out_b = Vector((pt_b.x, pt_b.y - head_y_bias, 0.0)).normalized()
			out_mid = Vector((mid_pt.x, mid_pt.y - head_y_bias, 0.0)).normalized()

			vent_slot = make_tube_along_path(
				f"VisorVentSlot_{side_tag}_{vent_idx}",
				[pt_a + out_a * 0.0062, mid_pt + out_mid * 0.0066, pt_b + out_b * 0.0062],
				[0.0022, 0.0032, 0.0022],
				materials["VisorShadow"],
				segments=8,
				subdiv=0,
			)
			parts.append((vent_slot, {"Head": 1.0}))
			out_full = Vector((pt_b_full.x, pt_b_full.y - head_y_bias, 0.0)).normalized()
			cheek_rivets.append((pt_b_full + out_full * 0.0080 + Vector((side_sign * 0.012, -0.004, 0.0)), out_full))

		cheek_rivet_obj = make_rivet_batch(f"HelmCheekRivets_{side_tag}", cheek_rivets, 0.0048, materials["RoyalBrass"])
		parts.append((cheek_rivet_obj, {"Head": 1.0}))

		hinge_pos = Vector((side_sign * 0.180, 0.016 + head_y_bias, 1.968))
		rosette_objs = make_ornate_medallion(
			f"HelmPivotRosette_{side_tag}",
			center=hinge_pos,
			normal_dir=(side_sign * 0.98, 0.14, 0.04),
			radius=0.034,
			thickness=0.016,
			brass_mat=materials["RoyalBrass"],
			enamel_mat=materials["RoyalEnamel"],
		)
		for r_obj in rosette_objs:
			parts.append((r_obj, {"Head": 1.0}))

	comb_profile = [
		(0.178 + head_y_bias, 2.062, 0.016),
		(0.124 + head_y_bias, 2.142, 0.034),
		(0.030 + head_y_bias, 2.192, 0.042),
		(-0.072 + head_y_bias, 2.188, 0.038),
		(-0.158 + head_y_bias, 2.132, 0.026),
		(-0.204 + head_y_bias, 2.012, 0.016),
		(-0.202 + head_y_bias, 1.872, 0.010),
	]
	comb_rings = []
	for prof_y, prof_z, fin_h in comb_profile:
		comb_rings.append(
			[
				Vector((-0.020, prof_y, prof_z - 0.022)),
				Vector((0.020, prof_y, prof_z - 0.022)),
				Vector((0.007, prof_y, prof_z + fin_h)),
				Vector((-0.007, prof_y, prof_z + fin_h)),
			]
		)
	helm_comb = build_lofted_shell(
		"HelmComb",
		comb_rings,
		materials["RoyalBrass"],
		cap_start=True,
		cap_end=True,
		subdiv=0,
		bevel_width=0.003,
		edge_split_angle_deg=40.0,
	)
	parts.append((helm_comb, {"Head": 1.0}))

	socket_rings = [
		make_ellipse_ring((0.0, -0.010 + head_y_bias, 2.162), 0.050, 0.068, 24, flute_amp=0.003, flute_freq=8.0),
		make_ellipse_ring((0.0, -0.011 + head_y_bias, 2.186), 0.036, 0.048, 24, flute_amp=0.002, flute_freq=8.0),
		make_ellipse_ring((0.0, -0.012 + head_y_bias, 2.208), 0.026, 0.034, 24),
		make_ellipse_ring((0.0, -0.014 + head_y_bias, 2.238), 0.048, 0.058, 24, flute_amp=0.0035, flute_freq=8.0),
		make_ellipse_ring((0.0, -0.016 + head_y_bias, 2.264), 0.058, 0.068, 24, flute_amp=0.004, flute_freq=8.0),
		make_ellipse_ring((0.0, -0.017 + head_y_bias, 2.276), 0.046, 0.054, 24),
	]
	plume_socket = build_lofted_shell("PlumeSocket", socket_rings, materials["RoyalBrass"], subdiv=1)
	parts.append((plume_socket, {"Head": 1.0}))

	return join_objects_with_weights(parts, "Helmet")


def build_plume(materials):
	parts = []
	strand_specs = [
		(0.000, 0.008, 0.096, 0.068, 1.00, 0.00, 0.145, 0.020),
		(0.032, 0.004, 0.078, 0.056, 0.96, 0.14, 0.130, 0.018),
		(-0.032, 0.004, 0.078, 0.056, 0.96, -0.14, 0.130, 0.018),
		(0.060, -0.004, 0.066, 0.048, 0.90, 0.24, 0.105, 0.016),
		(-0.060, -0.004, 0.066, 0.048, 0.90, -0.24, 0.105, 0.016),
		(0.000, 0.016, 0.072, 0.052, 0.84, 0.00, 0.162, 0.022),
		(0.026, -0.008, 0.064, 0.048, 1.08, 0.10, 0.115, 0.022),
		(-0.026, -0.008, 0.064, 0.048, 1.08, -0.10, 0.115, 0.022),
		(0.052, -0.014, 0.056, 0.042, 1.05, 0.20, 0.092, 0.020),
		(-0.052, -0.014, 0.056, 0.042, 1.05, -0.20, 0.092, 0.020),
		(0.078, -0.012, 0.050, 0.038, 0.84, 0.30, 0.078, 0.014),
		(-0.078, -0.012, 0.050, 0.038, 0.84, -0.30, 0.078, 0.014),
		(0.016, 0.014, 0.058, 0.044, 0.92, 0.07, 0.152, 0.024),
		(-0.016, 0.014, 0.058, 0.044, 0.92, -0.07, 0.152, 0.024),
		(0.000, -0.014, 0.058, 0.044, 1.14, 0.02, 0.106, 0.024),
		(0.040, 0.010, 0.048, 0.036, 0.80, 0.16, 0.136, 0.018),
		(-0.040, 0.010, 0.048, 0.036, 0.80, -0.16, 0.136, 0.018),
		(0.018, -0.016, 0.048, 0.036, 1.18, 0.08, 0.084, 0.022),
		(-0.018, -0.016, 0.048, 0.036, 1.18, -0.08, 0.084, 0.022),
		(0.064, -0.016, 0.042, 0.032, 0.98, 0.24, 0.068, 0.018),
		(-0.064, -0.016, 0.042, 0.032, 0.98, -0.24, 0.068, 0.018),
	]

	for strand_idx, (off_x, off_y, width_max, thick_max, reach_scale, splay_x, lift_z, curl_amp) in enumerate(strand_specs):
		rings = []
		num_steps = 24
		for step_idx in range(num_steps):
			t_val = float(step_idx) / float(num_steps - 1)
			fountain_forward = 0.068 * math.sin(min(1.0, t_val * 2.4) * math.pi)
			arch_back = -(0.275 * reach_scale) * math.sin(min(1.0, t_val * 1.15) * math.pi * 0.5)
			tail_curl_in = 0.048 * (max(0.0, t_val - 0.55) / 0.45) ** 1.6
			arch_y = -0.002 + off_y + fountain_forward + arch_back + tail_curl_in + curl_amp * 0.65 * math.sin(t_val * math.pi * 2.0)
			arch_z = (
				2.244
				+ (0.165 + lift_z) * math.sin(min(1.0, t_val * 1.18) * math.pi * 0.62)
				- 0.610 * (t_val ** 1.72) * reach_scale
			)
			sway_x = (
				off_x * (0.28 + 0.64 * math.sin(t_val * math.pi * 0.78))
				+ splay_x * 0.14 * math.sin(t_val * math.pi * 0.90)
				+ curl_amp * 0.40 * math.sin(t_val * math.pi * 1.8 + strand_idx * 0.85)
			)
			center = Vector((sway_x, arch_y, arch_z))

			taper = math.sin(min(1.0, t_val * 0.92 + 0.08) * math.pi) ** 0.48
			if step_idx == 0:
				taper = 0.36
			elif step_idx == num_steps - 1:
				taper = 0.10
			cur_w = width_max * taper
			cur_t = thick_max * taper

			dt_next = min(1.0, t_val + 0.035)
			next_y = (
				-0.002
				+ off_y
				+ 0.068 * math.sin(min(1.0, dt_next * 2.4) * math.pi)
				- (0.275 * reach_scale) * math.sin(min(1.0, dt_next * 1.15) * math.pi * 0.5)
				+ 0.048 * (max(0.0, dt_next - 0.55) / 0.45) ** 1.6
				+ curl_amp * 0.65 * math.sin(dt_next * math.pi * 2.0)
			)
			next_z = (
				2.244
				+ (0.165 + lift_z) * math.sin(min(1.0, dt_next * 1.18) * math.pi * 0.62)
				- 0.610 * (dt_next ** 1.72) * reach_scale
			)
			tangent = Vector((0.0, next_y - arch_y, next_z - arch_z))
			if tangent.length < 1e-5:
				tangent = Vector((0.0, -0.1, -1.0))
			tangent.normalize()
			side = Vector((1.0, 0.0, 0.0))
			normal = side.cross(tangent).normalized()

			ring = []
			for seg_idx in range(12):
				ang = (2.0 * math.pi * seg_idx) / 12.0
				flute = 1.0 + 0.12 * math.cos(ang * 3.0)
				offset = side * (math.cos(ang) * cur_w * flute) + normal * (math.sin(ang) * cur_t * flute)
				ring.append(center + offset)
			rings.append(ring)

		strand_obj = build_lofted_shell(
			f"PlumeStrand_{strand_idx}",
			rings,
			materials["PlumeCloth"],
			cap_start=True,
			cap_end=True,
			subdiv=1,
			uv_mode="strip",
		)
		parts.append(
			(
				strand_obj,
				{
					"Head": lambda co: max(0.0, min(1.0, (co.y + 0.05) / 0.07)) * max(0.0, min(1.0, (co.z - 2.20) / 0.08)),
					"Plume_1": lambda co: max(0.0, 1.0 - abs((-co.y) - 0.09) / 0.13),
					"Plume_2": lambda co: max(0.0, 1.0 - abs((-co.y) - 0.20) / 0.13),
					"Plume_3": lambda co: max(0.0, min(1.0, ((-co.y) - 0.22) / 0.13)),
				},
			)
		)

	return join_objects_with_weights(parts, "Plume")


def build_cape(materials):
	parts = []

	for side_sign, side_tag in ((1.0, "R"), (-1.0, "L")):
		brooch_pos = Vector((side_sign * 0.184, 0.236, 1.622))
		medallion_objs = make_ornate_medallion(
			f"CapeMedallion_{side_tag}",
			center=brooch_pos,
			normal_dir=(side_sign * 0.34, 0.89, 0.28),
			radius=0.042,
			thickness=0.017,
			brass_mat=materials["RoyalBrass"],
			enamel_mat=materials["RoyalEnamel"],
		)
		for med_obj in medallion_objs:
			parts.append((med_obj, {"Chest": 1.0}))

	cowl_grid = []
	for row_i in range(9):
		t_r = float(row_i) / 8.0
		z_cowl = 1.720 - t_r * 0.204
		y_cowl = -0.188 - t_r * 0.122
		w_cowl = 0.228 + t_r * 0.072
		row_pts = []
		for col_i in range(21):
			t_c = (float(col_i) / 20.0) * 2.0 - 1.0
			v_dip = -0.078 * ((1.0 - abs(t_c)) ** 1.25) * (t_r ** 1.15)
			arch = -0.024 * (t_c * t_c) * (1.0 - 0.35 * t_r)
			wrap_y = 0.076 * (t_c * t_c) * (1.0 - 0.25 * t_r)
			pleat = 0.012 * math.cos(t_c * math.pi * 3.0 + 0.30) * t_r
			row_pts.append(Vector((t_c * w_cowl, y_cowl + wrap_y + pleat, z_cowl + arch + v_dip)))
		cowl_grid.append(row_pts)
	cowl_mesh = build_grid_surface("CapeBackCowl", cowl_grid, materials["RoyalVelvet"], solidify=0.015, subdiv=1, uv_direct=False)
	parts.append((cowl_mesh, {"Chest": 0.74, "Cape_1": 0.26}))

	cowl_trim = make_tube_along_path(
		"CapeCowlBrassTrim",
		[pt + Vector((0.0, -0.006, -0.003)) for pt in cowl_grid[-1]],
		0.0072,
		materials["RoyalBrass"],
		segments=10,
		subdiv=1,
	)
	parts.append((cowl_trim, {"Chest": 0.55, "Cape_1": 0.45}))

	num_chain_links = 13
	for link_idx in range(num_chain_links):
		t_val = (float(link_idx) / float(num_chain_links - 1)) * 2.0 - 1.0
		chain_x = t_val * 0.156
		chain_sag = -0.018 * (1.0 - t_val * t_val)
		chain_y = 0.304 - 0.062 * (t_val * t_val) + 0.012 * (1.0 - t_val * t_val)
		slope_z = math.atan2(0.036 * t_val, 0.156)
		twist_x = 0.0 if link_idx % 2 == 0 else math.pi * 0.50
		link_obj = make_chain_link(
			f"CapeChainLink_{link_idx}",
			center=(chain_x, chain_y, 1.622 + chain_sag),
			major_r=0.0185,
			minor_r=0.0120,
			wire_r=0.0048,
			rot_euler=(twist_x, math.pi * 0.5 - slope_z, 0.0),
			material=materials["RoyalBrass"],
		)
		parts.append((link_obj, {"Chest": 1.0}))

	cape_rows = 34
	cape_cols = 41
	cape_grid = []
	for row_idx in range(cape_rows):
		t_v = float(row_idx) / float(cape_rows - 1)
		z_val = 1.686 - t_v * 1.522
		half_w = 0.228 + 0.088 * math.sin(t_v * math.pi * 0.56) + 0.214 * (t_v ** 1.32)
		gravity_drape_y = (
			-0.244
			- 0.022 * math.sin(min(1.0, t_v * 2.6) * math.pi * 0.5)
			- 0.046 * (t_v ** 2.15)
		)
		wind_x = 0.022 * (t_v ** 2.0)
		row_pts = []
		for col_idx in range(cape_cols):
			t_u = (float(col_idx) / float(cape_cols - 1)) * 2.0 - 1.0
			fold_amp = 0.018 + 0.068 * (t_v ** 0.78)
			fold_wave = (
				math.cos(t_u * math.pi * 3.0 + 0.35) * (fold_amp * 0.72)
				+ math.cos(t_u * math.pi * 5.0 - 0.55) * (fold_amp * 0.40)
				+ math.sin(t_u * math.pi * 2.0 + 0.18) * (fold_amp * 0.28)
				+ math.cos(t_u * math.pi * 7.5 + 0.85) * (fold_amp * 0.14)
				- fold_amp * 0.35
			)
			shoulder_arch_z = -0.024 * (t_u * t_u) * ((1.0 - t_v) ** 1.5)
			edge_wrap = 0.056 * (t_u * t_u) * (0.48 + 0.52 * t_v)
			x_val = t_u * half_w + wind_x
			y_val = gravity_drape_y + fold_wave + edge_wrap
			hem_dip = (
				-0.046 * (1.0 - t_u * t_u) * (t_v ** 1.75)
				+ 0.022 * math.cos(t_u * math.pi * 3.0 + 0.35) * (t_v ** 2.0)
			)
			row_pts.append(Vector((x_val, y_val, z_val + shoulder_arch_z + hem_dip)))
		cape_grid.append(row_pts)

	cape_mesh = build_grid_surface("CapeCloth", cape_grid, materials["RoyalCloth"], solidify=0.014, subdiv=1, uv_direct=True)
	parts.append(
		(
			cape_mesh,
			{
				"Chest": lambda co: max(0.0, min(1.0, (co.z - 1.48) / 0.16)),
				"Cape_1": lambda co: max(0.0, 1.0 - abs(co.z - 1.36) / 0.28),
				"Cape_2": lambda co: max(0.0, 1.0 - abs(co.z - 1.02) / 0.34),
				"Cape_3": lambda co: max(0.0, 1.0 - abs(co.z - 0.66) / 0.34),
				"Cape_4": lambda co: max(0.0, min(1.0, (0.58 - co.z) / 0.30)),
			},
		)
	)

	return join_objects_with_weights(parts, "Cape")


def build_tabard(materials):
	rows = 16
	cols = 15
	tabard_grid = []
	for row_idx in range(rows):
		t_v = float(row_idx) / float(rows - 1)
		z_base = 1.032 - t_v * 0.560
		half_w = 0.104 + 0.036 * (t_v ** 1.12)
		base_y = 0.180 + 0.032 * (t_v ** 1.08)
		row_pts = []
		for col_idx in range(cols):
			t_u = (float(col_idx) / float(cols - 1)) * 2.0 - 1.0
			chevron_tip = -0.094 * (1.0 - abs(t_u)) * (t_v ** 1.55)
			soft_drape = 0.018 * math.cos(t_u * math.pi * 2.5 + 0.20) * (t_v ** 0.88) + 0.006 * math.sin(t_u * math.pi * 4.0) * t_v
			curve_back = -0.024 * (t_u * t_u)
			row_pts.append(Vector((t_u * half_w, base_y + curve_back + soft_drape, z_base + chevron_tip)))
		tabard_grid.append(row_pts)

	tabard_obj = build_grid_surface("TabardCloth", tabard_grid, materials["TabardCloth"], solidify=0.010, subdiv=1, uv_direct=True)
	tassel_pos = tabard_grid[-1][cols // 2] + Vector((0.0, 0.003, -0.016))
	tassel_bm = bmesh.new()
	bmesh.ops.create_cone(
		tassel_bm,
		cap_ends=True,
		cap_tris=False,
		segments=12,
		radius1=0.013,
		radius2=0.004,
		depth=0.040,
		matrix=Matrix.Translation(tassel_pos),
	)
	tassel_obj = create_mesh_object("TabardTassel", tassel_bm, materials["RoyalBrass"], smooth=True)
	generate_box_uvs(tassel_obj, uv_scale=8.0)

	return join_objects_with_weights(
		[
			(
				tabard_obj,
				{
					"Hips": lambda co: max(0.0, min(1.0, (co.z - 0.92) / 0.12)),
					"Tabard_1": lambda co: max(0.0, 1.0 - abs(co.z - 0.78) / 0.22),
					"Tabard_2": lambda co: max(0.0, min(1.0, (0.72 - co.z) / 0.24)),
				},
			),
			(tassel_obj, {"Tabard_2": 1.0}),
		],
		"Tabard",
	)


def build_broadsword(materials, right_arm_cfg):
	hand_mat = right_arm_cfg["hand_mat"]
	hand_center = right_arm_cfg["hand_center"]

	grip_center = hand_center + hand_mat @ Vector((0.0, 0.044, -0.025))
	hand_lat = (hand_mat.to_3x3() @ Vector((1.0, 0.0, 0.0))).normalized()
	hand_up = (hand_mat.to_3x3() @ Vector((0.0, 0.0, 1.0))).normalized()
	sword_dir = (-hand_lat).normalized()
	sword_flat = hand_up
	sword_edge = sword_dir.cross(sword_flat).normalized()
	sword_flat = sword_edge.cross(sword_dir).normalized()
	sword_mat = Matrix((sword_flat, sword_edge, sword_dir)).transposed().to_4x4()
	sword_mat.translation = grip_center

	parts = []

	grip_rings = []
	for step_idx in range(15):
		t_val = float(step_idx) / 14.0
		local_z = -0.118 + t_val * 0.236
		rib = 0.0028 * math.sin(t_val * math.pi * 12.0)
		rx = 0.020 + 0.004 * math.sin(t_val * math.pi) + rib
		ry = 0.025 + 0.004 * math.sin(t_val * math.pi) + rib
		ring = []
		for seg_idx in range(14):
			ang = (2.0 * math.pi * seg_idx) / 14.0
			local_pt = Vector((rx * math.cos(ang), ry * math.sin(ang), local_z))
			ring.append(sword_mat @ local_pt)
		grip_rings.append(ring)
	grip_obj = build_lofted_shell("SwordGrip", grip_rings, materials["SaddleLeather"], subdiv=1)
	parts.append((grip_obj, {"Hand.R": 1.0}))

	for collar_idx, collar_z in enumerate((-0.092, 0.000, 0.092)):
		collar_pts = [
			sword_mat @ Vector((0.024 * math.cos(ang), 0.029 * math.sin(ang), collar_z))
			for ang in [(2.0 * math.pi * idx) / 14.0 for idx in range(15)]
		]
		collar_ring = make_tube_along_path(
			f"SwordGripRing_{collar_idx}",
			collar_pts,
			0.0048,
			materials["RoyalBrass"],
			segments=8,
			cap_ends=False,
			subdiv=0,
		)
		parts.append((collar_ring, {"Hand.R": 1.0}))

	pommel_rings = []
	for local_z, rad in ((-0.204, 0.010), (-0.186, 0.044), (-0.158, 0.052), (-0.132, 0.032), (-0.116, 0.024)):
		ring = []
		for seg_idx in range(8):
			ang = (2.0 * math.pi * seg_idx) / 8.0
			ring.append(sword_mat @ Vector((rad * 0.68 * math.cos(ang), rad * math.sin(ang), local_z)))
		pommel_rings.append(ring)
	pommel_obj = build_lofted_shell(
		"SwordPommel",
		pommel_rings,
		materials["RoyalBrass"],
		subdiv=0,
		bevel_width=0.003,
		edge_split_angle_deg=34.0,
	)
	parts.append((pommel_obj, {"Hand.R": 1.0}))

	for jewel_side in (-1.0, 1.0):
		jewel_bm = bmesh.new()
		bmesh.ops.create_icosphere(
			jewel_bm,
			subdivisions=2,
			radius=0.020,
			matrix=sword_mat @ Matrix.Translation(Vector((jewel_side * 0.030, 0.0, -0.158))) @ Matrix.Diagonal((0.46, 1.0, 1.0, 1.0)),
		)
		jewel_obj = create_mesh_object(f"SwordPommelJewel_{int(jewel_side + 2)}", jewel_bm, materials["RoyalEnamel"], smooth=True)
		generate_box_uvs(jewel_obj, uv_scale=8.0)
		parts.append((jewel_obj, {"Hand.R": 1.0}))

	guard_rings = []
	for step_idx in range(21):
		t_u = (float(step_idx) / 20.0) * 2.0 - 1.0
		local_y = t_u * 0.224
		arch_z = 0.120 + 0.052 * (t_u * t_u) - 0.014 * (t_u ** 4.0)
		flare_tip = 0.016 if abs(t_u) > 0.84 else 0.0
		half_x = 0.026 - 0.007 * abs(t_u) + flare_tip * 0.85
		half_z = 0.024 - 0.006 * abs(t_u) + flare_tip
		ring = [
			sword_mat @ Vector((-half_x, local_y, arch_z - half_z)),
			sword_mat @ Vector((0.0, local_y, arch_z - half_z * 1.18)),
			sword_mat @ Vector((half_x, local_y, arch_z - half_z)),
			sword_mat @ Vector((half_x, local_y, arch_z + half_z)),
			sword_mat @ Vector((0.0, local_y, arch_z + half_z * 1.18)),
			sword_mat @ Vector((-half_x, local_y, arch_z + half_z)),
		]
		guard_rings.append(ring)
	guard_obj = build_lofted_shell(
		"SwordCrossguard",
		guard_rings,
		materials["RoyalBrass"],
		subdiv=1,
		bevel_width=0.0,
		edge_split_angle_deg=0.0,
	)
	parts.append((guard_obj, {"Hand.R": 1.0}))

	for tip_sign in (-1.0, 1.0):
		finial_bm = bmesh.new()
		bmesh.ops.create_icosphere(
			finial_bm,
			subdivisions=2,
			radius=0.023,
			matrix=sword_mat @ Matrix.Translation(Vector((0.0, tip_sign * 0.232, 0.160))),
		)
		finial_obj = create_mesh_object(f"SwordQuillonFinial_{int(tip_sign + 2)}", finial_bm, materials["RoyalBrass"], smooth=True)
		generate_box_uvs(finial_obj, uv_scale=8.0)
		parts.append((finial_obj, {"Hand.R": 1.0}))

	for esc_side in (-1.0, 1.0):
		esc_bm = bmesh.new()
		bmesh.ops.create_cone(
			esc_bm,
			cap_ends=True,
			cap_tris=False,
			segments=6,
			radius1=0.042,
			radius2=0.006,
			depth=0.094,
			matrix=sword_mat @ Matrix.Translation(Vector((esc_side * 0.022, 0.0, 0.156))) @ Matrix.Diagonal((0.32, 1.0, 1.0, 1.0)),
		)
		esc_obj = create_mesh_object(f"SwordEscutcheon_{int(esc_side + 2)}", esc_bm, materials["RoyalEnamel"], smooth=True)
		apply_subdiv_and_modifiers(esc_obj, subdiv_levels=0, edge_split_angle_deg=36.0)
		generate_box_uvs(esc_obj, uv_scale=8.0)
		parts.append((esc_obj, {"Hand.R": 1.0}))

	blade_rings = []
	blade_stations = [
		(0.128, 0.076, 0.021, 0.011),
		(0.240, 0.072, 0.020, 0.010),
		(0.440, 0.066, 0.018, 0.009),
		(0.640, 0.059, 0.016, 0.009),
		(0.790, 0.051, 0.014, 0.014),
		(0.905, 0.032, 0.011, 0.011),
		(0.990, 0.002, 0.002, 0.002),
	]
	for z_loc, half_edge, half_thick, fuller_thick in blade_stations:
		profile = [
			(0.0, half_edge),
			(half_thick * 0.82, half_edge * 0.42),
			(fuller_thick, 0.0),
			(half_thick * 0.82, -half_edge * 0.42),
			(0.0, -half_edge),
			(-half_thick * 0.82, -half_edge * 0.42),
			(-fuller_thick, 0.0),
			(-half_thick * 0.82, half_edge * 0.42),
		]
		blade_rings.append([sword_mat @ Vector((prof_x, prof_y, z_loc)) for prof_x, prof_y in profile])
	blade_obj = build_lofted_shell(
		"SwordBlade",
		blade_rings,
		materials["BladeSteel"],
		subdiv=0,
		bevel_width=0.0,
		uv_scale=3.0,
		edge_split_angle_deg=20.0,
	)
	parts.append((blade_obj, {"Hand.R": 1.0}))

	for fuller_side in (-1.0, 1.0):
		inlay_pts = [
			sword_mat @ Vector((fuller_side * 0.012, 0.0, 0.165)),
			sword_mat @ Vector((fuller_side * 0.011, 0.0, 0.340)),
			sword_mat @ Vector((fuller_side * 0.010, 0.0, 0.520)),
		]
		inlay_obj = make_tube_along_path(
			f"SwordFullerInlay_{int(fuller_side + 2)}",
			inlay_pts,
			[0.0050, 0.0042, 0.0018],
			materials["RoyalBrass"],
			segments=6,
			subdiv=0,
		)
		parts.append((inlay_obj, {"Hand.R": 1.0}))

	return join_objects_with_weights(parts, "Broadsword")


def build_lantern(materials, left_arm_cfg):
	hand_mat = left_arm_cfg["hand_mat"]
	hand_center = left_arm_cfg["hand_center"]

	grip_center = hand_center + hand_mat @ Vector((0.0, 0.044, -0.025))
	parts = []

	handle_bar_pts = [
		grip_center + (hand_mat.to_3x3() @ Vector((-0.056, 0.0, 0.0))),
		grip_center,
		grip_center + (hand_mat.to_3x3() @ Vector((0.056, 0.0, 0.0))),
	]
	handle_bar = make_tube_along_path(
		"LanternGripBar",
		handle_bar_pts,
		[0.0135, 0.0110, 0.0135],
		materials["RoyalBrass"],
		segments=10,
		subdiv=1,
	)
	parts.append((handle_bar, {"Hand.L": 1.0}))

	for cap_sign in (-1.0, 1.0):
		cap_bm = bmesh.new()
		bmesh.ops.create_icosphere(
			cap_bm,
			subdivisions=2,
			radius=0.0165,
			matrix=Matrix.Translation(grip_center + (hand_mat.to_3x3() @ Vector((cap_sign * 0.060, 0.0, 0.0)))),
		)
		cap_obj = create_mesh_object(f"LanternGripCap_{int(cap_sign + 2)}", cap_bm, materials["RoyalBrass"], smooth=True)
		generate_box_uvs(cap_obj, uv_scale=8.0)
		parts.append((cap_obj, {"Hand.L": 1.0}))

	clevis_center = grip_center + Vector((0.0, 0.0, -0.024))
	carry_ring = make_chain_link(
		"LanternCarryClevis",
		center=clevis_center,
		major_r=0.022,
		minor_r=0.016,
		wire_r=0.0068,
		rot_euler=(0.0, 0.0, 0.15),
		material=materials["RoyalBrass"],
	)
	parts.append((carry_ring, {"Hand.L": 1.0}))

	pivot_z = clevis_center.z - 0.022
	lantern_x = clevis_center.x
	lantern_y = clevis_center.y

	for link_idx in range(2):
		link_z = pivot_z - 0.018 - link_idx * 0.032
		rot_z = 0.0 if link_idx % 2 == 0 else math.pi * 0.5
		link_obj = make_chain_link(
			f"LanternChain_{link_idx}",
			center=(lantern_x, lantern_y, link_z),
			major_r=0.022,
			minor_r=0.014,
			wire_r=0.0058,
			rot_euler=(0.0, 0.0, rot_z),
			material=materials["DarkSteel"],
		)
		parts.append((link_obj, {"Lantern_Swing": 1.0}))

	bail_z = pivot_z - 0.018 - 2 * 0.032
	top_ring = make_chain_link(
		"LanternTopBail",
		center=(lantern_x, lantern_y, bail_z),
		major_r=0.026,
		minor_r=0.020,
		wire_r=0.0068,
		rot_euler=(0.0, 0.0, 0.0),
		material=materials["RoyalBrass"],
	)
	parts.append((top_ring, {"Lantern_Swing": 1.0}))

	hood_top = bail_z - 0.016
	hood_rings = [
		make_ellipse_ring((lantern_x, lantern_y, hood_top - 0.132), 0.152, 0.152, 20),
		make_ellipse_ring((lantern_x, lantern_y, hood_top - 0.118), 0.134, 0.134, 20),
		make_ellipse_ring((lantern_x, lantern_y, hood_top - 0.092), 0.100, 0.100, 20),
		make_ellipse_ring((lantern_x, lantern_y, hood_top - 0.066), 0.066, 0.066, 20),
		make_ellipse_ring((lantern_x, lantern_y, hood_top - 0.054), 0.074, 0.074, 20),
		make_ellipse_ring((lantern_x, lantern_y, hood_top - 0.026), 0.048, 0.048, 20),
		make_ellipse_ring((lantern_x, lantern_y, hood_top - 0.008), 0.036, 0.036, 20),
		make_ellipse_ring((lantern_x, lantern_y, hood_top + 0.008), 0.016, 0.016, 20),
	]
	hood_obj = build_lofted_shell(
		"LanternHood",
		hood_rings,
		materials["RoyalBrass"],
		subdiv=0,
		bevel_width=0.0025,
		edge_split_angle_deg=34.0,
	)
	parts.append((hood_obj, {"Lantern_Swing": 1.0}))

	hood_rivets = []
	for vent_idx in range(8):
		vent_ang = (2.0 * math.pi * vent_idx) / 8.0
		vent_pos = Vector((lantern_x + 0.066 * math.cos(vent_ang), lantern_y + 0.066 * math.sin(vent_ang), hood_top - 0.042))
		hood_rivets.append((vent_pos, (math.cos(vent_ang), math.sin(vent_ang), 0.25)))
	hood_rivets_obj = make_rivet_batch("LanternChimneyRivets", hood_rivets, 0.0068, materials["DarkSteel"])
	parts.append((hood_rivets_obj, {"Lantern_Swing": 1.0}))

	hood_rim_pts = [
		Vector((lantern_x + 0.152 * math.cos(ang), lantern_y + 0.152 * math.sin(ang), hood_top - 0.132))
		for ang in [(2.0 * math.pi * idx) / 24.0 for idx in range(25)]
	]
	hood_rim = make_tube_along_path("LanternHoodRim", hood_rim_pts, 0.0090, materials["RoyalBrass"], segments=10, cap_ends=False, subdiv=1)
	parts.append((hood_rim, {"Lantern_Swing": 1.0}))

	glass_top = hood_top - 0.128
	glass_bot = glass_top - 0.218
	glass_rings = [
		make_ellipse_ring((lantern_x, lantern_y, glass_bot), 0.088, 0.088, 24),
		make_ellipse_ring((lantern_x, lantern_y, glass_bot + 0.056), 0.118, 0.118, 24),
		make_ellipse_ring((lantern_x, lantern_y, glass_bot + 0.124), 0.120, 0.120, 24),
		make_ellipse_ring((lantern_x, lantern_y, glass_bot + 0.180), 0.102, 0.102, 24),
		make_ellipse_ring((lantern_x, lantern_y, glass_top), 0.092, 0.092, 24),
	]
	glass_obj = build_lofted_shell("LanternGlassBody", glass_rings, materials["LanternGlass"], subdiv=1, uv_mode="strip")
	parts.append((glass_obj, {"Lantern_Swing": 1.0}))

	for strut_idx in range(4):
		ang = (math.pi * 0.25) + strut_idx * (math.pi * 0.5)
		strut_pts = [
			Vector((lantern_x + 0.110 * math.cos(ang), lantern_y + 0.110 * math.sin(ang), glass_bot - 0.012)),
			Vector((lantern_x + 0.138 * math.cos(ang), lantern_y + 0.138 * math.sin(ang), glass_bot + 0.062)),
			Vector((lantern_x + 0.142 * math.cos(ang), lantern_y + 0.142 * math.sin(ang), glass_bot + 0.148)),
			Vector((lantern_x + 0.128 * math.cos(ang), lantern_y + 0.128 * math.sin(ang), glass_top + 0.008)),
		]
		strut_obj = make_tube_along_path(f"LanternStrut_{strut_idx}", strut_pts, [0.0078, 0.0088, 0.0088, 0.0078], materials["RoyalBrass"], segments=10, subdiv=1)
		parts.append((strut_obj, {"Lantern_Swing": 1.0}))

	for guard_idx, (guard_frac, guard_r, guard_thick) in enumerate(((0.18, 0.128, 0.0052), (0.84, 0.122, 0.0052))):
		guard_z = glass_bot + (glass_top - glass_bot) * guard_frac
		ring_pts = [
			Vector((lantern_x + guard_r * math.cos(ang), lantern_y + guard_r * math.sin(ang), guard_z))
			for ang in [(2.0 * math.pi * idx) / 24.0 for idx in range(25)]
		]
		guard_obj = make_tube_along_path(
			f"LanternGuardRing_{guard_idx}",
			ring_pts,
			guard_thick,
			materials["DarkSteel"],
			segments=8,
			cap_ends=False,
			subdiv=1,
		)
		parts.append((guard_obj, {"Lantern_Swing": 1.0}))

	base_rings = [
		make_ellipse_ring((lantern_x, lantern_y, glass_bot - 0.094), 0.010, 0.010, 20),
		make_ellipse_ring((lantern_x, lantern_y, glass_bot - 0.068), 0.038, 0.038, 20),
		make_ellipse_ring((lantern_x, lantern_y, glass_bot - 0.044), 0.098, 0.098, 20),
		make_ellipse_ring((lantern_x, lantern_y, glass_bot - 0.020), 0.134, 0.134, 20),
		make_ellipse_ring((lantern_x, lantern_y, glass_bot + 0.006), 0.118, 0.118, 20),
	]
	base_obj = build_lofted_shell(
		"LanternBase",
		base_rings,
		materials["RoyalBrass"],
		subdiv=0,
		bevel_width=0.0025,
		edge_split_angle_deg=34.0,
	)
	parts.append((base_obj, {"Lantern_Swing": 1.0}))

	return join_objects_with_weights(parts, "Lantern"), Vector((lantern_x, lantern_y, pivot_z))


def build_sack(materials):
	parts = []
	anchor_pt = Vector((-0.214, -0.008, 1.050))

	strap_pts = [
		anchor_pt + Vector((0.005, 0.002, 0.012)),
		Vector((-0.258, -0.012, 1.014)),
		Vector((-0.292, -0.014, 0.970)),
	]
	harness_strap = make_strap_ribbon("SackHarnessStrap", strap_pts, width=0.034, thickness=0.011, material=materials["SaddleLeather"], subdiv=0)
	parts.append((harness_strap, {"Hips": 0.65, "Sack_1": 0.35}))

	clasp_hook = make_chain_link(
		"SackBrassHook",
		center=Vector((-0.242, -0.010, 1.032)),
		major_r=0.024,
		minor_r=0.016,
		wire_r=0.0068,
		rot_euler=(0.25, 0.55, 0.15),
		material=materials["RoyalBrass"],
	)
	parts.append((clasp_hook, {"Hips": 0.55, "Sack_1": 0.45}))

	sack_center_top = Vector((-0.298, -0.012, 0.962))
	sack_axis = Vector((-0.17, 0.03, -0.985)).normalized()
	side_a = Vector((0.0, 1.0, 0.0)).cross(sack_axis).normalized()
	side_b = sack_axis.cross(side_a).normalized()

	sack_rings = []
	profile_spec = [
		(-0.062, 0.084, 0.068, 0.24),
		(-0.028, 0.052, 0.046, 0.16),
		(0.004, 0.036, 0.034, 0.05),
		(0.052, 0.080, 0.072, 0.11),
		(0.136, 0.138, 0.122, 0.11),
		(0.236, 0.168, 0.144, 0.13),
		(0.328, 0.162, 0.138, 0.09),
		(0.396, 0.118, 0.102, 0.05),
		(0.436, 0.050, 0.044, 0.03),
	]
	for dist_along, rx, ry, ruffle_amp in profile_spec:
		center = sack_center_top + sack_axis * dist_along
		ring = []
		for seg_idx in range(28):
			ang = (2.0 * math.pi * seg_idx) / 28.0
			lump = (
				1.0
				+ ruffle_amp * math.sin(ang * 6.0 + dist_along * 8.0)
				+ 0.08 * math.cos(ang * 3.0 - dist_along * 11.0)
				+ 0.06 * math.sin(ang * 2.0 + 0.8) * max(0.0, dist_along - 0.10) * 2.4
			)
			offset = side_a * (math.cos(ang) * rx * lump) + side_b * (math.sin(ang) * ry * lump)
			ring.append(center + offset)
		sack_rings.append(ring)

	sack_body = build_lofted_shell("SackBody", sack_rings, materials["BurlapSack"], cap_start=True, cap_end=True, subdiv=1, uv_scale=3.6)
	parts.append(
		(
			sack_body,
			{
				"Sack_1": lambda co: max(0.0, min(1.0, (co.z - 0.72) / 0.18)),
				"Sack_2": lambda co: max(0.0, min(1.0, (0.86 - co.z) / 0.20)),
			},
		)
	)

	for patch_idx, (patch_ang_center, patch_dist) in enumerate(((-0.42, 0.244), (1.42, 0.218))):
		patch_grid = []
		for row_i in range(5):
			t_r = (float(row_i) / 4.0) * 2.0 - 1.0
			dist_along = patch_dist + t_r * 0.058
			center = sack_center_top + sack_axis * dist_along
			row_pts = []
			for col_i in range(5):
				t_c = (float(col_i) / 4.0) * 2.0 - 1.0
				ang = patch_ang_center + t_c * 0.42
				rad_x = 0.178
				rad_y = 0.154
				pt = center + side_a * (math.cos(ang) * rad_x) + side_b * (math.sin(ang) * rad_y)
				row_pts.append(pt)
			patch_grid.append(row_pts)
		patch_obj = build_grid_surface(f"SackStitchedPatch_{patch_idx}", patch_grid, materials["BurlapPatch"], solidify=0.008, subdiv=1, uv_direct=False)
		parts.append((patch_obj, {"Sack_1": 0.35, "Sack_2": 0.65}))

		for stitch_idx in range(4):
			edge_pt_a = patch_grid[stitch_idx][0]
			edge_pt_b = patch_grid[stitch_idx][4]
			for side_tag_st, base_st, dir_sign in (("L", edge_pt_a, -1.0), ("R", edge_pt_b, 1.0)):
				out_st = (base_st - (sack_center_top + sack_axis * patch_dist)).normalized()
				tangent_st = sack_axis.cross(out_st).normalized()
				stitch_bar = make_tube_along_path(
					f"SackPatchStitch_{patch_idx}_{side_tag_st}_{stitch_idx}",
					[
						base_st + out_st * 0.005 - tangent_st * (0.011 * dir_sign),
						base_st + out_st * 0.008 + tangent_st * (0.011 * dir_sign),
					],
					0.0032,
					materials["HempRope"],
					segments=6,
					subdiv=0,
				)
				parts.append((stitch_bar, {"Sack_1": 0.35, "Sack_2": 0.65}))

	cinch_center = sack_center_top + sack_axis * 0.005
	for coil_idx in range(4):
		coil_pos = cinch_center + sack_axis * ((coil_idx - 1.5) * 0.011)
		coil_pts = []
		for seg_idx in range(19):
			ang = (2.0 * math.pi * seg_idx) / 18.0
			coil_pts.append(coil_pos + side_a * (math.cos(ang) * 0.046) + side_b * (math.sin(ang) * 0.043))
		rope_coil = make_tube_along_path(
			f"SackRopeCoil_{coil_idx}",
			coil_pts,
			0.0095,
			materials["HempRope"],
			segments=8,
			cap_ends=False,
			subdiv=0,
		)
		parts.append((rope_coil, {"Sack_1": 1.0}))

	knot_bm = bmesh.new()
	bmesh.ops.create_icosphere(
		knot_bm,
		subdivisions=2,
		radius=0.021,
		matrix=Matrix.Translation(cinch_center + side_a * (-0.050)),
	)
	knot_obj = create_mesh_object("SackRopeKnot", knot_bm, materials["HempRope"], smooth=True)
	generate_box_uvs(knot_obj, uv_scale=6.0)
	parts.append((knot_obj, {"Sack_1": 1.0}))

	for tail_idx, side_dir in ((0, 1.0), (1, -1.0)):
		tail_pts = [
			cinch_center + side_a * (-0.048) + side_b * (0.010 * side_dir),
			cinch_center + side_a * (-0.080) + side_b * (0.030 * side_dir) + sack_axis * 0.072,
			cinch_center + side_a * (-0.098) + side_b * (0.050 * side_dir) + sack_axis * 0.156,
		]
		rope_tail = make_tube_along_path(f"SackRopeTail_{tail_idx}", tail_pts, [0.0088, 0.0082, 0.0062], materials["HempRope"], segments=8, subdiv=0)
		parts.append((rope_tail, {"Sack_1": 0.65, "Sack_2": 0.35}))

	return join_objects_with_weights(parts, "Sack"), anchor_pt


def ground_knight_meshes(mesh_objects):
	min_z = 1e9
	for obj in mesh_objects:
		for vert in obj.data.vertices:
			if vert.co.z < min_z:
				min_z = vert.co.z
	shift_z = -min_z + 0.0002
	shift = Vector((0.0, 0.0, shift_z))
	for obj in mesh_objects:
		for vert in obj.data.vertices:
			vert.co += shift
			if vert.co.z < 0.0:
				vert.co.z = 0.0
		obj.data.update()
	return shift_z


def bake_vertex_ao(mesh_objects, lantern_center):
	all_verts = []
	all_polys = []
	vert_offset = 0
	for obj in mesh_objects:
		mesh = obj.data
		for vert in mesh.vertices:
			all_verts.append(vert.co.copy())
		for poly in mesh.polygons:
			if len(poly.vertices) == 3:
				all_polys.append((poly.vertices[0] + vert_offset, poly.vertices[1] + vert_offset, poly.vertices[2] + vert_offset))
			elif len(poly.vertices) >= 4:
				base_v = poly.vertices[0] + vert_offset
				for tri_i in range(1, len(poly.vertices) - 1):
					all_polys.append((base_v, poly.vertices[tri_i] + vert_offset, poly.vertices[tri_i + 1] + vert_offset))
		vert_offset += len(mesh.vertices)

	bvh = BVHTree.FromPolygons(all_verts, all_polys)

	sample_dirs = []
	num_samples = 24
	golden_angle = math.pi * (3.0 - math.sqrt(5.0))
	for sample_idx in range(num_samples):
		z_dir = 0.14 + 0.84 * (float(sample_idx) / float(num_samples - 1))
		radius = math.sqrt(max(0.0, 1.0 - z_dir * z_dir))
		theta = golden_angle * sample_idx
		sample_dirs.append(Vector((math.cos(theta) * radius, math.sin(theta) * radius, z_dir)))

	for obj in mesh_objects:
		mesh = obj.data
		if "Col" in mesh.color_attributes:
			mesh.color_attributes.remove(mesh.color_attributes["Col"])
		col_attr = mesh.color_attributes.new("Col", "BYTE_COLOR", "CORNER")

		neighbor_sums = [Vector((0.0, 0.0, 0.0)) for _ in range(len(mesh.vertices))]
		neighbor_counts = [0] * len(mesh.vertices)
		for edge in mesh.edges:
			idx_a, idx_b = edge.vertices
			neighbor_sums[idx_a] += mesh.vertices[idx_b].co
			neighbor_counts[idx_a] += 1
			neighbor_sums[idx_b] += mesh.vertices[idx_a].co
			neighbor_counts[idx_b] += 1

		vert_colors = []
		for vert_idx, vert in enumerate(mesh.vertices):
			origin = vert.co + vert.normal * 0.005
			norm = vert.normal
			ref = Vector((0.0, 0.0, 1.0)) if abs(norm.z) < 0.9 else Vector((1.0, 0.0, 0.0))
			tangent = norm.cross(ref).normalized()
			bitangent = norm.cross(tangent).normalized()

			hits = 0.0
			for sample_dir in sample_dirs:
				world_dir = tangent * sample_dir.x + bitangent * sample_dir.y + norm * sample_dir.z
				hit_loc, _, _, hit_dist = bvh.ray_cast(origin, world_dir, 0.28)
				if hit_loc is not None and hit_dist > 0.003:
					hits += 1.0 - (hit_dist / 0.28) * 0.35

			ao_val = 1.0 - min(1.0, hits / float(num_samples)) * 0.56
			curv_lift = 0.0
			if neighbor_counts[vert_idx] > 0:
				avg_neighbor = neighbor_sums[vert_idx] / float(neighbor_counts[vert_idx])
				laplacian = (vert.co - avg_neighbor).dot(norm)
				curv_lift = max(-0.18, min(0.22, laplacian * 24.0))

			height_grad = 0.78 + 0.24 * max(0.0, min(1.0, vert.co.z / 2.25))
			ground_mud = 0.84 + 0.16 * max(0.0, min(1.0, vert.co.z / 0.22))
			zenith_lift = 0.92 + 0.10 * max(-1.0, min(1.0, norm.z))
			tone = max(0.38, min(1.14, ao_val * height_grad * ground_mud * zenith_lift + curv_lift))

			to_lantern = lantern_center - vert.co
			lantern_dist = to_lantern.length
			warm_bounce = 0.0
			if lantern_dist < 1.32 and lantern_dist > 0.02:
				facing = max(0.0, norm.dot(to_lantern / lantern_dist))
				falloff = (1.0 - lantern_dist / 1.32) ** 1.55
				warm_bounce = 0.34 * facing * falloff

			col_r = max(0.0, min(1.0, tone * (0.93 + 0.07 * ao_val) + warm_bounce * 1.35))
			col_g = max(0.0, min(1.0, tone * (0.95 + 0.05 * ao_val) + warm_bounce * 0.76))
			col_b = max(0.0, min(1.0, tone * 1.05 - warm_bounce * 0.24))
			vert_colors.append((col_r, col_g, col_b, 1.0))

		for poly in mesh.polygons:
			for loop_idx in poly.loop_indices:
				vert_idx = mesh.loops[loop_idx].vertex_index
				col_attr.data[loop_idx].color = vert_colors[vert_idx]


def build_armature_and_skin(mesh_objects, arm_configs, lantern_pivot, sack_anchor, ground_shift_z):
	arm_data = bpy.data.armatures.new("KnightSkeleton")
	arm_obj = bpy.data.objects.new("KnightArmature", arm_data)
	bpy.context.collection.objects.link(arm_obj)
	bpy.context.view_layer.objects.active = arm_obj
	arm_obj.select_set(True)
	bpy.ops.object.mode_set(mode="EDIT")

	shift_vec = Vector((0.0, 0.0, ground_shift_z))
	ebones = arm_data.edit_bones

	def add_bone(bone_name, head_pos, tail_pos, parent_name=None, use_connect=False):
		bone = ebones.new(bone_name)
		bone.head = Vector(head_pos) + shift_vec
		bone.tail = Vector(tail_pos) + shift_vec
		if parent_name is not None:
			bone.parent = ebones[parent_name]
			bone.use_connect = use_connect
		return bone

	add_bone("Hips", (0.0, -0.008, 1.04), (0.0, -0.002, 1.19))
	add_bone("Spine", (0.0, -0.002, 1.19), (0.0, 0.012, 1.42), "Hips", True)
	add_bone("Chest", (0.0, 0.012, 1.42), (0.0, 0.014, 1.69), "Spine", True)
	add_bone("Neck", (0.0, 0.014, 1.69), (0.0, 0.010, 1.79), "Chest", True)
	add_bone("Head", (0.0, 0.010, 1.79), (0.0, 0.010, 2.17), "Neck", True)

	for side_tag, cfg in arm_configs.items():
		side_sign = cfg["side"]
		sh_head = Vector((side_sign * 0.145, 0.008, 1.600))
		sh_tail = cfg["shoulder"]
		el_pos = cfg["elbow"]
		wr_pos = cfg["wrist"]
		hand_tail = wr_pos + cfg["hand_dir"] * 0.14
		add_bone(f"Shoulder.{side_tag}", sh_head, sh_tail, "Chest", False)
		add_bone(f"UpperArm.{side_tag}", sh_tail, el_pos, f"Shoulder.{side_tag}", True)
		add_bone(f"LowerArm.{side_tag}", el_pos, wr_pos, f"UpperArm.{side_tag}", True)
		add_bone(f"Hand.{side_tag}", wr_pos, hand_tail, f"LowerArm.{side_tag}", True)

	for side_sign, side_tag in ((1.0, "R"), (-1.0, "L")):
		hip_pos = Vector((side_sign * 0.136, -0.012, 1.032))
		knee_pos = Vector((side_sign * 0.168, 0.036, 0.602))
		ankle_pos = Vector((side_sign * 0.184, -0.022, 0.146))
		foot_tip = Vector((side_sign * 0.218, 0.194, 0.024))
		add_bone(f"UpperLeg.{side_tag}", hip_pos, knee_pos, "Hips", False)
		add_bone(f"LowerLeg.{side_tag}", knee_pos, ankle_pos, f"UpperLeg.{side_tag}", True)
		add_bone(f"Foot.{side_tag}", ankle_pos, foot_tip, f"LowerLeg.{side_tag}", True)

	add_bone("Plume_1", (0.0, -0.016, 2.238), (0.0, -0.125, 2.360), "Head", False)
	add_bone("Plume_2", (0.0, -0.125, 2.360), (0.0, -0.250, 2.190), "Plume_1", True)
	add_bone("Plume_3", (0.0, -0.250, 2.190), (0.0, -0.350, 1.840), "Plume_2", True)

	add_bone("Cape_1", (0.0, -0.216, 1.565), (0.0, -0.244, 1.240), "Chest", False)
	add_bone("Cape_2", (0.0, -0.244, 1.240), (0.0, -0.258, 0.895), "Cape_1", True)
	add_bone("Cape_3", (0.0, -0.258, 0.895), (0.0, -0.278, 0.550), "Cape_2", True)
	add_bone("Cape_4", (0.0, -0.278, 0.550), (0.0, -0.308, 0.190), "Cape_3", True)

	add_bone("Tabard_1", (0.0, 0.186, 0.996), (0.0, 0.204, 0.736), "Hips", False)
	add_bone("Tabard_2", (0.0, 0.204, 0.736), (0.0, 0.220, 0.450), "Tabard_1", True)

	add_bone("Lantern_Swing", lantern_pivot, lantern_pivot + Vector((0.0, 0.0, -0.48)), "Hand.L", False)

	sack_mid = sack_anchor + Vector((-0.092, -0.004, -0.180))
	sack_end = sack_mid + Vector((-0.048, 0.008, -0.250))
	add_bone("Sack_1", sack_anchor, sack_mid, "Hips", False)
	add_bone("Sack_2", sack_mid, sack_end, "Sack_1", True)

	bpy.ops.object.mode_set(mode="OBJECT")

	for obj in mesh_objects:
		obj.parent = arm_obj
		mod_arm = obj.modifiers.new("Armature", "ARMATURE")
		mod_arm.object = arm_obj
		for bone_name in arm_obj.data.bones.keys():
			if obj.vertex_groups.get(bone_name) is None:
				obj.vertex_groups.new(name=bone_name)
		bpy.context.view_layer.objects.active = obj
		bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)

	arm_obj.select_set(False)
	return arm_obj


def reset_pose(arm_obj):
	for pbone in arm_obj.pose.bones:
		pbone.rotation_mode = "XYZ"
		pbone.location = (0.0, 0.0, 0.0)
		pbone.rotation_euler = (0.0, 0.0, 0.0)
		pbone.scale = (1.0, 1.0, 1.0)


def key_pose_frame(arm_obj, frame_num, bone_rotations, hips_loc=None):
	reset_pose(arm_obj)
	if hips_loc is not None:
		hips_bone = arm_obj.pose.bones["Hips"]
		hips_bone.location = hips_loc
		hips_bone.keyframe_insert(data_path="location", frame=frame_num)
	for bone_name, euler_deg in bone_rotations.items():
		pbone = arm_obj.pose.bones[bone_name]
		pbone.rotation_euler = (
			math.radians(euler_deg[0]),
			math.radians(euler_deg[1]),
			math.radians(euler_deg[2]),
		)
		pbone.keyframe_insert(data_path="rotation_euler", frame=frame_num)
	if hips_loc is None:
		arm_obj.pose.bones["Hips"].keyframe_insert(data_path="location", frame=frame_num)


def push_action_to_nla(arm_obj, action_name, frame_end, keyframe_fn):
	action = bpy.data.actions.new(action_name)
	arm_obj.animation_data.action = action
	keyframe_fn(arm_obj)
	track = arm_obj.animation_data.nla_tracks.new()
	track.name = action_name
	strip = track.strips.new(action_name, 1, action)
	strip.frame_end = frame_end
	track.mute = True
	arm_obj.animation_data.action = None
	reset_pose(arm_obj)


def build_animations(arm_obj):
	bpy.context.scene.render.fps = 30
	bpy.context.view_layer.objects.active = arm_obj
	arm_obj.select_set(True)
	bpy.ops.object.mode_set(mode="POSE")
	arm_obj.animation_data_create()

	def anim_idle(arm):
		for frame_idx in range(0, 61, 6):
			phase = (2.0 * math.pi * frame_idx) / 60.0
			breath = math.sin(phase)
			lag = math.sin(phase - 0.7)
			scan = math.sin(phase * 0.5)
			key_pose_frame(
				arm,
				frame_idx + 1,
				{
					"Hips": (0.0, 0.0, 1.5 * breath),
					"Spine": (2.0 * breath, 0.0, 0.0),
					"Chest": (2.5 * breath, 0.0, -2.0 * breath),
					"Head": (-2.0 * breath, 0.0, 7.0 * scan),
					"UpperArm.R": (3.0 * breath, 0.0, 2.0 * breath),
					"LowerArm.R": (-4.0 * breath, 0.0, 0.0),
					"UpperArm.L": (-4.0 * breath, 0.0, -2.0 * breath),
					"LowerArm.L": (3.0 * breath, 0.0, 0.0),
					"Lantern_Swing": (5.0 * lag, 3.0 * math.cos(phase), 0.0),
					"Plume_1": (5.0 * lag, 0.0, 2.0 * scan),
					"Plume_2": (8.0 * math.sin(phase - 1.2), 0.0, 3.0 * scan),
					"Plume_3": (10.0 * math.sin(phase - 1.7), 0.0, 3.0 * scan),
					"Cape_1": (1.8 * lag, 0.0, 0.0),
					"Cape_2": (2.6 * math.sin(phase - 1.1), 0.0, 0.0),
					"Cape_3": (3.2 * math.sin(phase - 1.6), 0.0, 0.0),
					"Cape_4": (3.6 * math.sin(phase - 2.1), 0.0, 0.0),
					"Tabard_1": (3.0 * lag, 0.0, 0.0),
					"Tabard_2": (5.0 * math.sin(phase - 1.3), 0.0, 0.0),
					"Sack_1": (2.5 * lag, 2.0 * breath, 0.0),
					"Sack_2": (3.5 * math.sin(phase - 1.2), 3.0 * lag, 0.0),
				},
				hips_loc=(0.0, 0.0, 0.012 * breath),
			)

	def anim_walk(arm):
		for frame_idx in range(0, 37, 3):
			phase = (2.0 * math.pi * frame_idx) / 36.0
			stride = math.sin(phase)
			bob = abs(math.cos(phase))
			lag = math.sin(phase - 0.8)
			knee_l = max(0.0, -math.cos(phase)) * 34.0
			knee_r = max(0.0, math.cos(phase)) * 34.0
			key_pose_frame(
				arm,
				frame_idx + 1,
				{
					"Hips": (3.0, 3.5 * stride, 6.0 * stride),
					"Spine": (4.0, -2.0 * stride, -5.0 * stride),
					"Chest": (3.0, -2.0 * stride, -7.0 * stride),
					"Head": (-4.0, 0.0, 5.0 * stride),
					"UpperLeg.L": (-26.0 * stride, 0.0, 0.0),
					"LowerLeg.L": (knee_l, 0.0, 0.0),
					"Foot.L": (-12.0 * stride - knee_l * 0.25, 0.0, 0.0),
					"UpperLeg.R": (26.0 * stride, 0.0, 0.0),
					"LowerLeg.R": (knee_r, 0.0, 0.0),
					"Foot.R": (12.0 * stride - knee_r * 0.25, 0.0, 0.0),
					"UpperArm.R": (-16.0 * stride, 0.0, 4.0),
					"LowerArm.R": (-8.0 + 8.0 * stride, 0.0, 0.0),
					"UpperArm.L": (8.0 * stride - 6.0, 0.0, -4.0),
					"LowerArm.L": (-8.0, 0.0, 0.0),
					"Lantern_Swing": (12.0 * lag + 4.0, 8.0 * stride, 0.0),
					"Plume_1": (8.0 + 7.0 * bob, 0.0, -4.0 * lag),
					"Plume_2": (10.0 + 9.0 * math.sin(phase * 2.0 - 0.8), 0.0, -5.0 * lag),
					"Plume_3": (12.0 + 10.0 * math.sin(phase * 2.0 - 1.4), 0.0, -6.0 * lag),
					"Cape_1": (10.0 + 4.0 * bob, 0.0, 4.0 * lag),
					"Cape_2": (12.0 + 6.0 * math.sin(phase * 2.0 - 0.7), 0.0, 6.0 * lag),
					"Cape_3": (10.0 + 8.0 * math.sin(phase * 2.0 - 1.3), 0.0, 7.0 * lag),
					"Cape_4": (8.0 + 10.0 * math.sin(phase * 2.0 - 1.9), 0.0, 8.0 * lag),
					"Tabard_1": (-8.0 + 10.0 * abs(stride), 0.0, 4.0 * stride),
					"Tabard_2": (-6.0 + 12.0 * abs(lag), 0.0, 5.0 * lag),
					"Sack_1": (6.0 * bob, 8.0 * lag, 0.0),
					"Sack_2": (8.0 * math.sin(phase * 2.0 - 0.8), 10.0 * lag, 0.0),
				},
				hips_loc=(0.0, 0.0, -0.028 + 0.036 * bob),
			)

	def anim_run(arm):
		for frame_idx in range(0, 25, 2):
			phase = (2.0 * math.pi * frame_idx) / 24.0
			stride = math.sin(phase)
			bob = abs(math.cos(phase))
			lag = math.sin(phase - 0.9)
			knee_l = max(0.0, -math.cos(phase)) * 56.0
			knee_r = max(0.0, math.cos(phase)) * 56.0
			key_pose_frame(
				arm,
				frame_idx + 1,
				{
					"Hips": (10.0, 5.0 * stride, 10.0 * stride),
					"Spine": (10.0, -3.0 * stride, -8.0 * stride),
					"Chest": (8.0, -3.0 * stride, -10.0 * stride),
					"Head": (-14.0, 0.0, 6.0 * stride),
					"UpperLeg.L": (-42.0 * stride, 0.0, 0.0),
					"LowerLeg.L": (knee_l, 0.0, 0.0),
					"Foot.L": (-16.0 * stride - knee_l * 0.22, 0.0, 0.0),
					"UpperLeg.R": (42.0 * stride, 0.0, 0.0),
					"LowerLeg.R": (knee_r, 0.0, 0.0),
					"Foot.R": (16.0 * stride - knee_r * 0.22, 0.0, 0.0),
					"UpperArm.R": (24.0 - 18.0 * stride, 0.0, 12.0),
					"LowerArm.R": (-24.0 + 10.0 * stride, 0.0, 0.0),
					"UpperArm.L": (-18.0 + 12.0 * stride, 0.0, -8.0),
					"LowerArm.L": (-16.0, 0.0, 0.0),
					"Lantern_Swing": (24.0 + 16.0 * lag, 12.0 * stride, 0.0),
					"Plume_1": (20.0 + 8.0 * bob, 0.0, -6.0 * lag),
					"Plume_2": (24.0 + 12.0 * math.sin(phase * 2.0 - 0.8), 0.0, -8.0 * lag),
					"Plume_3": (26.0 + 14.0 * math.sin(phase * 2.0 - 1.4), 0.0, -9.0 * lag),
					"Cape_1": (24.0 + 6.0 * bob, 0.0, 5.0 * lag),
					"Cape_2": (22.0 + 8.0 * math.sin(phase * 2.0 - 0.7), 0.0, 7.0 * lag),
					"Cape_3": (18.0 + 10.0 * math.sin(phase * 2.0 - 1.2), 0.0, 9.0 * lag),
					"Cape_4": (16.0 + 12.0 * math.sin(phase * 2.0 - 1.8), 0.0, 10.0 * lag),
					"Tabard_1": (-16.0 + 14.0 * abs(stride), 0.0, 6.0 * stride),
					"Tabard_2": (-14.0 + 16.0 * abs(lag), 0.0, 8.0 * lag),
					"Sack_1": (12.0 + 10.0 * bob, 12.0 * lag, 0.0),
					"Sack_2": (14.0 + 12.0 * math.sin(phase * 2.0 - 0.9), 15.0 * lag, 0.0),
				},
				hips_loc=(0.0, 0.0, -0.055 + 0.058 * bob),
			)

	def anim_attack(arm):
		keyframes = [
			(1, (0.0, 0.0, 0.0), {"Chest": (0, 0, 0), "UpperArm.R": (0, 0, 0), "LowerArm.R": (0, 0, 0), "Hand.R": (0, 0, 0), "Cape_1": (4, 0, 0), "Plume_1": (4, 0, 0), "Lantern_Swing": (4, 0, 0)}),
			(10, (0.0, -0.04, -0.03), {"Hips": (4, 0, -18), "Spine": (-6, 0, -14), "Chest": (-8, 0, -24), "Head": (6, 0, 28), "UpperArm.R": (-98, -24, 34), "LowerArm.R": (-38, 0, 0), "Hand.R": (-18, 0, 0), "UpperArm.L": (12, 0, -16), "Lantern_Swing": (-14, -18, 0), "Cape_1": (18, 0, -18), "Cape_2": (16, 0, -22), "Plume_1": (16, 0, -16), "Sack_1": (8, -14, 0)}),
			(18, (0.0, 0.07, -0.05), {"Hips": (12, 0, 22), "Spine": (12, 0, 18), "Chest": (14, 0, 32), "Head": (-14, 0, -24), "UpperArm.R": (-18, 36, -54), "LowerArm.R": (12, 0, 0), "Hand.R": (26, 0, -16), "UpperArm.L": (-14, 0, -20), "Lantern_Swing": (24, 26, 0), "Cape_1": (26, 0, 28), "Cape_2": (24, 0, 34), "Cape_3": (18, 0, 28), "Plume_1": (22, 0, 24), "Plume_2": (24, 0, 28), "Tabard_1": (16, 0, 18), "Sack_1": (16, 22, 0)}),
			(24, (0.0, 0.04, -0.02), {"Hips": (6, 0, 14), "Spine": (6, 0, 10), "Chest": (8, 0, 18), "Head": (-8, 0, -12), "UpperArm.R": (8, 22, -32), "LowerArm.R": (4, 0, 0), "Hand.R": (12, 0, -8), "Lantern_Swing": (-12, -14, 0), "Cape_1": (14, 0, 16), "Cape_2": (16, 0, 22), "Plume_1": (12, 0, 14), "Sack_1": (8, -10, 0)}),
			(33, (0.0, 0.0, 0.0), {"Chest": (0, 0, 0), "UpperArm.R": (0, 0, 0), "LowerArm.R": (0, 0, 0), "Hand.R": (0, 0, 0), "Cape_1": (4, 0, 0), "Plume_1": (4, 0, 0), "Lantern_Swing": (4, 0, 0)}),
		]
		for frame_num, h_loc, rots in keyframes:
			key_pose_frame(arm, frame_num, rots, hips_loc=h_loc)

	def anim_roar(arm):
		keyframes = [
			(1, (0.0, 0.0, 0.0), {"Chest": (0, 0, 0), "Head": (0, 0, 0), "UpperArm.R": (0, 0, 0), "UpperArm.L": (0, 0, 0)}),
			(10, (0.0, 0.0, -0.08), {"Hips": (10, 0, 0), "Spine": (12, 0, 0), "Chest": (14, 0, 0), "Head": (18, 0, 0), "UpperLeg.L": (-16, 0, 0), "LowerLeg.L": (26, 0, 0), "UpperLeg.R": (-16, 0, 0), "LowerLeg.R": (26, 0, 0), "UpperArm.R": (16, 0, 12), "UpperArm.L": (14, 0, -12), "Cape_1": (14, 0, 0), "Plume_1": (-10, 0, 0)}),
			(22, (0.0, 0.0, 0.02), {"Hips": (-4, 0, 0), "Spine": (-12, 0, 0), "Chest": (-18, 0, 0), "Head": (-26, 0, 0), "UpperArm.R": (-82, -18, 38), "LowerArm.R": (-18, 0, 0), "UpperArm.L": (-64, 16, -28), "LowerArm.L": (-14, 0, 0), "Lantern_Swing": (36, 0, 0), "Cape_1": (34, 0, 0), "Cape_2": (28, 0, 0), "Cape_3": (22, 0, 0), "Plume_1": (26, 0, 0), "Plume_2": (24, 0, 0), "Tabard_1": (-16, 0, 0), "Sack_1": (16, 0, 0)}),
			(34, (0.0, 0.0, 0.01), {"Hips": (-3, 0, 0), "Spine": (-10, 0, 0), "Chest": (-15, 0, 4), "Head": (-24, 0, -8), "UpperArm.R": (-76, -16, 34), "UpperArm.L": (-58, 14, -24), "Lantern_Swing": (24, 12, 0), "Cape_1": (28, 0, 8), "Cape_2": (26, 0, 10), "Plume_1": (22, 0, -8), "Sack_1": (12, 8, 0)}),
			(49, (0.0, 0.0, 0.0), {"Chest": (0, 0, 0), "Head": (0, 0, 0), "UpperArm.R": (0, 0, 0), "UpperArm.L": (0, 0, 0)}),
		]
		for frame_num, h_loc, rots in keyframes:
			key_pose_frame(arm, frame_num, rots, hips_loc=h_loc)

	def anim_stun(arm):
		for frame_idx in range(0, 41, 4):
			phase = (2.0 * math.pi * frame_idx) / 40.0
			wobble_x = math.sin(phase)
			wobble_y = math.cos(phase)
			lag = math.sin(phase - 0.9)
			key_pose_frame(
				arm,
				frame_idx + 1,
				{
					"Hips": (8.0 + 4.0 * wobble_y, 7.0 * wobble_x, 8.0 * wobble_x),
					"Spine": (8.0, -6.0 * wobble_x, -6.0 * wobble_x),
					"Chest": (10.0 + 5.0 * wobble_y, 8.0 * wobble_x, 0.0),
					"Head": (18.0 + 12.0 * wobble_y, 16.0 * wobble_x, 14.0 * wobble_x),
					"UpperLeg.L": (-12.0, 0.0, 0.0),
					"LowerLeg.L": (20.0, 0.0, 0.0),
					"UpperLeg.R": (-12.0, 0.0, 0.0),
					"LowerLeg.R": (20.0, 0.0, 0.0),
					"UpperArm.R": (16.0 + 8.0 * wobble_y, 0.0, 14.0 + 8.0 * wobble_x),
					"LowerArm.R": (10.0, 0.0, 0.0),
					"UpperArm.L": (18.0 - 8.0 * wobble_y, 0.0, -14.0 + 8.0 * wobble_x),
					"LowerArm.L": (12.0, 0.0, 0.0),
					"Lantern_Swing": (20.0 * lag, 24.0 * wobble_y, 0.0),
					"Plume_1": (20.0 + 14.0 * lag, 18.0 * wobble_y, 0.0),
					"Plume_2": (24.0 + 18.0 * math.sin(phase - 1.4), 22.0 * lag, 0.0),
					"Plume_3": (24.0 + 20.0 * math.sin(phase - 1.9), 24.0 * lag, 0.0),
					"Cape_1": (12.0, 0.0, 12.0 * lag),
					"Cape_2": (14.0, 0.0, 16.0 * lag),
					"Tabard_1": (8.0 * wobble_y, 0.0, 10.0 * wobble_x),
					"Sack_1": (10.0 * lag, 16.0 * wobble_y, 0.0),
					"Sack_2": (12.0 * lag, 20.0 * wobble_y, 0.0),
				},
				hips_loc=(0.024 * wobble_x, -0.020, -0.065),
			)

	push_action_to_nla(arm_obj, "Idle", 61, anim_idle)
	push_action_to_nla(arm_obj, "Walk", 37, anim_walk)
	push_action_to_nla(arm_obj, "Run", 25, anim_run)
	push_action_to_nla(arm_obj, "Attack", 33, anim_attack)
	push_action_to_nla(arm_obj, "Roar", 49, anim_roar)
	push_action_to_nla(arm_obj, "Stun", 41, anim_stun)

	bpy.ops.object.mode_set(mode="OBJECT")
	arm_obj.select_set(False)


def export_knight_glb(output_path):
	os.makedirs(os.path.dirname(output_path), exist_ok=True)
	bpy.ops.object.select_all(action="SELECT")
	bpy.ops.export_scene.gltf(
		filepath=output_path,
		export_format="GLB",
		export_yup=True,
		export_apply=False,
		export_texcoords=True,
		export_normals=True,
		export_tangents=False,
		export_attributes=True,
		export_materials="EXPORT",
		export_image_format="AUTO",
		export_skins=True,
		export_all_influences=False,
		export_animations=True,
		export_nla_strips=True,
		export_animation_mode="NLA_TRACKS",
		export_force_sampling=True,
		export_optimize_animation_size=True,
	)


def print_summary(mesh_objects, arm_obj, output_path):
	total_tris = 0
	min_x = min_y = min_z = 1e9
	max_x = max_y = max_z = -1e9
	print("=== KNIGHT HERO BUILD SUMMARY ===")
	for obj in mesh_objects:
		mesh = obj.data
		mesh.calc_loop_triangles()
		tri_count = len(mesh.loop_triangles)
		total_tris += tri_count
		obj_min_z = min(vert.co.z for vert in mesh.vertices)
		obj_max_z = max(vert.co.z for vert in mesh.vertices)
		for vert in mesh.vertices:
			min_x = min(min_x, vert.co.x)
			min_y = min(min_y, vert.co.y)
			min_z = min(min_z, vert.co.z)
			max_x = max(max_x, vert.co.x)
			max_y = max(max_y, vert.co.y)
			max_z = max(max_z, vert.co.z)
		print(f"  Mesh {obj.name:14s}: {tri_count:6d} tris | Z=[{obj_min_z:.4f}, {obj_max_z:.4f}]")
	print(f"  TOTAL TRIANGLES : {total_tris}")
	print(f"  BOUNDS X=[{min_x:.3f}, {max_x:.3f}] Y=[{min_y:.3f}, {max_y:.3f}] Z=[{min_z:.3f}, {max_z:.3f}]")
	print(f"  BONES ({len(arm_obj.data.bones)}): {[bone.name for bone in arm_obj.data.bones]}")
	print(f"  NLA TRACKS ({len(arm_obj.animation_data.nla_tracks)}): {[track.name for track in arm_obj.animation_data.nla_tracks]}")
	if os.path.exists(output_path):
		print(f"  FILE SIZE       : {os.path.getsize(output_path) / (1024.0 * 1024.0):.2f} MB -> {output_path}")


def main():
	clear_scene()
	materials = generate_materials()

	torso_parts = build_torso_and_armor(materials)
	arm_parts, arm_configs = build_arms_and_gauntlets(materials)
	leg_parts = build_legs_and_sabatons(materials)
	knight_body = join_objects_with_weights(torso_parts + arm_parts + leg_parts, "KnightBody")

	helmet_obj = build_helmet(materials)
	plume_obj = build_plume(materials)
	cape_obj = build_cape(materials)
	tabard_obj = build_tabard(materials)
	sword_obj = build_broadsword(materials, arm_configs["R"])
	lantern_obj, lantern_pivot = build_lantern(materials, arm_configs["L"])
	sack_obj, sack_anchor = build_sack(materials)

	mesh_objects = [
		knight_body,
		helmet_obj,
		plume_obj,
		cape_obj,
		tabard_obj,
		sword_obj,
		lantern_obj,
		sack_obj,
	]

	ground_shift_z = ground_knight_meshes(mesh_objects)
	lantern_glow_center = lantern_pivot + Vector((0.0, 0.0, -0.34 + ground_shift_z))
	bake_vertex_ao(mesh_objects, lantern_glow_center)
	arm_obj = build_armature_and_skin(mesh_objects, arm_configs, lantern_pivot, sack_anchor, ground_shift_z)
	build_animations(arm_obj)
	export_knight_glb(OUTPUT_GLB_PATH)
	print_summary(mesh_objects, arm_obj, OUTPUT_GLB_PATH)


if __name__ == "__main__":
	main()
