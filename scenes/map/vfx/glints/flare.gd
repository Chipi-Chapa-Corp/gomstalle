extends MultiMeshInstance3D

const GHOSTS: Array[Vector4] = [
	Vector4(1.0, 0.24, 0.0, 1.0),
	Vector4(0.64, 0.126, 1.0, 0.41),
	Vector4(0.59, 0.021, 0.13, 0.76),
	Vector4(0.40, 0.048, 0.15, 0.54),
	Vector4(0.32, 0.074, 0.26, 0.22),
	Vector4(0.23, 0.022, 0.17, 0.38),
	Vector4(-0.09, 0.048, 0.98, 0.29),
	Vector4(-0.15, 0.023, 0.10, 0.58),
	Vector4(-0.23, 0.016, 0.32, 0.31),
	Vector4(-0.42, 0.088, 0.49, 0.12),
	Vector4(-0.56, 0.121, 0.57, 0.14),
	Vector4(-0.84, 0.173, 0.72, 0.044)
]

var _glass := ShaderMaterial.new()

func _ready() -> void:
	hide()
	position.z = -1.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass.shader = preload("flare.gdshader")
	_glass.render_priority = 126
	material_override = _glass
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = GHOSTS.size()
	for index in GHOSTS.size():
		var ghost := GHOSTS[index]
		multimesh.set_instance_transform(index, Transform3D.IDENTITY)
		multimesh.set_instance_custom_data(index, Color(ghost.x, ghost.y, ghost.z, ghost.w))

func aim(daylight: float) -> void:
	var sunrise := smoothstep(0.62, 1.0, daylight)
	visible = sunrise > 0.18
	if visible:
		_glass.set_shader_parameter(&"sunrise", sunrise)
