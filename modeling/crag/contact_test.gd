extends "res://modeling/elder/grip_test.gd"

func _run() -> void:
	var troll := preload("res://scenes/dawn/troll/troll.gd").new()
	troll.kind = troll.Abilities.CRAG
	root.add_child(troll)
	troll.setup()
	troll.add_child(lantern)
	lantern.setup(troll, troll._sides[0].hand)
	var dressed := preload("res://scenes/dawn/troll/troll.gd").new()
	root.add_child(dressed)
	dressed.setup()
	var carried := preload("res://scenes/dawn/troll/lantern.gd").new()
	dressed.add_child(carried)
	carried.setup(dressed, dressed._sides[0].hand)
	dressed.dress(troll.kind)
	carried.pose(0.0)
	var direct := troll._lantern as MeshInstance3D
	var switched := dressed._lantern as MeshInstance3D
	print("Lamp direct ", direct.get_aabb().size, " dressed ", switched.get_aabb().size)
	_expect(direct.get_aabb().is_equal_approx(switched.get_aabb()), "Lamp changes size on dressing")
	_expect(lantern.global_transform.is_equal_approx(carried.global_transform), "Handle changes position on dressing")
	var anchor := dressed._sack.position
	for load_count in [0, 3]:
		dressed.set_captives(load_count)
		dressed.animate(0.8, 0, &"idle", 0)
		for tick in 61:
			dressed.animate(1.0 / 60.0, 0, &"stoop", tick / 60.0)
			var travel: Vector3 = dressed._surface.get_shader_parameter(&"sack_travel")
			_expect((anchor + travel).is_equal_approx(dressed._sack.position), "Sack tab separates during stoop")
		_expect(dressed._sack.position.is_equal_approx(anchor), "Sack does not return to guide")
	dressed.free()
	for side in troll._sides:
		var boot := side.foot as MeshInstance3D
		var heel := 0
		var ball := 0
		var low := INF
		for vertex: Vector3 in boot.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var height := boot.to_global(vertex).y
			low = minf(low, height)
			if absf(height) < 0.0001:
				heel += int(vertex.z < -0.1)
				ball += int(vertex.z > 0.25)
		print(boot.name, " heel ", heel, " ball ", ball, " floor ", low)
		_expect(heel > 2 and ball > 2 and low > -0.0001, "Unsupported sole")
	for pose: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE]:
		lantern.pose(1.0, pose.x, pose.y)
		_check_carry(troll._sides[0].hand)
	for side in troll._sides:
		var shin := side.shin as MeshInstance3D
		var leather: PackedVector3Array = shin.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for action in [&"idle", &"run", &"roar", &"grab", &"stoop"]:
			var low := INF
			var worst := Vector3.ZERO
			var phase := 0
			for tick in 61:
				troll.animate(1.0 / 60.0, 3.3 if action == &"run" else 0.0, action, tick / 60.0)
				var local := side.foot.transform.affine_inverse() * leather
				for index in local.size():
					if local[index].y < low:
						low = local[index].y
						worst = leather[index]
						phase = tick
			print(shin.name, " ", action, " lowest quarter ", low, " at ", worst, " tick ", phase)
			_expect(low > -0.21, "Shaft under arch in " + str(action))
	for failure in failures:
		push_error(failure)
	print("Crag contact failures ", failures.size())
	quit(int(not failures.is_empty()))
