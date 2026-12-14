extends GutTest

func test_each_room_has_window_light_without_blocking_navigation() -> void:
	var cloister: Node3D = CastleDressing.CLOISTER.instantiate()
	add_child_autofree(cloister)
	assert_true(cloister.find_children("*", "CollisionObject3D", true, false).is_empty())
	assert_true(cloister.find_children("*", "NavigationRegion3D", true, false).is_empty())
	var rooms: Array[String] = []
	for light: OmniLight3D in cloister.find_children("*", "OmniLight3D", true, false):
		var room := CastleDressing.get_room_name(light.global_position)
		assert_false(light.shadow_enabled, room)
		assert_true(light.distance_fade_enabled, room)
		assert_eq(light.light_bake_mode, Light3D.BAKE_DISABLED, room)
		rooms.append(room)
	for room in CastleDressing.ROOM_NAMES:
		assert_has(rooms, room)
	var footprint := Rect2()
	for bounds in CastleDressing.ROOM_BOUNDS:
		footprint = footprint.merge(bounds)
	var walls := footprint.grow(1.0)
	for batch: MeshInstance3D in cloister.find_children("*", "MeshInstance3D", true, false):
		assert_gt(batch.visibility_range_end, 0.0, batch.name)
		assert_eq(batch.mesh.get_surface_count(), 1, batch.name)
		var bounds := batch.global_transform * batch.get_aabb()
		var area := Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)
		assert_true(walls.encloses(area), "%s extends beyond the outer walls" % batch.get_path())

func test_opening_a_portal_cuts_through_the_clock_and_library_carpet() -> void:
	for baked in [false, true]:
		var world: Node3D = load("res://scenes/world/scene.tscn").instantiate()
		world.set_script(null)
		for child in world.get_children():
			if child.name not in [&"GridMap", &"CastleDressing"]:
				child.free()
		var dressing: CastleDressing = world.get_node("CastleDressing")
		if not baked:
			dressing.baked_scene = null
		add_child_autofree(world)
		assert_eq(dressing.uses_baked_lighting, baked)
		var grid: GridMap = world.get_node("GridMap")
		var ornaments := dressing.get_node("Cloister/Inlays").get_children()
		assert_false(ornaments.is_empty())
		for opening in [Vector4(0, 0, 4, 4), Vector4(-26, -2, 2, 2)]:
			var position_value := Vector3(opening.x, 0, opening.y)
			var cell := grid.local_to_map(grid.to_local(position_value))
			dressing.open_baked_floor(cell)
			for ornament: MeshInstance3D in ornaments:
				assert_eq(ornament.get_instance_shader_parameter(&"open_tile"), opening, ornament.name)
				assert_eq(ornament.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, ornament.name)
