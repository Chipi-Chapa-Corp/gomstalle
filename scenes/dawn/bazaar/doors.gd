extends Node3D

const Map := preload("../clearing.gd")
const GLEAM := Color("8dffb0")

var _shine := ShaderMaterial.new()
var _lamps: Array[OmniLight3D] = []
var _beams: Array[MeshInstance3D] = []

func setup() -> void:
	_shine.shader = preload("beam.gdshader")
	var column := CylinderMesh.new()
	column.top_radius = 1.25
	column.bottom_radius = 0.85
	column.height = 15.0
	column.cap_top = false
	column.cap_bottom = false
	for exit in Map.EXITS:
		var beam := MeshInstance3D.new()
		beam.mesh = column
		beam.material_override = _shine
		beam.position = Map.point(exit, 7.4)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)
		_beams.append(beam)
		var lamp := OmniLight3D.new()
		lamp.position = Map.point(exit, 1.1)
		lamp.light_color = GLEAM
		lamp.omni_range = 7.5
		lamp.omni_attenuation = 1.1
		lamp.light_volumetric_fog_energy = 3.0
		add_child(lamp)
		_lamps.append(lamp)
	open(0.0, PackedFloat32Array([0.0, 0.0]))

func open(lit: float, gates: PackedFloat32Array) -> void:
	for index in _beams.size():
		var strength := lit * lerpf(0.3, 1.0, gates[index])
		_beams[index].visible = strength > 0.0
		_beams[index].set_instance_shader_parameter(&"strength", strength)
		_lamps[index].visible = strength > 0.0
		_lamps[index].light_energy = 4.2 * strength
