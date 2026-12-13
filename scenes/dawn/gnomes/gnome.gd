extends Node3D

const Headwear := preload("headwear.gd")
const Pattern := preload("pattern.gd")
const RELEASE := [0.34, 0.645]
const CAST := Vector3(0.245, 0.46, 0.198)
const GRIPS := [Vector3(2.45, -10.84, 0.65), Vector3(-2.45, -10.84, 0.65)]
const TEMPER := [
	Vector3(-0.15, 0.16, 0.33), Vector3(-0.23, 0.52, 0.67), Vector3(-0.18, -0.46, 0.54), Vector3(0.0, -0.09, 0.02), Vector3(-0.066, 0.45, 0.29)
]

static var cloth := ShaderMaterial.new()
static var millinery: Dictionary[int, ArrayMesh] = {}
static var patterns: Dictionary[int, Pattern] = {}

var torso: MeshInstance3D
var head: MeshInstance3D
var hat: Node3D
var brows: Array[Node3D] = []
var expression: ShaderMaterial
var cape: MeshInstance3D
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var knuckles: Array[Node3D] = []
var braids: Array[Node3D] = []
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var boots: Array[Node3D] = []
var age := 0.0
var stride := 0.0
var stride_scale: float
var pace := 0.0
var sneaking := 0.0
var dashing := 0.0
var jumping := 0.0
var reaching := 0.0
var trapped := 0.0
var cheering := 0.0
var variant: int
var _drawn := false


static func _static_init() -> void:
	cloth.shader = preload("felt.gdshader")


static func make_hat(index: int) -> MeshInstance3D:
	if not millinery.has(index):
		millinery[index] = Headwear.new(index, Pattern.CAPS[index]).bake()
	var piece := MeshInstance3D.new()
	piece.mesh = millinery[index]
	piece.material_override = cloth
	piece.scale = Vector3.ONE * 0.01
	return piece


func setup(index: int) -> void:
	variant = index
	var offset := get_index() - index
	age = index * 2.371 + offset * 1.317
	if not patterns.has(index):
		patterns[index] = Pattern.new(index)
	var pattern := patterns[index]
	var frame := Node3D.new()
	add_child(frame)
	var breadth: float = [1.05, 1.0, 0.95, 1.13, 0.95][index]
	var height: float = [0.995, 0.964, 1.021, 1.045, 1.015][index]
	frame.scale = 0.01 * Vector3(breadth, height, breadth)
	stride_scale = 1.0 / frame.scale.z
	stride = fposmod(index * 0.382 + offset * 0.219, 1.0)
	torso = _dress(frame, pattern.coat)
	if index == 0 or index == 4:
		cape = _dress(torso, pattern.mantle, Vector3(0, 22.72, -8.86))
	head = _dress(torso, pattern.face, Vector3.UP * 37.86)
	expression = ShaderMaterial.new()
	expression.shader = preload("expression.gdshader")
	expression.set_shader_parameter(&"identity", index)
	head.material_override = expression
	head.scale = Vector3(0.878, 0.896, 0.878)
	_dress(head, pattern.features)
	hat = make_hat(index)
	head.add_child(hat)
	hat.scale = Vector3(0.95, 1.0, 0.96)
	hat.position.y = 9.4
	for slot in 2:
		var side := 2 * slot - 1
		brows.append(_dress(head, pattern.brows[slot], Vector3(side * 6.05, 5.13, 13.13)))
		if variant == 2:
			braids.append(_dress(head, pattern.braids[slot], Vector3(side * 13.47, -0.75, 7.27)))
		arms.append(_dress(torso, pattern.sleeves[slot], Vector3(side * 11.4, 18, 0)))
		elbows.append(_dress(arms[slot], pattern.cuffs[slot], Vector3.DOWN * 10.26))
		knuckles.append(_dress(elbows[slot], pattern.fingers[slot], Vector3(0, -11.21, 0.13)))
		thighs.append(_dress(frame, pattern.trouser))
		shins.append(_dress(frame, pattern.shins[slot]))
		boots.append(_dress(frame, pattern.shoe))
	animate(0.0, 0.0, &"idle", 0.0)


func _dress(parent: Node3D, mesh: ArrayMesh, at := Vector3.ZERO) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = cloth
	piece.position = at
	parent.add_child(piece)
	return piece


func animate(delta: float, speed: float, action: StringName, phase: float) -> void:
	_drawn = false
	age += delta
	var blend := 1.0 - exp(-delta * 12.0)
	pace = lerpf(pace, speed, 1.0 - exp(-delta * 23.0))
	sneaking = lerpf(sneaking, float(action == &"crouch"), blend)
	dashing = lerpf(dashing, float(action == &"dash"), blend)
	jumping = lerpf(jumping, float(action == &"jump"), blend)
	reaching = lerpf(reaching, float(action == &"rescue"), blend)
	trapped = lerpf(trapped, float(action == &"carried"), blend)
	cheering = lerpf(cheering, float(action == &"cheer"), blend)
	var cadence := (1.05 + 2.92 * pace / (pace + 3.93) - 0.29 * sneaking) * sqrt(stride_scale * 0.01)
	stride = fposmod(stride + delta * cadence, 1.0)
	var moving := smoothstep(0.0, 1.45, pace) * (1.0 - trapped - jumping)
	var sprint := smoothstep(3.0, 6.0, pace)
	var cycle := TAU * stride
	var swing := sin(cycle - 0.11) * moving
	var shift := -cos(cycle - 0.19) * moving
	var bounce := swing * swing * (1.0 - 0.71 * sneaking)
	var glance := sin(age * 1.21) + 0.4 * sin(age * 2.08)
	var strain := sin(age * 10.74) * (0.68 + 0.32 * cos(age * 2.92))
	var hop := maxf(0.0, sin(age * 6.72)) * cheering
	var lean := (0.17 + 0.083 * sprint) * moving + 0.28 * sneaking + 0.21 * dashing + (0.24 + 0.064 * strain) * reaching
	var lift := hop * hop * 6.0 + trapped * (5.2 + strain * 1.86)
	var breath := 0.39 * sin(age * 2.83)
	var height := 25.84 + breath + lift + (1.75 + 0.41 * sprint) * bounce - sneaking * 9.23 - reaching * 4.78
	torso.position = Vector3((0.59 + sneaking * 0.53) * shift + trapped * strain * 1.74, height, -6 * lean)
	torso.rotation = Vector3(lean, 0.126 * swing + trapped * glance * 0.25, -0.035 * shift + 0.073 * trapped * strain)
	head.rotation = Vector3(
		-0.08 - lean * 0.79 + 0.032 * bounce - 0.13 * hop - 0.11 * trapped,
		glance * (0.14 - 0.086 * moving + 0.16 * sneaking) - 0.105 * swing,
		cos(age * 1.86) * 0.041 + 0.037 * shift + 0.086 * trapped * strain
	)
	var blink := smoothstep(0, 0.092, absf(fposmod(age, 3.57) - 1.0))
	var focus := minf(1.0, sneaking + 0.72 * moving + reaching)
	var calm := maxf(0.0, 1.0 - focus - trapped - cheering - jumping)
	var temper: Vector3 = TEMPER[variant] * calm
	var watch := sin(age * 0.96 + variant * 0.52)
	expression.set_shader_parameter(&"gaze", Vector4(0.7 * glance, 0.08 + 0.31 * breath + 0.31 * watch, blink, focus))
	expression.set_shader_parameter(&"mood", Vector3(trapped, cheering + temper.z, reaching))
	var brim := -0.97 if variant == 0 else 0.0
	hat.rotation = Vector3(-0.076 * moving + 0.046 * bounce - 0.08 * hop, brim + 0.026 * glance, 0.052 - 0.037 * swing)
	var grasp := clampf(0.64 + 0.45 * moving - 0.63 * trapped - 0.61 * cheering - 0.56 * reaching, 0.03, 1.0)
	for index in 2:
		var side := index * 2 - 1
		brows[index].rotation.z = side * (temper.x + 0.083 * focus - 0.31 * trapped - 0.18 * cheering) + 0.05 * glance
		brows[index].position.y = 5.04 + side * (temper.y + 0.21 * glance) + 0.88 * trapped + 0.54 * cheering - 0.15 * focus
		var drive := (0.64 + 0.14 * sprint - 0.31 * sneaking) * side * swing
		var pitch := 0.08 + side * 0.03 * glance + (drive + 0.21 * moving) * (1.0 - dashing)
		knuckles[index].rotation.z = -side * grasp
		knuckles[index].rotation.x = -0.14 * drive
		pitch += dashing * 0.61 - reaching * (1.51 + side * 0.12 * sin(age * 9.8)) - jumping * 0.52
		arms[index].position.z = reaching * (4.68 + side * 1.36 * cos(age * 9.8))
		var spread := (
			0.32
			+ 0.04 * breath
			+ sneaking * 0.31
			+ jumping * (0.83 + 0.09 * side)
			+ trapped * (1.85 + side * strain * 0.42)
			+ cheering * (2.02 + 0.16 * side * cos(age * 7.79))
		)
		arms[index].basis = Basis(Vector3.BACK, side * spread) * Basis(Vector3.RIGHT, pitch)
		if variant == 2:
			braids[index].rotation = Vector3(
				-0.19 + 0.17 * moving + 0.12 * shift + 0.12 * strain * trapped, 0, side * (0.14 + 0.13 * bounce) + 0.065 * glance
			)
		var flex := 0.54 + 0.13 * sprint - 0.22 * drive + 0.07 * shift * side
		elbows[index].rotation = Vector3.LEFT * (0.29 + flex * moving * (1.0 - dashing) + 0.31 * sneaking + 0.16 * trapped * strain + 0.29 * reaching)
		_step(index, side, cadence, lift, phase)
	_hem()
	if variant == 0 or variant == 4:
		cape.rotation = Vector3(0.33 + 0.23 * moving + 0.062 * bounce + 0.027 * glance, 0.04 * swing, 0.026 * swing)
		cape.set_instance_shader_parameter(&"curl", Vector2(0.08 + 0.28 * moving + 0.14 * sneaking, 0.09 * shift))


func clench(phase: float) -> void:
	var held := smoothstep(0.54, 0.587, phase) * (1.0 - smoothstep(0.905, 0.99, phase))
	var dip := 1.0 - smoothstep(0.587, 0.674, phase)
	var kick := sin((phase - 0.582) * TAU * 3.81)
	var twist := sin((phase - 0.62) * TAU * 3.81)
	torso.position.x *= 1.0 - held
	torso.rotation = torso.rotation.lerp(Vector3(0.08 + 0.17 * dip, 0.12 * twist, 0.063 * kick), held)
	head.rotation = head.rotation.lerp(Vector3(0.67 * dip - 0.68, 0.16 + 0.19 * kick, -0.17 * twist), held)
	hat.rotation.x += held * (0.11 * twist - 0.08 * dip)
	var gaze: Vector4 = expression.get_shader_parameter(&"gaze")
	expression.set_shader_parameter(&"gaze", gaze.lerp(Vector4(0.24 - 0.32 * kick, 0.51 - 0.89 * dip, 1.0 - dip * 0.93, 0), held))
	expression.set_shader_parameter(&"mood", Vector3(maxf(trapped, held), 0, dip * held))
	for index in 2:
		var side := 2 * index - 1
		var effort := side * kick
		brows[index].rotation.z = lerpf(brows[index].rotation.z, -0.42 * side + 0.09 * kick, held)
		brows[index].position.y += held * (0.58 + 0.34 * effort - 1.08 * dip)
		var sleeve := Basis.from_euler(Vector3(-0.69 - 0.11 * dip, 0, -side * 0.12))
		var cuff := Basis.from_euler(Vector3(-2.03 + 0.22 * effort, -side * 0.41, 0))
		arms[index].position.z = lerpf(arms[index].position.z, 4.12, held)
		arms[index].basis = arms[index].basis.slerp(sleeve, held)
		elbows[index].basis = elbows[index].basis.slerp(sleeve.transposed() * cuff, held)
		knuckles[index].rotation.z = lerpf(knuckles[index].rotation.z, -side * (1.18 - 0.31 * effort), held)
		var ankle := Vector3(side * (7.5 + 1.2 * effort), torso.position.y - 16.6 + 2.1 * effort, 8.3 + 2.6 * side + 6.0 * effort)
		var boot := boots[index]
		_leg(index, side, boot.position.lerp(ankle, held), lerpf(boot.rotation.x, 0.1 - 0.54 * effort, held))
	_hem()


func plant(phase: float) -> void:
	_drawn = phase >= 0.15
	var gather := smoothstep(0.0, 0.126, phase)
	var hold := gather * (1.0 - smoothstep(0.883, 1.0, phase))
	var dip := gather * (1.0 - smoothstep(0.142, 0.23, phase))
	var tension := smoothstep(0.793, 0.86, phase) * (1.0 - smoothstep(0.86, 0.945, phase))
	var stroke := 0.0
	var recoil := 0.0
	for index in 2:
		var beat: float = phase - RELEASE[index]
		var wind := smoothstep(-0.122, -0.07, beat) * (1.0 - smoothstep(-0.07, -0.018, beat))
		var toss := smoothstep(-0.06, 0.003, beat) * (1.0 - smoothstep(0.024, 0.159, beat))
		stroke += (index * 2 - 1) * (toss - 0.61 * wind)
		recoil += wind + 0.82 * smoothstep(0.013, 0.067, beat) * (1.0 - smoothstep(0.067, 0.147, beat))
	var watch := smoothstep(0.16, 0.26, phase) * (2.0 * smoothstep(0.447, 0.573, phase) - 1.0) * (1.0 - smoothstep(0.737, 0.855, phase))
	torso.position += Vector3(2.44 * stroke, -2.72 * dip - 2.38 * recoil - 1.66 * tension, 2.19 * absf(stroke) - 1.81 * tension)
	torso.rotation += Vector3(0.22 * dip + 0.13 * absf(stroke) - 0.19 * tension, -0.28 * stroke, -0.12 * stroke)
	head.rotation += Vector3(0.64 * dip + 0.13 * hold + 0.22 * tension, 0.53 * watch + 0.28 * stroke, 0.09 * stroke)
	hat.rotation.x += 0.11 * recoil - 0.09 * tension
	var gaze: Vector4 = expression.get_shader_parameter(&"gaze")
	expression.set_shader_parameter(&"gaze", gaze.lerp(Vector4(0.64 * watch, -0.19 - 0.69 * dip, gaze.z, 1.0), hold))
	expression.set_shader_parameter(&"mood", Vector3(0, 0.28 * tension, 0.52 * recoil))
	for index in 2:
		var side := 2 * index - 1
		brows[index].rotation.z += side * 0.22 * recoil
		brows[index].position.y += 0.71 * side * watch - 0.38 * dip
		var beat: float = phase - RELEASE[index]
		var stride_weight := smoothstep(-0.144, -0.041, beat) * (1.0 - smoothstep(0.869 + 0.031 * index, 1.0, phase))
		var boot := boots[index]
		var ankle := boot.position.lerp(Vector3(9.46 * side, 4.04, 5.36), stride_weight)
		ankle.y += 2.51 * sin(PI * stride_weight)
		_leg(index, side, ankle, boot.rotation.x * (1.0 - stride_weight))
		_cast_arm(index, side, phase, beat, hold, tension)
	_hem()


func _cast_arm(index: int, side: int, phase: float, beat: float, hold: float, tension: float) -> void:
	var lift := smoothstep(0.15, 0.211, phase)
	var draw := torso.to_global(Pattern.HOLDERS[index] + Vector3.UP * (12.57 * lift))
	var stroke := clampf(1.0 + beat / 0.062, 0.0, 1.0)
	var sweep := Vector3(0.111, 0.407, 0.155).bezier_interpolate(Vector3(0.093, 0.374, 0.14), Vector3(0.133, 0.38, 0.11), CAST, stroke)
	var follow := 1.0 - clampf(beat / 0.031, 0.0, 1.0)
	sweep += Vector3(0.062, 0.041, 0.045) * (1.0 - follow * follow)
	var hand := Vector3(0.198, 0.442, 0.165).lerp(sweep, smoothstep(-0.111, -0.062, beat))
	var guide := Vector3(0.086 + 0.122 * tension, 0.341 - 0.048 * tension, 0.187 - 0.031 * tension)
	hand = hand.lerp(guide, smoothstep(0.031, 0.158, beat))
	hand.x *= side
	var goal := draw.lerp(to_global(hand), smoothstep(0.202, 0.252, phase))
	var curl := smoothstep(0.106, 0.15, phase) * (1.0 - smoothstep(0.0, 0.027, beat))
	var roll := side * (0.31 - 0.46 * lift + 0.55 * stroke)
	_grip(index, goal, hold, roll, curl + 0.74 * tension)


func peg_position(index: int) -> Vector3:
	if _drawn:
		return elbows[index].to_global(GRIPS[index])
	return torso.to_global(Pattern.HOLDERS[index])


func coil_position() -> Vector3:
	return torso.to_global(Pattern.SPOOL)


func untie(brace: Vector3, pull: Vector3, progress: float) -> void:
	var local := to_local(brace)
	var alignment := smoothstep(0.1, 0.22, local.z) * (1.0 - smoothstep(0.04, 0.16, absf(local.x + 0.085)))
	if alignment == 0.0:
		return
	var plant := smoothstep(0.07, 0.22, progress)
	var pinch := smoothstep(0.17, 0.31, progress)
	var tug := smoothstep(0.31, 0.44, progress) * (1.0 - smoothstep(0.44, 0.55, progress))
	var yank := smoothstep(0.52, 0.72, progress)
	var snap := smoothstep(0.68, 0.81, progress) * (1.0 - smoothstep(0.81, 1.0, progress))
	var release := smoothstep(0.72, 0.92, progress)
	var focus := alignment * plant * (1.0 - smoothstep(0.82, 1.0, progress))
	var twist := 0.13 * tug + 0.28 * yank
	var shift := Vector3(1.75 - 1.67 * tug - 3.64 * yank, -1.42 + 1.1 * tug + 1.15 * yank + 3.7 * snap, -0.86 - 2.1 * snap)
	torso.position = torso.position.lerp(Vector3(0, 21.3, 0) + shift, focus)
	torso.rotation = torso.rotation.lerp(Vector3(0.16 - 0.31 * twist - 0.21 * snap, twist, -0.12 + 0.2 * yank), focus)
	head.rotation = head.rotation.lerp(Vector3(0.39 + 0.12 * tug - 0.53 * snap, 0.18 * pinch - twist, 0.1 - 0.21 * yank), focus)
	hat.rotation.x += focus * (0.18 * snap - 0.09 * tug)
	var gaze: Vector4 = expression.get_shader_parameter(&"gaze")
	expression.set_shader_parameter(&"gaze", gaze.lerp(Vector4(0.65 * pinch, -0.81 + 1.37 * snap, gaze.z, 1.0 - snap), focus))
	expression.set_shader_parameter(&"mood", Vector3(snap * 0.65, 0, reaching + 0.52 * tug))
	for index in 2:
		var side := index * 2 - 1
		var boot := boots[index]
		_leg(index, side, boot.position, boot.rotation.x)
		brows[index].rotation.z += focus * side * (0.22 * tug - 0.51 * snap)
		brows[index].position.y += focus * (side * 0.38 + 1.1 * snap)
	_hem()
	var hold := alignment * (1.0 - release)
	_grip(0, brace, hold * plant, -0.18 - 0.21 * tug, smoothstep(0.13, 0.24, progress))
	_grip(1, pull, hold * pinch, -0.58 + 0.78 * pinch + 0.45 * tug + 0.69 * yank, smoothstep(0.24, 0.34, progress))
	var recoil := snap * release
	arms[0].rotate(Vector3.BACK, -0.54 * recoil)
	arms[1].rotate(Vector3.RIGHT, 1.31 * recoil)
	arms[1].rotate(Vector3.BACK, 0.73 * recoil)
	elbows[1].rotate_object_local(Vector3.RIGHT, -0.41 * recoil)


func _grip(index: int, point: Vector3, weight: float, roll: float, curl: float) -> void:
	var side := index * 2 - 1
	var target := torso.to_local(point)
	var hand: Vector3 = GRIPS[index]
	var shoulder := arms[index]
	var joint := elbows[index]
	var upper := joint.position.length()
	var lower := hand.length()
	var reach := upper + lower
	var lateral := Vector2(target.x - shoulder.position.x, target.y - shoulder.position.y)
	var depth := sqrt(maxf(0.0, (reach - 1.7) * (reach - 1.7) - lateral.length_squared()))
	shoulder.position.z = lerpf(shoulder.position.z, clampf(target.z - depth, 2.3, 9.0), weight)
	var offset := target - shoulder.position
	var axis := offset.normalized()
	var distance := clampf(offset.length(), lower - upper + 0.1, reach - 0.02)
	var along := (distance * distance + upper * upper - lower * lower) / (2.0 * distance)
	var bend := Vector3(side * 0.82, -0.92 + 0.38 * roll, -0.23).slide(axis).normalized()
	var elbow := along * axis + bend * sqrt(maxf(0.0, upper * upper - along * along))
	var forearm := (axis * distance - elbow).normalized()
	var sleeve := Basis(Quaternion(Vector3.DOWN, elbow.normalized()))
	var wrist := Basis(forearm, roll) * Basis(Quaternion(hand.normalized(), forearm))
	shoulder.basis = shoulder.basis.slerp(sleeve, weight)
	joint.basis = joint.basis.slerp(sleeve.transposed() * wrist, weight)
	knuckles[index].rotation.z = lerpf(knuckles[index].rotation.z, -side * (0.09 + 1.29 * curl), weight)


func _hem() -> void:
	var hem := Vector2.ZERO
	var frame_to_torso := torso.transform.affine_inverse()
	for index in 2:
		var knee := frame_to_torso * shins[index].position
		hem[index] = smoothstep(-9.0, 0.0, knee.y) * smoothstep(1.0, 8.0, knee.z)
	torso.set_instance_shader_parameter(&"hem", hem)


func _step(index: int, side: int, cadence: float, lift: float, phase: float) -> void:
	var distance := stride_scale * pace / cadence
	var span := 28.0 - 5.12 * sneaking
	var contact := minf(0.55, span / maxf(1.0, distance))
	var progress := fposmod(stride + 0.5 * (contact + index), 1.0)
	var recovery := maxf(0, (progress - contact) / (1.0 - contact))
	var toe := sin(PI * recovery)
	var arc := toe * toe * smoothstep(0, 1.8, pace) * (1.0 - 0.71 * sneaking)
	var sweep := 1.0 - 2.0 * progress / contact if progress < contact else -cos(PI * recovery)
	var drift := sin(TAU * recovery) * distance * (1.0 - contact) / TAU
	var glide := drift * pow(cos(PI * recovery), 4) / pow(1.0 + pow(drift / 2.45, 4), 0.25)
	var forward := 0.5 * sweep * distance * contact - glide
	var rise := arc * (8.34 - 4.12 * sweep)
	var roll := arc * (0.28 - 0.62 * sweep)
	forward = lerpf(forward, -side * 10.36, reaching)
	forward = lerpf(forward, side * 10.0, jumping)
	forward = lerpf(forward, side * 9.0 * sin(age * 10.8), trapped)
	rise = lerpf(rise, 7.0 + 3.1 * side * sin(phase * PI), jumping)
	rise = lerpf(rise, 4.1 + side * 3.2 * cos(age * 10.8), trapped)
	roll = lerpf(roll, 0.23 - 0.26 * side, jumping)
	var ankle := Vector3(side * (6.36 + 1.9 * sneaking), 4.04 + lift + rise, forward)
	_leg(index, side, ankle, roll)


func _leg(index: int, side: int, ankle: Vector3, roll: float) -> void:
	var hip := torso.position + Vector3(side * 6.2, 0, 0)
	var shin_axis := ankle - hip
	var slack := 11.14 * 11.14 - shin_axis.length_squared() * 0.25
	var bend := sqrt(0.5 * (slack + sqrt(slack * slack + 400.0)))
	var pole := shin_axis.cross(Vector3.RIGHT).normalized()
	var outward := Vector3.RIGHT.slide(shin_axis.normalized()).normalized() * side
	var splay := 0.083 + 0.54 * sneaking + 0.28 * dashing
	var knee := (hip + ankle) * 0.5 + (pole * cos(splay) + outward * sin(splay)) * bend
	_segment(thighs[index], hip, knee)
	_segment(shins[index], knee, ankle)
	boots[index].position = ankle
	boots[index].rotation = Vector3(roll, 0.125 * side, 0)


func _segment(segment: Node3D, start: Vector3, end: Vector3) -> void:
	var offset := end - start
	segment.position = start
	segment.basis = Basis(Quaternion(Vector3.DOWN, offset.normalized())).scaled_local(Vector3(1, offset.length() / 8.8, 1))
