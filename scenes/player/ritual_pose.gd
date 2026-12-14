extends RefCounted

var _weight := 0.0
var _rig: CharacterRig
var _target := Vector3.ZERO
var _reading := false
var _brewing := false

func apply(character: CharacterBody3D, skeleton: Skeleton3D, delta: float) -> void:
	if not skeleton.is_inside_tree():
		return
	var focus := character.task_focus as RitualStation if is_instance_valid(character.task_focus) else null
	var active := focus != null and focus.is_inside_tree() and focus.artwork.participant == character
	_weight = move_toward(_weight, 1.0 if active else 0.0, delta * (3.4 if active else 5.5))
	if _weight <= 0.0:
		return
	if active:
		_target = skeleton.to_local(focus.artwork.hand_target)
		_reading = focus.kind == RitualArtwork.Kind.GRIMOIRE
		_brewing = focus.kind == RitualArtwork.Kind.CAULDRON
	if not _rig:
		_rig = CharacterRig.new(skeleton)
	var weight := smoothstep(0.0, 1.0, _weight)
	var across := clampf(_target.x + 0.2, -0.38, 0.38)
	var lift := _target.y - 1.11
	var lean := smoothstep(0.31, 0.67, _target.z) if _brewing else 0.0
	if character.velocity.length_squared() < 0.2:
		_rig.shift(Vector3(across * 0.16, 0.388, 0.032 + lean * 0.063), Vector3(0, 0.11, 0), weight)
		_rig.plant(_rig.left, Vector3(0.204, 0.145, -0.046), 0.0, weight)
		_rig.plant(_rig.right, Vector3(-0.2, 0.145, 0.116), 0.0, weight)
	_rig.orient(_rig.spine, Quaternion.from_euler(Vector3(0.13 - lift * 0.2 + lean * 0.14, 0.10, -across * 0.26)), weight)
	_rig.orient(_rig.chest, Quaternion.from_euler(Vector3(0.06 + lean * 0.13, 0.22 + across * 0.53 + lean * 0.12, -lift * 0.22)), weight)
	_rig.orient(_rig.head, Quaternion.from_euler(Vector3(0.37 if _brewing else 0.31 - lift * 0.58, _target.x * 0.48, -0.05)), weight)
	var shield: bool = CharacterLooks.ADVENTURERS[character.looks.outfit_index] == CharacterRig.DAWN_KNIGHT
	_rig.aim(_rig.left.arm, Vector3(0.79, -0.91, -0.74), weight)
	_rig.aim(_rig.left.forearm, Vector3(0.39, -0.32, 0.91), weight)
	_rig.place_hand(_rig.left, Vector3(0.3, 1.0, -0.42), weight, shield, -0.38 if shield else 0.0)
	_reach(weight)

func _reach(weight: float) -> void:
	var arm := _rig.right
	var skeleton := _rig.skeleton
	var shoulder := skeleton.get_bone_global_pose(arm.arm).origin
	var fingers := (_target - shoulder).normalized().lerp(Vector3.BACK, 0.12 if _reading else 0.3).normalized()
	var across := fingers.cross(Vector3.UP).normalized()
	var palm := Basis(across, fingers, across.cross(fingers))
	var contact := skeleton.get_bone_rest(arm.hand).origin + skeleton.get_bone_rest(arm.grip).origin
	if _reading:
		contact += Vector3(0, 0.125, -0.052)
	var wrist := _target - palm * contact
	_rig.reach(arm, wrist, Vector3(-1.0, -0.81, -0.32), palm, weight)
