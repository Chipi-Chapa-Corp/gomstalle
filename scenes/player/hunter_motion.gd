extends RefCounted

const ACTIONS := [
	&"parameters/IW/Attack_OS/active", &"parameters/IW/Stun_OS/active", &"parameters/IW/Cheer_OS/active",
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
