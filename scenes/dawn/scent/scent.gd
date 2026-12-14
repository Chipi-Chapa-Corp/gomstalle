extends MultiMeshInstance3D

const DURATION := preload("../night.gd").SCENT_DURATION
const VIEW_LAYER := preload("../troll/hands.gd").VIEW_LAYER

var _wind := ShaderMaterial.new()
var _bearing := Vector2.ZERO
var _age := 0.0

func _ready() -> void:
	_wind.shader = preload("scent.gdshader")
	var mote := QuadMesh.new()
	mote.material = _wind
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mote
	multimesh.instance_count = 64
	for index in multimesh.instance_count:
		multimesh.set_instance_transform(index, Transform3D.IDENTITY)
	custom_aabb = AABB(Vector3(-2, -1, -1), Vector3(4, 2, 1))
	layers = VIEW_LAYER
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	reveal(Vector2.ZERO)

func reveal(bearing: Vector2) -> void:
	_bearing = bearing.normalized()
	_age = 0.0
	visible = bearing != Vector2.ZERO
	set_process(visible)
	if visible:
		_wind.set_shader_parameter(&"phase", randf() * TAU)
		_process(0.0)

func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION or is_equal_approx(_age, DURATION):
		reveal(Vector2.ZERO)
		return
	var lens := get_viewport().get_camera_3d()
	global_transform = lens.global_transform
	_wind.set_shader_parameter(&"source", _bearing.rotated(lens.global_rotation.y))
	_wind.set_shader_parameter(&"progress", _age / DURATION)
