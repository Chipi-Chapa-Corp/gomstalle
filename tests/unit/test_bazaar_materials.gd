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

func _banquet_bounds(piece: Node3D) -> AABB:
	var visual := piece.find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D
	var vertices: PackedVector3Array = piece.transform * visual.transform * visual.mesh.get_faces()
	var bounds := AABB(vertices[0], Vector3.ZERO)
	for vertex in vertices:
		bounds = bounds.expand(vertex)
	return bounds

func test_banquet_stands_rest_on_the_floor_outside_the_aisle() -> void:
	var town := BazaarMap.new()
	town._init_materials()
	town._build_ground_floor_and_perimeter()
	town._build_stylized_architecture_and_dressing()
	var carpet := town.get_node("GroundAndPerimeter/BanquetCarpet") as MeshInstance3D
	var floorboards := town.get_node("GroundAndPerimeter/BanquetFloorOverlay") as MeshInstance3D
	var aisle := (carpet.transform * carpet.get_aabb()).grow(0.1)
	var floor_top := (floorboards.transform * floorboards.get_aabb()).end.y
	for side in ["W", "E"]:
		var stand := town.get_node("StylizedCastleDressing/BanquetFloorStand%s" % side) as Node3D
		var bounds := _banquet_bounds(stand)
		assert_false(bounds.intersects(aisle))
		assert_almost_eq(bounds.position.y, floor_top, 0.002)
	town.free()

func test_banquet_and_market_lights_align_with_their_fixtures() -> void:
	var town := BazaarMap.new()
	town._init_materials()
	town._build_banquet_hall()
	town._build_awnings()
	town._build_burrow_arch(town, BazaarLayout.BURROW_POS)
	town._build_landmarks_lighting()
	for side: String in ["west", "mid", "east"]:
		var glass := town.get_node("AwningPosts/awning_%s/CanopyLanternGlow" % side) as MeshInstance3D
		var source := town.get_node("LandmarkLights/PlazaAwningLantern%s" % side.left(1).to_upper()) as OmniLight3D
		assert_eq(source.position, glass.position)
	var beams := town.get_node("BanquetHall").find_children("Chandelier*", "StaticBody3D", false, false)
	assert_false(beams.is_empty())
	var sides := ["W", "Mid", "E"]
	for index in sides.size():
		var chain := town.get_node("BanquetHall/ChandelierChain_%d" % index) as MeshInstance3D
		var lamp := town.get_node("BanquetHall/WroughtChandelier_%d" % index) as Node3D
		var light := town.get_node("LandmarkLights/BanquetChandelier%s" % sides[index]) as OmniLight3D
		var half_length := (chain.mesh as CylinderMesh).height * 0.5
		assert_almost_eq(chain.position.y + half_length, BazaarMap.BANQUET_CEILING_Y, 0.001)
		assert_true((chain.position - Vector3.UP * half_length).is_equal_approx(lamp.position))
		var bounds := _banquet_bounds(lamp)
		assert_true(bounds.has_point(light.position))
		for beam in beams:
			assert_false(bounds.intersects(_banquet_bounds(beam)))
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
