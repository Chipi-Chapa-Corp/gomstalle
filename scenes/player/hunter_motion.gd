extends RefCounted

const Kind := HunterPower.Kind
const ACTIONS := [
	&"parameters/IW/Stun_OS/active", &"parameters/IW/Cheer_OS/active",
	&"parameters/IW/Jump_OS/active", &"parameters/IW/Land_OS/active", &"parameters/IW/Throw_OS/active"
]

static func apply(character: CharacterBody3D, rig: CharacterRig, time: float, motion: float, crouch: float, reach: float, drift: float) -> void:
	if character.is_stunned or is_instance_valid(character.task_focus) or crouch + reach + drift > 0.0:
		return
	var tree: AnimationTree = character.anim_tree
	if tree.get("parameters/IW/Hold_B/blend_amount") > 0.0 or tree.get("parameters/IW/Falling_B/blend_amount") > 0.0:
		return
	for action in ACTIONS:
		if tree.get(action):
			return
	var attacking: bool = tree.get("parameters/IW/Attack_OS/active")
	if not attacking:
		_motion(character, rig, time, motion)
	var power: HunterPower = character.hunter_power
	if power.cast_age < 1.1:
		_cast(rig, power.kind, power.cast_age)
	if attacking:
		var elapsed: float = (GameState.simulation_msec - character._attack_started_msec) * 0.001
		var progress: float = (elapsed - CharacterActions.ATTACK_STARTUP) / character.attack_time
		var recovery: float = CharacterActions.ATTACK_STARTUP + character.attack_time
		var weight := smoothstep(0.0, CharacterActions.ATTACK_STARTUP, elapsed) * (1.0 - smoothstep(recovery, recovery + 0.38, elapsed))
		_strike(rig, character.looks.outfit_index, swing(progress), weight)

static func swing(progress: float) -> float:
	return smoothstep(0.0, 0.82, progress)

static func _strike(rig: CharacterRig, kind: int, sweep: float, weight: float) -> void:
	var impact := sin(sweep * PI)
	match kind:
		Kind.WARDEN:
			var chop := Basis(Vector3.RIGHT, lerpf(-0.74, 0.37, sweep))
			_body(rig, Vector3(-0.15 + 0.56 * sweep, -0.5 + 0.94 * sweep, 0.11 - 0.21 * sweep), Vector3(0.08 + 0.22 * sweep, 0, 0), weight)
			_weapon(rig, chop * Vector3(-0.55, -0.74, 0.64), chop * Vector3(0.34, -0.78, 0.66), chop * Vector3(-0.28 + 0.53 * sweep, 0.13, 1), weight)
			_free(rig, Vector3(0.86, -0.63, 0.42 - sweep), Vector3(0.32, -0.46, 1 - 1.69 * sweep), weight)
		Kind.LORD:
			var chorus := Basis(Vector3.UP, -0.92 + 1.86 * sweep)
			_body(rig, Vector3(-0.17 + 0.31 * impact, -0.6 + 1.35 * sweep, 0.14 - 0.25 * sweep), Vector3(-0.12 + 0.2 * impact, 0.2 - 0.34 * sweep, 0), weight)
			_weapon(rig, chorus * Vector3(-0.36, -0.7, 0.62), chorus * Vector3(0.05, -0.44, 1), chorus * Vector3(-0.15, 0.94 - 0.61 * impact, 0.68), weight)
			_free(rig, Vector3(0.8, 0.24 - sweep, -0.42), Vector3(0.65, 1 - sweep, 0.47), weight)
		Kind.FROST:
			var thrust := smoothstep(0.0, 0.68, sweep) - 0.22 * smoothstep(0.7, 1.0, sweep)
			_body(rig, Vector3(-0.09 + 0.34 * thrust, -0.44 + 1.26 * thrust, 0.08 * thrust), Vector3(-0.12 + 0.16 * thrust, 0, 0), weight)
			_weapon(rig, Vector3(-1 + 0.72 * thrust, -0.62 + 0.64 * thrust, -0.45 + 1.23 * thrust), Vector3(0.47, -0.78, 0.53), Vector3(0.23 - 0.16 * thrust, 0.21 - 0.29 * thrust, 1), weight)
			_free(rig, Vector3(0.72, -0.56, -0.82), Vector3(-0.55 + thrust, 0.42 * thrust, -1), weight)
		Kind.HARVEST:
			var reap := Basis(Vector3.UP, 1.14 - 2.32 * sweep)
			_body(rig, Vector3(0.47 - 0.45 * sweep, 0.86 - 1.39 * sweep, -0.22 + 0.56 * sweep), Vector3(0.28 - 0.38 * sweep, 0, 0.28 - 0.61 * sweep), weight)
			_weapon(rig, reap * Vector3(-0.5, -0.96, 0.51), reap * Vector3(-0.61, -0.46 + 0.87 * sweep, 0.82), reap * Vector3(0.24, -0.2 + 0.72 * sweep, 1), weight)
			_free(rig, Vector3(0.82, -0.31, -0.78 + sweep), Vector3(0.73, 0.93 - 1.6 * sweep, 0.37), weight)
		Kind.CROW:
			var rake := Basis(Vector3.UP, -1.18 + 1.95 * sweep)
			_body(rig, Vector3(0.12 + 0.46 * impact, -0.71 + 1.35 * sweep, 0.34 - 0.61 * sweep), Vector3(0.18 * impact, 0.23 - 0.4 * sweep, 0.24 * impact), weight)
			_weapon(rig, rake * Vector3(0.06, -0.78, 0.73), rake * Vector3(0.53, -0.73, 0.57), rake * Vector3(-0.21, 0.34 - 0.56 * sweep, 1), weight)
			_free(rig, Vector3(1, 0.8 * impact, -0.4), Vector3(0.44, -0.32, -0.84), weight)
		Kind.WITCH:
			var spiral := Basis(Vector3.UP, -0.92 + 1.82 * sweep)
			_body(rig, Vector3(0.17 - 0.37 * sweep, -0.46 + 1.14 * sweep, 0.26 - 0.48 * sweep), Vector3(-0.11 * impact, 0.14, 0.25 - 0.48 * sweep), weight)
			_weapon(rig, Vector3(-0.57, -0.62, 0.68), spiral * Vector3(0.51, -0.72, 0.62), spiral * Vector3(0.06, -0.18 + 1.16 * sweep, 1), weight)
			_free(rig, Vector3(0.87, -0.81 + 0.49 * sweep, 0.23 - 0.74 * sweep), Vector3(0.86, 0.25 - 0.35 * sweep, 0.48), weight)

static func _cast(rig: CharacterRig, kind: HunterPower.Kind, age: float) -> void:
	var release: float = HunterPower.WINDUP[kind]
	var weight := smoothstep(0.0, 0.18, age) * (1.0 - smoothstep(release + 0.08, release + 0.4, age))
	var send := smoothstep(release - 0.24, release + 0.03, age)
	match kind:
		Kind.WARDEN:
			weight = smoothstep(0.0, 0.11, age) * (1.0 - smoothstep(0.55, 0.83, age))
			_body(rig, Vector3(0.57, -0.61, 0.18), Vector3(0.26, -0.08, -0.08), weight)
			_weapon(rig, Vector3(-0.84, -0.43, -0.73), Vector3(-0.47, -0.83, 0.25), Vector3(-0.28, 0.22, -1), weight)
			_free(rig, Vector3(0.75, -0.32, 0.94), Vector3(-0.73, 0.16, 0.89), weight)
		Kind.LORD:
			var lift := smoothstep(0.05, 0.41, age)
			_body(rig, Vector3(-0.31 * lift + 0.39 * send, -0.38 + 0.64 * send, -0.13 * lift), Vector3(-0.42 * lift + 0.49 * send, 0, 0), weight)
			_weapon(rig, Vector3(-0.85, -0.52 + 0.48 * lift, 0.26), Vector3(-0.26, 0.34 * lift - send, 0.93), Vector3(-0.27, 1 - 0.52 * send, 0.27 + 0.64 * send), weight)
			_free(rig, Vector3(0.92, -0.67 + 1.3 * lift, 0.47), Vector3(0.42 - 0.39 * send, 1.56 * lift - 0.57 - 0.94 * send, 0.44 + 0.64 * send), weight)
		Kind.FROST:
			_body(rig, Vector3(-0.16 + 0.35 * send, 0.45 - 1.18 * send, -0.08), Vector3(-0.12 + 0.18 * send, 0, 0), weight)
			_weapon(rig, Vector3(-0.74, -0.71, 0.54 - 1.3 * send), Vector3(-0.67, 0.32 - 0.81 * send, 0.61), Vector3(-0.18, 1, 0.16 + 0.6 * send), weight)
			_free(rig, Vector3(0.85 - 0.69 * send, -0.8 + 0.67 * send, 0.25 + 0.8 * send), Vector3(-0.54 + 0.42 * send, 0.91 - 1.07 * send, 0.53 + 0.47 * send), weight)
		Kind.HARVEST:
			_body(rig, Vector3(-0.19 + 0.81 * send, -0.55 + 0.96 * send, 0.3 - 0.51 * send), Vector3(-0.14 + 0.6 * send, 0, -0.26 + 0.39 * send), weight)
			_weapon(rig, Vector3(-1, 0.32 - 1.22 * send, 0.27), Vector3(-0.87 + 0.58 * send, 0.34 - 1.08 * send, 0.29), Vector3(0.12, 0.74 - 0.79 * send, 1), weight)
			_free(rig, Vector3(0.84, 0.32 - 1.18 * send, 0.52), Vector3(-0.34, 0.78 - 1.39 * send, 0.74), weight)
		Kind.CROW:
			weight = smoothstep(0.0, 0.09, age) * (1.0 - smoothstep(0.36, 0.62, age))
			var flap := cos(age * TAU / 0.45)
			_body(rig, Vector3(0.56, 0.21 * flap, -0.32 * flap), Vector3(0.16, 0, -0.17 * flap), weight)
			_weapon(rig, Vector3(-1, 0.36 * flap, -0.22), Vector3(-0.68, -0.44 * flap, -0.54), Vector3(-0.44, 0.54, 0.81), weight)
			_free(rig, Vector3(1, 0.4 * flap, -0.13), Vector3(0.82, -0.43 * flap, -0.54), weight)
		Kind.WITCH:
			var trace := PI * smoothstep(0.04, release, age)
			_body(rig, Vector3(-0.14 + 0.24 * send, -0.41 * cos(trace), 0.16 * sin(trace)), Vector3(0, 0.3 * cos(trace), -0.22 * sin(trace)), weight)
			_weapon(rig, Vector3(-0.83, -0.51, 0.54), Vector3(-0.72, 0.84 * sin(trace) - 0.35, 0.81), Vector3(-0.16, 1, 0.32 + send), weight)
			_free(rig, Vector3(0.78, -0.6 + sin(trace), 0.67), Vector3(0.84 * sin(trace) - 0.36, cos(trace) + 0.74 * send, 0.72), weight)

static func _body(rig: CharacterRig, lean: Vector3, gaze: Vector3, weight: float) -> void:
	rig.orient(rig.spine, Quaternion.from_euler(lean * 0.72), weight)
	rig.orient(rig.chest, Quaternion.from_euler(lean), weight)
	rig.orient(rig.head, Quaternion.from_euler(gaze), weight)

static func _weapon(rig: CharacterRig, arm: Vector3, forearm: Vector3, axis: Vector3, weight: float) -> void:
	rig.aim(rig.right.arm, arm, weight)
	rig.aim(rig.right.forearm, forearm, weight)
	var across := -axis.normalized()
	var back := across.cross(forearm).normalized()
	rig.orient(rig.right.wrist, Basis(across, back.cross(across), back).get_rotation_quaternion(), weight)

static func _free(rig: CharacterRig, arm: Vector3, forearm: Vector3, weight: float) -> void:
	rig.aim(rig.left.arm, arm, weight)
	rig.aim(rig.left.forearm, forearm, weight)

static func _motion(character: CharacterBody3D, rig: CharacterRig, time: float, motion: float) -> void:
	var idle := 1.0 - motion
	match CharacterLooks.HUNTERS[character.looks.outfit_index]:
		"Horned Warden":
			var heave := inhale(time) * idle
			rig.tilt(rig.spine, Vector3(0.13 - 0.055 * heave, 0.0, -0.035))
			rig.tilt(rig.head, Vector3(-0.09 + 0.08 * heave, 0.0, 0.025))
			rig.tilt(rig.right.arm, Vector3(-0.12 - 0.08 * heave, 0.1, 0.0))
			rig.tilt(rig.left.arm, Vector3(-0.08, 0.0, 0.12 + 0.08 * heave))
		"Bone Lord":
			var rise := summon(time) * idle
			rig.tilt(rig.spine, Vector3(-0.07, 0.04 * rise, 0.0))
			rig.tilt(rig.head, Vector3(-0.07 * rise, 0.11 * rise, 0.0))
			rig.tilt(rig.right.arm, Vector3(-0.22 * idle, 0.0, -0.08))
			rig.tilt(rig.left.arm, Vector3(-0.08 - 0.37 * rise, 0.0, 0.13 + 0.15 * rise))
		"Frost Regent":
			var scan := inspect_line(time) * idle
			rig.tilt(rig.chest, Vector3(-0.055, 0.1, 0.0))
			rig.tilt(rig.head, Vector3(0.065, -0.1 - 0.23 * scan, 0.0))
			rig.tilt(rig.right.arm, Vector3(-0.08 * scan, -0.13, 0.0))
			rig.tilt(rig.left.arm, Vector3(0.19 - 0.1 * motion, 0.0, 0.0))
		"Harvest Fiend":
			var snap := hitch(time) * (1.0 - 0.6 * motion)
			rig.tilt(rig.spine, Vector3(0.07, 0.0, 0.09 - 0.045 * snap))
			rig.tilt(rig.head, Vector3(-0.035, 0.13 * snap, -0.28 + 0.24 * snap))
			rig.tilt(rig.right.arm, Vector3(0.04 - 0.13 * snap, 0.0, -0.1))
			rig.tilt(rig.left.arm, Vector3(0.09, 0.0, 0.24 + 0.2 * snap))
		"Plague Crow":
			var listen := listen_in(time) * (1.0 - 0.65 * motion)
			rig.tilt(rig.spine, Vector3(0.18 + 0.04 * listen, 0.0, 0.0))
			rig.tilt(rig.head, Vector3(-0.16, -0.23 * listen, 0.18 * listen))
			rig.tilt(rig.right.arm, Vector3(-0.19 - 0.16 * idle - 0.08 * listen, -0.07, 0.0))
		"Veil Witch":
			var wave := sin(time * 1.25) * (1.0 - 0.6 * motion)
			rig.tilt(rig.spine, Vector3(-0.03, -0.06, 0.055 * wave))
			rig.tilt(rig.head, Vector3(-0.045, 0.08, -0.11 * wave))
			rig.tilt(rig.right.arm, Vector3(-0.08 + 0.13 * wave, 0.0, -0.12))
			rig.tilt(rig.left.arm, Vector3(0.13 * wave, -0.25, 0.63 - 0.09 * wave))

static func inhale(time: float) -> float:
	return smoothstep(-0.7, 0.95, sin(time * 1.51 - 1.1))

static func summon(time: float) -> float:
	return smoothstep(-0.76, 0.84, sin(time * 1.04 - 0.84))

static func inspect_line(time: float) -> float:
	return smoothstep(0.25, 0.78, sin(time * 1.34 - 1.32))

static func hitch(time: float) -> float:
	var phase := time * 1.64
	return smoothstep(0.78, 0.99, sin(phase)) + 0.55 * smoothstep(0.93, 1.0, sin(phase - 1.4))

static func listen_in(time: float) -> float:
	return smoothstep(-0.12, 0.42, sin(time * 1.42)) - 0.6 * smoothstep(0.52, 0.9, -sin(time * 1.42))
