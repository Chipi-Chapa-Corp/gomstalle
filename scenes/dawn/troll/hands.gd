extends Node3D

const Night := preload("../night.gd")
const VIEW_LAYER := 1 << 19

class Arm:
	const PALM_DOWN := Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP)

	var side: float
	var upper: MeshInstance3D
	var forearm: MeshInstance3D
	var hand: MeshInstance3D

	func _init(elder: Node3D, tag: String, direction: float) -> void:
		side = direction
		upper = elder.find_child("Arm" + tag, true, false).duplicate(0)
		forearm = upper.get_node("Fore" + tag)
		hand = forearm.get_node("Hand" + tag)
		for part: MeshInstance3D in [upper, forearm, hand]:
			part.layers = VIEW_LAYER
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var elbow := Basis(Quaternion(forearm.position.normalized(), Vector3.DOWN))
		upper.basis = Basis.from_euler(Vector3(0.35, side * 0.56, 0.0)) * PALM_DOWN * elbow

	func place(at: Vector3, angles: Vector3, curl: float, reach: float) -> void:
		var palm := Basis.from_euler(Vector3(angles.x, angles.y * side, angles.z * side)) * PALM_DOWN
		var sleeve := Basis.from_euler(Vector3(0.48, side * 0.68, angles.z * side)) * PALM_DOWN
		var wrist := Vector3(at.x * side, at.y, at.z) + palm.y * (0.56 * reach)
		upper.position = wrist - sleeve * hand.position - upper.basis * forearm.position
		forearm.basis = upper.basis.transposed() * sleeve
		hand.basis = sleeve.transposed() * palm
		hand.set_blend_shape_value(0, maxf(-curl, 0.0))
		hand.set_blend_shape_value(1, maxf(1.0 - absf(curl - 1.0), 0.0))
		hand.set_blend_shape_value(2, maxf(curl - 1.0, 0.0))

var _arms: Array[Arm]
var _lens: Camera3D
var _age := 0.0
var _cycle := 0.0
var _stride := 0.0
var _sniff := 0.0
var _inhale := 0.0

func setup(elder: Node3D) -> void:
	_lens = get_parent()
	scale = Vector3.ONE * 0.19
	_arms = [Arm.new(elder, "East", -1.0), Arm.new(elder, "West", 1.0)]
	for arm in _arms:
		add_child(arm.upper)
	var lantern := OmniLight3D.new()
	lantern.light_cull_mask = VIEW_LAYER
	lantern.light_color = Color("ffc483")
	lantern.light_energy = 0.32
	lantern.light_specular = 0.22
	lantern.omni_range = 0.85
	lantern.position = Vector3(-0.3, 0.8, -0.5)
	add_child(lantern)
	pose(0.0, &"idle", 0.0, 0.0)

func pose(speed: float, action: StringName, phase: float, delta: float) -> void:
	_age += delta
	_cycle = fposmod(_cycle + delta * TAU * maxf(1.0, speed / 3.3), TAU)
	_stride = move_toward(_stride, minf(speed / 3.3, 1.0), delta * 5.8)
	var grab := phase if action == &"grab" or action == &"strike" else 0.0
	var wind := smoothstep(0.0, 0.24, grab) * (1.0 - smoothstep(0.24, 0.46, grab))
	var reach := smoothstep(0.24, 0.55, grab) * (1.0 - smoothstep(0.61, 0.94, grab))
	var close := smoothstep(0.55, 0.65, grab)
	var hold := 1.0 if action == &"hold" else close * (1.0 - smoothstep(0.8, 1.0, grab))
	var sniff := 0.0
	if action == &"sniff":
		sniff = smoothstep(0.0, 0.31, phase) * (1.0 - smoothstep(0.71, 1.0, phase))
		_inhale = sin((phase - 0.32) * TAU * 4.5)
	_sniff = move_toward(_sniff, sniff, delta * 5.2) if delta > 0 else sniff
	var breath := sin(_age * 2.16)
	for arm in _arms:
		var side := arm.side
		var swing := sin(_cycle) * side * _stride
		var lift := cos(_cycle) * side * _stride
		var wrist := Vector3(1.83 - 0.15 * swing, -1.16 + 0.046 * breath + 0.13 * lift + 0.04 * side, -1.96 - 0.22 * swing)
		var angles := Vector3(0.26 + 0.05 * breath + 0.15 * swing, 0.56 + 0.09 * lift, 0.38 + 0.13 * swing + 0.12 * side)
		var curl := -0.27 + 0.12 * breath + _stride * 0.91
		if side < 0:
			wrist += Vector3(0.09, 0.16, 0.21) * wind
			angles += Vector3(0.36, -0.3, -0.3) * wind
			curl = lerpf(curl, -1.0, wind)
			wrist = wrist.lerp(Vector3(1.21, -0.77 + 0.04 * breath, -1.79), hold)
			angles = angles.lerp(Vector3(0.51, 0.76, 0.46), hold)
			curl = lerpf(curl, 1.88, hold)
			if reach > 0.0:
				var pitch := maxf(-0.9, atan2(0.5 - _lens.position.y, Night.REACH) - _lens.rotation.x)
				wrist = wrist.lerp(Vector3.FORWARD.rotated(Vector3.RIGHT, pitch) * 2.89, reach)
				angles = angles.lerp(Vector3(0.51 + pitch, 0.8, 0.62), reach)
				curl = lerpf(curl, -1.0 + 2.88 * close, reach)
		else:
			wrist += Vector3(0.12, -0.12, 0.13) * reach
			wrist = wrist.lerp(Vector3(0.89, -0.63 + 0.06 * _inhale, -1.58 + 0.07 * _inhale), _sniff)
			angles = angles.lerp(Vector3(0.29, 1.34, -2.45 + 0.14 * _inhale), _sniff)
			curl = lerpf(curl, 0.23 + 0.15 * _inhale, _sniff)
		arm.place(wrist, angles, curl, reach if side < 0 else 0.0)
