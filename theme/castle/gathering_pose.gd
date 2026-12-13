extends WardrobePose

var attention := false
var peer_id := 0
var _facing: float
var _focus := 0.0
var _entrance := 0.0
var _gesture := 4.0

func _init(slot: int, yaw: float) -> void:
	_time = slot * 1.81
	_facing = -yaw

func welcome(peer: int) -> void:
	peer_id = peer
	_entrance = 0.0 if peer > 0 else 1.13
	_gesture = 4.0

func consider() -> void:
	_gesture = 0.0

func _process_modification_with_delta(delta: float) -> void:
	_time += delta
	_entrance += delta
	_gesture += delta
	_focus = move_toward(_focus, 1.0 if attention else 0.0, delta * (2.1 if attention else 1.25))
	var greet := smoothstep(0.0, 1.0, _focus)
	var glance := (smoothstep(0.0, 0.8, _gesture) - smoothstep(1.95, 3.1, _gesture)) * (1.0 - greet)
	var lift := (smoothstep(0.23, 1.21, _gesture) - smoothstep(1.77, 3.52, _gesture)) * (1.0 - greet)
	var breath := sin(_time * (1.47 + 0.093 * outfit_index))
	var lean := 0.055 * lift + 0.018 * breath
	var outfit: String = CharacterLooks.ADVENTURERS[outfit_index]
	var stance := Vector3(-0.02, 0.35 + breath * 0.005, -0.04)
	var twist := -0.17
	var face := Vector3(0.07, 0.14 * _facing, -0.03)
	match outfit:
		"Star Mage":
			twist = -0.26
			face += Vector3(0.12 * glance, 0.24 * glance, 0.09)
		"Moss Rogue":
			stance += Vector3(-0.035, -0.045, 0.025)
			twist = -0.43
			lean += 0.145
			face += Vector3(0.035 - 0.15 * glance, -0.35 * glance, 0.12 - 0.08 * glance)
		CharacterRig.DAWN_KNIGHT:
			face += Vector3(0.15 * glance, 0.12 - 0.16 * glance, 0.0)
		"Bear Barbarian":
			face += Vector3(-0.04 + 0.06 * glance, -0.09 - 0.18 * glance, 0.07)
		"Sun Alchemist":
			face += Vector3(0.01 - 0.12 * glance, -0.09 + 0.44 * glance, 0.16 * glance)
		"Storm Bard":
			face += Vector3(-0.07 * glance, 0.21 * glance, -0.05 - 0.09 * glance)
	_rig.shift(stance, Vector3(0, twist * 0.5, 0.025))
	_rig.plant(_rig.left, Vector3(0.24, 0.145, 0.12))
	_rig.plant(_rig.right, Vector3(-0.25, 0.145, -0.14))
	_rig.tilt(_rig.spine, Vector3(0.025 + lean, twist * 0.5, -0.064))
	_rig.tilt(_rig.chest, Vector3(0.012 * breath, 0.25 * face.y, 0.028))
	face = face.lerp(Vector3(-0.08, 0.39 * _facing, 0.015), greet)
	face.x += 0.08 * (smoothstep(0.1, 0.43, _entrance) - smoothstep(0.43, 1.13, _entrance)) - 0.014 * breath
	_rig.orient(_rig.head, Quaternion.from_euler(face))
	var right := _rig.right
	var left := _rig.left
	if outfit in [CharacterRig.DAWN_KNIGHT, "Star Mage"]:
		var waist := get_skeleton().get_bone_global_pose(_rig.spine)
		var palm := Basis.from_euler(Vector3(2.49, 0.54, 0.0)) * Basis(Vector3.UP, -1.34)
		_rig.place_hand(right)
		_rig.reach(right, waist * Vector3(-0.36, 0.214, 0.133), Vector3(-1, -0.6, -1.28), waist.basis * palm)
	else:
		_arm(right, Vector3(-0.83, -0.93, -0.32), Vector3(-0.16, -0.91, 0.54), Vector3(-0.1, 0.35, 1.0))
	match outfit:
		"Star Mage":
			_arm(left, Vector3(0.8, -0.96, 0.21), Vector3(-0.18, -0.08 + 0.23 * lift, 1.0), Vector3(0.39, 1.0, 0.24 - 0.12 * lift), -2.19)
		"Moss Rogue":
			_arm(left, Vector3(0.39, -0.91, 0.43), Vector3(-0.29, -0.11 + 0.24 * lift, 0.93), Vector3(0.43, 0.94, 0.16), -2.01)
		CharacterRig.DAWN_KNIGHT:
			_arm(left, Vector3(0.98, -0.88, 0.24), Vector3(0.29, -0.23, 1.0), Vector3(0.04, 1.0, -0.09), -1.24, true)
		"Bear Barbarian":
			_arm(left, Vector3(0.63, -0.99, 0.32), Vector3(-0.1, -0.23, 0.94), Vector3(0.48, 1.0, 0.11), -2.01)
		"Sun Alchemist", "Storm Bard":
			var raise := lift * 0.42 if outfit == "Storm Bard" else lift
			_arm(left, Vector3(0.78, -0.97 + 0.29 * raise, 0.47), Vector3(0.15, -0.07 + 0.54 * raise, 0.96), Vector3(0.26 + 0.12 * raise, 1.0, -0.17), -2.02)
