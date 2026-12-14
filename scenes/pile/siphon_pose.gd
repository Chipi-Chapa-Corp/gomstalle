extends RefCounted

const Pile := preload("res://scenes/pile/script.gd")

var _weight := 0.0
var _pull := 0.0

func apply(character: CharacterBody3D, rig: CharacterRig, delta: float) -> void:
	var source := character.task_focus as Pile
	var active := is_instance_valid(source) and source.participant == character
	_weight = move_toward(_weight, 1.0 if active else 0.0, delta * (5.0 if active else 6.5))
	if _weight <= 0.0 or character.is_dead or character.is_stunned:
		return
	if active:
		_pull = smoothstep(0.52, 1.0, source.progress)
	var weight := smoothstep(0.0, 1.0, _weight)
	var lift := sin(_pull * PI)
	if character.velocity.length_squared() < 0.25:
		rig.shift(Vector3(0, 0.36 + 0.06 * _pull, 0.07 - 0.12 * _pull), Vector3(0, 0.18, 0), weight)
		rig.plant(rig.left, Vector3(0.24, 0.145, -0.22), 0.12, weight)
		rig.plant(rig.right, Vector3(-0.2, 0.145, 0.23), 0.0, weight)
	rig.orient(rig.spine, Quaternion.from_euler(Vector3(0.18 - _pull * 0.3, 0.19, -0.06)), weight)
	rig.orient(rig.chest, Quaternion.from_euler(Vector3(0.11 - _pull * 0.18, 0.45 - _pull * 0.58, -0.1)), weight)
	rig.orient(rig.head, Quaternion.from_euler(Vector3(0.04 + _pull * 0.34, -0.12, 0.08)), weight)
	rig.aim(rig.left.arm, Vector3(0.81, -0.78, -0.95), weight)
	rig.aim(rig.left.forearm, Vector3(0.33, -0.45, 0.9), weight)
	var shield: bool = CharacterLooks.ADVENTURERS[character.looks.outfit_index] == CharacterRig.DAWN_KNIGHT
	rig.place_hand(rig.left, Vector3(0.31, 1, -0.46), weight, shield, -0.38 if shield else 0.0)
	var wrist := Vector3(-0.25, 1.28, 0.79).lerp(Vector3(-0.14, 1.06, 0.32), _pull)
	wrist += Vector3(-0.13, 0.19, 0.0) * lift
	var palm := Basis.from_euler(Vector3(1.05 - _pull * 0.8, 0.25, -0.4 - _pull))
	rig.reach(rig.right, wrist, Vector3(-1, -0.9, -0.56), palm, weight)
	if active:
		source.hand_position = rig.skeleton.to_global(rig.skeleton.get_bone_global_pose(rig.right.grip).origin)
