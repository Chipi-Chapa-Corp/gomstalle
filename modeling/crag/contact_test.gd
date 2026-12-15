extends "res://modeling/elder/grip_test.gd"

func _run() -> void:
	var troll := preload("res://scenes/dawn/troll/troll.gd").new()
	troll.kind = 1
	root.add_child(troll)
	troll.setup()
	troll.add_child(lantern)
	lantern.setup(troll, troll._sides[0].hand)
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
			var source := Vector3.ZERO
			var normal := Vector3.ZERO
			for tick in 61:
				troll.animate(1.0 / 60.0, 3.3 if action == &"run" else 0.0, action, tick / 60.0)
				var local := side.foot.transform.affine_inverse() * leather
				for point in local:
					if point.y < low:
						low = point.y
						source = side.foot.transform * point
						normal = side.foot.basis.y
			print(shin.name, " ", action, " lowest quarter ", low, " ", source, " ", normal)
			_expect(low > -0.21, "Shaft under arch in " + str(action))
	for failure in failures:
		push_error(failure)
	print("Crag contact failures ", failures.size())
	quit(int(not failures.is_empty()))
