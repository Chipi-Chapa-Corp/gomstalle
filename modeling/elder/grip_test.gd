extends SceneTree

var lantern := preload("res://scenes/dawn/troll/lantern.gd").new()
var failures := PackedStringArray()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var elder := preload("res://scenes/dawn/troll/troll.gd").new()
	root.add_child(elder)
	elder.setup()
	elder.add_child(lantern)
	lantern.setup(elder, elder._sides[0].hand)
	for pose: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE]:
		lantern.pose(1.0, pose.x, pose.y)
		_check_carry(elder._sides[0].hand)
	for failure in failures:
		push_error(failure)
	print("Carry failures ", failures.size())
	quit(int(not failures.is_empty()))

func _check_carry(hand: MeshInstance3D) -> void:
	var mesh := hand.mesh as ArrayMesh
	var surface := mesh.surface_get_arrays(0)
	var positions: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var posed := positions.duplicate()
	var shapes := mesh.surface_get_blend_shape_arrays(0)
	for index in shapes.size():
		var target: PackedVector3Array = shapes[index][Mesh.ARRAY_VERTEX]
		for vertex in posed.size():
			var delta := target[vertex]
			if mesh.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED:
				delta -= positions[vertex]
			posed[vertex] += delta * hand.get_blend_shape_value(index)
	var faces := PackedVector3Array()
	for index in surface[Mesh.ARRAY_INDEX]:
		faces.append(posed[index])
	var skin := TriangleMesh.new()
	skin.create_from_faces(faces)
	var handle := lantern.mesh.generate_triangle_mesh()
	for offset: float in [-0.25, -0.084, 0.084, 0.25]:
		var origin := Vector3.BACK * offset
		var center := hand.to_local(lantern.to_global(origin))
		for angle in 13:
			if angle > 10 and offset != 0.25:
				continue
			var radial := Vector3.BACK.rotated(Vector3.RIGHT, angle * TAU / 16)
			var endpoint := center + radial * 0.145
			var hit := skin.intersect_segment(center, endpoint)
			var brass := handle.intersect_segment(origin, lantern.to_local(hand.to_global(endpoint)))
			var location := "%s, sector %s" % [offset, angle]
			_expect(not hit.is_empty() and not brass.is_empty(), "Missing contact at " + location)
			if not hit.is_empty() and not brass.is_empty():
				var gap := center.distance_to(hit.position) - origin.distance_to(brass.position)
				_expect(absf(gap) < 0.006, "Grip gap %s at %s" % [gap, location])

func _expect(condition: bool, message: String) -> void:
	if not condition and message not in failures:
		failures.append(message)
