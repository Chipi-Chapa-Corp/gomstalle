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
	for offset: float in [-0.25, -0.084, 0.084, 0.25]:
		var center := hand.to_local(lantern.to_global(Vector3.BACK * offset))
		for direction: Vector3 in [Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
			var hit := skin.intersect_segment(center, center + direction * 0.145)
			_expect(not hit.is_empty(), "Missing finger around handle at %s toward %s" % [offset, direction])
			if not hit.is_empty():
				_expect(center.distance_to(hit.position) > 0.048, "Handle cuts through finger at %s" % offset)

func _expect(condition: bool, message: String) -> void:
	if not condition and message not in failures:
		failures.append(message)
