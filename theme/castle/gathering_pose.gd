extends WardrobePose

var attention := false
var peer_id := 0
var _facing: float
var _focus := 0.0
var _entrance := 0.0

func _init(slot: int, yaw: float) -> void:
	_time = slot * 1.81
	_facing = -yaw

func welcome(peer: int) -> void:
	peer_id = peer
	_entrance = -absf(_facing) * 0.71

func _process_modification_with_delta(delta: float) -> void:
	super(delta)
	_entrance += delta
	_focus = move_toward(_focus, 1.0 if attention else 0.0, delta * 2.9)
	var greet := smoothstep(0.0, 1.0, _focus)
	var beat := sin(_time * 2.61)
	var turn := smoothstep(0.11, 0.83, sin(_time * 1.13)) * (1.0 - greet)
	var accent := smoothstep(0.48, 0.96, cos(_time * 1.13))
	var nod := sin(maxf(0.0, _entrance) * 5.9) * (1.0 - smoothstep(0.0, 0.98, _entrance))
	_rig.tilt(_rig.spine, Vector3(0.032 + 0.085 * turn, -0.071 * turn, 0.03 * beat))
	_rig.tilt(_rig.chest, Vector3(0.037 * beat, 0.06 * beat, -0.062 * turn))
	_rig.tilt(_rig.head, Vector3(0.16 * nod + 0.081 * turn - 0.13 * greet, _facing * (0.17 + 0.43 * greet) + 0.26 * beat, 0.09 * turn))
	var right := _rig.right
	var left := _rig.left
	var lift := maxf(accent, greet)
	match CharacterLooks.ADVENTURERS[outfit_index]:
		"Star Mage":
			_rig.tilt(_rig.head, Vector3(-0.066, -0.24 - 0.18 * accent, -0.038))
			_rig.aim(left.arm, Vector3(0.8, -0.96 + lift * 0.17, 0.21))
			_rig.aim(left.forearm, Vector3(-0.18, -0.18 + 0.24 * lift, 1.0))
			_rig.place_hand(left, Vector3(0.39, 1.0, 0.32 - 0.14 * lift), 1.0, false, -2.19)
		"Moss Rogue":
			_rig.aim(left.arm, Vector3(0.39, -0.91, 0.43))
			_rig.aim(left.forearm, Vector3(-0.29, -0.26 + 0.63 * lift, 0.93))
			_rig.place_hand(left, Vector3(0.43, 0.94, 0.23 - 0.29 * lift), 1.0, false, -2.01)
		"Sun Alchemist", "Storm Bard":
			var raise := lift * 0.66 if CharacterLooks.ADVENTURERS[outfit_index] == "Storm Bard" else lift
			_rig.aim(left.arm, Vector3(0.78, -0.97 + 0.41 * raise, 0.47))
			_rig.aim(left.forearm, Vector3(0.15, -0.12 + 0.6 * raise, 0.96))
			_rig.place_hand(left, Vector3(0.26 + 0.09 * beat, 1.0, -0.17), 1.0, false, -2.02)
			_rig.tilt(_rig.head, Vector3(-0.087, 0.32, 0.16) * lift)
		_:
			if CharacterLooks.ADVENTURERS[outfit_index] == "Bear Barbarian":
				_rig.aim(left.arm, Vector3(0.63, -0.99, 0.32))
				_rig.aim(left.forearm, Vector3(-0.1, -0.27 + 0.34 * lift, 0.94))
				_rig.place_hand(left, Vector3(0.48, 1.0, 0.11), 1.0, false, -2.01)
			_rig.aim(right.arm, Vector3(-0.92, -0.61, 0.41), lift)
			_rig.aim(right.forearm, Vector3(0.87, 0.72, 0.68), lift)
			if lift > 0.0:
				_rig.place_hand(right, Vector3(0.08, 1.0, 0.59), lift)
