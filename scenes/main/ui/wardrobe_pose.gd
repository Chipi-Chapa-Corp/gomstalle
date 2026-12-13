extends SkeletonModifier3D
class_name WardrobePose

const HunterMotion := preload("res://scenes/player/hunter_motion.gd")

var hunter := false
var outfit_index := 0
var _time := 0.0
@onready var _rig := CharacterRig.new(get_skeleton())

func _process_modification_with_delta(delta: float) -> void:
	_time += delta
	if hunter:
		match CharacterLooks.HUNTERS[outfit_index]:
			"Horned Warden":
				_warden()
			"Bone Lord":
				_bone_lord()
			"Frost Regent":
				_regent()
			"Harvest Fiend":
				_harvest_fiend()
			"Plague Crow":
				_plague_crow()
			"Veil Witch":
				_veil_witch()
		return
	var breath := sin(_time * 2.15)
	var weight := sin(_time * 0.96)
	var glance := smoothstep(0.73, 1.0, cos(_time * 1.18))
	var outfit: String = CharacterLooks.ADVENTURERS[outfit_index]
	match outfit:
		"Star Mage":
			_star_mage(breath, weight, glance)
			return
		"Moss Rogue":
			_rogue(breath)
			return
		CharacterRig.DAWN_KNIGHT:
			_knight(breath)
			return
	_rig.shift(Vector3(0.012 * weight - 0.046, 0.35 + breath * 0.006, -0.035), Vector3(0, 0.11, 0.048))
	_rig.plant(_rig.left, Vector3(0.245, 0.145, 0.052))
	_rig.plant(_rig.right, Vector3(-0.25, 0.145, -0.13))
	_rig.tilt(_rig.spine, Vector3(-0.018, -0.22, -0.095 + 0.02 * weight))
	_rig.tilt(_rig.chest, Vector3(0.017 * breath, -0.16 + 0.026 * weight, 0.033))
	_rig.tilt(_rig.head, Vector3(0.07 * glance - 0.025 * breath, 0.31 + 0.17 * glance, 0.045))
	_arm(_rig.right, Vector3(-0.78, -0.87, -0.42), Vector3(-0.24, -0.9, 0.39 + 0.08 * breath), Vector3(-0.12, 0.26, 1.0))
	var arm := Vector3(0.86, -0.84, 0.14)
	var forearm: Vector3
	var thumb: Vector3
	match outfit:
		"Bear Barbarian":
			arm = Vector3(0.93, -0.63, 0.25)
			forearm = Vector3(0.31, 0.34, 0.95)
			thumb = Vector3(0.56, 1.0, -0.21)
		"Sun Alchemist":
			forearm = Vector3(0.43, 0.32, 0.97)
			thumb = Vector3(0.24, 1.0, -0.14)
		"Storm Bard":
			forearm = Vector3(0.37, 0.12, 0.98)
			thumb = Vector3(0.31, 1.0, -0.2)
	forearm.y += 0.08 * breath
	thumb.x += 0.035 * weight
	_arm(_rig.left, arm, forearm, thumb, -2.01)

func _arm(limb: CharacterRig.Limbs, arm: Vector3, forearm: Vector3, thumb: Vector3, roll := 0.0, shield := false) -> void:
	_rig.aim(limb.arm, arm)
	_rig.aim(limb.forearm, forearm)
	_rig.place_hand(limb, thumb, 1.0, shield, roll)

func _rogue(breath: float) -> void:
	var peer := smoothstep(0.05, 0.94, sin(_time * 1.7 - 0.96))
	_rig.shift(Vector3(-0.062 + 0.065 * peer, 0.302 - 0.023 * peer, -0.025), Vector3(0, -0.31, 0.05))
	_rig.plant(_rig.left, Vector3(0.22, 0.145, 0.185))
	_rig.plant(_rig.right, Vector3(-0.275, 0.145, -0.19))
	_rig.tilt(_rig.spine, Vector3(0.11, -0.21, -0.08 - 0.07 * peer))
	_rig.tilt(_rig.chest, Vector3(0.025 * breath, 0.16 * peer, 0.0))
	_rig.tilt(_rig.head, Vector3(-0.035, 0.59 + 0.17 * peer, 0.12))
	_arm(_rig.left, Vector3(0.97, -0.74, 0.33), Vector3(0.17, -0.17 + 0.06 * breath, 1.0),
		Vector3(-1.0, 0.38 + 0.12 * peer, 0.21), -1.72)
	_arm(_rig.right, Vector3(-0.78, -0.54, -0.76), Vector3(-0.52, -0.91, 0.49 + 0.16 * peer), Vector3(-0.03, 0.52, 1.0))

func _knight(breath: float) -> void:
	var brace := smoothstep(0.32, 0.94, cos(_time * 1.32 - 2.4))
	_rig.shift(Vector3(0.018 + 0.029 * brace, 0.356 - 0.034 * brace + 0.005 * breath, -0.04), Vector3(0, -0.18, 0.0))
	_rig.plant(_rig.left, Vector3(0.268, 0.145, 0.126))
	_rig.plant(_rig.right, Vector3(-0.22, 0.145, -0.158))
	_rig.tilt(_rig.spine, Vector3(0.11 * brace, -0.13 - 0.14 * brace, 0.033))
	_rig.tilt(_rig.chest, Vector3(0.019 * breath, 0.06, 0.0))
	_rig.tilt(_rig.head, Vector3(-0.056 - 0.04 * brace, 0.46 + 0.03 * brace, 0.0))
	_arm(_rig.left, Vector3(0.98, -0.88, 0.13 + 0.62 * brace), Vector3(0.36 - 0.3 * brace, -0.27 + 0.27 * brace, 1.0),
		Vector3(0.04, 1.0, -0.07 - 0.09 * brace), -1.24 + 0.23 * brace, true)
	_arm(_rig.right, Vector3(-0.93, -0.85, -0.5), Vector3(-0.07, -0.95, 0.54 + 0.35 * brace), Vector3(-0.1, 0.62, 1.0))

func _warden() -> void:
	var heave := HunterMotion.inhale(_time)
	var settle := HunterMotion.inhale(_time - 0.33)
	_rig.shift(Vector3(0.015 - 0.062 * settle, 0.267 + 0.047 * heave, -0.07), Vector3(0.04, 0.17, -0.06))
	_rig.plant(_rig.left, Vector3(0.325, 0.145, -0.19))
	_rig.plant(_rig.right, Vector3(-0.321, 0.145, 0.082))
	_rig.tilt(_rig.spine, Vector3(0.245 - 0.128 * heave, 0.23 - 0.14 * settle, 0.08))
	_rig.tilt(_rig.chest, Vector3(0.03, -0.13, -0.095))
	_rig.tilt(_rig.head, Vector3(-0.19 + 0.11 * settle, 0.12 - 0.27 * settle, 0.045))
	_arm(_rig.right, Vector3(-0.91, -0.88, 0.15), Vector3(0.27 + 0.17 * settle, -0.18 + 0.25 * heave, 1.0),
		Vector3(1.0, 0.21 + 0.16 * settle, -0.1), 1.88)
	var guard := get_skeleton().get_bone_global_pose(_rig.right.grip)
	var fingers := Vector3(-0.6, -0.1, 1.0).normalized()
	var back := guard.basis.y.cross(fingers).normalized()
	var palm := Basis(fingers.cross(back), fingers, back)
	var wrist := guard * Vector3(0, 0.36, 0) - palm.y * 0.17 + back * 0.079
	_rig.place_hand(_rig.left)
	_rig.reach(_rig.left, wrist, Vector3(1.5, -1.0, 0.0), palm)

func _bone_lord() -> void:
	var rise := HunterMotion.summon(_time)
	var beckon := HunterMotion.summon(_time - 0.43)
	_rig.shift(Vector3(-0.045 + 0.052 * rise, 0.367 + 0.017 * rise, 0.0), Vector3(0, -0.17, 0.03))
	_rig.plant(_rig.left, Vector3(0.147, 0.145, 0.067))
	_rig.plant(_rig.right, Vector3(-0.2, 0.145, -0.057))
	_rig.tilt(_rig.spine, Vector3(-0.065, 0.12, -0.063))
	_rig.tilt(_rig.chest, Vector3(-0.037 * rise, 0.21 + 0.22 * rise, 0.065 * rise))
	_rig.tilt(_rig.head, Vector3(-0.065 + 0.14 * beckon, 0.05 + 0.23 * beckon, 0.07))
	_arm(_rig.right, Vector3(-0.91, -0.84, 0.11), Vector3(-0.27, 0.07 + 0.11 * rise, 0.97),
		Vector3(-0.14, 1.0, -0.13), 2.16)
	_arm(_rig.left, Vector3(0.95, -0.9 + 1.21 * rise, 0.22), Vector3(0.63, -0.46 + 1.05 * beckon, 0.73),
		Vector3(0.74, 0.3 - 0.4 * beckon, -0.86))

func _regent() -> void:
	var study := HunterMotion.inspect_line(_time)
	var turn := HunterMotion.inspect_line(_time - 0.37)
	_rig.shift(Vector3(0.051 - 0.041 * turn, 0.359 + 0.006 * cos(_time * 1.8), -0.022), Vector3(0, 0.42, -0.038))
	_rig.plant(_rig.left, Vector3(0.189, 0.145, -0.137))
	_rig.plant(_rig.right, Vector3(-0.195, 0.145, 0.102))
	_rig.tilt(_rig.spine, Vector3(-0.041, 0.18, 0.083))
	_rig.tilt(_rig.chest, Vector3(0.0, 0.11 - 0.17 * turn, 0.0))
	_rig.tilt(_rig.head, Vector3(0.086 - 0.055 * turn, -0.36 - 0.39 * study, -0.028))
	_arm(_rig.right, Vector3(-0.91, -0.98, 0.18), Vector3(-0.67 + 0.23 * turn, -0.1 + 0.27 * turn, 1.0),
		Vector3(0.02 - 0.06 * turn, 1.0, 0.02), 2.45 + 0.47 * turn)
	_arm(_rig.left, Vector3(0.86, -0.94, -0.64), Vector3(-0.72, -0.41, -0.39), Vector3(-0.42, 0.91, -0.06))

func _harvest_fiend() -> void:
	var hitch := HunterMotion.hitch(_time)
	var flop := HunterMotion.hitch(_time - 0.18)
	var rock := sin(_time * 1.64 - 0.5)
	_rig.shift(Vector3(-0.043 + 0.064 * rock, 0.292 + 0.026 * hitch, -0.05), Vector3(0, -0.28, 0.095))
	_rig.plant(_rig.left, Vector3(0.283, 0.145, 0.036))
	_rig.plant(_rig.right, Vector3(-0.25, 0.145, -0.17))
	_rig.tilt(_rig.spine, Vector3(0.07, 0.12, -0.32 + 0.13 * hitch))
	_rig.tilt(_rig.chest, Vector3(0.07 * flop, 0.16 + 0.17 * hitch, -0.06))
	_rig.tilt(_rig.head, Vector3(-0.05 + 0.18 * flop, 0.27 - 0.39 * flop, 0.61 - 0.52 * hitch))
	_arm(_rig.right, Vector3(-1.0, -0.27 - 0.4 * flop, 0.62), Vector3(-0.05, -0.64 + 0.2 * hitch, 0.88),
		Vector3(-0.39 + 0.15 * flop, 1.0, 0.57), 1.44)
	_arm(_rig.left, Vector3(1.0, 0.27 + 0.61 * hitch, -0.12), Vector3(0.74 + 0.18 * rock, -0.97 + 0.85 * flop, 0.23),
		Vector3(-0.12, 0.12, 1.0))

func _plague_crow() -> void:
	var listen := HunterMotion.listen_in(_time)
	var lean := HunterMotion.listen_in(_time - 0.3)
	var lift := sin(_time * 1.42)
	_rig.shift(Vector3(0.08 - 0.046 * lean, 0.286 + 0.014 * lift, -0.104), Vector3(0.105, 0.14, -0.09))
	_rig.plant(_rig.left, Vector3(0.237, 0.145, -0.21))
	_rig.plant(_rig.right, Vector3(-0.195, 0.145, 0.067))
	_rig.tilt(_rig.spine, Vector3(0.31 - 0.09 * lean, -0.18, 0.06))
	_rig.tilt(_rig.chest, Vector3(0.02, 0.09 * lean, -0.06))
	_rig.tilt(_rig.head, Vector3(-0.33 - 0.035 * listen, 0.14 - 0.28 * listen, 0.36 * listen))
	_arm(_rig.right, Vector3(-0.83, -0.98, 0.81), Vector3(-0.56 + 0.1 * lean, -0.49 + 0.23 * lift, 1.0),
		Vector3(-0.16 - 0.044 * lift, 1.0, 0.37 - 0.09 * lift), 2.22)
	_arm(_rig.left, Vector3(0.86, -0.67, -0.96), Vector3(0.28, -0.85, -0.43 + 0.32 * lean), Vector3(0.13, -0.29, 1.0))

func _veil_witch() -> void:
	var phase := _time * 1.25
	var sway := sin(phase)
	var float_up := cos(phase)
	var trail := sin(phase - 0.9)
	_rig.shift(Vector3(0.016 + 0.057 * sway, 0.339 + 0.027 * float_up, -0.014), Vector3(0, -0.25, -0.1 * sway))
	_rig.plant(_rig.left, Vector3(0.135, 0.145, 0.089))
	_rig.plant(_rig.right, Vector3(-0.159, 0.145, -0.127))
	_rig.tilt(_rig.spine, Vector3(-0.047, 0.38 + 0.16 * sway, 0.18 * sway - 0.11))
	_rig.tilt(_rig.chest, Vector3(0.018 * float_up, 0.17, 0.093))
	_rig.tilt(_rig.head, Vector3(-0.04 - 0.08 * float_up, 0.02 - 0.39 * trail, -0.17 - 0.17 * sway))
	_arm(_rig.right, Vector3(-0.79, -0.98 - 0.29 * float_up, 0.29), Vector3(-0.25 - 0.31 * trail, -0.6 + 0.26 * sway, 1.0),
		Vector3(-0.28 + 0.17 * sway, 1.0, 0.48 - 0.12 * sway), 2.19)
	_arm(_rig.left, Vector3(0.83, 0.23 + 0.55 * sway, -0.19), Vector3(0.79, -0.49 + 0.51 * trail, 0.48),
		Vector3(-0.44 + 0.21 * float_up, 0.09 + 0.21 * sway, 0.96))

func _star_mage(breath: float, weight: float, glance: float) -> void:
	var lift := smoothstep(0.48, 1.0, cos(_time * 1.18 - 0.36))
	_rig.shift(Vector3(-0.053 + 0.018 * weight, 0.34 + 0.008 * breath, -0.024), Vector3(0, 0.17, 0.082))
	_rig.plant(_rig.left, Vector3(0.21, 0.145, 0.067))
	_rig.plant(_rig.right, Vector3(-0.276, 0.145, -0.11))
	_rig.tilt(_rig.spine, Vector3(-0.055, -0.32, -0.21 + 0.04 * weight))
	_rig.tilt(_rig.chest, Vector3(0.02 * breath, -0.095 + 0.13 * lift, 0.075))
	_rig.tilt(_rig.head, Vector3(-0.036 - 0.05 * glance, 0.47 + 0.22 * glance, 0.18 - 0.052 * breath))
	var waist := get_skeleton().get_bone_global_pose(_rig.spine)
	var shoulder := get_skeleton().get_bone_global_pose(_rig.right.arm).origin
	_rig.aim(_rig.right.arm, waist * Vector3(-0.385, 0.357, -0.14 - 0.009 * lift) - shoulder)
	_rig.aim(_rig.right.forearm, waist.basis * Vector3(0.31, -0.55, 0.78))
	_rig.place_hand(_rig.right, waist.basis * Vector3(0.06, 0.86, 0.51), 1.0)
	_rig.aim(_rig.left.arm, Vector3(0.94, -0.78 + 0.64 * lift, -0.34))
	_rig.aim(_rig.left.forearm, Vector3(0.8, 0.12 + 0.077 * breath + 0.095 * lift, 0.76))
	_rig.place_hand(_rig.left, Vector3(0.36 + 0.053 * weight - 0.105 * lift, 1.0, 0.065), 1.0, false, -2.19)
