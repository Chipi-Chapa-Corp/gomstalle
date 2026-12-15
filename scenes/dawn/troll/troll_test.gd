extends SceneTree

const Troll := preload("troll.gd")
const Night := preload("../night.gd")
const STEP := 1.0 / 60.0
const TOLERANCE := 0.0001

var troll := Troll.new()
var failures := PackedStringArray()

func _initialize() -> void:
	_exercise.call_deferred()

func _exercise() -> void:
	root.add_child(troll)
	troll.position = Vector3(3.0, 0.8, -4.7)
	troll.rotation.y = 1.25
	troll.setup()
	var model := troll.get_child(0)
	var feet: Array[MeshInstance3D] = [model.find_child("FootWest"), model.find_child("FootEast")]
	for boot in feet:
		_check_sole(boot)
	var hand: MeshInstance3D = model.find_child("HandEast")
	var sack: Node3D = model.find_child("Sack")
	for speed in range(1, 7):
		var planted := [false, false]
		for frame in 120:
			var previous := [feet[0].global_position, feet[1].global_position]
			troll.position += troll.basis.z * speed * STEP
			troll.animate(STEP, speed, &"run", 0.0)
			for index in feet.size():
				var foot := feet[index].global_position
				var height := foot.y - troll.position.y
				_expect(height >= 0.261 - TOLERANCE, "Boot below ground")
				var grounded := height < 0.261 + TOLERANCE
				if frame > 15 and grounded and planted[index]:
					_expect(foot.distance_to(previous[index]) < TOLERANCE, "Sliding planted boot")
				planted[index] = grounded
		_grab(hand, speed - 1)
		troll.animate(0.35, 0.0, &"idle", 0.0)
		var seat := sack.to_local(troll.to_global(troll.sack_position()))
		_expect(seat.distance_to(Vector3(0, -0.54, -0.43)) < TOLERANCE, "Captive outside moving sack")
	for direction in 16:
		var offset := Vector3.BACK.rotated(Vector3.UP, TAU * direction / 16.0) * 1.25
		_grab(hand, direction % Night.TROLL, offset)
	troll.animate(0.7, 0.0, &"stone", 0.61)
	var frozen: Dictionary[Node3D, Transform3D] = {}
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
		frozen[mesh] = mesh.global_transform
	troll.animate(1.0, 0.0, &"stone", 1.0)
	for mesh in frozen:
		_expect(mesh.global_transform.is_equal_approx(frozen[mesh]), "Petrified troll moved")
	var stem: Vector2 = Night.Map.CAPS[0]
	for turn in 96:
		troll.position = Night.Map.point(stem + Vector2.RIGHT.rotated(turn * 0.41) * (0.1 + 0.03 * turn))
		troll.rotation.y = turn * 0.83
		troll.animate(STEP, 0.0, &"idle", 0.0)
		for mesh in frozen:
			_expect(mesh.global_transform.is_finite(), "Troll pose broke beside a mushroom stem")
	for failure in failures:
		push_error(failure)
	print("Troll motion failures ", failures.size())
	quit(int(not failures.is_empty()))

func _check_sole(boot: MeshInstance3D) -> void:
	var faces := boot.mesh.get_faces()
	_expect(absf(boot.mesh.get_aabb().position.y + 0.261) < TOLERANCE, "Boot tread misses ground")
	for across in [-0.14, 0.0, 0.14]:
		for depth in [-0.19, 0.02, 0.21, 0.43]:
			var start := Vector3(across, -0.3, depth)
			var end := start + Vector3.UP * 0.16
			var covered := false
			for index in range(0, faces.size(), 3):
				if Geometry3D.segment_intersects_triangle(start, end, faces[index], faces[index + 1], faces[index + 2]) != null:
					covered = true
					break
			_expect(covered, "%s has an open sole at %s" % [boot.name, start])

func _grab(hand: MeshInstance3D, captives: int, offset := Vector3.ZERO) -> void:
	var forearm := hand.get_parent() as Node3D
	var center := Vector3(0, 0.5, Night.REACH)
	var last_snapshot := 100 if offset == Vector3.ZERO else 95
	for frame in range(1, 126):
		var phase := frame / 100.0
		var previous := troll.grip_position()
		var cuff := forearm.global_basis.get_rotation_quaternion()
		var wrist := hand.quaternion
		var facing := hand.global_basis.get_rotation_quaternion()
		if offset != Vector3.ZERO and frame <= 55:
			var moving := -offset if frame < 35 else offset * (phase / 0.55)
			troll.set_target(troll.to_global(center + moving))
		else:
			troll.set_target(Vector3.INF)
		if frame == 55:
			troll.set_captives(captives)
		if frame <= last_snapshot:
			troll.animate(Night.GRAB_TIME / 100, 0.0, &"grab", phase)
		else:
			troll.animate(Night.GRAB_TIME / 100, 0.0, &"idle", 0.0)
		if frame == 56:
			troll.animate(0.0, 0.0, &"grab", phase)
		var grip := troll.grip_position()
		var palm := hand.to_local(troll.to_global(grip))
		_expect(palm.distance_to(Vector3(0, -0.45, -0.36)) < TOLERANCE, "Grip detached from palm")
		_expect(grip.distance_to(previous) < 0.3, "Hand snapped during grab")
		_expect(hand.basis.y.angle_to(Vector3.UP) < 0.55, "Wrist bent too far from forearm")
		_expect(wrist.angle_to(hand.quaternion) < 0.06, "Wrist twisted inside cuff")
		_expect(cuff.angle_to(forearm.global_basis.get_rotation_quaternion()) < 0.16, "Forearm flipped during grab")
		_expect(facing.angle_to(hand.global_basis.get_rotation_quaternion()) < 0.14, "Hand flipped during grab")
		if frame <= 55:
			var little_tip := Vector3(0.385, -0.782, -0.173).lerp(Vector3(0.458, -0.835, 0.068), hand.get_blend_shape_value(0))
			_expect(hand.to_global(little_tip).y > troll.position.y, "Little finger clipped through ground")
			_expect(hand.to_global(Vector3(0, -1.02, 0)).y > troll.position.y, "Fingers swept through ground")
		if frame >= 55 and frame <= 60:
			_expect(grip.distance_to(center + offset) < TOLERANCE, "Grip missed gnome during contact at %s" % offset)
		if frame >= 55 and frame <= 87:
			_expect(absf(hand.quaternion.y) < 0.02, "Palm rolled independently of forearm")
		if frame == 55:
			_expect(hand.get_blend_shape_value(0) > 0.5, "Grip closed before impact")
		if frame >= 61 and frame <= 84:
			_expect(hand.get_blend_shape_value(1) > 0.9, "Fingers did not hold gnome")
		if frame == 66:
			_expect(hand.get_blend_shape_value(2) > 0.05, "Grip did not tighten during lift")
		if frame >= 71 and frame <= 78:
			_expect(grip.distance_to(Vector3(0.42, 1.5, 1.93)) < 0.02, "Gnome did not rise in front of troll")
		if frame == 89:
			_expect(grip.x > 1.5 and grip.y > 2.0, "Gnome pulled through torso")
		if frame == 97:
			var drop := grip - troll.sack_position()
			_expect(drop.x > 0.5 and drop.y > 0.5 and drop.length() < 1.25, "Grip missed sack")
		if frame == 98:
			_expect(hand.get_blend_shape_value(0) > 0.4, "Fingers did not release gnome")

func _expect(condition: bool, message: String) -> void:
	if not condition and message not in failures:
		failures.append(message)
