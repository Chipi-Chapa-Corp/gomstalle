extends Node3D

const Gnome := preload("gnome.gd")
const VIEW_LAYER := preload("../troll/hands.gd").VIEW_LAYER

var _shoulders: Array[MeshInstance3D] = []
var _elbows: Array[MeshInstance3D] = []
var _knuckles: Array[MeshInstance3D] = []
var _spool: MeshInstance3D
var _variant := -1
var _rest := 0.0
var _flex := 0.0
var _swing := Vector2.ZERO


func _ready() -> void:
	hide()
	rotation.y = PI
	var fitting := Gnome.Pattern.Sculpt.new()
	Gnome.Pattern.add_spool(fitting)
	_spool = _piece(self)
	_spool.mesh = fitting.bake()
	for index in 2:
		_shoulders.append(_piece(self))
		_elbows.append(_piece(_shoulders[index]))
		_knuckles.append(_piece(_elbows[index]))


func _piece(parent: Node3D) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.layers = VIEW_LAYER
	piece.material_override = Gnome.cloth
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.set_instance_shader_parameter(&"daylight", 0.39)
	parent.add_child(piece)
	return piece


func _fit(hero: Gnome) -> void:
	_variant = hero.variant
	scale = hero.torso.get_parent_node_3d().scale
	var pattern := Gnome.patterns[_variant]
	for index in 2:
		_shoulders[index].mesh = pattern.sleeves[index]
		_elbows[index].mesh = pattern.cuffs[index]
		_knuckles[index].mesh = pattern.fingers[index]
		_elbows[index].position = hero.elbows[index].position
		_knuckles[index].position = hero.knuckles[index].position


func pose(hero: Gnome, action: StringName, phase: float, reach: float, delta: float) -> void:
	if reach >= 0.28 or action == &"carried":
		_rest = 0.0
		_flex = 0.0
		_swing = Vector2.ZERO
		hide()
		return
	if _variant != hero.variant:
		_fit(hero)
	_rest = _rest + delta if action == &"idle" else 0.0
	_spool.visible = action == &"plant"
	if _spool.visible:
		_spool.global_transform = hero.torso.global_transform
		_swing = Vector2.ZERO
		for index in 2:
			_shoulders[index].global_transform = hero.arms[index].global_transform
			_elbows[index].transform = hero.elbows[index].transform
			_knuckles[index].transform = hero.knuckles[index].transform
		show()
		return
	var pause := fposmod(_rest, 8.73)
	var flex := smoothstep(2.61, 3.04, pause) * (1.0 - smoothstep(3.14, 3.65, pause))
	_flex = maxf(flex, _flex - delta * 4.8) if delta else flex
	var stride := sin(TAU * hero.stride - 0.11)
	var pace := smoothstep(0.4, 2.1, hero.pace)
	var sprint := smoothstep(3.45, 5.8, hero.pace)
	var pitch := clampf(-get_parent_node_3d().rotation.x, -0.81, 0.87)
	var shoulder_height := -22.27 * minf(1.0, scale.z / scale.y)
	var enter := 1.0 - smoothstep(0.0, 0.28, reach)
	var spring := sin(phase * PI) if action == &"jump" or action == &"dash" else 0.0
	var motion := 0.0
	for index in 2:
		var side := 2 * index - 1
		var drive := maxf(0.0, side * stride)
		var impulse := drive * pace * (0.79 + 0.18 * sprint + 0.092 * sin(hero.age * 3.1 + side))
		var damping := 48.0 if impulse > _swing[index] else 31.0
		_swing[index] = lerpf(_swing[index], impulse, 1.0 - exp(-delta * damping)) if delta else impulse
		var delay := impulse - _swing[index]
		var gesture := spring * (0.88 - 0.07 * side)
		if index == 0:
			gesture = maxf(gesture, 0.84 * _flex)
		var lift := maxf(_swing[index], gesture) * enter * (1.0 + 0.038 * pitch)
		motion = maxf(motion, lift)
		var arm := _shoulders[index]
		arm.position = Vector3(side * (24.3 - 4.0 * lift), shoulder_height + 1.43 * lift + 1.22 * _swing[index] * enter, 7.32)
		arm.basis = Basis(Vector3.BACK, side * 0.13) * Basis(Vector3.RIGHT, -0.8 - 1.02 * lift)
		var elbow := Basis(Vector3.UP, side * (0.16 - 0.44 * lift)) * Basis(Vector3.RIGHT, -0.77 - 0.85 * lift + 0.22 * delay)
		_elbows[index].basis = arm.basis.transposed() * elbow * Basis(Vector3.DOWN, side * (0.73 - 0.51 * gesture + 0.31 * delay))
		var curl := clampf(0.68 + 0.51 * sprint - 0.53 * gesture, 0.08, 1.22)
		_knuckles[index].rotation = Vector3(hero.knuckles[index].rotation.x, 0.0, -side * curl)
	visible = motion > 0.39
