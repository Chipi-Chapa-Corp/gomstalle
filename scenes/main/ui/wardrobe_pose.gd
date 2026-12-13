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
