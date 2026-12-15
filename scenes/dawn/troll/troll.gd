extends Node3D

const Night := preload("../night.gd")
const Abilities := preload("abilities.gd")
const KINS: Array[PackedScene] = [preload("res://scenes/dawn/troll/elder.glb"), preload("res://scenes/dawn/troll/crag.glb"), preload("res://scenes/dawn/troll/bog.glb")]
const SURFACE := preload("res://scenes/dawn/troll/elder.gdshader")
const CENTER := Vector3(0, 0.5, Night.REACH)
const PALM_CLEARANCE := Vector2(1.9, 1.36)
const RELEASE := 0.89
const RECOVERED := 1.23
const SHRUG := 0.18
const SIDLE := 0.4
const CHIN_UP := 0.2

class LimbRig:
	const PALM := Vector3(0, -0.45, -0.36)
	const KNEE_EASE := 0.16
	const BOOT_CLEARANCE := 1.35
	const STANCE := 0.258
	const HIP_LIFT := 0.116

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

	func stand() -> float:
		return shin.position.length() + foot.position.length() + HIP_LIFT

	func plant(body: Transform3D, cycle: float, stride: float, stems: Array[Vector2]) -> float:
		var phase := fposmod(cycle / TAU + (0.5 if signum < 0 else 0.0), 1.0)
		var swing := clampf((phase - 0.4) / 0.6, 0.0, 1.0)
		var travel := 1.0 - 5.0 * (phase - smoothstep(0.0, 1.0, swing))
		var lift := sin(PI * swing) * stride
		pitch = (0.36 * cos(PI * swing) + 0.1) * lift
		ankle = Vector3(signum * (absf(thigh.position.x) + STANCE + 0.055 * lift), 0.261 + 0.35 * lift, stride * 0.66 * travel)
		for stem in stems:
			var offset := Vector2(ankle.x + 0.03 * signum, ankle.z + 0.15) - stem
			var depth := maxf(0.0, BOOT_CLEARANCE - offset.length())
			var shift := offset.normalized() * (depth * depth / (depth + 0.04))
			ankle += Vector3(shift.x, 0, shift.y)
		var hip := body * thigh.position
		var horizontal := Vector2(hip.x - ankle.x, hip.z - ankle.z)
		var extension := shin.position.length() + foot.position.length()
		var limit := body.origin.y - hip.y + ankle.y + sqrt(maxf(0.0, extension * extension - horizontal.length_squared()))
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

	func _elbow(aim: Vector3, lower: float, pole: Vector3) -> Vector3:
		var axis := aim.normalized()
		var upper := forearm.position.length()
		var distance := minf(aim.length(), upper + lower)
		var along := (distance * distance + upper * upper - lower * lower) / (2.0 * distance)
		return axis * along + pole.slide(axis).normalized() * sqrt(maxf(0.0, upper * upper - along * along))

	func reach(body: Transform3D, amount: float, phase: float, pull: float, aim: Vector3, sack: Vector3, retreat: float) -> void:
		var shoulder := body.basis * arm.basis
		var relaxed := shoulder * (forearm.transform * (hand.transform * PALM))
		var lift := smoothstep(0.6, 0.715, phase)
		var raised := aim.lerp(Vector3(0.42, 1.5, 1.93) - Vector3(0.54, 0, 1.52) * retreat, lift)
		var arc := Vector3(1.03, 0.34, 0.22) * sin(PI * pull)
		var toss := raised.lerp(sack + Vector3(0.69, 0.82, 0.1), pull) + arc
		var grip := relaxed.lerp(toss - body * arm.position, amount)
		grip += Vector3(0.55 - 1.5 * retreat, 0.45, 0.42 - 1.35 * retreat) * sin(PI * amount)
		var wrist := Basis.from_euler(Vector3(-0.49 * (1.0 - pull), 0, -0.22 * smoothstep(0.45, 0.95, pull)))
		hand.basis = hand.basis.slerp(wrist, amount)
		var span := hand.position + hand.basis * PALM
		var pole := Vector3(0.54 + 0.85 * lift * (1.0 - pull), 1.55 * pull, -1)
		var elbow := _elbow(grip, span.length(), (shoulder * forearm.position).lerp(pole, amount))
		var rest := shoulder.slerp(Basis.IDENTITY, amount)
		var upper_pose := Basis(Quaternion((rest * forearm.position).normalized(), elbow.normalized())) * rest
		var turn := smoothstep(0.0, 1.5, CENTER.z - aim.z - 0.5 * aim.x)
		var angle := lerpf(0.94 - 0.66 * turn, 1.47, smoothstep(0.575, 0.77, phase)) + 0.11 * pull
		var facing := (shoulder * forearm.basis).slerp(Basis(Vector3.UP, angle), amount)
		var lower_pose := Basis(Quaternion((facing * span).normalized(), (grip - elbow).normalized())) * facing
		arm.basis = body.basis.transposed() * upper_pose
		forearm.basis = upper_pose.transposed() * lower_pose

signal dressed

var kind := 0
var _stand: float
var _model: Node3D
var _body: Node3D
var _head: Node3D
var _jaw: Node3D
var _braid: Node3D
var _sack: Node3D
var _strap: Vector3
var bow := 0.0
var lift := 0.0
var _lantern: Node3D
var _sides: Array[LimbRig]
var _flame := OmniLight3D.new()
var _surface := ShaderMaterial.new()
var _age := 0.0
var _cycle := 0.0
var _stride := 0.0
var _grab := 0.0
var _target := Vector3.INF
var _aim := CENTER
var _stems: Array[Vector2] = []
var _load := 0.0
var _captives := 0

func setup() -> void:
	_model = KINS[kind].instantiate()
	add_child(_model)
	_body = _model.get_node("Elder/Body")
	_head = _body.get_node("Head")
	_head.scale = Vector3.ONE * 0.865
	_jaw = _head.get_node("Jaw")
	_braid = _jaw.get_node("Braid")
	_sack = _body.get_node("Sack")
	_lantern = _body.get_node("Lantern")
	_sides = [LimbRig.new(_body, _head, -1), LimbRig.new(_body, _head, 1)]
	_surface.shader = SURFACE
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D"):
		mesh.material_override = _surface
	_lantern.add_child(_flame)
	_flame.position = Vector3(0, -0.61, 0)
	_flame.light_color = Color("ff993c")
	_flame.light_specular = 0.0
	_flame.omni_range = 3.8
	_flame.omni_attenuation = 1.6
	dress(kind)

func dress(chosen: int) -> void:
	kind = chosen
	var source := KINS[kind].instantiate()
	for part: Node3D in _model.find_children("*", "Node3D"):
		var twin: Node3D = source.get_node(_model.get_path_to(part))
		part.position = twin.position
		if part is MeshInstance3D:
			part.mesh = twin.mesh
	source.free()
	scale = Vector3.ONE * Abilities.STATURE[kind]
	_surface.set_shader_parameter(&"kin", kind)
	_strap = _sack.position
	_stand = _sides[0].stand()
	animate(0, 0, &"idle", 0)
	dressed.emit()

func animate(delta: float, speed: float, action: StringName, phase: float) -> void:
	var stone := phase if action == &"stone" else 0.0
	var elapsed := delta * (1.0 - smoothstep(0.27, 0.59, stone))
	_age += elapsed
	_stride = move_toward(_stride, minf(speed / 3.3, 1.0), elapsed * 5.8)
	_cycle = fposmod(_cycle + elapsed * TAU * maxf(1.0, speed / 3.3), TAU)
	_load = move_toward(_load, _captives, elapsed * 4.0)
	bow = Night.bow_amount(phase) if action == &"stoop" else move_toward(bow, 0.0, elapsed * 2.55)
	_stems.clear()
	var center := Vector2(global_position.x, global_position.z)
	var guard := 0.0
	var roof := 0.0
	var shrug := Vector2.ZERO
	for site: Vector2 in Night.Map.CAPS:
		if site.distance_squared_to(center) < 16.0:
			var local := to_local(Night.Map.point(site))
			var stem := Vector2(local.x, local.z)
			_stems.append(stem)
			guard = maxf(guard, 1.0 - smoothstep(0.48, 1.54, stem.distance_to(Vector2(0, 1.92))))
			roof = maxf(roof, 1.0 - smoothstep(2.2, 3.6, stem.length()))
			shrug += stem.normalized() * (1.0 - smoothstep(2.0, 3.2, stem.length()))
	shrug = shrug.limit_length()
	if action == &"grab":
		if _grab < 0.6 and (phase < 0.55 or _target != Vector3.INF):
			var goal := to_local(_target) if _target != Vector3.INF else _empty_reach()
			_aim = goal if _grab <= 0.19 or delta == 0.0 else _aim.move_toward(goal, delta * 15.0)
		_grab = phase
	elif _grab >= RELEASE and _grab < RECOVERED and action in [&"idle", &"run"]:
		_grab += elapsed / Night.GRAB_TIME
	else:
		_grab = 0.0
		_aim = CENTER
	var windup := smoothstep(0.0, 0.22, _grab) * (1.0 - smoothstep(0.22, 0.48, _grab))
	var reach := smoothstep(0.19, 0.55, _grab) * (1.0 - smoothstep(0.6, 0.79, _grab))
	var hold := smoothstep(0.23, 0.55, _grab) * (1.0 - smoothstep(0.97, RECOVERED, _grab))
	var close := smoothstep(0.525, 0.61, _grab) * (1.0 - smoothstep(RELEASE, 0.99, _grab))
	var squeeze := smoothstep(0.6, 0.66, _grab) * (1.0 - smoothstep(0.76, 0.85, _grab))
	var pull := smoothstep(0.78, 1.0, _grab)
	var twist := pull * (1.0 - smoothstep(0.95, 1.15, _grab))
	var lean := (_aim - CENTER) * reach
	var retreat := maxf(0.0, _aim.y - CENTER.y) if _target == Vector3.INF else 0.0
	var recoil := reach * retreat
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
		0.095 * sway + 0.14 * stagger - 0.04 * reach + 0.075 * twist + 0.13 * lean.x,
		_stand + 0.027 * breath - 0.1 * stride - 0.071 * bob - 0.42 * reach - 0.245 * stun + 0.08 * shock + 0.072 * swoop,
		0.18 * reach - 0.07 * windup - 0.08 * twist + 0.14 * lean.z
	)
	_body.rotation = Vector3(
		0.206 + 0.106 * stride - 0.016 * breath + 0.041 * lag + 0.29 * reach - 0.09 * windup - 0.08 * twist + 0.16 * stun - 0.23 * shock - 0.17 * cheer + 0.2 * lean.z,
		0.146 * swing - 0.62 * reach + 0.26 * windup + 0.29 * twist + 0.063 * sin(_age * 1.37) + 0.44 * lean.x,
		-0.058 * sway - 0.23 * reach + 0.074 * twist + 0.16 * stagger - 0.13 * shock
	)
	_body.position += Vector3(0.115, -0.59, -0.14) * bow
	_body.rotation += Vector3(0.23, -0.06, -0.13) * bow
	_body.position += Vector3(0, 0.5, -0.16) * recoil
	_body.rotation += Vector3(-0.22 * recoil - 0.1 * guard, 0.32 * recoil, 0)
	_head.rotation = Vector3(
		-0.017 + 0.031 * breath - 0.025 * bob + 0.11 * hold + 0.18 * stun - 0.51 * shock - 0.34 * cheer,
		-_body.rotation.y * 0.81 + sin(_age * 1.07) * 0.145 * (1.0 - maxf(stride, hold)) + 0.27 * twist + 0.19 * stagger,
		0.075 * sway - 0.24 * stagger + 0.18 * shock + 0.04 * breath
	)
	_head.rotation += Vector3(0.19, 0.32, 0.1) * bow
	_head.rotation.x -= 0.35 * recoil + 0.21 * guard + CHIN_UP * shrug.length()
	_jaw.rotation.x = -0.027 + 0.021 * breath + 0.08 * windup + 0.09 * reach + 0.15 * stun + 0.25 * shock + 0.28 * cheer
	var roaring := action == &"roar"
	var rear := smoothstep(0.0, Abilities.ROAR_BLAST, phase) * (1.0 - smoothstep(Abilities.ROAR_BLAST, Abilities.ROAR_BLAST + 0.07, phase)) if roaring else 0.0
	var bellow := smoothstep(Abilities.ROAR_BLAST - 0.03, Abilities.ROAR_BLAST + 0.05, phase) * (1.0 - smoothstep(0.76, 1.0, phase)) if roaring else 0.0
	var tremor := bellow * sin(_age * 61.0)
	var leaping := action == &"leap"
	var flight := Abilities.flight(phase) if leaping else 0.0
	var coil := smoothstep(0.0, Abilities.LEAP_TAKEOFF, phase) * (1.0 - smoothstep(Abilities.LEAP_TAKEOFF - 0.02, Abilities.LEAP_TAKEOFF + 0.05, phase)) if leaping else 0.0
	var soar := sin(PI * flight)
	var slam := smoothstep(Abilities.LEAP_LANDING - 0.03, Abilities.LEAP_LANDING + 0.03, phase) * (1.0 - smoothstep(0.84, 1.0, phase)) if leaping else 0.0
	lift = 1.3 * (1.0 - roof) * 4.0 * flight * (1.0 - flight)
	_model.position.y = lift
	_body.position += Vector3(0, 0.14, -0.3) * rear + Vector3(0.02 * tremor, -0.06, 0.32) * bellow + Vector3(0, -0.62, -0.12) * coil + Vector3(0, 0.12, 0.16) * soar + Vector3(0, -0.7, 0.24) * slam
	_body.rotation += Vector3(-0.42, 0, 0) * rear + Vector3(0.34, 0.03 * tremor, 0) * bellow + Vector3(0.44, 0, 0) * coil + Vector3(-0.24, 0, 0) * soar + Vector3(0.52, 0, 0) * slam
	_head.rotation += Vector3(-0.5, 0, 0) * rear + Vector3(-0.2, 0.05 * tremor, 0.04 * tremor) * bellow + Vector3(-0.3, 0, 0) * coil + Vector3(-0.22, 0, 0) * slam
	_jaw.rotation.x += 0.16 * rear + 0.62 * bellow + 0.2 * soar
	_braid.rotation = Vector3(-0.28 + 0.13 * lag - 0.32 * reach + 0.3 * guard, 0.0, 0.17 * sway + 0.035 * breath)
	var blink := 1.0 - 0.95 * smoothstep(0.97, 1.0, cos(1.87 * _age + 2.0))
	shrug *= 1.0 - hold
	_body.position -= Vector3(shrug.x, 0.0, shrug.y) * SIDLE
	_body.rotation = (Basis.from_euler(Vector3(-shrug.y, 0.0, shrug.x) * SHRUG) * _body.basis).get_euler()
	for side in _sides:
		_body.position.y = side.plant(_body.transform, _cycle, stride, _stems)
	_sack.scale = Vector3(0.79 + _load * 0.102, 0.81 + _load * 0.057, 0.77 + _load * 0.12)
	var lowered := Vector3(0.71, 0.12 + _sack.scale.y * 1.16, -1.02)
	_sack.position = _strap.lerp(_body.transform.affine_inverse() * lowered, bow)
	if kind == Abilities.CRAG:
		_surface.set_shader_parameter(&"sack_travel", _sack.position - _strap)
	_sack.rotation = Vector3(
		0.11 + 0.115 * lag + 0.016 * breath - 0.34 * reach,
		0.13 * sway,
		0.16 * sway + 0.035 * breath + 0.038 * _load * sin(_age * 5.7)
	)
	_sack.rotation += Vector3(-0.49, 0.0, 0.12) * bow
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
		side.arm.rotation += Vector3(-0.44, 0, direction * 0.22) * bow
		side.arm.rotation += Vector3(0.52, 0, direction * 0.18) * rear + Vector3(-1.05, 0.1 * direction, direction * 0.72) * bellow
		side.arm.rotation += Vector3(0.82, 0, direction * 0.12) * coil + Vector3(-1.45, 0, direction * 0.32) * soar + Vector3(-1.05, 0, direction * 0.24) * slam
		side.forearm.rotation = Vector3(-0.76 - 0.064 * breath - 0.18 * stride - 0.51 * snatch - 1.01 * shield + 0.13 * stun, 0, -direction * 0.274)
		side.hand.rotation = Vector3(0.12 - 0.16 * shield + 0.11 * bob, 0.62 * direction, -0.076 * direction)
		var curl := 0.151 + 0.108 * breath + 0.76 * stride - 0.97 * snatch + 1.74 * cheer + 0.69 * shield + 0.31 * stun
		if direction > 0 and hold > 0:
			side.reach(_body.transform, hold, _grab, pull, _aim, sack_position(), retreat)
			curl = lerpf(curl, -1.0 + 2.0 * close + 0.095 * squeeze, hold)
		side.grip(curl - 1.3 * bellow - 0.9 * soar)
		side.brow.rotation.z = direction * (0.014 + 0.17 * windup + 0.24 * bellow - 0.115 * stun - 0.264 * shock + 0.037 * breath)
		side.brow.position.y = 0.26 + 0.011 * breath + 0.08 * shock + 0.04 * cheer + 0.043 * stun
		side.eye.scale.y = lerpf(blink, 1.15, shock) * (1.0 - 0.94 * stun)
		side.ear.rotation.z = direction * (0.07 * bob + 0.048 * breath - 0.24 * stun + 0.16 * snatch)
	_lantern.rotation = Vector3(-0.31 - 0.21 * swing - 0.21 * reach, 0.19 * breath, 0.11 + 0.106 * sway)
	_flame.light_energy = (3.3 + 0.18 * sin(15.7 * _age)) * (1.0 - smoothstep(0.21, 0.37, stone))
	_surface.set_shader_parameter(&"stone", stone)
	_surface.set_shader_parameter(&"ground", global_position.y)
	_surface.set_shader_parameter(&"charge", 0.35 * rear + bellow + 0.8 * soar + slam)

func _empty_reach() -> Vector3:
	var goal := CENTER
	for stalk in _stems:
		var lateral := stalk.x / PALM_CLEARANCE.x
		if stalk.y > 0.0 and absf(lateral) < 1.0:
			goal.z = minf(goal.z, stalk.y - PALM_CLEARANCE.y * sqrt(1.0 - lateral * lateral))
	goal.y += 0.5 * (CENTER.z - goal.z)
	return goal

func set_target(world_target: Vector3) -> void:
	_target = world_target

func set_captives(count: int) -> void:
	_captives = count

func grip_position() -> Vector3:
	var side := _sides[1]
	return _body.transform * side.arm.transform * side.forearm.transform * side.hand.transform * LimbRig.PALM

func sack_position() -> Vector3:
	return _body.transform * _sack.transform * Vector3(0, -0.54, -0.43)
