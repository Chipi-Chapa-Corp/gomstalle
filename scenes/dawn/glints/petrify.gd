extends MeshInstance3D

const WARNING := 9.0

var _stone := ShaderMaterial.new()
var _creep := 0.0

func _ready() -> void:
	hide()
	position.z = -1.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = QuadMesh.new()
	_stone.shader = preload("petrify.gdshader")
	_stone.render_priority = 127
	material_override = _stone

func creep(seconds: float, delta: float) -> void:
	var target := clampf(1.0 - seconds / WARNING, 0.0, 1.0)
	_creep = minf(target, _creep + delta * 0.45) if delta else target
	visible = _creep > 0.0
	if visible:
		_stone.set_shader_parameter(&"creep", _creep)
