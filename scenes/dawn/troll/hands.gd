extends Node3D

const Night := preload("../night.gd")
const Elder := preload("troll.gd")
const Lantern := preload("lantern.gd")
const VIEW_LAYER := 1 << 19

class Arm:
	const PALM_DOWN := Basis(Vector3.LEFT, Vector3.BACK, Vector3.UP)

	var elbow_axis: Vector3
	var upper: MeshInstance3D
	var forearm: MeshInstance3D
	var hand: MeshInstance3D

	func _init(elder: Node3D, tag: String, direction: float) -> void:
		elbow_axis = Vector3(direction * 0.88, -0.75, 0.87).normalized()
		upper = elder.find_child("Arm" + tag, true, false).duplicate(0)
		forearm = upper.get_node("Fore" + tag)
		hand = forearm.get_node("Hand" + tag)
		for part: MeshInstance3D in [upper, forearm, hand]:
			part.layers = VIEW_LAYER
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var elbow := Basis(Quaternion(forearm.position.normalized(), Vector3.DOWN))
		upper.basis = Basis.from_euler(Vector3(0.46, direction * 0.96, 0.0)) * PALM_DOWN * elbow

	func place(wrist: Vector3, palm: Basis, curl: float) -> void:
		var bend := Quaternion(palm.y, elbow_axis)
		var sleeve := Basis(Quaternion.IDENTITY.slerp(bend, 0.54 / maxf(0.54, bend.get_angle()))) * palm
		upper.position = wrist - sleeve * hand.position - upper.basis * forearm.position
		forearm.basis = upper.basis.transposed() * sleeve
		hand.basis = sleeve.transposed() * palm
		hand.set_blend_shape_value(0, maxf(-curl, 0.0))
		hand.set_blend_shape_value(1, maxf(1.0 - absf(curl - 1.0), 0.0))
		hand.set_blend_shape_value(2, maxf(curl - 1.0, 0.0))

var _left: Arm
var _right: Arm
var _lantern := Lantern.new()
var _lens: Camera3D
var _carried := Transform3D.IDENTITY
var _grab := 0.0
var _caught := false
var _age := 0.0
var _cycle := 0.0
var _stride := 0.0
var _sniff := 0.0
var _inhale := 0.0

func setup(elder: Node3D) -> void:
	_lens = get_parent()
	scale = Vector3.ONE * 0.19
	_left = Arm.new(elder, "East", -1.0)
	_right = Arm.new(elder, "West", 1.0)
	add_child(_left.upper)
	add_child(_right.upper)
	add_child(_lantern)
	_lantern.setup(elder, _right.hand)
	var fill := OmniLight3D.new()
	fill.light_cull_mask = VIEW_LAYER
	fill.light_color = Color("ffc483")
	fill.light_energy = 0.19
	fill.light_specular = 0.08
	fill.omni_range = 0.85
	fill.position = Vector3(-0.3, 0.8, -0.5)
	add_child(fill)
	pose(0.0, &"idle", 0.0, 0.0)

func captive_transform() -> Transform3D:
	return global_transform * _carried

func pose(speed: float, action: StringName, phase: float, delta: float, target := Vector3.INF) -> void:
	_age += delta
	_cycle = fposmod(_cycle + delta * TAU * maxf(1.0, speed / 3.3), TAU)
	_stride = move_toward(_stride, minf(speed / 3.3, 1.0), delta * 5.8)
	if action == &"grab":
		_grab = phase
		if phase < 0.94:
			_caught = target != Vector3.INF
	elif _grab >= Elder.RELEASE and _grab < Elder.RECOVERED:
		_grab += delta / Night.GRAB_TIME
	else:
		_grab = 0.0
	var sniff := 0.0
	if action == &"sniff":
		sniff = smoothstep(0.0, 0.31, phase) * (1.0 - smoothstep(0.71, 1.0, phase))
		_inhale = sin((phase - 0.32) * TAU * 4.5)
	_sniff = move_toward(_sniff, sniff, delta * 5.2) if delta > 0 else sniff
	var breath := sin(_age * 2.16)
	var swing := sin(_cycle) * _stride
	var lift := cos(_cycle) * _stride
	var reach := smoothstep(0.17, 0.55, _grab)
	var pin := Vector3(2.08 + 0.067 * lift, -0.43 + 0.043 * breath + 0.075 * lift, -2.58 - 0.095 * swing)
	pin += Vector3(0.06, -0.07, 0.04) * reach * (1.0 - smoothstep(0.61, 0.98, _grab))
	var fist := Basis.from_euler(Vector3(0.07 * swing, 0.1, 0.05 * lift - 0.12)) * Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP)
	_right.place(pin - fist * Lantern.GRIP, fist, 1.55)
	_lantern.pose(delta)
	var wrist := Vector3(-2.16 - 0.12 * swing, -1.85 + 0.04 * breath - 0.12 * lift - 0.12 * _stride, -2.01 + 0.22 * swing)
	var angles := Vector3(0.21 - 0.09 * swing, -0.62, 0.32 - 0.08 * lift)
	var curl := 0.08 + 0.12 * breath + 0.56 * _stride
	wrist = wrist.lerp(Vector3(-0.89, -0.63 + 0.06 * _inhale, -1.58 + 0.07 * _inhale), _sniff)
	angles = angles.lerp(Vector3(0.29, -1.34, 2.45 - 0.14 * _inhale), _sniff)
	curl = lerpf(curl, 0.23 + 0.15 * _inhale, _sniff)
	var palm := Basis.from_euler(angles) * Arm.PALM_DOWN
	if _grab > 0.0:
		var wind := smoothstep(0.0, 0.22, _grab) * (1.0 - reach)
		var close := smoothstep(0.54, 0.628, _grab)
		var pull := smoothstep(0.593, 0.747, _grab) if _caught else 0.0
		var toss := smoothstep(0.772, 0.928, _grab) if _caught else 0.0
		var recover := smoothstep(0.92, Elder.RECOVERED, _grab) if _caught else smoothstep(0.63, 1.015, _grab)
		var stretch := reach * (1.0 - recover)
		var pitch := -_lens.rotation.x
		var aim := _lens.to_local(target) if target != Vector3.INF else Vector3(0, 0.5 - _lens.position.y, -Night.REACH).rotated(Vector3.RIGHT, pitch)
		aim.z = minf(-1.68, aim.z)
		var center := aim.lerp(Vector3(-0.27, -0.18, -1.68), pull).lerp(Vector3(-2.51, 1.85, -1.41), toss)
		center.x += 0.17 * sin(pull * PI)
		var upright := Basis.from_euler(Vector3(lerpf(pitch, 0.04, pull), 0.24 * pull, -0.14 * pull + 0.68 * toss))
		_carried = Transform3D(upright, center - upright.y * 0.5)
		var grip := upright * Basis.from_euler(Vector3(-0.08, -1.36 - 0.73 * pull, 1.52)) * Arm.PALM_DOWN
		palm = palm.slerp(grip, stretch + 0.28 * wind)
		wrist = wrist.lerp(center - palm * Vector3(-0.19, -0.472, -0.325), stretch)
		wrist += Vector3(-0.21, 0.54, 0.26) * wind
		wrist.y += 0.34 * sin(PI * reach)
		if _caught:
			wrist.x -= 1.21 * sin(recover * PI)
		var fold := (2.03 if _caught else 2.94) * close * (1.0 - smoothstep(0.84, 0.925, _grab))
		curl = lerpf(curl, fold - 1.0, stretch + wind)
	_left.place(wrist, palm, curl)
