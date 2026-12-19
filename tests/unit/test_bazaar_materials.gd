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
