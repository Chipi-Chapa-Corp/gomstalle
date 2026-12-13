extends RefCounted

const MODEL := preload("res://assets/models/Skeleton_Minion.glb")
const MAGE := 0
const ROGUE := 1
const KNIGHT := 2
const BEAR := 3

var model := MODEL.instantiate() as Node3D
var rig := CharacterRig.new(model.get_node("Rig/Skeleton3D"))
var costume: MeshInstance3D
var role: int
var time: float
var breath: float

static func finish() -> ShaderMaterial:
	var material := CharacterLooks.FINISH.duplicate() as ShaderMaterial
	var source := material.shader.code.replace("res://scenes/player/hero_expression.gdshaderinc", "res://scripts/trailer/nocturne/table_expression.gdshaderinc")
	source = source.replace("VERTEX += shift * hero_expression", "if (adventurer == 0 && acting && rest.y < 1.38) { VERTEX -= NORMAL * 0.02; } else VERTEX += shift * hero_expression")
	source = source.replace("float facet =", "portrait(rest, COLOR, ALBEDO, EMISSION); float facet =")
	material.shader = Shader.new()
	material.shader.code = source
	return material

func _init(index: int, seat: Vector3, yaw: float, material: ShaderMaterial) -> void:
	role = index
	model.position = seat
	model.rotation.y = yaw
	costume = CharacterLooks.dress_preview(model, false, role)
	costume.set_surface_override_material(0, material)
	costume.set_instance_shader_parameter(&"blink_phase", 0.0)

func perform(seconds: float) -> void:
	time = seconds
	breath = sin(time * (2.16 - 0.17 * role) + 1.94 * role)
	rig.skeleton.reset_bone_poses()
	match role:
		MAGE: _mage()
		KNIGHT: _knight()
		BEAR, ROGUE: _audience()

func _beat(start: float, crest: float, end: float) -> float:
	return smoothstep(start, crest, time) - smoothstep(crest, end, time)

func _hold(start: float, in_time: float, out_time: float, end: float) -> float:
	return smoothstep(start, in_time, time) - smoothstep(out_time, end, time)

func _pose(lean: float, twist: float, head: Vector3, shift := 0.0) -> void:
	rig.shift(Vector3(shift, 0.35 + breath * 0.006, -0.024), Vector3(0, twist * 0.5, 0))
	rig.plant(rig.left, Vector3(0.23, 0.145, 0.09))
	rig.plant(rig.right, Vector3(-0.25, 0.145, -0.1))
	rig.tilt(rig.spine, Vector3(lean, twist * 0.5, -0.03))
	rig.tilt(rig.chest, Vector3(breath * 0.018, head.y * 0.22, 0.03))
	head.x += breath * 0.014
	rig.orient(rig.head, Quaternion.from_euler(head))

func _arm(limb: CharacterRig.Limbs, arm: Vector3, forearm: Vector3, thumb: Vector3, roll := 0.0, shield := false) -> void:
	rig.aim(limb.arm, arm)
	rig.aim(limb.forearm, forearm)
	rig.place_hand(limb, thumb, 1.0, shield, roll)

func _mage() -> void:
	var right := _beat(0.89, 1.23, 1.61)
	var offer := _hold(1.48, 2.12, 2.38, 2.95)
	var cast := _hold(2.24, 2.94, 3.38, 4.32)
	var reply := _beat(6.88, 7.03, 7.32)
	var chin := _hold(7.05, 7.42, 8.62, 9.0)
	var see := _beat(9.03, 9.34, 9.76)
	var credit := _hold(9.73, 10.24, 11.23, 11.96)
	var nod := _beat(10.23, 10.55, 10.97)
	var smug := chin + credit + see * 0.48
	var chart := 1.0 - smoothstep(0.55, 1.09, time) + _hold(2.05, 2.62, 3.62, 4.34)
	var turn := smoothstep(1.21, 2.09, time) - smoothstep(2.29, 2.96, time) + smoothstep(3.75, 4.58, time)
	var lean := 0.08 + 0.29 * cast + 0.1 * right + 0.14 * see - 0.16 * smug
	var head := Vector3(0.19 * chart + 0.11 * right + 0.086 * reply - 0.131 * smug + 0.126 * nod,
			0.04 + 0.49 * turn - 0.19 * chart - 0.16 * see, 0.025 + 0.123 * smug - 0.061 * offer - 0.11 * cast)
	_pose(lean, -0.25 + 0.18 * offer, head, -0.045 + 0.069 * cast)
	var flourish := offer + see + 0.3 * reply
	var palm := Vector3(-0.56 + 0.08 * credit, -0.75 + 0.51 * flourish, 0.26 + 0.22 * credit)
	_arm(rig.right, palm, Vector3(0.44 - 0.71 * flourish + 0.47 * credit, 0.02 + 0.56 * flourish + 0.66 * credit, 1.0 - credit * 0.73),
			Vector3(-0.27 - 0.56 * flourish, 0.88 - 0.69 * flourish, 0.19 - credit * 0.48))
	var wave := _beat(1.58, 2.26, 2.89) + 0.36 * see
	var sweep := _beat(3.61, 3.87, 4.11)
	_arm(rig.left, Vector3(0.84 - 0.47 * cast, -0.92 + 0.74 * wave + 0.31 * cast, 0.22 + 0.67 * cast),
			Vector3(-0.23 - 0.46 * cast, 0.08 + 0.47 * wave + 0.47 * cast, 1.0 - 0.2 * sweep),
			Vector3(0.53 - 1.38 * cast, 1.0 - 1.49 * cast, -0.11 + 0.48 * cast - 0.056 * sweep), -2.19)
	var glance := 1.0 - smoothstep(0.42, 0.52, time) + _hold(1.99, 2.13, 3.56, 3.69)
	var look := _hold(1.36, 1.48, 2.0, 2.12) + smoothstep(3.55, 3.68, time)
	var blink := _beat(0.63, 0.713, 0.83) + _beat(2.26, 2.34, 2.45) + _beat(6.64, 6.755, 6.96) + _beat(9.68, 9.785, 9.93)
	var squint := -0.22 * (right + see) + 0.27 * smug + 0.11 * reply
	var arch := 0.34 * chart - 0.64 * (right + see) + 0.22 * cast
	costume.set_instance_shader_parameter(&"eyeline", Vector4(0.36 * look - 0.23 * glance, -0.41 * glance - 0.13 * smug, blink, blink))
	costume.set_instance_shader_parameter(&"brows", Vector4(arch + 0.34 * smug, arch - 0.85 * smug, squint, squint - 0.11 * smug))
	var mouth := 0.0
	for vowel: Vector4 in [
		Vector4(0.98, 1.14, 1.35, 0.93), Vector4(1.82, 1.94, 2.06, 0.62), Vector4(2.02, 2.12, 2.23, 0.85),
		Vector4(2.15, 2.21, 2.31, 0.35), Vector4(2.29, 2.49, 2.75, 0.93),
		Vector4(6.9, 7.01, 7.12, 0.39), Vector4(7.08, 7.23, 7.52, 0.78),
		Vector4(9.12, 9.31, 9.63, 0.49), Vector4(9.79, 9.91, 10.04, 0.5), Vector4(9.99, 10.13, 10.27, 0.75),
		Vector4(10.2, 10.28, 10.37, 0.56), Vector4(10.42, 10.56, 10.91, 0.9)
	]:
		mouth += _beat(vowel.x, vowel.y, vowel.z) * vowel.w
	var roundness := _beat(0.96, 1.05, 1.22) + _beat(2.01, 2.1, 2.22) + _beat(7.01, 7.19, 7.47)
	costume.set_instance_shader_parameter(&"speech", Vector3(mouth, roundness, 0.9 * smug + 0.19 * offer))

func _knight() -> void:
	var doubt := _hold(3.19, 3.92, 4.23, 4.82)
	var ask := _hold(3.58, 4.15, 4.91, 5.83)
	var wrong := _beat(4.37, 4.76, 5.74)
	var turn := _hold(3.46, 3.91, 4.0, 4.32) + smoothstep(4.35, 4.76, time)
	var tired := float(time >= 9.0)
	var sure := _beat(11.76, 12.01, 12.41)
	var head := Vector3(0.21 - 0.24 * turn + 0.12 * doubt - 0.09 * wrong + 0.12 * sure,
			0.11 - 0.61 * turn + 0.13 * tired, -0.16 * doubt + 0.106 * wrong - tired * 0.064)
	_pose(0.13 - 0.17 * doubt + 0.09 * wrong - 0.12 * tired, -0.09, head)
	_arm(rig.right, Vector3(-0.86, -0.97 + 0.24 * ask, 0.14 + 0.48 * ask),
			Vector3(0.52 + 0.13 * ask, -0.35 + ask * 0.57 + 0.24 * wrong, 0.99),
			Vector3(-0.2 - ask * 0.62, 0.95 - ask, 0.37 + 0.47 * ask))
	_arm(rig.left, Vector3(0.98, -0.88, 0.24), Vector3(0.32, -0.13 + 0.23 * wrong, 1.0),
			Vector3(0.04, 1.0, -0.09), -1.24, true)
	var glance := _hold(3.39, 3.55, 3.92, 4.06) + smoothstep(4.18, 4.32, time)
	var blink := _beat(1.72, 1.8, 1.96) + _beat(4.25, 4.34, 4.47) + _hold(11.56, 11.7, 11.81, 12.0)
	var flat := tired * smoothstep(11.57, 12.03, time)
	var slit := 0.34 * doubt - 0.31 * wrong + 0.47 * flat
	var visor := 0.69 * wrong - 0.46 * doubt - 0.32 * flat + 0.14 * sure
	costume.set_instance_shader_parameter(&"eyeline", Vector4(-0.82 * glance, -0.33 + 0.42 * glance, blink, blink))
	costume.set_instance_shader_parameter(&"brows", Vector4(visor, visor, slit - 0.43 * doubt, slit + 0.27 * doubt))

func _audience() -> void:
	var bear := role == BEAR
	var watch := _hold(0.81, 1.47, 2.27, 2.84) + smoothstep(3.3, 3.97, time)
	var turn := _hold(3.29, 4.05, 6.41, 6.93) + smoothstep(11.04, 11.56, time)
	var side := -1.0 if bear else 1.0
	var head := Vector3(0.29 - 0.22 * watch, side * (0.25 + 0.34 * watch) + 0.33 * turn, side * 0.13 * watch)
	_pose(0.11 + 0.073 * watch, -0.24, head)
	_arm(rig.right, Vector3(-0.85, -0.93, -0.32), Vector3(-0.16, -0.91, 0.54), Vector3(-0.1, 0.35, 1.0))
	_arm(rig.left, Vector3(0.63, -0.99, 0.32), Vector3(-0.1, -0.09 + 0.1 * watch, 0.94), Vector3(0.48, 1.0, 0.11), -2.01)
	var blink := _beat(0.34, 0.43, 0.57) if bear else _beat(1.04, 1.13, 1.24)
	costume.set_instance_shader_parameter(&"eyeline", Vector4(side * 0.39 + 0.26 * turn, -0.31 + watch * 0.36, blink, blink))
	costume.set_instance_shader_parameter(&"brows", Vector4(-0.54 * watch, 0.15 * watch, 0.12 * watch, 0.0))
