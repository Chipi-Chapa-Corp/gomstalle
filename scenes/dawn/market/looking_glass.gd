extends MeshInstance3D

const Reflection := preload("res://scenes/dawn/market/silver.gdshader")
const SIZE := Vector2(0.46, 0.805)
const MIRROR_LAYER := 20

var _silver := ShaderMaterial.new()
var _camera := Camera3D.new()
var _image := SubViewport.new()


func _ready() -> void:
	var surface := QuadMesh.new()
	surface.size = SIZE
	mesh = surface
	_silver.shader = Reflection
	material_override = _silver
	layers = 1 << (MIRROR_LAYER - 1)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_image.size = Vector2i(176, 308)
	_image.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_image.msaa_3d = Viewport.MSAA_2X
	_image.positional_shadow_atlas_size = 512
	add_child(_image)
	_silver.set_shader_parameter("reflection", _image.get_texture())
	_image.add_child(_camera)
	_camera.set_cull_mask_value(MIRROR_LAYER, false)
	set_process(false)


func set_reflecting(enabled: bool) -> void:
	if enabled != (_image.render_target_update_mode == SubViewport.UPDATE_WHEN_VISIBLE):
		_image.render_target_update_mode = (
			SubViewport.UPDATE_WHEN_VISIBLE if enabled else SubViewport.UPDATE_DISABLED
		)
		_silver.set_shader_parameter("reflecting", enabled)


func _process(_delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	var local_eye := to_local(eye.global_position)
	var facing := local_eye.z > 0.05 and eye.is_position_in_frustum(global_position)
	var in_frame := facing and is_visible_in_tree()
	set_reflecting(in_frame)
	if not in_frame:
		return
	var reflected := Vector3(local_eye.x, local_eye.y, -local_eye.z)
	_camera.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), reflected)
	_camera.set_frustum(SIZE.y, Vector2(local_eye.x, -local_eye.y), local_eye.z, eye.far)
