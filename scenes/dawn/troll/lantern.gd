extends MeshInstance3D

const GRIP := Vector3(0, -0.461, -0.267)
const PIN := Vector3(0, -0.38, 0)
const SIDES := 10
const BRASS := Color(0.42, 0.185, 0.05)
const IRON := Color(0.15, 0.069, 0.039)

var _hand: MeshInstance3D
var _lamp := MeshInstance3D.new()
var _flame := OmniLight3D.new()
var _surface := ShaderMaterial.new()
var _swing := Vector2.ZERO
var _speed := Vector2.ZERO
var _age := 0.0

func setup(elder: Node3D, hand: MeshInstance3D) -> void:
	_hand = hand
	var source: MeshInstance3D = elder.find_child("Lantern", true, false)
	_lamp.mesh = source.mesh
	_lamp.scale = Vector3.ONE * 0.88
	add_child(_lamp)
	_surface.shader = preload("lantern.gdshader")
	for part: MeshInstance3D in [self, _lamp]:
		part.material_override = _surface
		part.layers = hand.layers
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var forge := SurfaceTool.new()
	forge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices := _hoop(forge, [
		Vector3(0.49, 0.025, 0.044), Vector3(0.49, -0.12, 0.046),
		Vector3(0.434, -0.233, 0.035), Vector3(0.29, -0.337, 0.03),
		Vector3(0.165, PIN.y, 0.032), Vector3(0.127, PIN.y, 0.044),
		Vector3(0.102, PIN.y, 0.044), Vector3(0.092, PIN.y, 0.029)
	], IRON)
	_hoop(forge, [
		Vector3(0.58, 0, 0.001), Vector3(0.566, 0, 0.047),
		Vector3(0.544, 0, 0.051), Vector3(0.533, 0, 0.098),
		Vector3(0.507, 0, 0.101), Vector3(0.498, 0, 0.084),
		Vector3(0.457, 0, 0.078), Vector3(0.444, 0, 0.092),
		Vector3(0.425, 0, 0.092), Vector3(0.411, 0, 0.067)
	], BRASS, vertices)
	mesh = forge.commit()
	_lamp.add_child(_flame)
	_flame.position = Vector3(0, -0.57, 0)
	_flame.light_cull_mask = hand.layers
	_flame.light_color = Color("ffa34f")
	_flame.light_specular = 0.04
	_flame.omni_range = 0.46
	_flame.omni_attenuation = 1.4
	pose(0.0)

func pose(delta: float) -> void:
	var grip := get_parent_node_3d().global_transform.affine_inverse() * _hand.global_transform
	var anchor := grip * GRIP
	var travel := position - anchor
	if delta == 0.0:
		_swing = Vector2.ZERO
		_speed = Vector2.ZERO
	else:
		_swing += Vector2(travel.x, travel.z) * 0.55
		_speed = (_speed - _swing * (56.0 * delta)) * exp(-4.2 * delta)
		_swing = (_swing + _speed * delta).limit_length(0.24)
	_age += delta
	var axis := grip.basis.x.normalized()
	var right := Vector3.UP.cross(axis).normalized()
	transform = Transform3D(Basis(right, axis.cross(right), axis).rotated(axis, _swing.x), anchor)
	_lamp.rotation = Vector3(0.18 - _swing.y, 0.15, 0.055 * sin(_age * 2.8) + _swing.x * 0.4)
	_lamp.position = PIN + _lamp.basis.y * 0.035
	var heat := 1.0 + 0.05 * sin(_age * 9.7) + 0.025 * sin(_age * 14.2)
	_flame.light_energy = 0.084 * heat
	_surface.set_shader_parameter(&"heat", heat)

func _hoop(forge: SurfaceTool, profile: Array[Vector3], pigment: Color, start := 0) -> int:
	var curve: Array[Vector3] = []
	for point in profile:
		curve.append(Vector3(-point.x, point.y, point.z))
	profile.reverse()
	curve.append_array(profile)
	forge.set_color(pigment)
	for index in curve.size():
		var point := curve[index]
		var tangent := curve[mini(index + 1, curve.size() - 1)] - curve[maxi(index - 1, 0)]
		var up := Vector3(0, tangent.x, -tangent.y)
		var slope := Vector3(0, tangent.y, tangent.x).normalized() * tangent.z
		for side in SIDES:
			var angle := TAU * side / SIDES
			var radial := Vector3.RIGHT * (cos(angle) * up.length()) + up * sin(angle)
			forge.set_normal((radial - slope).normalized())
			forge.add_vertex(Vector3(0, point.y, point.x) + radial.normalized() * point.z)
			if index > 0:
				var current := start + index * SIDES + side
				var following := current + 1 if side + 1 < SIDES else current + 1 - SIDES
				for corner in [current - SIDES, current, following, current - SIDES, following, following - SIDES]:
					forge.add_index(corner)
	return start + curve.size() * SIDES
