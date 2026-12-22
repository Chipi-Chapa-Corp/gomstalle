extends Node3D

const MODEL := preload("sentinel.glb")
const PLUMAGE := preload("plumage.gdshader")
const TURN_LIMIT := 2.32
const TARGET_EYE_LEVEL := 2.0

var _breast: Node3D
var _head: MeshInstance3D
var _age := 0.0
var _attention := 0.0
var _bearing := 0.0

func setup(show_rowan: bool = true) -> void:
	var model := MODEL.instantiate()
	add_child(model)
	_breast = model.get_node("Sentinel/Breast")
	_head = _breast.get_node("Head")
	if not show_rowan:
		var rowan := model.get_node_or_null("Sentinel/Rowan") as Node3D
		if rowan != null:
			rowan.visible = false
		_breast.position.y = 0.08
	var surface := ShaderMaterial.new()
	surface.shader = PLUMAGE
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
		part.material_override = surface

func watch(target: Vector3) -> void:
	var delta := get_process_delta_time()
	_age += delta
	var offset := to_local(target + Vector3.UP * TARGET_EYE_LEVEL) - to_local(_head.global_position)
	var distance := Vector2(offset.x, offset.z).length()
	_attention = lerpf(_attention, 1.0 - smoothstep(4.0, 10.0, distance), 1.0 - exp(-5.0 * delta))
	var yaw := atan2(offset.x, offset.z)
	if absf(yaw) < PI - 0.17 or yaw * _bearing >= 0.0:
		_bearing = clampf(yaw, -TURN_LIMIT, TURN_LIMIT)
	var survey := 0.61 * tanh(3.0 * sin(_age * 0.73)) + 0.09 * sin(_age * 1.4)
	var pitch := clampf(-atan2(offset.y, distance), -0.5, 0.39)
	var turn := lerpf(survey, _bearing, _attention)
	var tilt := lerpf(0.13, pitch, _attention)
	var cock := tanh(4.0 * sin(_age * 1.36)) * (0.03 + 0.12 * _attention)
	_head.rotation = _head.rotation.move_toward(Vector3(tilt, turn, cock), delta * 6.0)
	_breast.scale.y = 1.0 + 0.034 * _attention + 0.007 * sin(_age * 3.6)
	var blink := absf(fposmod(_age, 5.7) - 3.2)
	_head.set_instance_shader_parameter(&"blink", 1.0 - smoothstep(0.015, 0.12, blink))
