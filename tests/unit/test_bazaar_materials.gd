extends GutTest

func test_map_reentry_reuses_the_surface_palette() -> void:
	var first_map := BazaarMap.new()
	first_map._init_materials()
	var wall_id: int = BazaarMap._materials["stone_wall"].get_instance_id()
	var lantern_id: int = BazaarMap._materials["lantern_glow"].get_instance_id()
	first_map.free()

	var next_map := BazaarMap.new()
	next_map._init_materials()
	assert_eq(BazaarMap._materials["stone_wall"].get_instance_id(), wall_id)
	assert_eq(BazaarMap._materials["lantern_glow"].get_instance_id(), lantern_id)
	next_map.free()

func test_stone_finishes_share_filtered_maps() -> void:
	var town := BazaarMap.new()
	town._init_materials()
	var wall: ShaderMaterial = BazaarMap._materials["stone_wall"]
	var trim: ShaderMaterial = BazaarMap._materials["stone_trim"]
	for channel in ["pigment", "relief", "finish"]:
		var texture: Texture2D = wall.get_shader_parameter(channel)
		assert_eq(texture, trim.get_shader_parameter(channel))
		assert_true(texture.get_image().has_mipmaps())
	assert_ne(wall.get_shader_parameter("tint"), trim.get_shader_parameter("tint"))
	town.free()

func test_moonlight_shines_from_the_visible_moon() -> void:
	var town := BazaarMap.new()
	town._init_materials()
	town._build_environment()
	var light := town.get_node("Moonlight") as DirectionalLight3D
	var moon := town.get_node("FullMoon") as MeshInstance3D
	assert_almost_eq(light.basis.z.dot(moon.position.normalized()), 1.0, 0.0001)
	town.free()

func test_metal_cache_distinguishes_roughness_channels_without_retaining_textures() -> void:
	var town := BazaarMap.new()
	var original := BazaarMap._metal_variants
	BazaarMap._metal_variants = {}
	var pigment := GradientTexture1D.new()
	for index in 3:
		var mesh := MeshInstance3D.new()
		mesh.mesh = BoxMesh.new()
		var surface := StandardMaterial3D.new()
		surface.cull_mode = BaseMaterial3D.CULL_DISABLED
		surface.albedo_texture = pigment
		surface.roughness_texture = pigment
		if index == 2:
			surface.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mesh.material_override = surface
		town.add_child(mesh)
	town._retain_metal_variants(town)
	assert_eq(BazaarMap._metal_variants.size(), 2)
	for variant in BazaarMap._metal_variants.values():
		assert_null(variant.albedo_texture)
		assert_null(variant.roughness_texture)
	for mesh in town.get_children():
		assert_eq(mesh.material_override.albedo_texture, pigment)
	BazaarMap._metal_variants = original
	town.free()

func test_burrow_light_and_threshold_follow_the_escape_state() -> void:
	var town := BazaarMap.new()
	town._init_materials()
	town._build_burrow_arch(town, BazaarLayout.BURROW_POS)
	town._light_burrow()
	var disc: MeshInstance3D = town._burrow_visual["portal_disc"]
	var portal := disc.get_active_material(0) as StandardMaterial3D
	var ring: MeshInstance3D = town._burrow_visual["ground_ring"]
	var beam: MeshInstance3D = town._burrow_visual["beam"]
	town.set_burrow_open(false)
	var closed_energy := portal.emission_energy_multiplier
	assert_false(ring.visible)
	town.set_burrow_open(true)
	assert_true(ring.visible)
	assert_true(beam.visible)
	assert_gt(portal.emission_energy_multiplier, closed_energy)
	town.set_burrow_open(false)
	assert_false(beam.visible)
	assert_eq(portal.emission_energy_multiplier, closed_energy)
	town.free()
