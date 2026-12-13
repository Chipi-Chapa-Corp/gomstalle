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
	var feet: Array[Node3D] = [model.find_child("FootWest"), model.find_child("FootEast")]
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
	troll.animate(0.7, 0.0, &"stone", 0.61)
	var frozen: Dictionary[Node3D, Transform3D] = {}
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
		frozen[mesh] = mesh.global_transform
	troll.animate(1.0, 0.0, &"stone", 1.0)
	for mesh in frozen:
		_expect(mesh.global_transform.is_equal_approx(frozen[mesh]), "Petrified troll moved")
	for failure in failures:
		push_error(failure)
	print("Troll motion failures ", failures.size())
	quit(int(not failures.is_empty()))

func _grab(hand: MeshInstance3D, captives: int) -> void:
	var previous := troll.grip_position()
	for frame in range(1, 126):
		var phase := frame / 100.0
		if frame == 55:
			troll.set_captives(captives)
		if frame <= 100:
			troll.animate(Night.GRAB_TIME / 100, 0.0, &"grab", phase)
		else:
			troll.animate(Night.GRAB_TIME / 100, 0.0, &"idle", 0.0)
		var grip := troll.grip_position()
		var palm := hand.to_local(troll.to_global(grip))
		_expect(palm.distance_to(Vector3(0, -0.45, -0.36)) < TOLERANCE, "Grip detached from palm")
		_expect(grip.distance_to(previous) < 0.3, "Hand snapped during grab")
		previous = grip
		if frame <= 55:
			_expect(hand.to_global(Vector3(0, -1.02, 0)).y > troll.position.y, "Fingers swept through ground")
		if frame >= 55 and frame <= 60:
			_expect(grip.distance_to(Vector3(0, 0.5, 2)) < TOLERANCE, "Grip missed gnome during contact")
		if frame == 55:
			_expect(hand.get_blend_shape_value(0) > 0.5, "Grip closed before impact")
		if frame >= 61 and frame <= 84:
			_expect(hand.get_blend_shape_value(1) > 0.9, "Fingers did not hold gnome")
		if frame == 75:
			_expect(grip.x > 1.5 and grip.y > 1.5, "Gnome pulled through torso")
		if frame == 87:
			var offset := grip - troll.sack_position()
			_expect(offset.x > 0.5 and offset.y > 0.5 and offset.length() < 1.25, "Grip missed sack")
		if frame == 93:
			_expect(hand.get_blend_shape_value(0) > 0.4, "Fingers did not release gnome")

func _expect(condition: bool, message: String) -> void:
	if not condition and message not in failures:
		failures.append(message)
