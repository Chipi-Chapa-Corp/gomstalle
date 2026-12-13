extends Node3D

const Night := preload("../night.gd")
const MODEL := preload("res://scenes/dawn/troll/elder.glb")
const SURFACE := preload("res://scenes/dawn/troll/elder.gdshader")
const RELEASE := 0.87
const RECOVERED := 1.16

class LimbRig:
	const PALM := Vector3(0, -0.45, -0.36)
	const KNEE_EASE := 0.16

	var signum: float
	var arm: Node3D
	var forearm: Node3D
	var hand: MeshInstance3D
	var thigh: Node3D
	var shin: Node3D
	var foot: Node3D
	var eye: Node3D
	var brow: Node3D
	var ear: Node3D
	var ankle: Vector3
	var pitch: float

	func _init(body: Node3D, head: Node3D, direction: float) -> void:
		signum = direction
		var tag := "West" if direction < 0 else "East"
		arm = body.get_node("Arm" + tag)
		forearm = arm.get_node("Fore" + tag)
		hand = forearm.get_node("Hand" + tag)
		thigh = body.get_node("Thigh" + tag)
		shin = thigh.get_node("Shin" + tag)
		foot = shin.get_node("Foot" + tag)
		eye = head.get_node("Eye" + tag)
		brow = head.get_node("Brow" + tag)
		ear = head.get_node("Ear" + tag)

	func plant(body: Transform3D, cycle: float, stride: float) -> float:
		var phase := fposmod(cycle / TAU + (0.5 if signum < 0 else 0.0), 1.0)
		var swing := clampf((phase - 0.4) / 0.6, 0.0, 1.0)
		var travel := 1.0 - 5.0 * (phase - smoothstep(0.0, 1.0, swing))
		var lift := sin(PI * swing) * stride
		pitch = (0.36 * cos(PI * swing) + 0.1) * lift
		ankle = Vector3(signum * (0.754 + 0.055 * lift), 0.261 + 0.35 * lift, stride * 0.66 * travel)
		var hip := body * thigh.position
		var horizontal := Vector2(hip.x - ankle.x, hip.z - ankle.z)
		var extension := shin.position.length() + foot.position.length()
		var limit := body.origin.y - hip.y + ankle.y + sqrt(extension * extension - horizontal.length_squared())
		var bend := maxf(0.0, KNEE_EASE - absf(limit - body.origin.y))
		return minf(limit, body.origin.y) - bend * bend / (4.0 * KNEE_EASE)

	func step(body: Transform3D, crouch: float) -> void:
		var hip_to_foot := ankle - body * thigh.position
		var length := hip_to_foot.length()
		var upper := shin.position.length()
		var lower := foot.position.length()
		var knee := acos(clampf((length * length - upper * upper - lower * lower) / (2.0 * upper * lower), -1.0, 1.0))
		var roll := atan2(hip_to_foot.x, -hip_to_foot.y)
		var lean := asin(-hip_to_foot.z / length) - atan2(lower * sin(knee), upper + lower * cos(knee))
		var upper_basis := Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, lean)
		thigh.basis = body.basis.transposed() * upper_basis
		shin.rotation.x = knee
		foot.basis = (upper_basis * shin.basis).transposed() * Basis.from_euler(Vector3(pitch, signum * (0.19 + 0.15 * crouch), 0.0))

	func grip(amount: float) -> void:
		hand.set_blend_shape_value(0, clampf(-amount, 0.0, 1.0))
		hand.set_blend_shape_value(1, maxf(0.0, 1.0 - absf(amount - 1.0)))
		hand.set_blend_shape_value(2, clampf(amount - 1.0, 0.0, 1.0))

	func reach(body: Transform3D, amount: float, pull: float, sack: Vector3) -> void:
		var palm := Basis.from_euler(Vector3(-0.31 + 0.5 * pull, 1.38 + 0.49 * pull, -0.29 + 0.41 * pull))
		var arc := Vector3(1.3, 0.44, 0.26) * sin(PI * pull)
		arc.y += 0.43 * (1.0 - pull) * sin(PI * amount)
		var grip_center := Vector3(0, 0.5, Night.REACH).lerp(sack + Vector3(0.69, 0.82, 0.1), pull) + arc
		var target := grip_center - palm * PALM
		var shoulder := body * arm.position
		var aim := target - shoulder
		var axis := aim.normalized()
		var upper := forearm.position.length()
		var lower := hand.position.length()
		var distance := minf(aim.length(), upper + lower)
		var along := (distance * distance + upper * upper - lower * lower) / (2.0 * distance)
		var out := Vector3(1, 0, -0.5).slide(axis).normalized()
		var elbow := axis * along + out * sqrt(maxf(0.0, upper * upper - along * along))
		var upper_pose := Basis(Quaternion(forearm.position.normalized(), elbow.normalized()))
		var lower_pose := Basis(Quaternion(Vector3.DOWN, (aim - elbow).normalized()))
		arm.basis = arm.basis.slerp(body.basis.transposed() * upper_pose, amount)
		forearm.basis = forearm.basis.slerp(upper_pose.transposed() * lower_pose, amount)
		hand.basis = hand.basis.slerp(lower_pose.transposed() * palm, amount)

var _body: Node3D
var _head: Node3D
var _jaw: Node3D
var _braid: Node3D
var _sack: Node3D
var _lantern: Node3D
var _sides: Array[LimbRig]
var _flame := OmniLight3D.new()
var _surface := ShaderMaterial.new()
var _age := 0.0
var _cycle := 0.0
var _stride := 0.0
var _grab := 0.0
var _load := 0.0
var _captives := 0

func setup() -> void:
	var model := MODEL.instantiate()
	add_child(model)
	_body = model.get_node("Elder/Body")
	_head = _body.get_node("Head")
	_head.scale = Vector3.ONE * 0.865
	_jaw = _head.get_node("Jaw")
	_braid = _jaw.get_node("Braid")
	_sack = _body.get_node("Sack")
	_lantern = _body.get_node("Lantern")
	_sides = [LimbRig.new(_body, _head, -1), LimbRig.new(_body, _head, 1)]
	_surface.shader = SURFACE
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
		mesh.material_override = _surface
	_lantern.add_child(_flame)
	_flame.position = Vector3(0, -0.61, 0)
	_flame.light_color = Color("ff993c")
	_flame.light_specular = 0.0
	_flame.omni_range = 3.8
	_flame.omni_attenuation = 1.6
	animate(0, 0, &"idle", 0)

func animate(delta: float, speed: float, action: StringName, phase: float) -> void:
	var stone := phase if action == &"stone" else 0.0
	var elapsed := delta * (1.0 - smoothstep(0.27, 0.59, stone))
	_age += elapsed
	_stride = move_toward(_stride, minf(speed / 3.3, 1.0), elapsed * 5.8)
	_cycle = fposmod(_cycle + elapsed * TAU * maxf(1.0, speed / 3.3), TAU)
	_load = move_toward(_load, _captives, elapsed * 4.0)
	if action == &"grab":
		_grab = phase
	elif _grab >= RELEASE and _grab < RECOVERED and action in [&"idle", &"run"]:
		_grab += elapsed / Night.GRAB_TIME
	else:
		_grab = 0.0
	var windup := smoothstep(0.0, 0.22, _grab) * (1.0 - smoothstep(0.22, 0.48, _grab))
	var reach := smoothstep(0.19, 0.55, _grab) * (1.0 - smoothstep(0.61, 0.86, _grab))
	var hold := smoothstep(0.23, 0.55, _grab) * (1.0 - smoothstep(RELEASE, RECOVERED, _grab))
	var close := smoothstep(0.53, 0.61, _grab) * (1.0 - smoothstep(0.84, 0.93, _grab))
	var pull := smoothstep(0.6, 0.89, _grab)
	var twist := pull * (1.0 - smoothstep(0.86, 1.08, _grab))
	var stun := smoothstep(0.0, 0.08, phase) * (1.0 - smoothstep(0.74, 1.0, phase)) if action == &"stun" else 0.0
	var cheer := 1.0 if action == &"cheer" else 0.0
	var shock := smoothstep(0.04, 0.42, stone)
	var stagger := stun * sin(phase * TAU * 2.4)
	var stride := _stride * (1.0 - maxf(reach, shock))
	var sway := sin(_cycle + 0.33) * stride
	var swing := cos(_cycle + 0.15) * stride
	var bob := cos(2 * _cycle - 1.1) * stride
	var lag := cos(2 * _cycle - 1.86) * stride
	var breath := sin(_age * 2.16)
	var swoop := sin(7.5 * _age) * cheer
	_body.position = Vector3(
		0.095 * sway + 0.14 * stagger - 0.04 * reach + 0.075 * twist,
		1.44 + 0.027 * breath - 0.1 * stride - 0.071 * bob - 0.31 * reach - 0.245 * stun + 0.08 * shock + 0.072 * swoop,
		0.18 * reach - 0.07 * windup - 0.08 * twist
	)
	_body.rotation = Vector3(
		0.206 + 0.106 * stride - 0.016 * breath + 0.041 * lag + 0.243 * reach - 0.09 * windup - 0.08 * twist + 0.16 * stun - 0.23 * shock - 0.17 * cheer,
		0.146 * swing - 0.48 * reach + 0.26 * windup + 0.29 * twist + 0.063 * sin(_age * 1.37),
		-0.058 * sway - 0.23 * reach + 0.074 * twist + 0.16 * stagger - 0.13 * shock
	)
	_head.rotation = Vector3(
		-0.017 + 0.031 * breath - 0.025 * bob + 0.11 * hold + 0.18 * stun - 0.51 * shock - 0.34 * cheer,
		-_body.rotation.y * 0.81 + sin(_age * 1.07) * 0.145 * (1.0 - maxf(stride, hold)) + 0.27 * twist + 0.19 * stagger,
		0.075 * sway - 0.24 * stagger + 0.18 * shock + 0.04 * breath
	)
	_jaw.rotation.x = -0.027 + 0.021 * breath + 0.08 * windup + 0.09 * reach + 0.15 * stun + 0.25 * shock + 0.28 * cheer
	_braid.rotation = Vector3(-0.28 + 0.13 * lag - 0.32 * reach, 0.0, 0.17 * sway + 0.035 * breath)
	var blink := 1.0 - 0.95 * smoothstep(0.97, 1.0, cos(1.87 * _age + 2.0))
	for side in _sides:
		_body.position.y = side.plant(_body.transform, _cycle, stride)
	_sack.scale = Vector3(0.79 + _load * 0.102, 0.81 + _load * 0.057, 0.77 + _load * 0.12)
	_sack.rotation = Vector3(
		0.11 + 0.115 * lag + 0.016 * breath - 0.34 * reach,
		0.13 * sway,
		0.16 * sway + 0.035 * breath + 0.038 * _load * sin(_age * 5.7)
	)
	for side in _sides:
		var direction := side.signum
		var snatch := windup if direction > 0 else 0.0
		var shield := shock if direction < 0 else 0.0
		side.step(_body.transform, reach)
		var clearance := 0.084 if direction < 0 else 0.0
		side.arm.rotation = Vector3(
			0.035 + 0.48 * swing * direction + 0.34 * snatch - 1.06 * shield - 1.21 * cheer + 0.31 * reach - 0.45 * twist,
			-0.12 * direction - 0.12 * sway,
			direction * (0.316 + clearance + 0.047 * breath + 0.402 * snatch + 0.108 * stride + 0.83 * cheer + 0.22 * stun)
		)
		side.forearm.rotation = Vector3(-0.76 - 0.064 * breath - 0.18 * stride - 0.51 * snatch - 1.01 * shield + 0.13 * stun, 0, -direction * 0.274)
		side.hand.rotation = Vector3(0.12 - 0.16 * shield + 0.11 * bob, 0.62 * direction, -0.076 * direction)
		var curl := 0.151 + 0.108 * breath + 0.76 * stride - 0.97 * snatch + 1.74 * cheer + 0.69 * shield + 0.31 * stun
		if direction > 0 and hold > 0:
			side.reach(_body.transform, hold, pull, sack_position())
			curl = lerpf(curl, -1.0 + 2.0 * close, hold)
		side.grip(curl)
		side.brow.rotation.z = direction * (0.014 + 0.17 * windup - 0.115 * stun - 0.264 * shock + 0.037 * breath)
		side.brow.position.y = 0.26 + 0.011 * breath + 0.08 * shock + 0.04 * cheer + 0.043 * stun
		side.eye.scale.y = lerpf(blink, 1.15, shock) * (1.0 - 0.94 * stun)
		side.ear.rotation.z = direction * (0.07 * bob + 0.048 * breath - 0.24 * stun + 0.16 * snatch)
	_lantern.rotation = Vector3(-0.31 - 0.21 * swing - 0.21 * reach, 0.19 * breath, 0.11 + 0.106 * sway)
	_flame.light_energy = (1.65 + 0.09 * sin(15.7 * _age)) * (1.0 - smoothstep(0.21, 0.37, stone))
	_surface.set_shader_parameter(&"stone", stone)
	_surface.set_shader_parameter(&"ground", global_position.y)

func set_captives(count: int) -> void:
	_captives = count

func grip_position() -> Vector3:
	var side := _sides[1]
	return _body.transform * side.arm.transform * side.forearm.transform * side.hand.transform * LimbRig.PALM

func sack_position() -> Vector3:
	return _body.transform * _sack.transform * Vector3(0, -0.54, -0.43)
