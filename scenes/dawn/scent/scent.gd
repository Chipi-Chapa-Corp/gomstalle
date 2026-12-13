extends Node3D

const DURATION := 2.5
const VIEW_LAYER := preload("../troll/hands.gd").VIEW_LAYER

var _paths := preload("../paths.gd").new()
var _ribbon := PlaneMesh.new()
var _mist := ShaderMaterial.new()
var _age := 0.0

func _init() -> void:
	_mist.shader = preload("scent.gdshader")
	_ribbon.material = _mist
	_ribbon.subdivide_width = 95
	set_process(false)

func reveal(troll: Vector3, spots: PackedVector3Array) -> void:
	_clear()
	_age = 0.0
	_mist.set_shader_parameter(&"age", _age)
	var hunter := Vector2(troll.x, troll.z)
	for spot in spots:
		if not _paths.clear(hunter, Vector2(spot.x, spot.z)):
			continue
		var trail := MeshInstance3D.new()
		trail.mesh = _ribbon
		trail.position = spot
		trail.layers = VIEW_LAYER
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		trail.custom_aabb = AABB(troll - spot, Vector3.ZERO).grow(15.0)
		add_child(trail)
	set_process(get_child_count() > 0)

func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		_clear()
		set_process(false)
	else:
		_mist.set_shader_parameter(&"age", _age)
		var eye := get_viewport().get_camera_3d().global_position
		for trail: MeshInstance3D in get_children():
			var spot := trail.global_position
			trail.visible = _paths.clear(Vector2(eye.x, eye.z), Vector2(spot.x, spot.z))

func _clear() -> void:
	for trail in get_children():
		trail.free()
