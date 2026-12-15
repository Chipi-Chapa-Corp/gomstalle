extends SceneTree

const Hands := preload("hands.gd")
const Elder := preload("troll.gd")
const Night := preload("../night.gd")
const Map := preload("../clearing.gd")
const Paths := preload("../paths.gd")
const STEP := Night.GRAB_TIME / 100.0

var lens := Camera3D.new()
var hands := Hands.new()
var elder := Elder.new()
var lantern := preload("lantern.gd").new()
var failures := PackedStringArray()

func _initialize() -> void:
	_exercise.call_deferred()

func _exercise() -> void:
	root.add_child(elder)
	elder.position = Vector3(3.0, 0.0, 8.0)
	elder.rotation.y = PI + 0.87
	elder.setup()
	root.add_child(lens)
	lens.fov = 74.0
	lens.set_cull_mask_value(19, false)
	lens.add_child(hands)
	hands.setup(elder)
	elder.add_child(lantern)
	lantern.setup(elder, elder._sides[0].hand)
	_check_carry(elder._sides[0].hand)
	_expect(elder._lantern.get_parent() == lantern, "Lantern stayed on belt")
	_expect(hands.find_children("*", "MeshInstance3D", true, false).is_empty(), "Camera owns duplicate geometry")
	for mesh: MeshInstance3D in elder.find_children("*", "MeshInstance3D", true, false):
		var occluding := mesh == elder._body or mesh == elder._head or elder._head.is_ancestor_of(mesh)
		_expect(bool(mesh.layers & lens.cull_mask) != occluding, "Wrong first-person visibility for " + mesh.name)
	for side in elder._sides:
		var trouser: MeshInstance3D = side.thigh
		var surface := trouser.mesh.generate_triangle_mesh()
		for angle in 8:
			var point := Vector3.RIGHT.rotated(Vector3.UP, TAU * angle / 8) * 0.13
			var hit := surface.intersect_segment(point + Vector3.UP * 0.5, point)
			_expect(not hit.is_empty(), "Trousers open in downward view")
	elder.animate(0, 0, &"idle", 0)
	var boot := elder._sides[0].foot.global_position
	hands.sniff(0.47)
	_expect(boot.distance_to(elder._sides[0].foot.global_position) < 0.001, "Sniff displaced planted boot")
	for pitch: float in [-1.42, -0.65, -0.32, 0.0, 0.95]:
		_grab(pitch, elder.to_global(Vector3(0, 0.5, Night.REACH)))
		_grab(pitch, Vector3.INF)
	for offset: Vector2 in [Vector2(0, 0.76), Vector2(-0.62, 0.92), Vector2(-1.16, 1.89), Vector2(-1.08, 2.62), Vector2(1.16, 1.89), Vector2(0, 3.24)]:
		_grab(-0.65, elder.to_global(Vector3(offset.x, 0.5, offset.y)))
	_obstacles()
	for failure in failures:
		push_error(failure)
	print("First-person grip failures ", failures.size())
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

func _grab(pitch: float, waist: Vector3) -> void:
	lens.rotation = Vector3(pitch, 0.87, 0)
	var aim := lens.basis
	var origin := elder.position + Vector3.UP * 3.14
	var previous := origin
	for tick in 130:
		var phase := tick / 100.0
		var action := &"grab" if tick <= 100 else &"idle"
		var target := waist if tick < 99 else Vector3.INF
		elder.set_target(target)
		elder.animate(STEP, 0.0, action, phase)
		lantern.pose(STEP)
		var grip := elder.to_global(elder.grip_position())
		lens.position = origin
		hands.pose(0, action, phase, STEP if tick else 0.0, target)
		_expect(aim.is_equal_approx(lens.basis), "Camera animation overrode player aim")
		_expect(grip.is_equal_approx(elder.to_global(elder.grip_position())), "Camera moved the world hand")
		_expect(elder._sides[0].hand.to_global(lantern.GRIP).is_equal_approx(lantern.global_position), "Lantern slid from wrist")
		for side in elder._sides:
			var upper := Geometry3D.get_closest_point_to_segment(lens.global_position, side.arm.global_position, side.forearm.global_position)
			_expect(lens.global_position.distance_to(upper) > 0.54, "Camera entered shoulder")
		if tick:
			_expect(previous.distance_to(lens.position) < 0.13, "Camera snapped")
		previous = lens.position
		if tick == 55:
			_expect(lens.position.y < 2.8, "Troll did not lean in")
			if pitch == -0.65:
				_expect(lens.is_position_in_frustum(grip), "Contact outside default view")
		if tick == 129:
			_expect(absf(lens.position.y - origin.y) < 0.05, "Camera remained crouched")

func _obstacles() -> void:
	var paths := Paths.new()
	elder.rotation.y = PI
	lens.rotation = Vector3(-1.42, 0, 0)
	for landmark: Vector2 in [Map.MILL, Map.ROOTS[1], Map.CAPS[10]]:
		var approach := paths.slide(landmark + Vector2.DOWN * 4, Vector2.UP * 3, true)
		elder.position = Map.point(approach)
		for phase: float in [0.0, 0.55]:
			elder.animate(0, 0, &"grab", phase)
			lens.position = Map.point(approach, 3.14)
			hands.pose(0, &"grab", phase, 0)
			var eye := Vector2(lens.position.x, lens.position.z)
			for solid in paths._troll.solids:
				_expect(solid.push(eye, 0.5).is_equal_approx(eye), "Downward camera clipped through scenery")

func _expect(condition: bool, message: String) -> void:
	if not condition and message not in failures:
		failures.append(message)
