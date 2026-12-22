extends Node3D

const Map := preload("../clearing.gd")
const Gatehouse := preload("gatehouse.gd")

var _shine := ShaderMaterial.new()
var _gatehouses: Array[Gatehouse] = []
var _beams: Array[MeshInstance3D] = []

func setup() -> void:
	_shine.shader = preload("beam.gdshader")
	var column := CylinderMesh.new()
	column.top_radius = 1.5
	column.bottom_radius = 0.5
	column.height = 16.0
	column.cap_top = false
	column.cap_bottom = false
	for index in Map.EXITS.size():
		var gatehouse := Gatehouse.new()
		gatehouse.position = Map.point(Map.gate(index))
		gatehouse.rotation.y = Vector2.UP.angle_to(Map.HOMEWARD[index]) * -1.0
		add_child(gatehouse)
		gatehouse.setup(index)
		_gatehouses.append(gatehouse)
		var beam := MeshInstance3D.new()
		beam.mesh = column
		beam.material_override = _shine
		beam.position = Vector3(0, 12.6, 0.8)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gatehouse.add_child(beam)
		_beams.append(beam)
	open(0.0, PackedFloat32Array([0.0, 0.0]))

func open(lit: float, gates: PackedFloat32Array) -> void:
	for index in _beams.size():
		_gatehouses[index].open(lit, gates[index])
		var strength := lit * lerpf(0.45, 1.0, gates[index])
		_beams[index].visible = strength > 0.0
		_beams[index].set_instance_shader_parameter(&"strength", strength)
