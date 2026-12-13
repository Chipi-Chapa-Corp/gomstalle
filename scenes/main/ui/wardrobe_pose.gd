extends SkeletonModifier3D
class_name WardrobePose

var hunter := false
var outfit_index := 0
var _time := 0.0
@onready var _rig := CharacterRig.new(get_skeleton())

func _process_modification_with_delta(delta: float) -> void:
	_time += delta
	var breath := sin(_time * 2.15)
	var weight := sin(_time * 0.96)
	var glance := smoothstep(0.73, 1.0, cos(_time * 1.18))
	if not hunter and CharacterLooks.ADVENTURERS[outfit_index] == "Star Mage":
		_star_mage(breath, weight, glance)
		return
	var carrying := _rig.right if hunter else _rig.left
	var resting := _rig.left if hunter else _rig.right
	var side := carrying.sign
	_rig.shift(Vector3(side * (0.012 * weight - 0.046), 0.35 + breath * 0.006, -0.035), Vector3(0, 0.11, 0.048 * side))
	_rig.plant(carrying, Vector3(side * 0.245, 0.145, 0.052))
	_rig.plant(resting, Vector3(-side * 0.25, 0.145, -0.13))
	_rig.tilt(_rig.spine, Vector3(0.08 if hunter else -0.018, -0.22, -side * 0.095 + 0.02 * weight))
	_rig.tilt(_rig.chest, Vector3(0.017 * breath, -0.16 + 0.026 * weight, side * 0.033))
	_rig.tilt(_rig.head, Vector3(0.07 * glance - 0.025 * breath, 0.31 + 0.17 * glance * side, 0.045 * side))
	_rig.aim(resting.arm, Vector3(-side * 0.78, -0.87, -0.42))
	_rig.aim(resting.forearm, Vector3(-side * 0.24, -0.9, 0.39 + 0.08 * breath))
	_rig.place_hand(resting, Vector3(-side * 0.12, 0.26, 1.0), 1.0)
	var arm := Vector3(side * 0.86, -0.84, 0.14)
	var forearm := Vector3(-0.62, 0.07, 0.91) if hunter else Vector3(0.69, 0.23, 0.91)
	var thumb := Vector3(-0.58, 1.0, -0.06) if hunter else Vector3(0.47, 1.0, -0.25)
	var roll := 2.31 if hunter else -2.01
	var shield := false
	if not hunter:
		match CharacterLooks.ADVENTURERS[outfit_index]:
			CharacterRig.DAWN_KNIGHT:
				shield = true
				arm = Vector3(0.96, -0.92, 0.29)
				forearm = Vector3(-0.12, -0.22, 0.99)
				thumb = Vector3(0.14, 1.0, 0.2)
				roll = -0.82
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
	_rig.aim(carrying.arm, arm)
	_rig.aim(carrying.forearm, forearm)
	_rig.place_hand(carrying, thumb, 1.0, shield, roll)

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
