extends Node3D

const Headwear := preload("headwear.gd")
const Pattern := preload("pattern.gd")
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
	age = index * 2.371
	if not patterns.has(index):
		patterns[index] = Pattern.new(index)
	var pattern := patterns[index]
	var frame := Node3D.new()
	add_child(frame)
	var breadth: float = [1.05, 1.0, 0.95, 1.13, 0.95][index]
	var height: float = [0.995, 0.964, 1.021, 1.045, 1.015][index]
	frame.scale = 0.01 * Vector3(breadth, height, breadth)
	stride_scale = 1.0 / frame.scale.z
	stride = fposmod(index * 0.382, 1.0)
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
	var hem := Vector2.ZERO
	var frame_to_torso := torso.transform.affine_inverse()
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
		elbows[index].rotation.x = -0.29 - flex * moving * (1.0 - dashing) - 0.31 * sneaking - 0.16 * trapped * strain - 0.29 * reaching
		_step(index, side, cadence, lift, phase)
		var knee := frame_to_torso * shins[index].position
		hem[index] = smoothstep(-9.0, 0.0, knee.y) * smoothstep(1.0, 8.0, knee.z)
	torso.set_instance_shader_parameter(&"hem", hem)
	if variant == 0 or variant == 4:
		cape.rotation = Vector3(0.33 + 0.23 * moving + 0.062 * bounce + 0.027 * glance, 0.04 * swing, 0.026 * swing)
		cape.set_instance_shader_parameter(&"curl", Vector2(0.08 + 0.28 * moving + 0.14 * sneaking, 0.09 * shift))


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
	var forward := 0.5 * sweep * distance * contact - drift / pow(1.0 + pow(drift / 2.45, 4), 0.25)
	var rise := arc * (8.34 - 4.12 * sweep)
	var roll := arc * (0.28 - 0.62 * sweep)
	forward = lerpf(forward, -side * 10.36, reaching)
	forward = lerpf(forward, side * 10.0, jumping)
	forward = lerpf(forward, side * 9.0 * sin(age * 10.8), trapped)
	rise = lerpf(rise, 7.0 + 3.1 * side * sin(phase * PI), jumping)
	rise = lerpf(rise, 4.1 + side * 3.2 * cos(age * 10.8), trapped)
	roll = lerpf(roll, 0.23 - 0.26 * side, jumping)
	var hip := torso.position + Vector3(side * 6.2, 0, 0)
	var ankle := Vector3(side * (6.36 + 1.9 * sneaking), 4.04 + lift + rise, forward)
	var shin_axis := ankle - hip
	var bend := sqrt(maxf(0.0, 11.14 * 11.14 - shin_axis.length_squared() * 0.25))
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
