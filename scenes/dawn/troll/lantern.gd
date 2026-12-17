extends MeshInstance3D

const Elder := preload("troll.gd")
const GRIP := Vector3(0, -0.461, -0.267)
const PIN := Vector3(0, -0.38, 0)
const AIM := Vector3(0, 0, 5.5)
const SIDES := 10
const BRASS := Color(0.42, 0.185, 0.05, 0.38)
const IRON := Color(0.15, 0.069, 0.039, 0.38)

var _elder: Elder
var _arm: Elder.LimbRig
var _lamp: MeshInstance3D
var _beam := SpotLight3D.new()
var _surface := ShaderMaterial.new()
var _swing := Vector2.ZERO
var _speed := Vector2.ZERO
var _guard := Vector2.ZERO

func setup(elder: Elder, hand: MeshInstance3D) -> void:
	_elder = elder
	_arm = _elder._sides[0]
	_lamp = _elder._lantern
	_lamp.reparent(self, false)
	_lamp.scale = Vector3.ONE * 0.88
	_surface.shader = preload("lantern.gdshader")
	for part: MeshInstance3D in [self, _lamp]:
		part.layers = hand.layers
		part.material_override = _surface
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
	_elder._flame.light_color = Color("ffae61")
	_elder._flame.light_specular = 0.1
	_elder._flame.omni_range = 4.5
	_elder._flame.omni_attenuation = 1.26
	_elder.add_child(_beam)
	_beam.light_color = Color("ffb46e")
	_beam.light_specular = 0.12
	_beam.shadow_enabled = true
	_beam.spot_range = 13.0
	_beam.spot_angle = 30.0
	_beam.spot_attenuation = 0.58
	_beam.spot_angle_attenuation = 0.92
	pose(0.0)

func _carry(lift: float, tuck: float) -> Transform3D:
	var shoulder := _elder._body.transform * _arm.arm.position
	var sweep := cos(_elder._cycle + 0.15) * _elder._stride
	var rise := sin(_elder._cycle + 0.15) * _elder._stride
	var grip := Vector3(-1.72 - 0.07 * rise, 1.64 + 0.035 * sin(_elder._age * 2.16) + 0.078 * rise, 2.01 + 0.13 * sweep)
	var reach := smoothstep(0.13, 0.47, _elder._grab) * (1.0 - smoothstep(0.65, 1.0, _elder._grab))
	var pole := Vector3(-1, -0.35, -0.65)
	if lift > 0.0:
		var high := Vector3(-2.12, 3.81 + 0.025 * rise, 1.75 + 0.045 * sweep).lerp(Vector3(-1.19, 2.43, 1.08), tuck)
		grip = grip.lerp(high, smoothstep(0.12, 1.0, lift))
		pole = pole.lerp(Vector3(-0.74, 0.14, -0.51), lift)
	grip = grip.lerp(Vector3(-2.08, 1.53, 0.4), maxf(reach, _elder.bow) * (1.0 - lift))
	var aim := grip - shoulder
	var span := _arm.hand.position + GRIP
	var elbow := _arm._elbow(aim, span.length(), pole)
	var upper := Basis(Quaternion(_arm.forearm.position.normalized(), elbow.normalized()))
	var forward := (aim - elbow).normalized()
	var across := Vector3.UP.cross(forward).normalized()
	var lower := Basis(across, -forward, forward.cross(across)) * Basis(Quaternion(span.normalized(), Vector3.DOWN))
	_arm.arm.basis = _elder._body.basis.transposed() * upper
	_arm.forearm.basis = upper.transposed() * lower
	_arm.hand.basis = Basis.IDENTITY
	_arm.grip(1.55 if _elder.kind == Elder.Abilities.BOG else 1.0)
	return _elder._body.transform * _arm.arm.transform * _arm.forearm.transform * _arm.hand.transform

func pose(delta: float, lift := 0.0, tuck := 0.0) -> void:
	var guard := _guard if _elder._grab > 0.0 and _elder._grab < 1.0 else Vector2(lift, tuck)
	_guard = _guard.move_toward(guard, 4.15 * delta) if delta else guard
	var grip := _carry(_guard.x, _guard.y)
	var anchor := grip * GRIP
	var axis := grip.basis.x.normalized()
	var right := Vector3.UP.cross(axis).normalized()
	if delta == 0.0:
		_swing = Vector2.ZERO
		_speed = Vector2.ZERO
	else:
		var travel := position - anchor
		_swing += Vector2(travel.dot(right), travel.dot(axis)) * 0.5
		_speed = (_speed - _swing * (56.0 * delta)) * exp(-4.2 * delta)
		_swing = (_swing + _speed * delta).limit_length(0.24)
	transform = Transform3D(Basis(right, axis.cross(right), axis).rotated(axis, _swing.x), anchor)
	_lamp.rotation = Vector3(-_swing.y, 0.19, _swing.x * 0.4)
	_lamp.position = PIN + _lamp.basis.y * 0.035
	_surface.set_shader_parameter(&"heat", _elder._flame.light_energy / 3.3)
	_beam.position = _elder.to_local(_elder._flame.global_position)
	_beam.basis = Basis.looking_at(AIM - _beam.position)
	_beam.light_energy = _elder._flame.light_energy * 1.4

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
