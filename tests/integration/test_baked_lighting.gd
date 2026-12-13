extends GutTest

func test_cached_castle_keeps_dynamic_chairs_and_independent_portal_floor() -> void:
	var dressing := CastleDressing.new()
	dressing.baked_scene = load("res://assets/lighting/castle.scn")
	add_child_autofree(dressing)
	assert_true(dressing.uses_baked_lighting)
	var chairs := dressing.find_children("*", "RigidBody3D", true, false)
	assert_gt(chairs.size(), 0)
	for chair in chairs:
		assert_true(chair.has_method("get_is_carried"))
		assert_true(chair.get_parent().has_node("MultiplayerSynchronizer"))
		assert_eq(chair.get_node("Mesh").gi_mode, GeometryInstance3D.GI_MODE_DYNAMIC)
	var floors := dressing.get_node("Floors")
	var first_floor: MeshInstance3D = floors.get_child(0)
	var second_floor: MeshInstance3D = floors.get_child(1)
	var coordinates := String(first_floor.name).split("_")
	var cell := Vector3i(int(coordinates[1]), int(coordinates[2]), int(coordinates[3]))
	var lightmap: LightmapGI = dressing.get_node("LightmapGI")
	var baked_users := lightmap.light_data.get_user_count()
	var finish := StandardMaterial3D.new()
	first_floor.material_override = finish
	assert_same(dressing.open_baked_floor(cell), finish, "The sliding surface keeps the room's floor finish")
	assert_false(first_floor.visible)
	assert_true(second_floor.visible)
	assert_eq(lightmap.light_data.get_user_count(), baked_users, "Opening one portal tile must preserve every other mesh lightmap")
	assert_gt(baked_users, floors.get_child_count())

func test_sliding_wood_and_stone_keep_their_grain_after_leaving_the_room() -> void:
	var world: Node3D = load("res://scenes/world/scene.tscn").instantiate()
	world.set_script(null)
	world.get_node("UI").free()
	add_child_autofree(world)
	world.add_child(preload("res://scenes/world/castle_light.gd").new())
	var dressing: CastleDressing = world.get_node("CastleDressing")
	var floors := dressing.get_node("Floors")
	var grid: GridMap = world.get_node("GridMap")
	for room in ["The Midnight Library", "The Armory", "The Portrait Gallery"]:
		var tiles := floors.get_children().filter(func(tile: MeshInstance3D): return CastleDressing.get_room_name(tile.position) == room)
		var first: MeshInstance3D = tiles[0]
		var shared: ShaderMaterial = tiles[1].material_override
		assert_same(first.material_override, shared, room)
		var cell := grid.local_to_map(grid.to_local(first.global_position))
		var moving := dressing.open_baked_floor(cell) as ShaderMaterial
		assert_same(moving.shader, shared.shader, room)
		assert_same(moving.get_shader_parameter(&"grain"), shared.get_shader_parameter(&"grain"), room)
		assert_eq(moving.get_shader_parameter(&"room"), shared.get_shader_parameter(&"room"), room)
		assert_true(moving.get_shader_parameter(&"sliding"), room)
		assert_eq(moving.get_shader_parameter(&"floor_origin"), Vector2(first.position.x, first.position.z), room)
		assert_ne(shared.get_shader_parameter(&"sliding"), true, room)
