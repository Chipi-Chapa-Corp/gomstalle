extends Node3D
class_name BazaarMap

const FLOOR_SLAB_THICKNESS := 0.4
const WALL_HEIGHT := 7.8
const BANQUET_CEILING_Y := 9.5
const APOTHECARY_MEZZANINE_Y := 3.6
const BUTTRESS_Y := 3.4
const SPICE_BRIDGE_Y := 2.2
const FEAST_TABLE_TOP_Y := 1.1
const APOTHECARY_COUNTER_TOP_Y := 0.98
const HEARTH_VAULT_HEIGHT := 0.95

const Q_VILLAGE := "res://assets/quaternius/village/"
const Q_PROPS := "res://assets/quaternius/props/"
const Q_NATURE := "res://assets/quaternius/nature/"
const Q_CUSTOM := "res://assets/quaternius/custom/"
const Painter := preload("res://scenes/map/look/painter.gd")
const Workshop := preload("res://scenes/map/sun_door/workshop.gd")
const Gatehouse := preload("res://scenes/map/sun_door/gatehouse.gd")
const BULB_SHADER := preload("res://scenes/map/sun_door/bulb.gdshader")
const PENNANTS := [Color("c2483a"), Color("e6cda0"), Color("dc9a35"), Color("e6cda0")]

static var _materials: Dictionary = {}
static var _metal_variants: Dictionary[Array, StandardMaterial3D] = {}
var clay_statues: ClayStatues
var _surface_maps: Dictionary[String, Texture2D] = {}
var _sunstone_entries: Array[Dictionary] = []
var _burrow_visual: Dictionary = {}
var _flicker_lights: Array[Dictionary] = []
var _elapsed_time := 0.0
var _painter: Painter
var _world_env: WorldEnvironment
var _moon_light: DirectionalLight3D
var _gatehouse: Node3D
var _garland_bulbs: ShaderMaterial
var _garland_lights: Array[OmniLight3D] = []
var _garland_fill := 0.0
var _burrow_open_target := 0.0
var _burrow_open_progress := 0.0
var _dawn_target := 0.0
var _dawn_progress := 0.0

func _ready() -> void:
	_init_materials()
	_build_environment()
	_build_ground_floor_and_perimeter()
	_build_cellar_and_pen()
	_build_apothecary_and_kitchen()
	_build_roasting_hearth()
	_build_banquet_hall()
	_build_blacksmith()
	_build_plaza_and_clocktower()
	_build_east_battlements_and_burrow()
	_build_awnings()
	_build_hay_carts()
	_build_dumbwaiter_shaft()
	_build_breakable_anchors()
	_build_cask_anchors()
	_build_npc_alcoves()
	_build_sunstones()
	_build_landmarks_lighting()
	_build_stylized_architecture_and_dressing()
	_build_festoon_garlands()
	clay_statues = ClayStatues.new()
	clay_statues.name = "ClayStatues"
	add_child(clay_statues)
	set_burrow_open(false)
	update_garland_fill(0.0)
	set_dawn_progress(0.0, true)

func _process(delta: float) -> void:
	_elapsed_time += delta
	for light_entry in _flicker_lights:
		var omni: OmniLight3D = light_entry["light"]
		var base_energy: float = light_entry["base_energy"]
		var phase: float = light_entry["phase"]
		var wave := sin(_elapsed_time * 5.2 + phase) * 0.1 + sin(_elapsed_time * 9.7 + phase * 1.7) * 0.05
		omni.light_energy = base_energy * (1.0 + wave)
	for stone_entry in _sunstone_entries:
		var crystal: MeshInstance3D = stone_entry["crystal"]
		var base_y: float = stone_entry["crystal_base_y"]
		var stone_idx: int = stone_entry["index"]
		crystal.position.y = base_y + sin(_elapsed_time * 2.1 + float(stone_idx) * 1.4) * 0.09
		crystal.rotation.y += delta * 0.65
	if not _burrow_visual.is_empty():
		var portal_disc: MeshInstance3D = _burrow_visual["portal_disc"]
		portal_disc.rotation.y += delta * (1.8 if _burrow_visual["open"] else 0.35)
		var beam_node: MeshInstance3D = _burrow_visual["beam"]
		if beam_node.visible:
			var pulse := 1.0 + sin(_elapsed_time * 3.4) * 0.08
			beam_node.scale = Vector3(pulse, 1.0, pulse)
	if is_instance_valid(_gatehouse) and not is_equal_approx(_burrow_open_progress, _burrow_open_target):
		_burrow_open_progress = move_toward(_burrow_open_progress, _burrow_open_target, delta * 0.65)
		_gatehouse.open(1.0 if _burrow_open_target > 0.5 else 0.0, _burrow_open_progress)
	if not is_equal_approx(_dawn_progress, _dawn_target):
		_dawn_progress = move_toward(_dawn_progress, _dawn_target, delta * 0.45)
		_apply_dawn_visuals(_dawn_progress)

func update_sunstone_visual(index: int, progress: float, sparked: bool) -> void:
	if index < 0 or index >= _sunstone_entries.size():
		return
	var entry: Dictionary = _sunstone_entries[index]
	var clamped_progress := clampf(progress, 0.0, 1.0)
	var is_complete := clamped_progress >= 1.0
	var disturbed := sparked and not is_complete
	if entry.get("progress") == clamped_progress and entry.get("disturbed") == disturbed:
		return
	entry["progress"] = clamped_progress
	entry["disturbed"] = disturbed
	var dial_mat: ShaderMaterial = entry["dial_mat"]
	dial_mat.set_shader_parameter(&"charge", clamped_progress)
	dial_mat.set_shader_parameter(&"disturbed", disturbed)
	var rune_mat: StandardMaterial3D = entry["rune_mat"]
	var beam_mat: ShaderMaterial = entry["beam_mat"]
	var beam_mesh: MeshInstance3D = entry["beam"]
	var halo_mesh: MeshInstance3D = entry["halo"]
	var stone_light: OmniLight3D = entry["light"]
	var cold_color := Color(0.28, 0.36, 0.62)
	var warm_color := Color(1.0, 0.72, 0.22)
	var target_color := cold_color.lerp(warm_color, clamped_progress)
	if is_complete:
		target_color = Color(1.0, 0.92, 0.45)
	elif disturbed:
		target_color = Color("f4665c")
	rune_mat.albedo_color = target_color
	rune_mat.emission = target_color
	rune_mat.emission_energy_multiplier = 4.6 if is_complete else lerpf(0.45, 2.8, clamped_progress)
	stone_light.light_color = target_color
	stone_light.light_energy = 5.4 if is_complete else lerpf(0.7, 3.2, clamped_progress)
	stone_light.omni_range = 15.0 if is_complete else lerpf(6.5, 11.5, clamped_progress)
	var show_beam := is_complete or clamped_progress > 0.12
	beam_mesh.visible = show_beam
	halo_mesh.visible = is_complete
	beam_mat.set_shader_parameter(&"disturbed", disturbed)
	if show_beam:
		var beam_alpha := 0.55 if is_complete else lerpf(0.08, 0.34, clamped_progress)
		var beam_radius_scale := 1.25 if is_complete else lerpf(0.45, 0.95, clamped_progress)
		beam_mat.set_shader_parameter(&"tint", Color(target_color, beam_alpha))
		beam_mat.set_shader_parameter(&"energy", 4.2 if is_complete else lerpf(1.0, 2.4, clamped_progress))
		beam_mesh.scale = Vector3(beam_radius_scale, 1.0, beam_radius_scale)

func set_burrow_open(open_flag: bool) -> void:
	if _burrow_visual.is_empty():
		return
	_burrow_visual["open"] = open_flag
	var beam: MeshInstance3D = _burrow_visual["beam"]
	var beam_outer: MeshInstance3D = _burrow_visual["beam_outer"]
	var ground_ring: MeshInstance3D = _burrow_visual["ground_ring"]
	var rune_mat: StandardMaterial3D = _burrow_visual["rune_mat"]
	var portal_mat: StandardMaterial3D = _burrow_visual["portal_mat"]
	var burrow_light: OmniLight3D = _burrow_visual["light"]
	beam.visible = open_flag
	beam_outer.visible = open_flag
	ground_ring.visible = open_flag
	rune_mat.emission_energy_multiplier = 4.8 if open_flag else 1.1
	portal_mat.albedo_color = Color(0.18, 1.0, 0.55, 0.28) if open_flag else Color(0.08, 0.32, 0.18, 0.35)
	portal_mat.emission_energy_multiplier = 4.5 if open_flag else 0.7
	burrow_light.light_energy = 6.5 if open_flag else 2.2
	burrow_light.omni_range = 24.0 if open_flag else 13.0
	_burrow_open_target = 1.0 if open_flag else 0.0
	if not open_flag:
		_burrow_open_progress = 0.0
	if is_instance_valid(_gatehouse):
		_gatehouse.open(1.0 if open_flag else 0.0, _burrow_open_progress)

func update_garland_fill(ratio: float) -> void:
	_garland_fill = clampf(ratio, 0.0, 1.0)
	if _garland_bulbs != null:
		_garland_bulbs.set_shader_parameter(&"fill", _garland_fill)
	for index in _garland_lights.size():
		var light_node := _garland_lights[index]
		var fraction := float(index) / float(maxi(1, _garland_lights.size()))
		var glow := smoothstep(fraction - 0.12, fraction + 0.25, _garland_fill)
		light_node.light_energy = lerpf(1.2, 3.8, glow)

func set_dawn_progress(amount: float, instant: bool = false) -> void:
	_dawn_target = clampf(amount, 0.0, 1.0)
	if instant:
		_dawn_progress = _dawn_target
		_apply_dawn_visuals(_dawn_progress)

func _apply_dawn_visuals(amount: float) -> void:
	if _painter != null:
		_painter.set_dawn(amount)
	if _world_env != null and _world_env.environment != null:
		var env := _world_env.environment
		env.ambient_light_color = Color("90acd0").lerp(Color("ffcf9b"), amount)
		env.ambient_light_energy = lerpf(0.62, 0.92, amount)
		env.fog_light_color = Color("547895").lerp(Color("f4b072"), amount)
		env.fog_light_energy = lerpf(0.90, 1.18, amount)
		env.fog_sky_affect = lerpf(0.0, 0.62, amount)
		env.tonemap_exposure = lerpf(1.05, 1.14, amount)
	if _moon_light != null:
		_moon_light.light_color = Color("99ccff").lerp(Color("ffcf86"), amount)
		_moon_light.light_energy = lerpf(1.52, 2.25, amount)

func _init_materials() -> void:
	if not _materials.is_empty():
		return
	_materials["cobble_plaza"] = _make_quaternius_mat("T_UnevenBrick", Color("a8b7c9"), 0.71, 0.38)
	_materials["stone_wall"] = _make_quaternius_mat("T_Brick", Color("b6bfd5"), 0.87, 0.26)
	_materials["stone_dark"] = _make_quaternius_mat("T_Brick", Color("808fa8"), 0.85, 0.26)
	_materials["stone_trim"] = _make_quaternius_mat("T_Brick", Color("c0cadb"), 0.75, 0.34)
	_materials["plaster_wall"] = _make_quaternius_mat("T_Plaster", Color("d8cfb9"), 0.93, 0.25)
	_materials["cellar_stone"] = _make_quaternius_mat("T_Brick", Color("93a1bc"), 0.84, 0.30)
	_materials["cellar_floor"] = _make_quaternius_mat("T_UnevenBrick", Color("9baabc"), 0.70, 0.40)
	_materials["oak_dark"] = _make_quaternius_mat("T_WoodTrim", Color("856950"), 0.86, 0.30)
	_materials["oak_warm"] = _make_quaternius_mat("T_WoodTrim", Color("dab28b"), 0.72, 0.34)
	_materials["oak_plank"] = _make_quaternius_mat("T_WoodTrim", Color("b48f74"), 0.80, 0.32)
	_materials["banquet_floor"] = _make_quaternius_mat("T_WoodTrim", Color("b79f8d"), 0.67, 0.31)
	_materials["kitchen_tile"] = _make_quaternius_mat("T_Brick", Color("c0b9a6"), 0.77, 0.42)
	_materials["forge_floor"] = _make_quaternius_mat("T_UnevenBrick", Color("8b8492"), 0.86, 0.34)
	_materials["slate_roof"] = _make_quaternius_mat("T_RoundTiles", Color("6177ad"), 0.77, 0.28)
	var iron := ShaderMaterial.new()
	iron.shader = preload("res://scenes/map/bazaar_iron.gdshader")
	iron.set_shader_parameter("patina", _surface_texture(Q_VILLAGE + "T_Plaster_BaseColor.png"))
	iron.set_shader_parameter("relief", _surface_texture(Q_VILLAGE + "T_Plaster_Normal.png"))
	iron.set_shader_parameter("cellar_y", BazaarLayout.CELLAR_Y)
	_materials["iron_dark"] = iron
	_materials["brass_gold"] = _make_mat(Color(0.82, 0.64, 0.26), 0.32, 0.88)
	_materials["awning_crimson"] = _make_tex_mat(Q_CUSTOM + "awning_crimson.png", Color.WHITE, 0.86, 0.0, Vector3(3.0, 2.0, 1.0))
	_materials["awning_saffron"] = _make_tex_mat(Q_CUSTOM + "awning_saffron.png", Color.WHITE, 0.86, 0.0, Vector3(3.0, 2.0, 1.0))
	_materials["awning_teal"] = _make_tex_mat(Q_CUSTOM + "awning_teal.png", Color.WHITE, 0.86, 0.0, Vector3(3.0, 2.0, 1.0))
	_materials["curtain_crimson"] = _materials["awning_crimson"]
	_materials["curtain_saffron"] = _materials["awning_saffron"]
	_materials["curtain_teal"] = _materials["awning_teal"]
	_materials["curtain_plum"] = _make_mat(Color(0.40, 0.16, 0.46), 0.90, 0.0)
	_materials["rope_hemp"] = _make_mat(Color(0.62, 0.52, 0.34), 0.94, 0.0)
	_materials["leather_brown"] = _make_mat(Color(0.36, 0.22, 0.14), 0.78, 0.05)
	_materials["root_bark"] = _make_quaternius_mat("T_WoodTrim", Color("705444"), 0.94, 0.42)
	_materials["moss_green"] = _make_quaternius_mat("T_Plaster", Color("53845d"), 0.91, 0.48)
	_materials["carpet_royal"] = _make_tex_mat(Q_CUSTOM + "royal_carpet.png", Color.WHITE, 0.88, 0.0, Vector3(3.0, 1.0, 1.0))
	var embers := ShaderMaterial.new()
	embers.shader = preload("res://scenes/map/bazaar_firelight.gdshader")
	embers.set_shader_parameter("coals", _surface_texture(Q_VILLAGE + "T_UnevenBrick_BaseColor.png"))
	embers.set_shader_parameter("relief", _surface_texture(Q_VILLAGE + "T_UnevenBrick_Normal.png"))
	_materials["ember_glow"] = embers
	var lantern := ShaderMaterial.new()
	lantern.shader = embers.shader
	lantern.set_shader_parameter("lantern", true)
	_materials["lantern_glow"] = lantern
	_materials["window_warm"] = _make_emissive_mat(Color(1.0, 0.76, 0.34), Color(1.0, 0.68, 0.22), 1.65)
	_materials["fountain_water"] = _make_emissive_mat(Color(0.26, 0.76, 0.92), Color(0.24, 0.68, 0.90), 1.55)
	_materials["moon_disc"] = _make_emissive_mat(Color(0.95, 0.97, 1.0), Color(0.88, 0.94, 1.0), 2.4)
	_materials["crimson_glow"] = _make_emissive_mat(Color(0.90, 0.16, 0.22), Color(0.94, 0.16, 0.20), 1.4)
	_materials["pine_foliage"] = _make_mat(Color(0.08, 0.22, 0.18), 0.88, 0.0)
	_materials["pine_trunk"] = _make_mat(Color(0.22, 0.16, 0.11), 0.92, 0.0)
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://scenes/map/bazaar_sky.gdshader")
	sky_material.set_shader_parameter("panorama", preload("res://assets/textures/moonlit_castle_sky.exr"))
	sky_material.set_shader_parameter("mist", _surface_texture(Q_VILLAGE + "T_Plaster_BaseColor.png"))
	_materials["sky"] = sky_material
	if RenderingServer.get_current_rendering_driver_name() == "metal":
		RenderingServer.frame_post_draw.connect(_retain_metal_variants.bind(get_parent()), CONNECT_ONE_SHOT)

func _retain_metal_variants(world: Node) -> void:
	for node in world.find_children("*", "MeshInstance3D", true, false):
		var visual := node as MeshInstance3D
		for surface in visual.get_surface_override_material_count():
			var material := visual.get_active_material(surface) as StandardMaterial3D
			if material == null or material.cull_mode != BaseMaterial3D.CULL_DISABLED:
				continue
			var features := [
				material.shading_mode, material.transparency, material.vertex_color_use_as_albedo,
				material.normal_enabled, material.roughness_texture_channel, material.emission_enabled,
			]
			if _metal_variants.has(features):
				continue
			var variant := material.duplicate() as StandardMaterial3D
			for channel in BaseMaterial3D.TEXTURE_MAX:
				variant.set_texture(channel, null)
			variant.get_rid()
			_metal_variants[features] = variant

func _surface_texture(path: String) -> Texture2D:
	if not _surface_maps.has(path):
		var source := load(path) as Texture2D
		var image := source.get_image()
		if not image.has_mipmaps():
			if image.get_width() > 1024:
				image.shrink_x2()
			image.generate_mipmaps(path.ends_with("_Normal.png"))
			source = ImageTexture.create_from_image(image)
		_surface_maps[path] = source
	return _surface_maps[path]

func _make_quaternius_mat(tex_prefix: String, tint: Color, roughness: float, tiles_per_meter: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/map/bazaar_surface.gdshader")
	var base_path := Q_VILLAGE + tex_prefix
	var plaster := tex_prefix == "T_Plaster"
	mat.set_shader_parameter("pigment", _surface_texture(base_path + "_BaseColor.png"))
	mat.set_shader_parameter("relief", _surface_texture(base_path + "_Normal.png"))
	mat.set_shader_parameter("finish", _surface_texture(base_path + ("_ORM.png" if plaster else "_Roughness.png")))
	mat.set_shader_parameter("weathering", _surface_texture(Q_VILLAGE + "T_Plaster_BaseColor.png"))
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("tiles_per_meter", tiles_per_meter)
	mat.set_shader_parameter("roughness", roughness)
	mat.set_shader_parameter("timber", tex_prefix == "T_WoodTrim")
	mat.set_shader_parameter("plaster", plaster)
	if tex_prefix == "T_UnevenBrick":
		mat.set_shader_parameter("paving", true)
		mat.set_shader_parameter("lining", _surface_texture(Q_VILLAGE + "T_Brick_BaseColor.png"))
		mat.set_shader_parameter("lining_relief", _surface_texture(Q_VILLAGE + "T_Brick_Normal.png"))
	return mat

func _make_tex_mat(albedo_path: String, tint: Color, roughness: float, metallic: float, uv_scale: Vector3) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = roughness
	mat.metallic = metallic
	mat.uv1_scale = uv_scale
	mat.albedo_texture = _surface_texture(albedo_path)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if albedo_path.contains("awning"):
		mat.normal_enabled = true
		mat.normal_texture = _surface_texture(Q_PROPS + "T_Trim_Cloth_Normal.png")
		mat.normal_scale = 0.24
	return mat

func _make_mat(albedo: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.roughness = roughness
	mat.metallic = metallic
	return mat

func _make_emissive_mat(albedo: Color, emission_color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.roughness = 0.35
	mat.emission_enabled = true
	mat.emission = emission_color
	mat.emission_energy_multiplier = energy
	return mat

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	world_env.name = "MoonlitEnvironment"
	var env := Environment.new()
	var sky := Sky.new()
	sky.sky_material = _materials["sky"]
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("90acd0")
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ssao_enabled = true
	env.ssao_radius = 0.75
	env.ssao_intensity = 2.1
	env.ssao_power = 1.5
	env.ssao_light_affect = 0.58
	env.fog_enabled = true
	env.fog_light_color = Color("547895")
	env.fog_light_energy = 0.90
	env.fog_density = 0.0075
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.62
	env.glow_hdr_threshold = 1.15
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	world_env.environment = env
	var compositor := Compositor.new()
	_painter = Painter.new()
	compositor.compositor_effects = [_painter]
	world_env.compositor = compositor
	add_child(world_env)
	_world_env = world_env

	var moon_light := DirectionalLight3D.new()
	moon_light.name = "Moonlight"
	moon_light.light_color = Color("99ccff")
	moon_light.light_energy = 1.52
	moon_light.shadow_enabled = true
	moon_light.shadow_blur = 1.5
	moon_light.shadow_bias = 0.03
	moon_light.directional_shadow_blend_splits = true
	moon_light.directional_shadow_max_distance = 70.0
	add_child(moon_light)
	_moon_light = moon_light

	var moon_sphere := MeshInstance3D.new()
	moon_sphere.name = "FullMoon"
	var moon_mesh := SphereMesh.new()
	moon_mesh.radius = 5.6
	moon_mesh.height = 11.2
	moon_mesh.material = _materials["moon_disc"]
	moon_sphere.mesh = moon_mesh
	moon_sphere.position = Vector3(-56.0, 62.0, -86.0)
	moon_sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(moon_sphere)
	moon_light.basis = Basis.looking_at(-moon_sphere.position)

func _build_ground_floor_and_perimeter() -> void:
	var group := _make_group("GroundAndPerimeter")
	var half_w := BazaarLayout.HALF_WIDTH
	var half_d := BazaarLayout.HALF_DEPTH
	var ground_y := BazaarLayout.GROUND_Y
	var full_ground := Rect2(-half_w, -half_d, half_w * 2.0, half_d * 2.0)
	var cutouts: Array[Rect2] = [
		Rect2(-2.0, 2.0, 4.0, 4.0),
		Rect2(-2.4, 6.6, 4.8, 4.8),
		Rect2(8.0, 7.5, 6.0, 3.0),
		Rect2(-15.0, 12.5, 5.0, 3.0),
		Rect2(12.5, 18.4, 7.5, 2.0),
		Rect2(-11.6, -14.1, 2.2, 2.2),
		Rect2(-15.8, -10.5, 2.4, 4.5),
	]
	var ground_slabs := _subtract_holes(full_ground, cutouts)
	for slab_idx in ground_slabs.size():
		var rect: Rect2 = ground_slabs[slab_idx]
		var center := Vector3(
			rect.position.x + rect.size.x * 0.5,
			ground_y - FLOOR_SLAB_THICKNESS * 0.5,
			rect.position.y + rect.size.y * 0.5
		)
		var size := Vector3(rect.size.x, FLOOR_SLAB_THICKNESS, rect.size.y)
		_add_static_box(group, "GroundSlab_%d" % slab_idx, center, size, _materials["cobble_plaza"])

	var kitchen_tiles := _subtract_holes(Rect2(-29.8, -23.8, 21.6, 17.6), cutouts)
	for tile_idx in kitchen_tiles.size():
		var tile := kitchen_tiles[tile_idx]
		var center := tile.get_center()
		_add_visual_box(group, "KitchenFloorOverlay_%d" % tile_idx, Vector3(center.x, ground_y + 0.015, center.y), Vector3(tile.size.x, 0.03, tile.size.y), _materials["kitchen_tile"])
	_add_visual_box(group, "BanquetFloorOverlay", Vector3(6.0, ground_y + 0.015, -15.0), Vector3(23.6, 0.03, 17.6), _materials["banquet_floor"])
	var carpet_mesh := PlaneMesh.new()
	carpet_mesh.size = Vector2(20.0, 2.5)
	var carpet_inst := MeshInstance3D.new()
	carpet_inst.name = "BanquetCarpet"
	carpet_inst.mesh = carpet_mesh
	carpet_inst.material_override = _materials["carpet_royal"]
	carpet_inst.position = Vector3(6.0, ground_y + 0.036, -14.5)
	carpet_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(carpet_inst)
	_add_visual_box(group, "ForgeFloorOverlay", Vector3(24.5, ground_y + 0.015, -15.0), Vector3(10.6, 0.03, 17.6), _materials["forge_floor"])

	var wall_thick := 1.2
	var perimeter_h := 8.2
	_add_static_box(group, "PerimeterNorth", Vector3(0.0, perimeter_h * 0.5, -half_d - wall_thick * 0.5), Vector3(half_w * 2.0 + wall_thick * 2.0, perimeter_h, wall_thick), _materials["stone_wall"])
	_add_static_box(group, "PerimeterSouth", Vector3(0.0, perimeter_h * 0.5, half_d + wall_thick * 0.5), Vector3(half_w * 2.0 + wall_thick * 2.0, perimeter_h, wall_thick), _materials["stone_wall"])
	_add_static_box(group, "PerimeterWest", Vector3(-half_w - wall_thick * 0.5, perimeter_h * 0.5, 0.0), Vector3(wall_thick, perimeter_h, half_d * 2.0), _materials["stone_wall"])
	_add_static_box(group, "PerimeterEast", Vector3(half_w + wall_thick * 0.5, perimeter_h * 0.5, 0.0), Vector3(wall_thick, perimeter_h, half_d * 2.0), _materials["stone_wall"])

	var merlon_count_x := 16
	for merlon_idx in merlon_count_x:
		var pos_x := -half_w + 2.0 + float(merlon_idx) * 4.1
		_add_visual_box(group, "MerlonN_%d" % merlon_idx, Vector3(pos_x, perimeter_h + 0.55, -half_d - wall_thick * 0.5), Vector3(1.9, 1.1, wall_thick + 0.2), _materials["stone_trim"])
		_add_visual_box(group, "MerlonS_%d" % merlon_idx, Vector3(pos_x, perimeter_h + 0.55, half_d + wall_thick * 0.5), Vector3(1.9, 1.1, wall_thick + 0.2), _materials["stone_trim"])
	var merlon_count_z := 14
	for merlon_idx in merlon_count_z:
		var pos_z := -half_d + 2.0 + float(merlon_idx) * 4.0
		_add_visual_box(group, "MerlonW_%d" % merlon_idx, Vector3(-half_w - wall_thick * 0.5, perimeter_h + 0.55, pos_z), Vector3(wall_thick + 0.2, 1.1, 1.9), _materials["stone_trim"])
		_add_visual_box(group, "MerlonE_%d" % merlon_idx, Vector3(half_w + wall_thick * 0.5, perimeter_h + 0.55, pos_z), Vector3(wall_thick + 0.2, 1.1, 1.9), _materials["stone_trim"])

	var corner_coords: Array[Vector2] = [
		Vector2(-half_w, -half_d),
		Vector2(half_w, -half_d),
		Vector2(-half_w, half_d),
		Vector2(half_w, half_d),
	]
	for corner_idx in corner_coords.size():
		var corner: Vector2 = corner_coords[corner_idx]
		_add_visual_cylinder(group, "CornerTower_%d" % corner_idx, Vector3(corner.x, 6.2, corner.y), 2.55, 2.85, 12.4, _materials["stone_dark"])
		var spire := _spawn_prop_scene(group, Q_VILLAGE + "Roof_Tower_RoundTiles.gltf", "CornerSpire_%d" % corner_idx, Vector3(corner.x, 12.3, corner.y), Vector3(0.0, float(corner_idx) * 90.0, 0.0), 1.16, 0.0)
		_grade_roof_tiles(spire)

func _build_cellar_and_pen() -> void:
	var group := _make_group("CellarAndPen")
	var cellar_y := BazaarLayout.CELLAR_Y
	var ground_y := BazaarLayout.GROUND_Y
	var wall_h := (ground_y - FLOOR_SLAB_THICKNESS) - cellar_y
	var wall_mid_y := cellar_y + wall_h * 0.5

	_add_static_box(group, "CellarMainFloor", Vector3(-3.0, cellar_y - 0.25, 12.0), Vector3(30.4, 0.5, 20.4), _materials["cellar_floor"])
	_add_static_box(group, "CellarNorthCorridorFloor", Vector3(-12.5, cellar_y - 0.25, -6.5), Vector3(8.4, 0.5, 17.4), _materials["cellar_floor"])

	_add_static_box(group, "CellarWallWest", Vector3(-18.2, wall_mid_y, 12.0), Vector3(0.5, wall_h, 20.6), _materials["cellar_stone"])
	_add_static_box(group, "CellarWallSouth", Vector3(-3.0, wall_mid_y, 22.2), Vector3(30.6, wall_h, 0.5), _materials["cellar_stone"])
	_add_static_box(group, "CellarWallNorthLeft", Vector3(-17.25, wall_mid_y, 1.8), Vector3(1.7, wall_h, 0.5), _materials["cellar_stone"])
	_add_static_box(group, "CellarWallNorthRight", Vector3(1.75, wall_mid_y, 1.8), Vector3(20.9, wall_h, 0.5), _materials["cellar_stone"])

	_add_static_box(group, "CellarWallEastNorth", Vector3(12.2, wall_mid_y, 4.75), Vector3(0.5, wall_h, 5.5), _materials["cellar_stone"])
	_add_static_box(group, "CellarWallEastMid", Vector3(12.2, wall_mid_y, 14.45), Vector3(0.5, wall_h, 7.9), _materials["cellar_stone"])
	_add_static_box(group, "CellarWallEastSouth", Vector3(12.2, wall_mid_y, 21.3), Vector3(0.5, wall_h, 1.8), _materials["cellar_stone"])

	_add_static_box(group, "UnderpassWallWest", Vector3(-16.7, wall_mid_y, -6.5), Vector3(0.5, wall_h, 17.4), _materials["cellar_stone"])
	_add_static_box(group, "UnderpassWallEast", Vector3(-8.3, wall_mid_y, -6.5), Vector3(0.5, wall_h, 17.4), _materials["cellar_stone"])
	_add_static_box(group, "UnderpassWallNorth", Vector3(-12.5, wall_mid_y, -15.2), Vector3(8.8, wall_h, 0.5), _materials["cellar_stone"])

	_add_walkable_stairs(group, "NorthCellarStairs", Vector3(0.0, ground_y, 2.0), Vector3(0.0, cellar_y, 6.0), 3.8, 12, _materials["stone_trim"])
	_add_static_box(group, "NorthStairRailW", Vector3(-2.05, ground_y + 0.45, 4.0), Vector3(0.22, 0.9, 4.1), _materials["stone_dark"])
	_add_static_box(group, "NorthStairRailE", Vector3(2.05, ground_y + 0.45, 4.0), Vector3(0.22, 0.9, 4.1), _materials["stone_dark"])

	_add_walkable_stairs(group, "EastSluiceRamp", Vector3(8.0, cellar_y, 9.0), Vector3(14.0, ground_y, 9.0), 2.8, 12, _materials["stone_trim"])
	_add_static_box(group, "EastSluiceFoundation", Vector3(12.2, cellar_y + 1.075, 9.0), Vector3(0.5, 2.15, 3.0), _materials["cellar_stone"])
	_add_static_box(group, "EastSluiceWallN", Vector3(13.0, cellar_y + 1.75, 7.4), Vector3(2.4, 3.5, 0.35), _materials["cellar_stone"])
	_add_static_box(group, "EastSluiceWallS", Vector3(13.0, cellar_y + 1.75, 10.6), Vector3(2.4, 3.5, 0.35), _materials["cellar_stone"])
	_add_static_box(group, "EastSluiceCurbN", Vector3(11.0, ground_y + 0.4, 7.4), Vector3(6.2, 0.8, 0.24), _materials["stone_dark"])
	_add_static_box(group, "EastSluiceCurbS", Vector3(11.0, ground_y + 0.4, 10.6), Vector3(6.2, 0.8, 0.24), _materials["stone_dark"])

	_add_walkable_stairs(group, "WestWineRackRamp", Vector3(-10.7, cellar_y, 14.0), Vector3(-15.0, ground_y, 14.0), 2.8, 11, _materials["oak_dark"])
	_add_walkable_stairs(group, "SpiceStallLanding", Vector3(-14.5, ground_y, 12.48), Vector3(-14.5, ground_y - 0.80, 13.62), 1.2, 4, _materials["oak_dark"])
	_add_static_box(group, "WestWineCurbN", Vector3(-11.9, ground_y + 0.4, 12.4), Vector3(4.0, 0.8, 0.22), _materials["oak_dark"])
	_add_static_box(group, "WestWineCurbS", Vector3(-12.5, ground_y + 0.4, 15.6), Vector3(5.2, 0.8, 0.22), _materials["oak_dark"])

	var drain_exit := BazaarLayout.BURROW_DRAIN_EXIT
	_add_walkable_stairs(group, "BurrowDrainRamp", Vector3(11.0, cellar_y, drain_exit.z), Vector3(drain_exit.x, ground_y, drain_exit.z), 1.9, 14, _materials["stone_dark"])
	_add_static_box(group, "DrainWallN", Vector3(15.5, cellar_y + 1.75, drain_exit.z - 1.15), Vector3(9.2, 3.5, 0.35), _materials["cellar_stone"])
	_add_static_box(group, "DrainWallS", Vector3(15.5, cellar_y + 1.75, drain_exit.z + 1.15), Vector3(9.2, 3.5, 0.35), _materials["cellar_stone"])
	_add_static_box(group, "DrainCurbN", Vector3(16.25, ground_y + 0.35, drain_exit.z - 1.1), Vector3(7.6, 0.7, 0.22), _materials["stone_trim"])
	_add_static_box(group, "DrainCurbS", Vector3(16.25, ground_y + 0.35, drain_exit.z + 1.1), Vector3(7.6, 0.7, 0.22), _materials["stone_trim"])

	var pen_pos := BazaarLayout.PEN_POS
	var pen_pillar_offsets: Array[Vector2] = [
		Vector2(-3.4, -3.4),
		Vector2(3.4, -3.4),
		Vector2(-3.4, 3.4),
		Vector2(3.4, 3.4),
	]
	for pillar_idx in pen_pillar_offsets.size():
		var offset: Vector2 = pen_pillar_offsets[pillar_idx]
		var p_pos := Vector3(pen_pos.x + offset.x, cellar_y, pen_pos.z + offset.y)
		_add_static_box(group, "PenPillar_%d" % pillar_idx, Vector3(p_pos.x, wall_mid_y, p_pos.z), Vector3(0.65, wall_h, 0.65), _materials["stone_dark"], false)
		var pillar := _spawn_prop_scene(group, Q_VILLAGE + "Corner_ExteriorWide_Brick.gltf", "PenPillarStone_%d" % pillar_idx, p_pos, Vector3(0.0, float(pillar_idx) * 90.0, 0.0), 0.85, 0.0)
		pillar.scale.y = 1.05
		pillar.translate_object_local(Vector3(0.134, 0.0, -0.156))
	var pen_ring_outer := MeshInstance3D.new()
	pen_ring_outer.name = "PenFloorIronRing"
	var pen_iron_torus := TorusMesh.new()
	pen_iron_torus.inner_radius = 1.56
	pen_iron_torus.outer_radius = 1.82
	pen_ring_outer.mesh = pen_iron_torus
	pen_ring_outer.material_override = _materials["iron_dark"]
	pen_ring_outer.position = Vector3(pen_pos.x, cellar_y + 0.04, pen_pos.z)
	pen_ring_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(pen_ring_outer)
	var pen_ring_rune := MeshInstance3D.new()
	pen_ring_rune.name = "PenFloorRune"
	var pen_rune_torus := TorusMesh.new()
	pen_rune_torus.inner_radius = 1.38
	pen_rune_torus.outer_radius = 1.55
	pen_ring_rune.mesh = pen_rune_torus
	pen_ring_rune.material_override = _materials["crimson_glow"]
	pen_ring_rune.position = Vector3(pen_pos.x, cellar_y + 0.03, pen_pos.z)
	pen_ring_rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(pen_ring_rune)

	for rack_idx in 4:
		var rack_z := 5.0 + float(rack_idx) * 4.2
		_add_static_box(group, "WineRack_%d" % rack_idx, Vector3(-17.3, cellar_y + 1.25, rack_z), Vector3(1.1, 2.5, 2.8), _materials["oak_dark"], false)
		_spawn_prop_scene(group, Q_PROPS + "Barrel_Holder.gltf", "WineHolder_%d" % rack_idx, Vector3(-17.0, cellar_y, rack_z), Vector3(0.0, 90.0, 0.0), 1.15, 0.0)
		_spawn_prop_scene(group, Q_PROPS + "Barrel.gltf", "CellarBarrel_%d" % rack_idx, Vector3(-16.2, cellar_y, rack_z + 1.15), Vector3(0.0, float(rack_idx) * 35.0, 0.0), 1.05, 0.0)

func _build_apothecary_and_kitchen() -> void:
	var group := _make_group("ApothecaryAndKitchen")
	var ground_y := BazaarLayout.GROUND_Y
	var mezz_y := APOTHECARY_MEZZANINE_Y
	var cellar_y := BazaarLayout.CELLAR_Y
	var wall_mid := WALL_HEIGHT * 0.5

	_add_static_box(group, "ApothWallWest", Vector3(-30.0, wall_mid, -15.0), Vector3(0.6, WALL_HEIGHT, 18.4), _materials["stone_wall"])
	_add_static_box(group, "ApothWallNorth", Vector3(-19.0, wall_mid, -24.0), Vector3(22.4, WALL_HEIGHT, 0.6), _materials["stone_wall"])

	_add_static_box(group, "ApothSouthWallA", Vector3(-28.75, wall_mid, -6.0), Vector3(2.5, WALL_HEIGHT, 0.6), _materials["stone_wall"])
	_add_static_box(group, "ApothSouthArchTopA", Vector3(-25.5, 5.5, -6.0), Vector3(4.0, 4.6, 0.6), _materials["plaster_wall"])
	_add_static_box(group, "ApothSouthWallB", Vector3(-21.0, wall_mid, -6.0), Vector3(5.0, WALL_HEIGHT, 0.6), _materials["stone_wall"])
	_add_static_box(group, "ApothSouthArchTopB", Vector3(-16.5, 5.5, -6.0), Vector3(4.0, 4.6, 0.6), _materials["plaster_wall"])
	_add_static_box(group, "ApothSouthShutterLow", Vector3(-12.75, mezz_y * 0.5, -6.0), Vector3(4.5, mezz_y, 0.6), _materials["stone_wall"])
	_add_static_box(group, "ApothSouthShutterTop", Vector3(-12.75, 6.9, -6.0), Vector3(4.5, 1.8, 0.6), _materials["plaster_wall"])
	_add_static_box(group, "ApothSouthWallEast", Vector3(-9.25, wall_mid, -6.0), Vector3(2.5, WALL_HEIGHT, 0.6), _materials["stone_wall"])

	_add_static_box(group, "ShutterJumpSill", Vector3(-12.75, mezz_y - 0.08, -5.0), Vector3(4.2, 0.16, 1.6), _materials["oak_warm"])
	_spawn_prop_scene(group, Q_VILLAGE + "Balcony_Cross_Straight.gltf", "ShutterBalconyL", Vector3(-14.6, mezz_y, -5.1), Vector3(0.0, 90.0, 0.0), 0.78, 0.0)
	_spawn_prop_scene(group, Q_VILLAGE + "Balcony_Cross_Straight.gltf", "ShutterBalconyR", Vector3(-10.9, mezz_y, -5.1), Vector3(0.0, -90.0, 0.0), 0.78, 0.0)

	_add_static_box(group, "ApothDividerNorth", Vector3(-18.0, wall_mid, -22.25), Vector3(0.5, WALL_HEIGHT, 3.5), _materials["oak_dark"])
	_add_static_box(group, "ApothDividerArchTop", Vector3(-18.0, 5.4, -19.0), Vector3(0.5, 4.8, 3.0), _materials["oak_dark"])
	_add_static_box(group, "ApothDividerMid", Vector3(-18.0, wall_mid, -15.5), Vector3(0.5, WALL_HEIGHT, 4.0), _materials["oak_dark"])
	_add_static_box(group, "ApothDividerDoorTop", Vector3(-18.0, 5.5, -11.5), Vector3(0.5, 4.6, 4.0), _materials["oak_dark"])
	_add_static_box(group, "ApothDividerSouthLow", Vector3(-18.0, (mezz_y - 0.25) * 0.5, -7.75), Vector3(0.5, mezz_y - 0.25, 3.5), _materials["oak_dark"])
	_add_static_box(group, "ApothDividerSouthTop", Vector3(-18.0, 7.0, -7.75), Vector3(0.5, 1.6, 3.5), _materials["oak_dark"])

	var counter_top := APOTHECARY_COUNTER_TOP_Y
	var clearance := BazaarLayout.CRAWL_CLEARANCE
	var counter_thick := counter_top - clearance
	var counter_mid_y := clearance + counter_thick * 0.5
	_add_static_box(group, "ApothCounterNorthTop", Vector3(-24.0, counter_mid_y, -20.0), Vector3(7.0, counter_thick, 1.1), _materials["oak_warm"])
	_add_static_box(group, "ApothCounterWestTop", Vector3(-26.95, counter_mid_y, -16.725), Vector3(1.1, counter_thick, 5.45), _materials["oak_warm"])
	var counter_legs: Array[Vector3] = [
		Vector3(-27.38, clearance * 0.5, -20.43),
		Vector3(-27.38, clearance * 0.5, -19.57),
		Vector3(-20.62, clearance * 0.5, -20.43),
		Vector3(-20.62, clearance * 0.5, -19.57),
		Vector3(-27.38, clearance * 0.5, -14.12),
		Vector3(-26.52, clearance * 0.5, -14.12),
	]
	for leg_idx in counter_legs.size():
		_add_static_box(group, "ApothCounterLeg_%d" % leg_idx, counter_legs[leg_idx], Vector3(0.16, clearance, 0.16), _materials["oak_dark"])

	_add_static_box(group, "ApothMezzSouth", Vector3(-17.4, mezz_y - 0.125, -7.9), Vector3(15.2, 0.25, 3.4), _materials["oak_plank"])
	_add_static_box(group, "ApothMezzWest", Vector3(-27.3, mezz_y - 0.125, -9.4), Vector3(4.8, 0.25, 6.4), _materials["oak_plank"])
	_add_static_box(group, "ApothMezzRailW", Vector3(-19.2, mezz_y + 0.45, -9.55), Vector3(8.0, 0.9, 0.16), _materials["oak_dark"], false)
	_add_static_box(group, "ApothMezzRailE", Vector3(-12.3, mezz_y + 0.45, -9.55), Vector3(1.8, 0.9, 0.16), _materials["oak_dark"], false)
	for rail_idx in 4:
		_spawn_prop_scene(group, Q_VILLAGE + "Balcony_Cross_Straight.gltf", "ApothMezzBalcony_%d" % rail_idx, Vector3(-22.2 + float(rail_idx) * 2.0, mezz_y, -10.55), Vector3.ZERO, 1.0, 0.0)
	_add_walkable_stairs(group, "ApothMezzStairs", Vector3(-28.6, ground_y, -22.2), Vector3(-28.6, mezz_y, -12.6), 2.1, 16, _materials["oak_warm"])
	_add_walkable_stairs(group, "MezzToDumbwaiterBridge", Vector3(-10.0, mezz_y, -9.2), Vector3(-10.5, BazaarLayout.GALLERY_Y, -10.4), 1.8, 4, _materials["oak_plank"])

	var bridge_y := SPICE_BRIDGE_Y
	_add_static_box(group, "SpiceShelfNorth", Vector3(-14.2, 1.1, -21.6), Vector3(4.8, 2.2, 0.9), _materials["oak_dark"])
	_add_static_box(group, "SpiceShelfSouth", Vector3(-14.2, 1.1, -16.4), Vector3(4.8, 2.2, 0.9), _materials["oak_dark"])
	_add_static_box(group, "SpiceOverheadBridge", Vector3(-14.2, bridge_y - 0.1, -19.0), Vector3(1.5, 0.2, 4.8), _materials["oak_warm"])
	_add_static_box(group, "SpiceBridgeDeckN", Vector3(-14.2, bridge_y - 0.1, -21.6), Vector3(5.0, 0.2, 1.1), _materials["oak_warm"])
	_add_static_box(group, "SpiceBridgeDeckS", Vector3(-14.2, bridge_y - 0.1, -16.4), Vector3(5.0, 0.2, 1.1), _materials["oak_warm"])
	_add_walkable_stairs(group, "SpiceClimbRamp", Vector3(-10.6, ground_y, -16.4), Vector3(-10.6, bridge_y, -20.6), 1.5, 10, _materials["oak_plank"])
	_add_static_box(group, "SpiceClimbLanding", Vector3(-11.2, bridge_y - 0.1, -21.5), Vector3(2.5, 0.2, 1.8), _materials["oak_warm"])
	_add_walkable_stairs(group, "SpiceToMezzRamp", Vector3(-14.2, bridge_y, -15.8), Vector3(-14.2, mezz_y, -9.6), 1.6, 8, _materials["oak_plank"])

	_add_walkable_stairs(group, "KitchenCoalChuteRamp", Vector3(-14.6, ground_y, -10.5), Vector3(-14.6, cellar_y, -5.8), 2.2, 12, _materials["iron_dark"])
	_add_static_box(group, "CoalChuteRimW", Vector3(-15.9, ground_y + 0.4, -8.25), Vector3(0.22, 0.8, 4.7), _materials["iron_dark"])
	_add_static_box(group, "CoalChuteRimE", Vector3(-13.3, ground_y + 0.4, -8.25), Vector3(0.22, 0.8, 4.7), _materials["iron_dark"])
	_add_static_box(group, "ApothRoof", Vector3(-19.0, WALL_HEIGHT + 0.15, -15.0), Vector3(22.4, 0.3, 18.4), _materials["slate_roof"])

func _build_roasting_hearth() -> void:
	var group := _make_group("RoastingHearth")
	var gallery_y := BazaarLayout.GALLERY_Y

	_add_static_box(group, "HearthDividerNorthCap", Vector3(-7.0, 4.75, -23.25), Vector3(2.0, 9.5, 1.5), _materials["stone_dark"])
	_add_static_box(group, "HearthNorthArchTop", Vector3(-7.0, 6.55, -20.5), Vector3(2.0, 5.9, 4.0), _materials["stone_dark"])
	_add_static_box(group, "HearthChimneyCore", Vector3(-7.0, 5.9, -14.5), Vector3(2.0, 7.2, 4.4), _materials["stone_dark"])
	_add_static_box(group, "HearthFireBase", Vector3(-7.0, 0.25, -14.5), Vector3(2.2, 0.5, 4.2), _materials["stone_trim"])
	var embers := _add_visual_box(group, "HearthEmberBed", Vector3(-7.0, 0.56, -14.5), Vector3(1.5, 0.22, 3.2), _materials["ember_glow"])
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_static_box(group, "HearthMantelShelf", Vector3(-7.0, 2.35, -14.5), Vector3(2.5, 0.3, 4.6), _materials["stone_trim"])
	_add_static_box(group, "HearthDividerMidPier", Vector3(-7.0, 4.75, -17.5), Vector3(2.0, 9.5, 1.6), _materials["stone_dark"])
	_add_static_box(group, "HearthDividerSouthPier", Vector3(-7.0, 4.75, -11.9), Vector3(2.0, 9.5, 0.9), _materials["stone_dark"])
	_add_static_box(group, "HearthVaultCounter", Vector3(-7.0, HEARTH_VAULT_HEIGHT * 0.5, -9.5), Vector3(1.6, HEARTH_VAULT_HEIGHT, 3.9), _materials["stone_trim"])
	_add_static_box(group, "HearthSouthArchTop", Vector3(-7.0, 6.85, -9.5), Vector3(2.0, 5.3, 3.9), _materials["stone_dark"])
	_add_static_box(group, "HearthSouthCap", Vector3(-7.0, 4.75, -6.75), Vector3(2.0, 9.5, 1.5), _materials["stone_dark"])
	_add_walkable_stairs(group, "HearthSootLedges", Vector3(-5.4, 0.0, -11.4), Vector3(-5.4, gallery_y, -17.5), 1.3, 12, _materials["stone_trim"])

func _build_banquet_hall() -> void:
	var group := _make_group("BanquetHall")
	var ceil_y := BANQUET_CEILING_Y
	var gallery_y := BazaarLayout.GALLERY_Y
	var clearance := BazaarLayout.CRAWL_CLEARANCE
	var wall_mid := ceil_y * 0.5

	_add_static_box(group, "BanquetNorthWall", Vector3(6.0, wall_mid, -24.0), Vector3(24.4, ceil_y, 0.6), _materials["stone_wall"])
	_add_static_box(group, "BanquetCeiling", Vector3(6.0, ceil_y + 0.15, -15.0), Vector3(24.4, 0.3, 18.4), _materials["oak_dark"])
	for truss_idx in 5:
		var truss_x := -3.0 + float(truss_idx) * 4.5
		_add_visual_box(group, "BanquetTruss_%d" % truss_idx, Vector3(truss_x, ceil_y - 0.35, -15.0), Vector3(0.45, 0.55, 18.0), _materials["oak_dark"])

	_add_static_box(group, "BanquetEastWallNorth", Vector3(18.0, wall_mid, -20.5), Vector3(0.6, ceil_y, 7.0), _materials["stone_wall"])
	_add_static_box(group, "BanquetEastArchTopA", Vector3(18.0, 6.6, -14.0), Vector3(0.6, 5.8, 6.0), _materials["stone_wall"])
	_add_static_box(group, "BanquetEastWallMid", Vector3(18.0, wall_mid, -10.25), Vector3(0.6, ceil_y, 1.5), _materials["stone_wall"])
	_add_static_box(group, "BanquetEastArchTopB", Vector3(18.0, 6.6, -7.75), Vector3(0.6, 5.8, 3.5), _materials["stone_wall"])

	_add_static_box(group, "BanquetSouthArchTopW", Vector3(-4.5, 6.6, -6.0), Vector3(3.0, 5.8, 0.6), _materials["plaster_wall"])
	_add_static_box(group, "BanquetSouthWallW", Vector3(-1.0, wall_mid, -6.0), Vector3(4.0, ceil_y, 0.6), _materials["stone_wall"])
	_add_static_box(group, "BanquetSouthGrandArchTop", Vector3(4.5, 6.9, -6.0), Vector3(7.0, 5.2, 0.6), _materials["plaster_wall"])
	_add_static_box(group, "BanquetSouthButtressArchLow", Vector3(9.0, 1.5, -6.0), Vector3(2.0, 3.0, 0.6), _materials["stone_wall"])
	_add_static_box(group, "BanquetSouthButtressArchTop", Vector3(9.0, 7.9, -6.0), Vector3(2.0, 3.2, 0.6), _materials["plaster_wall"])
	_add_static_box(group, "BanquetSouthWallE", Vector3(11.0, wall_mid, -6.0), Vector3(2.0, ceil_y, 0.6), _materials["stone_wall"])
	_add_static_box(group, "BanquetSouthArchTopE", Vector3(14.5, 6.6, -6.0), Vector3(5.0, 5.8, 0.6), _materials["plaster_wall"])
	_add_static_box(group, "BanquetSouthCornerE", Vector3(17.5, wall_mid, -6.0), Vector3(1.0, ceil_y, 0.6), _materials["stone_wall"])

	var table_z_positions: Array[float] = [-17.5, -11.5]
	var table_thick := FEAST_TABLE_TOP_Y - clearance
	var table_mid_y := clearance + table_thick * 0.5
	for table_idx in table_z_positions.size():
		var table_z: float = table_z_positions[table_idx]
		_add_static_box(group, "FeastTableTop_%d" % table_idx, Vector3(4.5, table_mid_y, table_z), Vector3(14.0, table_thick, 2.2), _materials["oak_warm"])
		var leg_x_list: Array[float] = [-2.2, 4.5, 11.2]
		var leg_z_offsets: Array[float] = [-0.95, 0.95]
		for leg_x in leg_x_list:
			for leg_z_off in leg_z_offsets:
				_add_static_box(group, "TableLeg_%d_%d_%d" % [table_idx, int(leg_x), int(leg_z_off * 10.0)], Vector3(leg_x, clearance * 0.5, table_z + leg_z_off), Vector3(0.18, clearance, 0.18), _materials["oak_dark"])
		var bench_z := table_z - 1.55 if table_idx == 0 else table_z + 1.55
		var bench_centers: Array[float] = [-0.6, 4.5, 9.6]
		for bench_idx in bench_centers.size():
			_add_static_box(group, "FeastBench_%d_%d" % [table_idx, bench_idx], Vector3(bench_centers[bench_idx], 0.25, bench_z), Vector3(2.2, 0.5, 0.6), _materials["oak_plank"], false)
			_spawn_prop_scene(group, Q_PROPS + "Bench.gltf", "FeastBenchProp_%d_%d" % [table_idx, bench_idx], Vector3(bench_centers[bench_idx], 0.0, bench_z), Vector3.ZERO, 1.05, 0.0)
		_add_walkable_stairs(group, "FeastStepW_%d" % table_idx, Vector3(-4.1, 0.0, table_z), Vector3(-2.5, FEAST_TABLE_TOP_Y, table_z), 1.4, 4, _materials["oak_plank"])
		_add_walkable_stairs(group, "FeastStepE_%d" % table_idx, Vector3(13.1, 0.0, table_z), Vector3(11.5, FEAST_TABLE_TOP_Y, table_z), 1.4, 4, _materials["oak_plank"])

	var gallery_rect := Rect2(-6.0, -23.7, 23.7, 6.2)
	var spiral_cutout: Array[Rect2] = [Rect2(-5.5, -23.6, 5.2, 3.4)]
	var gallery_pieces := _subtract_holes(gallery_rect, spiral_cutout)
	for piece_idx in gallery_pieces.size():
		var piece: Rect2 = gallery_pieces[piece_idx]
		var piece_center := Vector3(piece.position.x + piece.size.x * 0.5, gallery_y - 0.125, piece.position.y + piece.size.y * 0.5)
		_add_static_box(group, "NorthGallery_%d" % piece_idx, piece_center, Vector3(piece.size.x, 0.25, piece.size.y), _materials["stone_trim"])
	_add_static_box(group, "GalleryRailA", Vector3(2.0, gallery_y + 0.45, -17.55), Vector3(4.6, 0.9, 0.18), _materials["oak_dark"], false)
	_add_static_box(group, "GalleryRailB", Vector3(14.6, gallery_y + 0.45, -17.55), Vector3(5.8, 0.9, 0.18), _materials["oak_dark"], false)
	_add_static_box(group, "SpiralSafetyRailS", Vector3(-2.9, gallery_y + 0.42, -20.15), Vector3(5.2, 0.84, 0.14), _materials["oak_dark"], false)
	for rail_x in [0.7, 2.7, 12.7, 14.7, 16.7]:
		_spawn_prop_scene(group, Q_VILLAGE + "Balcony_Cross_Straight.gltf", "GalleryBalustrade_%d" % int(rail_x * 10.0), Vector3(rail_x, gallery_y, -18.55), Vector3.ZERO, 1.0, 0.0)
	for spiral_x in [-4.5, -2.5, -0.5]:
		_spawn_prop_scene(group, Q_VILLAGE + "Balcony_Cross_Straight.gltf", "SpiralBalustrade_%d" % int(absf(spiral_x) * 10.0), Vector3(spiral_x, gallery_y, -21.15), Vector3.ZERO, 1.0, 0.0)

	_add_walkable_stairs(group, "BanquetCornerStair", Vector3(-5.3, 0.0, -21.9), Vector3(-0.3, gallery_y, -21.9), 2.4, 14, _materials["stone_trim"])

	var beam_x_list: Array[float] = [-1.0, 5.0, 9.0, 11.2]
	for beam_idx in beam_x_list.size():
		var beam_x: float = beam_x_list[beam_idx]
		var beam_end := -7.8 if beam_x == 9.0 else -5.9
		_add_static_box(group, "ChandelierBeam_%d" % beam_idx, Vector3(beam_x, gallery_y - 0.125, (beam_end - 18.5) * 0.5), Vector3(0.95, 0.25, beam_end + 18.5), _materials["oak_dark"])
	_add_static_box(group, "ChandelierCrossBeam", Vector3(5.1, gallery_y - 0.125, -12.5), Vector3(13.2, 0.25, 0.95), _materials["oak_dark"])

	var chandelier_coords: Array[Vector3] = [
		Vector3(1.0, gallery_y + 1.45, -16.1),
		Vector3(7.0, gallery_y + 1.45, -16.1),
		Vector3(13.0, gallery_y + 1.45, -16.1),
	]
	for chan_idx in chandelier_coords.size():
		var chan_pos: Vector3 = chandelier_coords[chan_idx]
		var chain_length := ceil_y - chan_pos.y
		var chain_mesh := _add_visual_cylinder(group, "ChandelierChain_%d" % chan_idx, chan_pos + Vector3.UP * chain_length * 0.5, 0.045, 0.045, chain_length, _materials["iron_dark"])
		chain_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var chan_node := _spawn_prop_scene(group, Q_PROPS + "Chandelier.gltf", "WroughtChandelier_%d" % chan_idx, chan_pos, Vector3(0.0, float(chan_idx) * 30.0, 0.0), 1.65, 0.0)
		_set_shadows_recursive(chan_node, false)

	_add_pitched_roof(group, "BanquetGableRoof", Vector3(6.0, ceil_y + 0.3, -15.0), 25.4, 19.6, 5.2, true)

func _build_blacksmith() -> void:
	var group := _make_group("Blacksmith")
	var ground_y := BazaarLayout.GROUND_Y
	var loft_y := BazaarLayout.AWNING_Y
	var clearance := BazaarLayout.CRAWL_CLEARANCE
	var wall_mid := WALL_HEIGHT * 0.5

	_add_static_box(group, "ForgeNorthWall", Vector3(24.5, wall_mid, -24.0), Vector3(11.4, WALL_HEIGHT, 0.6), _materials["stone_wall"])
	_add_static_box(group, "ForgeEastWall", Vector3(30.0, wall_mid, -15.0), Vector3(0.6, WALL_HEIGHT, 18.4), _materials["stone_wall"])
	_add_static_box(group, "ForgeSouthWallW", Vector3(19.0, wall_mid, -6.0), Vector3(2.0, WALL_HEIGHT, 0.6), _materials["stone_wall"])
	_add_static_box(group, "ForgeSouthArchTop", Vector3(23.5, 7.1, -6.0), Vector3(7.0, 1.4, 0.6), _materials["stone_wall"])
	_add_static_box(group, "ForgeSouthWallE", Vector3(28.5, wall_mid, -6.0), Vector3(3.0, WALL_HEIGHT, 0.6), _materials["stone_wall"])
	_add_static_box(group, "ForgeRoof", Vector3(24.5, WALL_HEIGHT + 0.15, -15.0), Vector3(11.6, 0.3, 18.4), _materials["slate_roof"])

	_add_static_box(group, "ForgeHearthBase", Vector3(28.3, 0.6, -13.0), Vector3(2.4, 1.2, 3.6), _materials["stone_dark"])
	var forge_coals := _add_visual_box(group, "ForgeMoltenCoals", Vector3(28.1, 1.26, -13.0), Vector3(1.5, 0.2, 2.6), _materials["ember_glow"])
	forge_coals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_static_box(group, "ForgeHood", Vector3(28.4, 4.5, -13.0), Vector3(2.2, 4.4, 3.4), _materials["stone_dark"])
	_add_visual_box(group, "ForgeHoodTrim", Vector3(28.4, 2.32, -13.0), Vector3(2.45, 0.24, 3.65), _materials["iron_dark"])
	_add_static_box(group, "ForgeAnvilCollider", Vector3(25.6, 0.55, -13.2), Vector3(0.95, 1.1, 0.85), _materials["iron_dark"], false)
	_spawn_prop_scene(group, Q_PROPS + "Anvil_Log.gltf", "ForgeAnvilProp", Vector3(25.6, ground_y, -13.2), Vector3(0.0, -32.0, 0.0), 1.12, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Whetstone.gltf", "ForgeWhetstone", Vector3(26.8, ground_y, -15.2), Vector3(0.0, 20.0, 0.0), 1.05, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "WeaponStand.gltf", "ForgeWeaponStand", Vector3(29.0, ground_y, -17.8), Vector3(0.0, -90.0, 0.0), 1.12, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Workbench_Drawers.gltf", "ForgeBench", Vector3(26.8, ground_y, -8.5), Vector3(0.0, 0.0, 0.0), 1.05, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Bucket_Metal.gltf", "ForgeQuenchBucket", Vector3(26.5, ground_y, -11.6), Vector3.ZERO, 1.15, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Crate_Metal.gltf", "ForgeMetalCrate", Vector3(28.5, ground_y, -16.2), Vector3(0.0, 14.0, 0.0), 1.0, 0.0)

	_add_static_box(group, "BellowsUpperBody", Vector3(21.9, clearance + 0.66, -17.0), Vector3(3.6, 1.32, 2.8), _materials["oak_dark"])
	var bellows_legs: Array[Vector3] = [
		Vector3(20.25, clearance * 0.5, -18.25),
		Vector3(23.55, clearance * 0.5, -18.25),
		Vector3(20.25, clearance * 0.5, -15.75),
		Vector3(23.55, clearance * 0.5, -15.75),
	]
	for leg_idx in bellows_legs.size():
		_add_static_box(group, "BellowsLeg_%d" % leg_idx, bellows_legs[leg_idx], Vector3(0.24, clearance, 0.24), _materials["iron_dark"])

	_add_static_box(group, "ForgeLoftDeck", Vector3(25.5, loft_y - 0.125, -19.0), Vector3(8.2, 0.25, 9.0), _materials["oak_plank"])
	_add_static_box(group, "ForgeLoftSupportA", Vector3(21.6, loft_y * 0.5, -14.7), Vector3(0.32, loft_y, 0.32), _materials["iron_dark"])
	_add_static_box(group, "ForgeLoftSupportB", Vector3(25.5, loft_y * 0.5, -14.7), Vector3(0.32, loft_y, 0.32), _materials["iron_dark"])
	_add_static_box(group, "ForgeLoftRailS", Vector3(26.7, loft_y + 0.45, -14.6), Vector3(5.6, 0.9, 0.16), _materials["iron_dark"], false)
	for rail_x in [24.8, 26.8, 28.6]:
		_spawn_prop_scene(group, Q_VILLAGE + "Balcony_Cross_Straight.gltf", "ForgeLoftBalcony_%d" % int(rail_x * 10.0), Vector3(rail_x, loft_y, -15.6), Vector3.ZERO, 0.95, 0.0)

	_add_walkable_stairs(group, "ForgeLoftStairs", Vector3(19.5, ground_y, -8.3), Vector3(19.5, loft_y, -14.3), 1.9, 13, _materials["oak_warm"])
	_add_static_box(group, "ForgeLoftLanding", Vector3(20.6, loft_y - 0.125, -15.8), Vector3(4.0, 0.25, 3.0), _materials["oak_plank"])
	_add_walkable_stairs(group, "ForgeToBattlementBridge", Vector3(22.2, loft_y, -14.5), Vector3(21.0, BazaarLayout.BATTLEMENT_Y, -4.0), 2.0, 10, _materials["oak_plank"])

func _build_plaza_and_clocktower() -> void:
	var group := _make_group("PlazaAndClocktower")
	var ground_y := BazaarLayout.GROUND_Y
	var buttress_y := BUTTRESS_Y

	_add_static_box(group, "ButtressWalkway", Vector3(9.0, buttress_y - 0.15, 0.0), Vector3(2.4, 0.3, 12.2), _materials["stone_trim"])
	var buttress_piers_z: Array[float] = [-5.4, -0.4, 5.4]
	for pier_idx in buttress_piers_z.size():
		var pier_z: float = buttress_piers_z[pier_idx]
		_add_static_box(group, "ButtressPier_%d" % pier_idx, Vector3(9.0, (buttress_y - 0.3) * 0.5, pier_z), Vector3(1.1, buttress_y - 0.3, 0.85), _materials["stone_dark"])
		_spawn_prop_scene(group, Q_VILLAGE + "Corner_ExteriorWide_Brick.gltf", "ButtressQuoin_%d" % pier_idx, Vector3(8.55, 0.0, pier_z), Vector3.ZERO, 1.04, 0.0)
	_add_walkable_stairs(group, "ButtressRampEast", Vector3(14.3, ground_y, -4.5), Vector3(10.2, buttress_y, -4.5), 2.0, 12, _materials["stone_trim"])
	_add_walkable_stairs(group, "ButtressRampSouthWest", Vector3(3.35, ground_y, 4.8), Vector3(7.8, buttress_y, 4.8), 1.9, 11, _materials["stone_trim"])
	_add_walkable_stairs(group, "ButtressToBanquetLink", Vector3(9.0, buttress_y, -5.8), Vector3(9.0, BazaarLayout.GALLERY_Y, -7.8), 1.6, 4, _materials["oak_warm"])

	var well_top := BazaarLayout.PEN_WELL_TOP
	var tower_offsets: Array[Vector2] = [
		Vector2(-3.1, -3.1),
		Vector2(3.1, -3.1),
		Vector2(-3.1, 3.1),
		Vector2(3.1, 3.1),
	]
	for leg_idx in tower_offsets.size():
		var offset: Vector2 = tower_offsets[leg_idx]
		var leg_x := well_top.x + offset.x
		var leg_z := well_top.z + offset.y
		_add_static_box(group, "ClocktowerPier_%d" % leg_idx, Vector3(leg_x, 5.6, leg_z), Vector3(0.95, 11.2, 0.95), _materials["stone_dark"])
		for tier_idx in 3:
			_spawn_prop_scene(group, Q_VILLAGE + "Corner_ExteriorWide_Brick.gltf", "ClockQuoin_%d_%d" % [leg_idx, tier_idx], Vector3(leg_x, float(tier_idx) * 3.05, leg_z), Vector3(0.0, float(leg_idx) * 90.0, 0.0), 1.28, 0.0)

	_add_static_box(group, "ClocktowerBelfry", Vector3(well_top.x, 8.8, well_top.z), Vector3(6.6, 3.8, 6.6), _materials["plaster_wall"])
	_add_visual_box(group, "ClocktowerCorniceLow", Vector3(well_top.x, 6.92, well_top.z), Vector3(7.35, 0.42, 7.35), _materials["oak_dark"])
	_add_visual_box(group, "ClocktowerCorniceTop", Vector3(well_top.x, 10.75, well_top.z), Vector3(7.55, 0.46, 7.55), _materials["oak_dark"])
	var tower_spire := _spawn_prop_scene(group, Q_VILLAGE + "Roof_Tower_RoundTiles.gltf", "ClocktowerTiledSpire", Vector3(well_top.x, 10.75, well_top.z), Vector3.ZERO, 1.56, 0.0)
	_grade_roof_tiles(tower_spire)

	for arch_spec in [
		{"pos": Vector3(well_top.x, 3.85, well_top.z - 3.15), "rot": 0.0},
		{"pos": Vector3(well_top.x, 3.85, well_top.z + 3.15), "rot": 180.0},
		{"pos": Vector3(well_top.x - 3.15, 3.85, well_top.z), "rot": 90.0},
		{"pos": Vector3(well_top.x + 3.15, 3.85, well_top.z), "rot": -90.0},
	]:
		var arch_node := _spawn_prop_scene(group, Q_VILLAGE + "Wall_Arch.gltf", "ClockArch_%d" % int(absf(arch_spec["rot"])), arch_spec["pos"], Vector3(0.0, arch_spec["rot"], 0.0), 1.0, 0.0)
		if arch_node != null:
			arch_node.scale = Vector3(2.8, 1.05, 1.8)

	var clock_faces: Array[Dictionary] = [
		{"pos": Vector3(well_top.x, 8.95, well_top.z - 3.38), "rot": 180.0},
		{"pos": Vector3(well_top.x, 8.95, well_top.z + 3.38), "rot": 0.0},
		{"pos": Vector3(well_top.x - 3.38, 8.95, well_top.z), "rot": -90.0},
		{"pos": Vector3(well_top.x + 3.38, 8.95, well_top.z), "rot": 90.0},
	]
	for face_idx in clock_faces.size():
		var fspec: Dictionary = clock_faces[face_idx]
		var dial_node := _spawn_prop_scene(group, Q_CUSTOM + "clock_face_ornate.glb", "OrnateClockDial_%d" % face_idx, fspec["pos"], Vector3(0.0, fspec["rot"], 0.0), 1.04, 0.0)
		_set_shadows_recursive(dial_node, false)

	var brazier_corners: Array[Vector2] = [
		Vector2(-3.65, -3.65),
		Vector2(3.65, -3.65),
		Vector2(-3.65, 3.65),
		Vector2(3.65, 3.65),
	]
	for braz_idx in brazier_corners.size():
		var braz_off: Vector2 = brazier_corners[braz_idx]
		var braz_pos := Vector3(well_top.x + braz_off.x, ground_y, well_top.z + braz_off.y)
		_add_visual_cylinder(group, "ClockBrazierPed_%d" % braz_idx, braz_pos + Vector3(0.0, 0.34, 0.0), 0.34, 0.42, 0.68, _materials["stone_trim"])
		_spawn_prop_scene(group, Q_PROPS + "Cauldron.gltf", "ClockBrazierBowl_%d" % braz_idx, braz_pos + Vector3(0.0, 0.65, 0.0), Vector3(0.0, float(braz_idx) * 90.0, 0.0), 0.72, 0.0)
		var braz_fire := _add_visual_cylinder(group, "ClockBrazierFire_%d" % braz_idx, braz_pos + Vector3(0.0, 1.24, 0.0), 0.14, 0.30, 0.24, _materials["ember_glow"])
		braz_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var glow_n := _add_visual_box(group, "WellFountainGlowN", Vector3(well_top.x, ground_y + 0.04, well_top.z - 2.28), Vector3(4.5, 0.06, 0.18), _materials["fountain_water"])
	var glow_s := _add_visual_box(group, "WellFountainGlowS", Vector3(well_top.x, ground_y + 0.04, well_top.z + 2.28), Vector3(4.5, 0.06, 0.18), _materials["fountain_water"])
	var glow_w := _add_visual_box(group, "WellFountainGlowW", Vector3(well_top.x - 2.28, ground_y + 0.04, well_top.z), Vector3(0.18, 0.06, 4.5), _materials["fountain_water"])
	var glow_e := _add_visual_box(group, "WellFountainGlowE", Vector3(well_top.x + 2.28, ground_y + 0.04, well_top.z), Vector3(0.18, 0.06, 4.5), _materials["fountain_water"])
	glow_n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow_s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow_w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_add_static_box(group, "WellGrateRimN", Vector3(well_top.x, ground_y - 0.05, well_top.z - 1.9), Vector3(4.8, 0.1, 1.0), _materials["iron_dark"], false)
	_add_static_box(group, "WellGrateRimS", Vector3(well_top.x, ground_y - 0.05, well_top.z + 1.9), Vector3(4.8, 0.1, 1.0), _materials["iron_dark"], false)
	_add_static_box(group, "WellGrateRimW", Vector3(well_top.x - 1.9, ground_y - 0.05, well_top.z), Vector3(1.0, 0.1, 2.8), _materials["iron_dark"], false)
	_add_static_box(group, "WellGrateRimE", Vector3(well_top.x + 1.9, ground_y - 0.05, well_top.z), Vector3(1.0, 0.1, 2.8), _materials["iron_dark"], false)

	for bar_idx in 13:
		var bar_offset := -2.2 + float(bar_idx) * 0.365
		_add_visual_box(group, "WellGrateBarN_%d" % bar_idx, Vector3(well_top.x + bar_offset, ground_y - 0.03, well_top.z - 1.9), Vector3(0.06, 0.08, 1.0), _materials["iron_dark"])
		_add_visual_box(group, "WellGrateBarS_%d" % bar_idx, Vector3(well_top.x + bar_offset, ground_y - 0.03, well_top.z + 1.9), Vector3(0.06, 0.08, 1.0), _materials["iron_dark"])
	for bar_idx in 8:
		var bar_offset := -1.25 + float(bar_idx) * 0.355
		_add_visual_box(group, "WellGrateBarW_%d" % bar_idx, Vector3(well_top.x - 1.9, ground_y - 0.03, well_top.z + bar_offset), Vector3(1.0, 0.08, 0.06), _materials["iron_dark"])
		_add_visual_box(group, "WellGrateBarE_%d" % bar_idx, Vector3(well_top.x + 1.9, ground_y - 0.03, well_top.z + bar_offset), Vector3(1.0, 0.08, 0.06), _materials["iron_dark"])

	_add_static_box(group, "WellCurbN", Vector3(well_top.x, ground_y + 0.32, well_top.z - 2.48), Vector3(5.2, 0.64, 0.24), _materials["stone_trim"])
	_add_static_box(group, "WellCurbS", Vector3(well_top.x, ground_y + 0.32, well_top.z + 2.48), Vector3(5.2, 0.64, 0.24), _materials["stone_trim"])
	_add_static_box(group, "WellCurbW", Vector3(well_top.x - 2.48, ground_y + 0.32, well_top.z), Vector3(0.24, 0.64, 4.7), _materials["stone_trim"])
	_add_static_box(group, "WellCurbE", Vector3(well_top.x + 2.48, ground_y + 0.32, well_top.z), Vector3(0.24, 0.64, 4.7), _materials["stone_trim"])

	_add_static_box(group, "WestSpiceBorderWall", Vector3(-28.4, 1.3, 6.5), Vector3(0.8, 2.6, 14.5), _materials["stone_wall"])
	_add_static_box(group, "WestSpiceCrateA", Vector3(-27.2, 0.45, 0.0), Vector3(1.2, 0.9, 1.2), _materials["oak_warm"], false)
	_spawn_prop_scene(group, Q_PROPS + "Crate_Wooden.gltf", "WestSpiceCratePropA", Vector3(-27.2, 0.0, 0.0), Vector3(0.0, 12.0, 0.0), 1.05, 0.0)
	_add_static_box(group, "WestSpiceCrateB", Vector3(-27.2, 0.45, 13.5), Vector3(1.2, 0.9, 1.2), _materials["oak_warm"], false)
	_spawn_prop_scene(group, Q_PROPS + "Crate_Wooden.gltf", "WestSpiceCratePropB", Vector3(-27.2, 0.0, 13.5), Vector3(0.0, -18.0, 0.0), 1.05, 0.0)

func _build_east_battlements_and_burrow() -> void:
	var group := _make_group("EastBattlementsAndBurrow")
	var deck_y := BazaarLayout.BATTLEMENT_Y
	var ground_y := BazaarLayout.GROUND_Y

	var full_deck := Rect2(18.0, -4.0, 6.0, 24.0)
	var murder_holes: Array[Rect2] = [
		Rect2(20.4, 0.4, 1.2, 1.2),
		Rect2(22.8, 10.4, 1.2, 1.2),
		Rect2(20.4, 16.4, 1.2, 1.2),
	]
	var deck_slabs := _subtract_holes(full_deck, murder_holes)
	for slab_idx in deck_slabs.size():
		var rect: Rect2 = deck_slabs[slab_idx]
		var center := Vector3(rect.position.x + rect.size.x * 0.5, deck_y - 0.2, rect.position.y + rect.size.y * 0.5)
		_add_static_box(group, "BattlementDeck_%d" % slab_idx, center, Vector3(rect.size.x, 0.4, rect.size.y), _materials["stone_trim"])

	for hole_idx in murder_holes.size():
		var hole: Rect2 = murder_holes[hole_idx]
		var center_x := hole.position.x + hole.size.x * 0.5
		var center_z := hole.position.y + hole.size.y * 0.5
		_add_visual_box(group, "MurderHoleRimN_%d" % hole_idx, Vector3(center_x, deck_y + 0.04, hole.position.y - 0.06), Vector3(1.36, 0.08, 0.12), _materials["iron_dark"])
		_add_visual_box(group, "MurderHoleRimS_%d" % hole_idx, Vector3(center_x, deck_y + 0.04, hole.position.y + hole.size.y + 0.06), Vector3(1.36, 0.08, 0.12), _materials["iron_dark"])

	var pier_z_list: Array[float] = [-3.5, 2.5, 8.5, 14.5, 17.6]
	for pier_idx in pier_z_list.size():
		var pier_z: float = pier_z_list[pier_idx]
		_add_static_box(group, "BattlementPierW_%d" % pier_idx, Vector3(18.4, (deck_y - 0.4) * 0.5, pier_z), Vector3(0.8, deck_y - 0.4, 0.9), _materials["stone_dark"])
		var east_z := 16.55 if pier_idx == pier_z_list.size() - 1 else pier_z
		_add_static_box(group, "BattlementPierE_%d" % pier_idx, Vector3(23.6, (deck_y - 0.4) * 0.5, east_z), Vector3(0.8, deck_y - 0.4, 0.9), _materials["stone_dark"])

	_add_static_box(group, "BattlementParapetEA", Vector3(23.85, deck_y + 0.55, 1.2), Vector3(0.32, 1.1, 10.4), _materials["stone_wall"])
	_add_static_box(group, "BattlementParapetEB", Vector3(23.85, deck_y + 0.55, 15.8), Vector3(0.32, 1.1, 8.4), _materials["stone_wall"])
	_add_static_box(group, "BattlementParapetWA", Vector3(18.15, deck_y + 0.55, -1.8), Vector3(0.32, 1.1, 4.4), _materials["stone_wall"])
	_add_static_box(group, "BattlementParapetWB", Vector3(18.15, deck_y + 0.55, 11.6), Vector3(0.32, 1.1, 16.8), _materials["stone_wall"])

	_add_walkable_stairs(group, "BattlementNorthStairs", Vector3(16.6, ground_y, -5.5), Vector3(16.6, deck_y, 1.3), 2.1, 14, _materials["stone_trim"])
	_add_static_box(group, "BattlementNorthStairGuard", Vector3(17.78, deck_y * 0.5 + 0.4, -2.0), Vector3(0.22, deck_y + 0.8, 6.6), _materials["stone_dark"])
	_add_static_box(group, "BattlementNorthLanding", Vector3(17.1, deck_y - 0.2, 2.2), Vector3(2.4, 0.4, 1.8), _materials["stone_trim"])
	_add_walkable_stairs(group, "BattlementSouthStairs", Vector3(22.0, ground_y, 26.8), Vector3(22.0, deck_y, 20.0), 2.2, 14, _materials["stone_trim"])

	_build_burrow_arch(group, BazaarLayout.BURROW_POS)

func _build_burrow_arch(parent: Node3D, burrow_pos: Vector3) -> void:
	var root_group := Node3D.new()
	root_group.name = "EscapeBurrow"
	root_group.position = burrow_pos
	var approach := BazaarLayout.BURROW_DRAIN_EXIT - burrow_pos
	root_group.rotation.y = atan2(approach.x, approach.z)
	parent.add_child(root_group)

	_add_visual_cylinder(root_group, "BurrowMound", Vector3(0.0, 0.02, 0.0), 3.1, 3.5, 0.04, _materials["moss_green"])
	_add_static_box(root_group, "BurrowRootPillarL", Vector3(-1.55, 1.65, 0.0), Vector3(0.65, 3.3, 1.0), _materials["root_bark"], false)
	_add_static_box(root_group, "BurrowRootPillarR", Vector3(1.55, 1.65, 0.0), Vector3(0.65, 3.3, 1.0), _materials["root_bark"], false)
	_add_static_box(root_group, "BurrowRootCrown", Vector3(0.0, 3.45, 0.0), Vector3(3.8, 0.75, 1.0), _materials["root_bark"], false)
	_gatehouse = Gatehouse.new()
	_gatehouse.name = "SunDoorGatehouse"
	_gatehouse.position = Vector3(0.0, 0.0, -0.18)
	_gatehouse.scale = Vector3.ONE * 1.06
	root_group.add_child(_gatehouse)
	_gatehouse.setup(0)
	var twist_l := _spawn_prop_scene(root_group, Q_NATURE + "TwistedTree_1.gltf", "BurrowRootTreeL", Vector3(-2.65, 0.0, -0.35), Vector3(0.0, 42.0, -8.0), 0.32, 0.0)
	_tint_nature_foliage(twist_l, Color(0.10, 0.34, 0.24))
	var twist_r := _spawn_prop_scene(root_group, Q_NATURE + "TwistedTree_2.gltf", "BurrowRootTreeR", Vector3(2.65, 0.0, -0.35), Vector3(0.0, -140.0, 8.0), 0.30, 0.0)
	_tint_nature_foliage(twist_r, Color(0.10, 0.34, 0.24))
	_spawn_prop_scene(root_group, Q_NATURE + "Rock_Medium_1.gltf", "BurrowRockL", Vector3(-2.35, 0.0, 0.55), Vector3(0.0, 35.0, 0.0), 0.68, -0.15)
	_spawn_prop_scene(root_group, Q_NATURE + "Rock_Medium_2.gltf", "BurrowRockR", Vector3(4.15, 0.0, -0.15), Vector3(0.0, 145.0, 0.0), 0.64, -0.15)
	_spawn_prop_scene(root_group, Q_NATURE + "Fern_1.gltf", "BurrowFernL", Vector3(-1.95, 0.0, 1.25), Vector3(0.0, 20.0, 0.0), 1.35, 0.0)
	_spawn_prop_scene(root_group, Q_NATURE + "Fern_1.gltf", "BurrowFernR", Vector3(3.45, 0.0, 1.35), Vector3(0.0, -35.0, 0.0), 1.25, 0.0)
	_spawn_prop_scene(root_group, Q_NATURE + "Mushroom_Common.gltf", "BurrowShroomL", Vector3(-1.45, 0.0, 1.45), Vector3(0.0, 15.0, 0.0), 0.95, 0.0)

	var rune_mat := _make_emissive_mat(Color(0.18, 0.96, 0.48), Color(0.14, 0.98, 0.46), 1.4)
	var rune_l := _add_visual_box(root_group, "BurrowRuneL", Vector3(-1.12, 1.48, 0.14), Vector3(0.08, 2.05, 0.16), rune_mat)
	rune_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rune_r := _add_visual_box(root_group, "BurrowRuneR", Vector3(1.12, 1.48, 0.14), Vector3(0.08, 2.05, 0.16), rune_mat)
	rune_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rune_top := _add_visual_box(root_group, "BurrowRuneTop", Vector3(0.0, 2.55, 0.14), Vector3(2.28, 0.12, 0.16), rune_mat)
	rune_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var portal_mat := StandardMaterial3D.new()
	portal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	portal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	portal_mat.albedo_color = Color(0.08, 0.32, 0.18, 0.72)
	portal_mat.emission_enabled = true
	portal_mat.emission = Color(0.15, 0.98, 0.5)
	portal_mat.emission_energy_multiplier = 0.7
	var portal_disc := _add_visual_cylinder(root_group, "BurrowPortalDisc", Vector3(0.0, 1.32, -0.02), 1.04, 1.04, 0.06, portal_mat)
	portal_disc.rotation_order = EULER_ORDER_XYZ
	portal_disc.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	portal_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var beam_mat := StandardMaterial3D.new()
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.albedo_color = Color(0.24, 1.0, 0.56, 0.52)
	beam_mat.emission_enabled = true
	beam_mat.emission = Color(0.18, 1.0, 0.52)
	beam_mat.emission_energy_multiplier = 3.2
	var beam := _add_visual_cylinder(root_group, "BurrowSkyBeam", Vector3(0.0, 27.8, 0.0), 1.05, 0.64, 48.4, beam_mat)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var outer_beam_mat := StandardMaterial3D.new()
	outer_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	outer_beam_mat.albedo_color = Color(0.14, 0.96, 0.48, 0.18)
	var beam_outer := _add_visual_cylinder(root_group, "BurrowSkyBeamOuter", Vector3(0.0, 27.8, 0.0), 2.2, 1.24, 48.4, outer_beam_mat)
	beam_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ground_ring := _add_visual_cylinder(root_group, "BurrowGroundRing", Vector3(0.0, 0.07, 0.0), 2.6, 2.6, 0.04, beam_mat)
	ground_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for step_index in 3:
		_add_visual_box(root_group, "BurrowSill_%d" % step_index, Vector3((step_index - 1) * 0.76, 0.048, 2.5), Vector3(0.75, 0.096, 0.52), _materials["stone_trim"])

	var burrow_light := _add_omni_light(root_group, "BurrowEmeraldLight", Vector3(0.0, 2.2, 0.6), Color(0.18, 0.98, 0.5), 2.8, 15.0, false)
	_burrow_visual = {
		"open": false,
		"beam": beam,
		"beam_outer": beam_outer,
		"ground_ring": ground_ring,
		"portal_disc": portal_disc,
		"rune_mat": rune_mat,
		"portal_mat": portal_mat,
		"light": burrow_light,
	}

func _build_awnings() -> void:
	var group := _make_group("AwningPosts")
	for awning_data in BazaarLayout.AWNINGS:
		var awning_id: String = awning_data["id"]
		var awning_pos: Vector3 = awning_data["pos"]
		var awning_size: Vector3 = awning_data["size"]
		var holder := Node3D.new()
		holder.name = awning_id
		group.add_child(holder)

		var half_x := awning_size.x * 0.5 - 0.16
		var half_z := awning_size.z * 0.5 - 0.16
		var front_left_x := 2.05 - awning_pos.x if awning_id == "awning_east" else -half_x
		var post_h := awning_pos.y - awning_size.y * 0.5
		var post_coords: Array[Vector2] = [
			Vector2(-half_x, -half_z),
			Vector2(half_x, -half_z),
			Vector2(front_left_x, half_z),
			Vector2(half_x, half_z),
		]
		for post_idx in post_coords.size():
			var post_off: Vector2 = post_coords[post_idx]
			_add_static_box(holder, "Post_%d" % post_idx, Vector3(awning_pos.x + post_off.x, post_h * 0.5, awning_pos.z + post_off.y), Vector3(0.20, post_h, 0.20), _materials["oak_dark"])
			var track_x := signf(post_off.x) * (awning_size.x * 0.5 + 0.09)
			var arm_width := absf(track_x - post_off.x) + 0.16
			_add_visual_box(holder, "Bracket_%d" % post_idx, awning_pos + Vector3((post_off.x + track_x) * 0.5, -0.18, post_off.y), Vector3(arm_width, 0.11, 0.20), _materials["iron_dark"])
			_add_visual_box(holder, "Socket_%d" % post_idx, awning_pos + Vector3(track_x, -0.065, post_off.y), Vector3(0.12, 0.13, 0.18), _materials["iron_dark"])
			if post_off.y < 0.0:
				_add_visual_box(holder, "RollerGuide_%d" % post_idx, awning_pos + Vector3(track_x, 0.045, 0.0), Vector3(0.095, 0.10, awning_size.z + 0.2), _materials["oak_dark"])
		var lantern_pos := Vector3(awning_pos.x + front_left_x, post_h - 0.85, awning_pos.z + half_z)
		_spawn_prop_scene(holder, Q_PROPS + "Lantern_Wall.gltf", "AwningLantern", lantern_pos, Vector3.ZERO, 0.72, 0.0)
		var lantern_bulb := _add_visual_cylinder(holder, "CanopyLanternGlow", lantern_pos + Vector3(0.0, 0.235, 0.582), 0.068, 0.063, 0.2, _materials["lantern_glow"])
		lantern_bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_hay_carts() -> void:
	var group := _make_group("HayCarts")
	for cart_data in BazaarLayout.HAY_CARTS:
		var cart_id: String = cart_data["id"]
		var cart_pos: Vector3 = cart_data["pos"]
		var cart_size: Vector3 = cart_data["size"]
		var holder := Node3D.new()
		holder.name = cart_id
		group.add_child(holder)
		var base_y := cart_pos.y - cart_size.y * 0.5
		if cart_id == "hay_pen_well":
			var pad := _spawn_prop_scene(holder, Q_CUSTOM + "hay_landing_pad.glb", "SculptedHayPad", Vector3(cart_pos.x, base_y, cart_pos.z + 0.55), Vector3.ZERO, 1.0, 0.0)
			pad.scale.y = 0.14
		else:
			_add_static_box(holder, "CartBedCollider", cart_pos, Vector3(cart_size.x, cart_size.y, 1.6), _materials["oak_dark"], false)
			_spawn_prop_scene(holder, Q_CUSTOM + "hay_wagon.glb", "SculptedHayWagon", Vector3(cart_pos.x, base_y, cart_pos.z), Vector3(0.0, 90.0, 0.0), 0.88, 0.0)

func _build_dumbwaiter_shaft() -> void:
	var group := _make_group("DumbwaiterLanding")
	var shaft_pos := BazaarLayout.DUMBWAITER_POS
	var upper_y: float = BazaarLayout.DUMBWAITER_FLOORS[2]
	_add_static_box(group, "DumbwaiterTopLanding", Vector3(shaft_pos.x, upper_y - 0.125, shaft_pos.z + 1.8), Vector3(2.6, 0.25, 1.6), _materials["oak_plank"])
	_add_static_box(group, "DumbwaiterGuardN", Vector3(shaft_pos.x, 0.45, shaft_pos.z - 1.18), Vector3(2.3, 0.9, 0.14), _materials["oak_dark"])
	_add_static_box(group, "DumbwaiterGuardW", Vector3(shaft_pos.x - 1.18, 0.45, shaft_pos.z), Vector3(0.14, 0.9, 2.3), _materials["oak_dark"])
	_add_static_box(group, "DumbwaiterGuardE", Vector3(shaft_pos.x + 1.18, 0.45, shaft_pos.z), Vector3(0.14, 0.9, 2.3), _materials["oak_dark"])

func _build_breakable_anchors() -> void:
	var group := _make_group("BreakableAnchors")
	for brk_data in BazaarLayout.BREAKABLES:
		var brk_id: String = brk_data["id"]
		var brk_pos: Vector3 = brk_data["pos"]
		var brk_size: Vector3 = brk_data["size"]
		var floor_y := brk_pos.y - brk_size.y * 0.5
		if brk_id.begins_with("brk_banquet") or brk_id == "brk_siege_ladder":
			continue
		_add_visual_box(group, "%s_AnchorPlate" % brk_id, Vector3(brk_pos.x, floor_y + 0.015, brk_pos.z), Vector3(brk_size.x + 0.12, 0.03, brk_size.z + 0.12), _materials["oak_dark"])

func _build_cask_anchors() -> void:
	var group := _make_group("CaskAnchors")
	for cask_data in BazaarLayout.CASK_BARRICADES:
		var cask_id: String = cask_data["id"]
		var cask_pos: Vector3 = cask_data["pos"]
		var cask_size: Vector3 = cask_data["size"]
		_add_visual_box(group, "%s_Cradle" % cask_id, Vector3(cask_pos.x, BazaarLayout.CELLAR_Y + 0.025, cask_pos.z), Vector3(cask_size.x + 0.2, 0.05, cask_size.z + 0.2), _materials["oak_dark"])

func _build_npc_alcoves() -> void:
	var group := _make_group("SideNpcAlcoves")
	var mouse_pos: Vector3 = BazaarLayout.SIDE_NPCS["mouse_king"]["pos"]
	_add_visual_cylinder(group, "MouseKingRug", mouse_pos + Vector3(0.0, 0.02, 0.0), 0.92, 0.96, 0.04, _materials["carpet_royal"])

	var owl_pos: Vector3 = BazaarLayout.SIDE_NPCS["owl"]["pos"]
	_add_static_box(group, "OwlStonePerch", owl_pos + Vector3(0.0, -0.25, 0.35), Vector3(1.6, 0.4, 1.5), _materials["stone_trim"])

	var goblin_pos: Vector3 = BazaarLayout.SIDE_NPCS["goblin"]["pos"]
	var goblin_rug := MeshInstance3D.new()
	goblin_rug.name = "GoblinRug"
	var goblin_rug_mesh := PlaneMesh.new()
	goblin_rug_mesh.size = Vector2(2.6, 1.8)
	goblin_rug.mesh = goblin_rug_mesh
	goblin_rug.material_override = _materials["carpet_royal"]
	goblin_rug.position = goblin_pos + Vector3(0.0, 0.036, 0.0)
	goblin_rug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(goblin_rug)

func _build_sunstones() -> void:
	var group := _make_group("Sunstones")
	_sunstone_entries.clear()
	for stone_data in BazaarLayout.SUNSTONES:
		var stone_idx: int = stone_data["id"]
		var stone_pos: Vector3 = stone_data["pos"]
		var holder := Node3D.new()
		holder.name = "Sunstone_%d" % stone_idx
		holder.position = stone_pos
		group.add_child(holder)

		_add_static_box(holder, "MonolithCollider", Vector3(0.0, 1.4, 0.0), Vector3(1.5, 2.8, 1.5), _materials["stone_dark"], false)
		var obelisk := _spawn_prop_scene(holder, Q_CUSTOM + "sunstone_obelisk.glb", "SunstoneObelisk", Vector3.ZERO, Vector3(0.0, float(stone_idx) * 45.0, 0.0), 1.0, 0.0)
		var dials := preload("res://scenes/map/sunstone/sunstone_dial.glb").instantiate()
		var dial_mat := ShaderMaterial.new()
		dial_mat.shader = preload("res://scenes/map/sunstone/sunstone_dial.gdshader")
		for dial: MeshInstance3D in dials.get_children():
			dial.material_override = dial_mat
		obelisk.add_child(dials)

		var rune_mat := _make_emissive_mat(Color(0.28, 0.36, 0.62), Color(0.28, 0.36, 0.62), 0.5)
		var rune_band := _add_visual_cylinder(holder, "RuneBandLow", Vector3(0.0, 0.52, 0.0), 1.05, 1.05, 0.07, rune_mat)
		rune_band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var crystal := _add_visual_cylinder(holder, "FloatingCrystal", Vector3(0.0, 3.75, 0.0), 0.02, 0.24, 0.62, rune_mat)
		crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var beam_mat := ShaderMaterial.new()
		beam_mat.shader = preload("res://scenes/map/sunstone/sunstone_signal.gdshader")
		var beam := _add_visual_cylinder(holder, "SunstoneSkyBeam", Vector3(0.0, 20.5, 0.0), 0.55, 0.82, 37.0, rune_mat)
		beam.material_override = beam_mat
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.visible = false
		var halo := _add_visual_cylinder(holder, "SunstoneHalo", Vector3(0.0, 0.244, 0.0), 1.46, 1.46, 0.012, rune_mat)
		halo.material_override = beam_mat
		halo.set_instance_shader_parameter(&"on_step", true)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.visible = false

		var stone_light := _add_omni_light(holder, "SunstoneLight", Vector3(0.0, 2.6, 0.0), Color(0.32, 0.44, 0.72), 1.4, 9.0, false)
		_sunstone_entries.append({
			"index": stone_idx,
			"dial_mat": dial_mat,
			"rune_mat": rune_mat,
			"beam_mat": beam_mat,
			"beam": beam,
			"halo": halo,
			"crystal": crystal,
			"crystal_base_y": 3.85,
			"light": stone_light,
		})
		update_sunstone_visual(stone_idx, 0.0, false)

func _chandelier_light_position(index: int) -> Vector3:
	var fixture := get_node("BanquetHall/WroughtChandelier_%d" % index) as Node3D
	return fixture.transform * Vector3(0.0, -1.03, 0.0)

func _build_landmarks_lighting() -> void:
	var group := _make_group("LandmarkLights")
	var amber := Color("ffaf61")
	var warm_gold := Color("ffca83")
	var fire_orange := Color("ff863d")
	var crimson := Color(0.95, 0.22, 0.26)
	var fountain_cyan := Color(0.28, 0.78, 0.98)

	var lantern_points: Array[Dictionary] = [
		{"name": "ApothCounterLantern", "pos": Vector3(-23.5, 2.8, -18.0), "color": amber, "energy": 6.6, "range": 8.5, "fixture": true},
		{"name": "ApothMezzLantern", "pos": Vector3(-16.0, 5.4, -7.8), "color": amber, "energy": 4.0, "range": 7.0, "fixture": true},
		{"name": "KitchenSpiceLantern", "pos": Vector3(-13.5, 3.8, -19.0), "color": amber, "energy": 6.0, "range": 8.0, "fixture": true},
		{"name": "HearthEmberLight", "pos": Vector3(-5.8, 1.8, -14.5), "color": fire_orange, "energy": 6.4, "range": 7.0, "fixture": false},
		{"name": "HearthKitchenGlow", "pos": Vector3(-8.4, 1.8, -14.5), "color": fire_orange, "energy": 4.8, "range": 6.0, "fixture": false},
		{"name": "BanquetChandelierW", "pos": _chandelier_light_position(0), "color": warm_gold, "energy": 7.5, "range": 10.0, "fixture": false},
		{"name": "BanquetChandelierMid", "pos": _chandelier_light_position(1), "color": warm_gold, "energy": 9.0, "range": 11.0, "fixture": false},
		{"name": "BanquetChandelierE", "pos": _chandelier_light_position(2), "color": warm_gold, "energy": 7.5, "range": 10.0, "fixture": false},
		{"name": "BanquetCandleNW", "pos": Vector3(0.4, 1.86, -17.5), "color": amber, "energy": 1.3, "range": 3.4, "fixture": false},
		{"name": "BanquetCandleNE", "pos": Vector3(8.6, 1.86, -17.5), "color": amber, "energy": 1.3, "range": 3.4, "fixture": false},
		{"name": "BanquetCandleSW", "pos": Vector3(0.4, 1.86, -11.5), "color": amber, "energy": 1.3, "range": 3.4, "fixture": false},
		{"name": "BanquetCandleSE", "pos": Vector3(8.6, 1.86, -11.5), "color": amber, "energy": 1.3, "range": 3.4, "fixture": false},
		{"name": "BanquetTorchW", "pos": Vector3(1.3, 3.68, -23.02), "color": fire_orange, "energy": 3.0, "range": 5.0, "fixture": false},
		{"name": "BanquetTorchMid", "pos": Vector3(7.3, 3.68, -23.02), "color": fire_orange, "energy": 3.0, "range": 5.0, "fixture": false},
		{"name": "BanquetTorchE", "pos": Vector3(13.3, 3.68, -23.02), "color": fire_orange, "energy": 3.0, "range": 5.0, "fixture": false},
		{"name": "BanquetGalleryNorthW", "pos": Vector3(2.0, 6.2, -20.8), "color": amber, "energy": 4.2, "range": 7.0, "fixture": true},
		{"name": "BanquetGalleryLantern", "pos": Vector3(12.5, 6.2, -20.5), "color": Color(0.50, 0.86, 1.0), "energy": 3.2, "range": 6.0, "fixture": true},
		{"name": "ForgeHearthGlow", "pos": Vector3(26.4, 2.2, -13.0), "color": fire_orange, "energy": 9.0, "range": 8.5, "fixture": false},
		{"name": "ForgeLoftLantern", "pos": Vector3(24.5, 5.2, -18.0), "color": amber, "energy": 4.2, "range": 7.5, "fixture": true},
		{"name": "PlazaAwningLanternW", "pos": $AwningPosts/awning_west/CanopyLanternGlow.position, "color": amber, "energy": 5.5, "range": 7.0, "fixture": false},
		{"name": "PlazaAwningLanternM", "pos": $AwningPosts/awning_mid/CanopyLanternGlow.position, "color": amber, "energy": 4.5, "range": 6.5, "fixture": false},
		{"name": "PlazaAwningLanternE", "pos": $AwningPosts/awning_east/CanopyLanternGlow.position, "color": amber, "energy": 5.0, "range": 7.0, "fixture": false},
		{"name": "PlazaButtressLantern", "pos": Vector3(9.0, 5.2, 0.0), "color": amber, "energy": 4.4, "range": 7.5, "fixture": true},
		{"name": "ClockBrazierLightNW", "pos": Vector3(-3.65, 1.85, 5.35), "color": fire_orange, "energy": 5.6, "range": 6.5, "fixture": false},
		{"name": "ClockBrazierLightNE", "pos": Vector3(3.65, 1.85, 5.35), "color": fire_orange, "energy": 5.6, "range": 6.5, "fixture": false},
		{"name": "ClockBrazierLightSW", "pos": Vector3(-3.65, 1.85, 12.65), "color": fire_orange, "energy": 5.6, "range": 6.5, "fixture": false},
		{"name": "ClockBrazierLightSE", "pos": Vector3(3.65, 1.85, 12.65), "color": fire_orange, "energy": 5.6, "range": 6.5, "fixture": false},
		{"name": "ClockFountainGlow", "pos": Vector3(0.0, 0.75, 9.0), "color": fountain_cyan, "energy": 3.4, "range": 6.0, "fixture": false},
		{"name": "WestMarketLantern", "pos": Vector3(-21.0, 3.6, 6.5), "color": amber, "energy": 6.4, "range": 8.0, "fixture": true},
		{"name": "SpiceStallLantern", "pos": Vector3(-25.45, 1.94, 16.35), "color": warm_gold, "energy": 4.5, "range": 6.8, "fixture": false},
		{"name": "SouthGateLanternW", "pos": Vector3(-12.0, 2.9, 27.1), "color": amber, "energy": 5.4, "range": 8.5, "fixture": true},
		{"name": "SouthGateLanternE", "pos": Vector3(12.0, 2.9, 27.1), "color": amber, "energy": 5.4, "range": 8.5, "fixture": true},
		{"name": "BattlementNorthTorch", "pos": Vector3(23.0, 5.85, 0.0), "color": amber, "energy": 4.8, "range": 7.0, "fixture": true},
		{"name": "BattlementSouthTorch", "pos": Vector3(23.0, 5.85, 15.0), "color": amber, "energy": 4.8, "range": 7.0, "fixture": true},
		{"name": "CellarWineLantern", "pos": Vector3(-12.0, -1.35, 14.0), "color": amber, "energy": 4.8, "range": 8.0, "fixture": true},
		{"name": "CellarMouseLantern", "pos": Vector3(-9.5, -1.35, 9.5), "color": warm_gold, "energy": 3.8, "range": 6.5, "fixture": true},
		{"name": "CellarEastLantern", "pos": Vector3(7.0, -1.35, 12.0), "color": amber, "energy": 5.4, "range": 9.0, "fixture": true},
		{"name": "CellarUnderpassLantern", "pos": Vector3(-15.9, -1.3, -4.25), "color": amber, "energy": 5.4, "range": 9.6, "fixture": true},
		{"name": "CellarCooperLantern", "pos": Vector3(-4.85, -1.24, 13.75), "color": warm_gold, "energy": 3.2, "range": 5.6, "fixture": true},
		{"name": "PenCrimsonBeacon", "pos": BazaarLayout.PEN_POS + Vector3(0.0, 2.1, 0.0), "color": crimson, "energy": 3.0, "range": 6.0, "fixture": false},
		{"name": "BanquetStandW", "pos": Vector3(-1.0, 1.67, -6.99), "color": amber, "energy": 1.2, "range": 2.8, "fixture": false},
		{"name": "BanquetStandE", "pos": Vector3(11.0, 1.67, -6.99), "color": amber, "energy": 1.2, "range": 2.8, "fixture": false},
	]
	for light_idx in lantern_points.size():
		var item: Dictionary = lantern_points[light_idx]
		var pos: Vector3 = item["pos"]
		var col: Color = item["color"]
		var energy: float = item["energy"]
		var light_range: float = item["range"]
		var light_node := _add_omni_light(group, item["name"], pos, col, energy, light_range, false)
		light_node.omni_attenuation = 1.74
		_flicker_lights.append({"light": light_node, "base_energy": energy, "phase": float(light_idx) * 1.13})
		if item["fixture"]:
			var cap_mesh := _add_visual_cylinder(group, "%s_Cap" % item["name"], pos + Vector3(0.0, 0.22, 0.0), 0.02, 0.22, 0.18, _materials["iron_dark"])
			cap_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bulb_mesh := _add_visual_cylinder(group, "%s_Bulb" % item["name"], pos, 0.13, 0.13, 0.26, _materials["lantern_glow"])
			bulb_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light_burrow()

func _light_burrow() -> void:
	var light: OmniLight3D = _burrow_visual["light"]
	light.light_color = Color("45d993")
	light.omni_attenuation = 1.85
	light.light_specular = 0.45
	var iris := GradientTexture2D.new()
	iris.fill = GradientTexture2D.FILL_RADIAL
	iris.fill_from = Vector2(0.5, 0.5)
	iris.fill_to = Vector2(1.0, 0.5)
	iris.gradient = Gradient.new()
	iris.gradient.offsets = PackedFloat32Array([0.0, 0.2, 0.69, 0.81, 0.86, 0.94, 1.0])
	iris.gradient.colors = PackedColorArray([
		Color("ceffdb"), Color("5bb79e"), Color("133f45"), Color("27565c"),
		Color("d2efbf"), Color("19453f"), Color("051f24"),
	])
	var disc: StandardMaterial3D = _burrow_visual["portal_mat"]
	disc.uv1_scale = Vector3(2.0, 2.0, 1.0)
	disc.albedo_texture = iris
	disc.emission_texture = iris
	disc.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	for part in ["beam", "beam_outer", "ground_ring"]:
		var glow := ShaderMaterial.new()
		glow.shader = preload("res://scenes/map/bazaar_beacon.gdshader")
		glow.set_shader_parameter("strength", 0.3 if part == "beam_outer" else 1.0)
		glow.set_shader_parameter("ground_ring", part == "ground_ring")
		var visual: MeshInstance3D = _burrow_visual[part]
		visual.material_override = glow

func _build_stylized_architecture_and_dressing() -> void:
	var group := _make_group("StylizedCastleDressing")

	var south_facade_windows: Array[Vector3] = [
		Vector3(-24.0, 3.8, -5.66),
		Vector3(-2.5, 4.3, -5.66),
		Vector3(4.5, 4.3, -5.66),
		Vector3(12.0, 4.3, -5.66),
	]
	for win_idx in south_facade_windows.size():
		var win_pos: Vector3 = south_facade_windows[win_idx]
		_spawn_prop_scene(group, Q_VILLAGE + "Window_Wide_Round1.gltf", "FacadeWindow_%d" % win_idx, win_pos, Vector3.ZERO, 1.35, 0.0)
		_spawn_prop_scene(group, Q_VILLAGE + "WindowShutters_Wide_Round_Open.gltf", "FacadeShutters_%d" % win_idx, win_pos + Vector3(0.0, 0.0, 0.08), Vector3.ZERO, 1.35, 0.0)
		var win_glow := _add_visual_box(group, "FacadeWindowGlow_%d" % win_idx, win_pos + Vector3(0.0, 2.35, -0.04), Vector3(1.48, 1.88, 0.10), _materials["window_warm"])
		win_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for timber_x in [-29.8, -23.0, -18.5, -8.2, -5.8, 0.8, 8.0, 17.8, 29.8]:
		_spawn_prop_scene(group, Q_VILLAGE + "Corner_ExteriorWide_Brick.gltf", "FacadeQuoinLow_%d" % int(absf(timber_x) * 10.0), Vector3(timber_x, 0.0, -5.85), Vector3.ZERO, 1.18, 0.0)
		_spawn_prop_scene(group, Q_VILLAGE + "Corner_Exterior_Wood.gltf", "FacadeTimberHigh_%d" % int(absf(timber_x) * 10.0), Vector3(timber_x, 3.6, -5.75), Vector3.ZERO, 1.32, 0.0)
	_add_visual_box(group, "ApothTimberBelt", Vector3(-19.0, 3.62, -5.64), Vector3(22.2, 0.28, 0.24), _materials["oak_dark"])
	_add_visual_box(group, "BanquetTimberBelt", Vector3(6.0, 4.18, -5.64), Vector3(24.0, 0.30, 0.26), _materials["oak_dark"])
	for arch_x in [-25.5, -16.5, 4.5, 14.5, 23.5]:
		_spawn_prop_scene(group, Q_VILLAGE + "DoorFrame_Round_Brick.gltf", "FacadeArchFrame_%d" % int(absf(arch_x) * 10.0), Vector3(arch_x, 0.0, -5.72), Vector3.ZERO, 1.48, 0.0)

	_add_pitched_roof(group, "ApothGableRoof", Vector3(-19.0, WALL_HEIGHT + 0.3, -15.0), 22.8, 19.6, 4.4, true)
	_add_pitched_roof(group, "ForgeGableRoof", Vector3(24.5, WALL_HEIGHT + 0.3, -15.0), 12.4, 19.6, 3.8, false)
	for dormer_spec in [
		{"pos": Vector3(-23.0, WALL_HEIGHT + 1.0, -7.2), "rot": 90.0},
		{"pos": Vector3(-14.0, WALL_HEIGHT + 1.0, -7.2), "rot": 90.0},
		{"pos": Vector3(1.5, BANQUET_CEILING_Y + 1.1, -7.1), "rot": 90.0},
		{"pos": Vector3(10.5, BANQUET_CEILING_Y + 1.1, -7.1), "rot": 90.0},
	]:
		var dormer := _spawn_prop_scene(group, Q_VILLAGE + "Roof_Dormer_RoundTile.gltf", "RoofDormer_%d" % int(absf(dormer_spec["pos"].x) * 10.0), dormer_spec["pos"], Vector3(0.0, dormer_spec["rot"], 0.0), 1.35, 0.0)
		_grade_roof_tiles(dormer)
	_spawn_prop_scene(group, Q_VILLAGE + "Prop_Chimney.gltf", "HearthSculptedChimney", Vector3(-7.0, BANQUET_CEILING_Y + 2.2, -14.5), Vector3.ZERO, 2.25, 0.0)
	_spawn_prop_scene(group, Q_VILLAGE + "Prop_Chimney2.gltf", "ForgeSculptedChimney", Vector3(28.4, WALL_HEIGHT + 1.4, -13.0), Vector3(0.0, 90.0, 0.0), 2.1, 0.0)

	var vine_spots: Array[Dictionary] = [
		{"pos": Vector3(-27.2, 3.4, -5.58), "rot": 0.0, "file": "Prop_Vine1.gltf", "scale": 1.35},
		{"pos": Vector3(-19.5, 4.2, -5.58), "rot": 0.0, "file": "Prop_Vine2.gltf", "scale": 1.4},
		{"pos": Vector3(-1.2, 5.2, -5.58), "rot": 0.0, "file": "Prop_Vine4.gltf", "scale": 1.5},
		{"pos": Vector3(11.4, 4.8, -5.58), "rot": 0.0, "file": "Prop_Vine6.gltf", "scale": 1.4},
		{"pos": Vector3(-3.1, 4.2, 12.55), "rot": 0.0, "file": "Prop_Vine1.gltf", "scale": 1.3},
		{"pos": Vector3(3.1, 5.0, 5.45), "rot": 180.0, "file": "Prop_Vine2.gltf", "scale": 1.3},
		{"pos": Vector3(-32.2, 3.8, 12.0), "rot": 90.0, "file": "Prop_Vine4.gltf", "scale": 1.55},
		{"pos": Vector3(32.2, 4.0, 6.0), "rot": -90.0, "file": "Prop_Vine6.gltf", "scale": 1.55},
	]
	for vine_idx in vine_spots.size():
		var vs: Dictionary = vine_spots[vine_idx]
		var vnode := _spawn_prop_scene(group, Q_VILLAGE + vs["file"], "CastleIvy_%d" % vine_idx, vs["pos"], Vector3(0.0, vs["rot"], 0.0), vs["scale"], 0.0)
		_set_shadows_recursive(vnode, false)

	var table_z_list: Array[float] = [-17.5, -11.5]
	for table_idx in table_z_list.size():
		var table_z: float = table_z_list[table_idx]
		_spawn_prop_scene(group, Q_PROPS + "CandleStick_Triple.gltf", "BanquetCandelabraW_%d" % table_idx, Vector3(0.4, FEAST_TABLE_TOP_Y, table_z), Vector3(0.0, 90.0, 0.0), 1.35, 0.0)
		_spawn_prop_scene(group, Q_PROPS + "CandleStick_Triple.gltf", "BanquetCandelabraE_%d" % table_idx, Vector3(8.6, FEAST_TABLE_TOP_Y, table_z), Vector3(0.0, -90.0, 0.0), 1.35, 0.0)
		_spawn_prop_scene(group, Q_PROPS + "Chalice.gltf", "BanquetChaliceMid_%d" % table_idx, Vector3(4.5, FEAST_TABLE_TOP_Y, table_z), Vector3.ZERO, 1.35, 0.0)
		for plate_idx in 5:
			var plate_x := -1.2 + float(plate_idx) * 2.85
			_spawn_prop_scene(group, Q_PROPS + "Table_Plate.gltf", "BanquetPlateN_%d_%d" % [table_idx, plate_idx], Vector3(plate_x, FEAST_TABLE_TOP_Y, table_z - 0.55), Vector3(0.0, float(plate_idx) * 23.0, 0.0), 1.28, 0.0)
			_spawn_prop_scene(group, Q_PROPS + "Table_Plate.gltf", "BanquetPlateS_%d_%d" % [table_idx, plate_idx], Vector3(plate_x, FEAST_TABLE_TOP_Y, table_z + 0.55), Vector3(0.0, float(plate_idx) * 37.0, 0.0), 1.28, 0.0)
			if plate_idx % 2 == 0:
				_spawn_prop_scene(group, Q_PROPS + "Mug.gltf", "BanquetMug_%d_%d" % [table_idx, plate_idx], Vector3(plate_x + 0.38, FEAST_TABLE_TOP_Y, table_z - 0.35), Vector3(0.0, float(plate_idx) * 41.0, 0.0), 1.25, 0.0)

	_spawn_prop_scene(group, Q_PROPS + "Cabinet.gltf", "BanquetCabinetE", Vector3(15.2, 0.0, -23.0), Vector3.ZERO, 1.15, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "CandleStick_Stand.gltf", "BanquetFloorStandW", Vector3(-1.0, 0.04, -6.95), Vector3.ZERO, 1.25, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "CandleStick_Stand.gltf", "BanquetFloorStandE", Vector3(11.0, 0.04, -6.95), Vector3.ZERO, 1.25, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Chair_1.gltf", "BanquetHeadChairW", Vector3(-3.3, 0.0, -17.5), Vector3(0.0, 90.0, 0.0), 1.15, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Chair_1.gltf", "BanquetHeadChairE", Vector3(12.3, 0.0, -17.5), Vector3(0.0, -90.0, 0.0), 1.15, 0.0)

	for banner_idx in 3:
		var bx := -1.5 + float(banner_idx) * 6.0
		var bfile := "Banner_1.gltf" if banner_idx % 2 == 0 else "Banner_2.gltf"
		_spawn_prop_scene(group, Q_PROPS + bfile, "BanquetBanner_%d" % banner_idx, Vector3(bx, 5.2, -23.56), Vector3.ZERO, 1.55, 0.0)
		_spawn_prop_scene(group, Q_PROPS + "Torch_Metal.gltf", "BanquetTorch_%d" % banner_idx, Vector3(bx + 2.8, 3.2, -23.56), Vector3.ZERO, 1.05, 0.0)
		_spawn_prop_scene(group, Q_PROPS + "Shield_Wooden.gltf", "BanquetShield_%d" % banner_idx, Vector3(bx + 2.8, 4.6, -23.56), Vector3.ZERO, 1.18, 0.0)

	_spawn_prop_scene(group, Q_PROPS + "Bookcase_2.gltf", "ApothBookcaseA", Vector3(-26.6, 0.0, -23.1), Vector3.ZERO, 1.18, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Shelf_Arch.gltf", "ApothBookcaseB", Vector3(-22.8, 0.0, -23.1), Vector3.ZERO, 1.15, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Shelf_Small_Bottles.gltf", "ApothBottleShelf", Vector3(-20.0, 0.0, -23.1), Vector3.ZERO, 1.25, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Book_Stack_1.gltf", "ApothCounterBooks", Vector3(-22.2, APOTHECARY_COUNTER_TOP_Y, -20.0), Vector3(0.0, 14.0, 0.0), 1.35, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Potion_1.gltf", "ApothPotionA", Vector3(-25.2, APOTHECARY_COUNTER_TOP_Y, -20.0), Vector3.ZERO, 1.45, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Potion_2.gltf", "ApothPotionB", Vector3(-23.6, APOTHECARY_COUNTER_TOP_Y, -20.0), Vector3(0.0, 28.0, 0.0), 1.45, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Potion_4.gltf", "ApothPotionC", Vector3(-26.9, APOTHECARY_COUNTER_TOP_Y, -16.2), Vector3(0.0, -15.0, 0.0), 1.45, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Pot_1.gltf", "ApothCounterPot", Vector3(-26.9, APOTHECARY_COUNTER_TOP_Y, -18.2), Vector3(0.0, 32.0, 0.0), 1.15, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "BookStand.gltf", "ApothLectern", Vector3(-20.4, 0.0, -16.8), Vector3(0.0, -35.0, 0.0), 1.15, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Barrel_Apples.gltf", "KitchenAppleBarrel", Vector3(-16.8, 0.0, -23.0), Vector3(0.0, 20.0, 0.0), 1.18, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Barrel.gltf", "KitchenBarrelB", Vector3(-15.7, 0.0, -23.0), Vector3(0.0, -35.0, 0.0), 1.12, 0.0)

	for stall_idx in BazaarLayout.AWNINGS.size():
		var stall_pos: Vector3 = BazaarLayout.AWNINGS[stall_idx]["pos"]
		_add_static_box(group, "AwningCrates_%d" % stall_idx, Vector3(stall_pos.x - 1.45, 0.12, stall_pos.z - 1.15), Vector3(1.62, 0.24, 0.52), _materials["oak_dark"], false)
		_add_static_box(group, "AwningStock_%d" % stall_idx, Vector3(stall_pos.x + 1.50, 0.46, stall_pos.z - 1.15), Vector3(1.51, 0.92, 0.68), _materials["oak_dark"], false)
		_spawn_prop_scene(group, Q_PROPS + "FarmCrate_Apple.gltf", "AwningApples_%d" % stall_idx, Vector3(stall_pos.x - 1.9, 0.0, stall_pos.z - 1.1), Vector3(0.0, float(stall_idx) * 35.0, 0.0), 1.12, 0.0)
		_spawn_prop_scene(group, Q_PROPS + "FarmCrate_Carrot.gltf", "AwningCarrots_%d" % stall_idx, Vector3(stall_pos.x - 1.0, 0.0, stall_pos.z - 1.2), Vector3(0.0, float(stall_idx) * -22.0, 0.0), 1.08, 0.0)
		_spawn_prop_scene(group, Q_PROPS + "Barrel_Apples.gltf", "AwningBarrels_%d" % stall_idx, Vector3(stall_pos.x + 1.9, 0.0, stall_pos.z - 1.1), Vector3(0.0, float(stall_idx) * -28.0, 0.0), 1.12, 0.0)
		_spawn_prop_scene(group, Q_PROPS + "Bag.gltf", "AwningSack_%d" % stall_idx, Vector3(stall_pos.x + 1.1, 0.0, stall_pos.z - 1.2), Vector3(0.0, float(stall_idx) * 51.0, 0.0), 1.15, 0.0)

	_spawn_prop_scene(group, Q_PROPS + "Stall_Empty.gltf", "WestMarketStallA", Vector3(-26.2, 0.0, 17.5), Vector3(0.0, 90.0, 0.0), 1.15, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Stall_Cart_Empty.gltf", "SouthMarketCart", Vector3(-6.2, 0.0, 23.6), Vector3(0.0, 165.0, 0.0), 1.12, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Bench.gltf", "PlazaBenchW", Vector3(-8.5, 0.0, 25.5), Vector3(0.0, 180.0, 0.0), 1.12, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Bench.gltf", "PlazaBenchE", Vector3(8.5, 0.0, 25.5), Vector3(0.0, 180.0, 0.0), 1.12, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Chest_Wood.gltf", "CellarTreasureChest", Vector3(10.8, BazaarLayout.CELLAR_Y, 18.8), Vector3(0.0, -135.0, 0.0), 1.15, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Crate_Wooden.gltf", "CellarCrateN", Vector3(-6.2, BazaarLayout.CELLAR_Y, 3.2), Vector3(0.0, 15.0, 0.0), 1.12, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Torch_Metal.gltf", "CellarTorchW", Vector3(-17.8, BazaarLayout.CELLAR_Y + 2.1, 10.5), Vector3(0.0, 90.0, 0.0), 1.0, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Torch_Metal.gltf", "CellarTorchS", Vector3(-4.0, BazaarLayout.CELLAR_Y + 2.1, 21.8), Vector3(0.0, 180.0, 0.0), 1.0, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Banner_1.gltf", "PlazaWallBannerW", Vector3(-28.0, 5.2, -5.58), Vector3.ZERO, 1.48, 0.0)
	_spawn_prop_scene(group, Q_PROPS + "Banner_2.gltf", "PlazaWallBannerE", Vector3(16.8, 5.2, -5.58), Vector3.ZERO, 1.48, 0.0)

	var wall_lantern_spots: Array[Dictionary] = [
		{"pos": Vector3(-12.0, 2.5, 27.6), "rot": 180.0},
		{"pos": Vector3(12.0, 2.5, 27.6), "rot": 180.0},
		{"pos": Vector3(-32.6, 2.5, 10.0), "rot": 90.0},
		{"pos": Vector3(32.6, 2.5, 10.0), "rot": -90.0},
		{"pos": Vector3(23.5, BazaarLayout.BATTLEMENT_Y + 1.2, 0.0), "rot": -90.0},
		{"pos": Vector3(23.5, BazaarLayout.BATTLEMENT_Y + 1.2, 15.0), "rot": -90.0},
	]
	for wl_idx in wall_lantern_spots.size():
		var wls: Dictionary = wall_lantern_spots[wl_idx]
		_spawn_prop_scene(group, Q_PROPS + "Lantern_Wall.gltf", "WallLantern_%d" % wl_idx, wls["pos"], Vector3(0.0, wls["rot"], 0.0), 0.95, 0.0)

	var ground_clutter: Array[Vector3] = [
		Vector3(-29.2, 0.0, -5.2), Vector3(-20.4, 0.0, -5.1), Vector3(-7.4, 0.0, -5.1),
		Vector3(16.2, 0.0, -5.1), Vector3(-31.8, 0.0, 4.0), Vector3(-31.8, 0.0, 20.0),
		Vector3(-14.0, 0.0, 26.8), Vector3(6.0, 0.0, 26.8), Vector3(31.5, 0.0, 4.0),
		Vector3(-3.8, 0.0, 12.2), Vector3(3.9, 0.0, 12.1), Vector3(14.5, 0.0, 13.0),
	]
	for cl_idx in ground_clutter.size():
		var cpos: Vector3 = ground_clutter[cl_idx]
		var peb_file := "Pebble_Round_%d.gltf" % ((cl_idx % 3) + 1)
		var pnode := _spawn_prop_scene(group, Q_NATURE + peb_file, "GroundPebble_%d" % cl_idx, cpos, Vector3(0.0, float(cl_idx) * 47.0, 0.0), 0.85, 0.0)
		_set_shadows_recursive(pnode, false)
		var gnode := _spawn_prop_scene(group, Q_NATURE + "Grass_Wispy_Short.gltf", "WallGrass_%d" % cl_idx, cpos + Vector3(0.45, 0.0, 0.35), Vector3(0.0, float(cl_idx) * 63.0, 0.0), 0.78, 0.0)
		_tint_nature_foliage(gnode, Color(0.11, 0.25, 0.19))
		_set_shadows_recursive(gnode, false)

	var valley_node := _spawn_prop_scene(group, Q_CUSTOM + "valley_terrain.glb", "MoonlitValleyHills", Vector3.ZERO, Vector3.ZERO, 1.0, 0.0)
	_tint_nature_foliage(valley_node, Color(0.05, 0.11, 0.10))

	var pine_files: Array[String] = ["Pine_1.gltf", "Pine_2.gltf", "Pine_3.gltf", "Pine_4.gltf"]
	var tree_ring_coords: Array[Vector3] = [
		Vector3(-42.0, 0.2, -34.0), Vector3(-30.0, 0.4, -36.0), Vector3(-16.0, 0.3, -35.0),
		Vector3(-2.0, 0.5, -37.0), Vector3(12.0, 0.3, -35.5), Vector3(26.0, 0.4, -36.0),
		Vector3(40.0, 0.3, -33.0), Vector3(44.0, 0.4, -20.0), Vector3(42.0, 0.2, -6.0),
		Vector3(44.5, 0.4, 8.0), Vector3(42.0, 0.2, 22.0), Vector3(41.0, 0.5, 35.0),
		Vector3(28.0, 0.4, 37.0), Vector3(14.0, 0.3, 35.5), Vector3(0.0, 0.5, 38.0),
		Vector3(-14.0, 0.4, 36.0), Vector3(-28.0, 0.4, 37.0), Vector3(-41.0, 0.3, 34.0),
		Vector3(-43.0, 0.4, 20.0), Vector3(-42.0, 0.2, 6.0), Vector3(-44.0, 0.5, -8.0),
		Vector3(-42.5, 0.3, -22.0), Vector3(-54.0, 1.8, -28.0), Vector3(-52.0, 1.4, 14.0),
		Vector3(54.0, 1.6, -14.0), Vector3(52.0, 1.8, 28.0), Vector3(-22.0, 1.6, -48.0),
		Vector3(8.0, 1.5, -47.0), Vector3(34.0, 1.8, -46.0), Vector3(-36.0, 1.6, 47.0),
		Vector3(20.0, 1.7, 48.0), Vector3(-60.0, 2.5, -4.0), Vector3(-58.0, 2.8, -44.0),
		Vector3(-12.0, 2.4, -56.0), Vector3(20.0, 2.6, -58.0), Vector3(56.0, 2.5, -40.0),
		Vector3(62.0, 2.6, 4.0), Vector3(60.0, 2.8, 42.0), Vector3(-56.0, 2.4, 40.0),
		Vector3(-4.0, 2.2, 54.0), Vector3(-48.0, 1.1, -16.0), Vector3(48.0, 1.1, 14.0),
		Vector3(-68.0, 4.2, -32.0), Vector3(-34.0, 4.4, -64.0), Vector3(2.0, 4.5, -68.0),
		Vector3(44.0, 4.2, -58.0), Vector3(72.0, 4.6, -18.0), Vector3(70.0, 4.4, 26.0),
		Vector3(36.0, 4.2, 62.0), Vector3(-26.0, 4.4, 62.0), Vector3(-68.0, 4.2, 22.0),
	]
	for tree_idx in tree_ring_coords.size():
		var t_scale := 1.45 + float(tree_idx % 4) * 0.32
		var tree_file: String = pine_files[tree_idx % pine_files.size()]
		var tree_node := _spawn_prop_scene(group, Q_NATURE + tree_file, "ForestPine_%d" % tree_idx, tree_ring_coords[tree_idx], Vector3(0.0, float(tree_idx) * 53.0, 0.0), t_scale, -0.24)
		_tint_nature_foliage(tree_node, Color(0.07, 0.21, 0.17) if tree_idx % 2 == 0 else Color(0.09, 0.24, 0.20))

	var cliff_boulders: Array[Vector3] = [
		Vector3(-37.0, -0.1, -26.0), Vector3(-38.0, -0.1, 0.0), Vector3(-37.0, -0.1, 24.0),
		Vector3(37.5, -0.1, -22.0), Vector3(38.0, -0.1, 6.0), Vector3(37.0, -0.1, 26.0),
		Vector3(-16.0, -0.1, -32.0), Vector3(14.0, -0.1, -32.0), Vector3(0.0, -0.1, 32.0),
	]
	for rock_idx in cliff_boulders.size():
		var rfile := "Rock_Medium_%d.gltf" % ((rock_idx % 3) + 1)
		_spawn_prop_scene(group, Q_NATURE + rfile, "OuterCliffRock_%d" % rock_idx, cliff_boulders[rock_idx], Vector3(0.0, float(rock_idx) * 47.0, 0.0), 1.45 + float(rock_idx % 3) * 0.35, -0.25)

func _build_festoon_garlands() -> void:
	var group := _make_group("FestoonGarlands")
	var rigging := Workshop.new()
	var beads := PackedVector3Array()
	var orders := PackedFloat32Array()
	var tower := BazaarLayout.PEN_WELL_TOP
	var spans: Array[Array] = [
		[Vector3(tower.x - 3.3, 6.8, tower.z - 3.3), Vector3(-16.5, 4.35, -5.6), 14, 1.25],
		[Vector3(tower.x - 3.3, 6.8, tower.z - 3.3), Vector3(-5.0, 4.45, -5.6), 10, 0.95],
		[Vector3(tower.x + 3.3, 6.8, tower.z - 3.3), Vector3(5.0, 4.45, -5.6), 10, 0.95],
		[Vector3(tower.x + 3.3, 6.8, tower.z - 3.3), Vector3(15.0, 4.45, -5.6), 13, 1.2],
		[Vector3(tower.x - 3.3, 6.8, tower.z + 3.3), Vector3(-18.5, 4.4, 15.5), 14, 1.15],
		[Vector3(tower.x - 3.3, 6.8, tower.z + 3.3), Vector3(-11.0, 4.4, 21.5), 11, 1.0],
		[Vector3(tower.x + 3.3, 6.8, tower.z + 3.3), Vector3(11.0, 4.4, 21.5), 11, 1.0],
		[Vector3(tower.x + 3.3, 6.8, tower.z + 3.3), Vector3(18.0, 5.4, 14.0), 12, 1.05],
		[Vector3(-16.5, 4.35, -5.6), Vector3(-18.5, 4.4, 15.5), 15, 1.3],
		[Vector3(-11.0, 4.4, 21.5), Vector3(11.0, 4.4, 21.5), 14, 1.1],
	]
	for span_idx in spans.size():
		var span: Array = spans[span_idx]
		var start_p: Vector3 = span[0]
		var end_p: Vector3 = span[1]
		var bulb_count: int = int(span[2])
		var slack: float = float(span[3])
		var base_order := float(span_idx) / float(spans.size())
		var path := PackedVector3Array()
		for step in 21:
			var share := float(step) / 20.0
			path.append(start_p.lerp(end_p, share) + Vector3.DOWN * slack * 4.0 * share * (1.0 - share))
		rigging.cord(path, 0.015, Color("4a352b"), Workshop.LINEN, 5)
		for bulb_idx in bulb_count:
			var share := (float(bulb_idx) + 0.75) / (float(bulb_count) + 0.5)
			var pos := start_p.lerp(end_p, share) + Vector3.DOWN * (slack * 4.0 * share * (1.0 - share) + 0.11)
			beads.append(pos)
			orders.append(base_order + float(bulb_idx) / float(bulb_count) / float(spans.size()))
		if span_idx < 6:
			var flag_count := maxi(6, roundi(start_p.distance_to(end_p) / 0.75))
			var flag_path := PackedVector3Array()
			for step in flag_count + 1:
				var share := float(step) / float(flag_count)
				flag_path.append(start_p.lerp(end_p, share) + Vector3.DOWN * ((slack + 0.25) * 4.0 * share * (1.0 - share) + 0.22))
			rigging.cord(flag_path, 0.011, Color("c9a26a"), Workshop.LINEN, 4)
			for flag_idx in flag_count:
				var left := flag_path[flag_idx].lerp(flag_path[flag_idx + 1], 0.12)
				var right := flag_path[flag_idx].lerp(flag_path[flag_idx + 1], 0.88)
				var tip := (left + right) * 0.5 + Vector3.DOWN * 0.36
				rigging.panel(left, right, tip, tip + Vector3(0.001, 0.0, 0.0), PENNANTS[flag_idx % PENNANTS.size()])
		if span_idx % 2 == 0:
			var mid := start_p.lerp(end_p, 0.5) + Vector3.DOWN * (slack + 0.5)
			var pool := _add_omni_light(group, "GarlandLight_%d" % span_idx, mid, Color("ffb468"), 1.2, 8.5, false)
			pool.omni_attenuation = 1.4
			pool.light_specular = 0.35
			_garland_lights.append(pool)
	rigging.finish(group, "GarlandRigging")
	var bead := SphereMesh.new()
	bead.radius = 0.072
	bead.height = 0.18
	bead.radial_segments = 8
	bead.rings = 5
	_garland_bulbs = ShaderMaterial.new()
	_garland_bulbs.shader = BULB_SHADER
	var strand := MultiMesh.new()
	strand.transform_format = MultiMesh.TRANSFORM_3D
	strand.use_custom_data = true
	strand.mesh = bead
	strand.instance_count = beads.size()
	for index in beads.size():
		strand.set_instance_transform(index, Transform3D(Basis.IDENTITY, beads[index]))
		strand.set_instance_custom_data(index, Color(orders[index], fmod(float(index) * 0.618, 1.0), 0.0, 0.0))
	var chain := MultiMeshInstance3D.new()
	chain.name = "GarlandBulbs"
	chain.multimesh = strand
	chain.material_override = _garland_bulbs
	chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(chain)

func _grade_roof_tiles(root_node: Node3D) -> void:
	if root_node == null:
		return
	var pending: Array[Node] = [root_node]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		if current is MeshInstance3D:
			var mesh_node := current as MeshInstance3D
			var mat_count: int = mesh_node.get_surface_override_material_count()
			for surf_idx in mat_count:
				var src_mat: Material = mesh_node.mesh.surface_get_material(surf_idx) if mesh_node.mesh != null else null
				if src_mat is StandardMaterial3D:
					var mname := src_mat.resource_name.to_lower()
					if mname.find("tile") >= 0 or mname.find("roof") >= 0 or mname.find("red") >= 0:
						var dup := src_mat.duplicate() as StandardMaterial3D
						dup.albedo_color = Color(0.42, 0.50, 0.72)
						mesh_node.set_surface_override_material(surf_idx, dup)
		for child_node in current.get_children():
			pending.append(child_node)

func _tint_nature_foliage(root_node: Node3D, leaf_tint: Color) -> void:
	if root_node == null:
		return
	var pending: Array[Node] = [root_node]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		if current is MeshInstance3D:
			var mesh_node := current as MeshInstance3D
			var mat_count: int = mesh_node.get_surface_override_material_count()
			for surf_idx in mat_count:
				var src_mat: Material = mesh_node.mesh.surface_get_material(surf_idx) if mesh_node.mesh != null else null
				if src_mat is StandardMaterial3D:
					var mname := src_mat.resource_name.to_lower()
					if mname.find("bark") < 0 and mname.find("trunk") < 0 and mname.find("wood") < 0:
						var dup := src_mat.duplicate() as StandardMaterial3D
						dup.albedo_color = leaf_tint
						mesh_node.set_surface_override_material(surf_idx, dup)
		for child_node in current.get_children():
			pending.append(child_node)

func _set_shadows_recursive(root_node: Node3D, cast_shadows: bool) -> void:
	if root_node == null:
		return
	var setting := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pending: Array[Node] = [root_node]
	while not pending.is_empty():
		var current: Node = pending.pop_back()
		if current is MeshInstance3D:
			(current as MeshInstance3D).cast_shadow = setting
		for child_node in current.get_children():
			pending.append(child_node)

func _subtract_holes(base_rect: Rect2, holes: Array[Rect2]) -> Array[Rect2]:
	var pieces: Array[Rect2] = [base_rect]
	for hole in holes:
		var next_pieces: Array[Rect2] = []
		for rect in pieces:
			if not rect.intersects(hole):
				next_pieces.append(rect)
				continue
			var inter := rect.intersection(hole)
			if inter.position.y > rect.position.y + 0.001:
				next_pieces.append(Rect2(rect.position.x, rect.position.y, rect.size.x, inter.position.y - rect.position.y))
			var rect_bottom := rect.position.y + rect.size.y
			var inter_bottom := inter.position.y + inter.size.y
			if rect_bottom > inter_bottom + 0.001:
				next_pieces.append(Rect2(rect.position.x, inter_bottom, rect.size.x, rect_bottom - inter_bottom))
			if inter.position.x > rect.position.x + 0.001:
				next_pieces.append(Rect2(rect.position.x, inter.position.y, inter.position.x - rect.position.x, inter.size.y))
			var rect_right := rect.position.x + rect.size.x
			var inter_right := inter.position.x + inter.size.x
			if rect_right > inter_right + 0.001:
				next_pieces.append(Rect2(inter_right, inter.position.y, rect_right - inter_right, inter.size.y))
		pieces = next_pieces
	return pieces

func _add_walkable_stairs(parent: Node3D, stair_name: String, start_pos: Vector3, end_pos: Vector3, width: float, step_count: int, mat: Material) -> void:
	_add_ramp_collider(parent, "%s_Ramp" % stair_name, start_pos, end_pos, width, 0.24, mat, false)
	var delta := end_pos - start_pos
	var flat_delta := Vector3(delta.x, 0.0, delta.z)
	var flat_len := flat_delta.length()
	var step_depth := flat_len / float(step_count)
	var step_rise := absf(delta.y) / float(step_count)
	var yaw := atan2(flat_delta.x, flat_delta.z)
	for step_idx in step_count:
		var frac := (float(step_idx) + 0.5) / float(step_count)
		var step_pos := start_pos.lerp(end_pos, frac)
		var visual_box := _add_visual_box(parent, "%s_Step_%d" % [stair_name, step_idx], step_pos - Vector3(0.0, step_rise * 0.5 + 0.02, 0.0), Vector3(width, step_rise + 0.06, step_depth + 0.06), mat)
		visual_box.rotation.y = yaw

func _add_ramp_collider(parent: Node3D, ramp_name: String, start_pos: Vector3, end_pos: Vector3, width: float, thickness: float, mat: Material, with_mesh: bool) -> StaticBody3D:
	var delta := end_pos - start_pos
	var ramp_len := delta.length()
	var forward_dir := delta.normalized()
	var right_dir := Vector3.UP.cross(forward_dir).normalized()
	var up_normal := forward_dir.cross(right_dir).normalized()
	var midpoint := (start_pos + end_pos) * 0.5 - up_normal * (thickness * 0.5)
	var ramp_basis := Basis(right_dir, up_normal, forward_dir)

	var body := StaticBody3D.new()
	body.name = ramp_name
	body.transform = Transform3D(ramp_basis, midpoint)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, thickness, ramp_len + 0.08)
	col.shape = shape
	body.add_child(col)
	if with_mesh:
		var mesh_inst := MeshInstance3D.new()
		var box_mesh := BoxMesh.new()
		box_mesh.size = shape.size
		box_mesh.material = mat
		mesh_inst.mesh = box_mesh
		body.add_child(mesh_inst)
	parent.add_child(body)
	return body

func _add_static_box(parent: Node3D, node_name: String, center: Vector3, size: Vector3, mat: Material, with_mesh: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	if with_mesh:
		var mesh_inst := MeshInstance3D.new()
		var box_mesh := BoxMesh.new()
		box_mesh.size = size
		box_mesh.material = mat
		mesh_inst.mesh = box_mesh
		body.add_child(mesh_inst)
	parent.add_child(body)
	return body

func _add_visual_box(parent: Node3D, node_name: String, center: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	mesh_inst.position = center
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	box_mesh.material = mat
	mesh_inst.mesh = box_mesh
	parent.add_child(mesh_inst)
	return mesh_inst

func _add_visual_cylinder(parent: Node3D, node_name: String, center: Vector3, top_radius: float, bottom_radius: float, height: float, mat: Material) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	mesh_inst.position = center
	var cyl_mesh := CylinderMesh.new()
	cyl_mesh.top_radius = top_radius
	cyl_mesh.bottom_radius = bottom_radius
	cyl_mesh.height = height
	cyl_mesh.radial_segments = 16
	cyl_mesh.material = mat
	mesh_inst.mesh = cyl_mesh
	parent.add_child(mesh_inst)
	return mesh_inst

func _add_omni_light(parent: Node3D, light_name: String, pos: Vector3, color: Color, energy: float, light_range: float, cast_shadow: bool) -> OmniLight3D:
	var omni := OmniLight3D.new()
	omni.name = light_name
	omni.position = pos
	omni.light_color = color
	omni.light_energy = energy
	omni.omni_range = light_range
	omni.omni_attenuation = 1.4
	omni.shadow_enabled = cast_shadow
	parent.add_child(omni)
	return omni

func _make_group(group_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = group_name
	add_child(node)
	return node

func _spawn_prop_scene(parent: Node3D, scene_path: String, node_name: String, surface_pos: Vector3, rot_deg: Vector3, uniform_scale: float, asset_min_y: float) -> Node3D:
	if not ResourceLoader.exists(scene_path):
		return null
	var packed_scene: PackedScene = load(scene_path)
	if packed_scene == null:
		return null
	var instance := packed_scene.instantiate() as Node3D
	if instance == null:
		return null
	instance.name = node_name
	instance.scale = Vector3.ONE * uniform_scale
	instance.rotation_degrees = rot_deg
	instance.position = Vector3(surface_pos.x, surface_pos.y - asset_min_y * uniform_scale, surface_pos.z)
	parent.add_child(instance)
	return instance

func _add_pitched_roof(parent: Node3D, roof_name: String, base_center: Vector3, span_x: float, span_z: float, ridge_height: float, ridge_along_x: bool) -> void:
	var roof_group := Node3D.new()
	roof_group.name = roof_name
	roof_group.position = base_center
	parent.add_child(roof_group)
	var half_span := (span_z * 0.5) if ridge_along_x else (span_x * 0.5)
	var slope_len := sqrt(half_span * half_span + ridge_height * ridge_height) + 0.85
	var slope_angle := atan2(ridge_height, half_span)
	var roof_len := (span_x + 1.0) if ridge_along_x else (span_z + 1.0)
	for side_sign in [-1.0, 1.0]:
		var slope_box := _add_visual_box(
			roof_group,
			"Slope_%d" % int(side_sign + 2.0),
			Vector3(0.0, ridge_height * 0.5, side_sign * half_span * 0.5) if ridge_along_x else Vector3(side_sign * half_span * 0.5, ridge_height * 0.5, 0.0),
			Vector3(roof_len, 0.34, slope_len) if ridge_along_x else Vector3(slope_len, 0.34, roof_len),
			_materials["slate_roof"]
		)
		if ridge_along_x:
			slope_box.rotation.x = side_sign * slope_angle
		else:
			slope_box.rotation.z = -side_sign * slope_angle
	_add_visual_box(
		roof_group,
		"RidgeBeam",
		Vector3(0.0, ridge_height + 0.08, 0.0),
		Vector3(roof_len + 0.25, 0.44, 0.44) if ridge_along_x else Vector3(0.44, 0.44, roof_len + 0.25),
		_materials["oak_dark"]
	)
	var gable_steps := 6
	for step_idx in gable_steps:
		var frac := (float(step_idx) + 0.5) / float(gable_steps)
		var step_y := frac * ridge_height
		var step_w := (1.0 - frac) * half_span * 2.0
		if step_w < 0.4:
			continue
		for end_sign in [-1.0, 1.0]:
			var end_pos := Vector3(end_sign * (span_x * 0.5 - 0.2), step_y, 0.0) if ridge_along_x else Vector3(0.0, step_y, end_sign * (span_z * 0.5 - 0.2))
			var end_size := Vector3(0.55, ridge_height / float(gable_steps) + 0.08, step_w) if ridge_along_x else Vector3(step_w, ridge_height / float(gable_steps) + 0.08, 0.55)
			_add_visual_box(roof_group, "Gable_%d_%d" % [step_idx, int(end_sign + 2.0)], end_pos, end_size, _materials["plaster_wall"])
