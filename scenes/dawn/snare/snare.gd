extends Node3D

const Night := preload("../night.gd")
const Vine := preload("vine.gd")
const Gnome := preload("../gnomes/gnome.gd")
const TOUCH := [0.54, 0.865]
const PEG := [&"left_peg", &"right_peg"]
const SOCKET := [&"left_socket", &"right_socket"]

enum Look { OPEN, BRUSH, HIDDEN }

var kits: Array[MeshInstance3D] = []
var _weave := ShaderMaterial.new()
var _field := MeshInstance3D.new()
var _sockets := PackedVector3Array()
var _cast_phase := 0.0
var _spilled: Array[Transform3D] = []
var _dropped := -1.0

func _ready() -> void:
	hide()
	var vine := Vine.new()
	_field.mesh = vine.build(Night.VINE_SIZE)
	_sockets = vine.sockets
	_weave.shader = preload("vine.gdshader")
	_weave.set_shader_parameter(&"span", Night.VINE_SIZE)
	for index in 2:
		_weave.set_shader_parameter(SOCKET[index], _sockets[index])
	_field.material_override = _weave
	_field.custom_aabb = AABB(Vector3(-3.0, -0.5, -2.0), Vector3(6.0, 2.6, 4))
	add_child(_field)
	var packed: ShaderMaterial = _weave.duplicate()
	for index in 2:
		var grip: Vector3 = Gnome.Pattern.HOLDERS[index] * 0.01
		packed.set_shader_parameter(PEG[index], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), grip))
	packed.set_shader_parameter(&"spool", Transform3D(Basis.IDENTITY, Gnome.Pattern.SPOOL * 0.01))
	for slot in Night.TROLL:
		var kit := MeshInstance3D.new()
		kit.mesh = _field.mesh
		kit.custom_aabb = AABB(Vector3(-0.3, -0.16, -0.25), Vector3(0.6, 0.54, 0.56))
		kit.material_override = packed
		add_child(kit)
		kits.append(kit)

func pose(night: Night, look: Look, villagers: Array[Gnome]) -> void:
	show()
	for slot in villagers.size():
		var hero := villagers[slot]
		var kit := kits[slot]
		var tuck := smoothstep(0, 0.47, night.vine_cooldown) if slot == night.vine_owner else 0.0
		kit.visible = hero.visible and not night.actors[slot].captive and tuck < 1.0
		if kit.visible:
			kit.layers = hero.torso.layers
			kit.global_transform = hero.torso.global_transform.scaled_local(Vector3.ONE * 100.0)
			kit.translate_object_local(Vector3.BACK * tuck * 0.132)
	var giant := night.actors[Night.TROLL]
	var caught := giant.action == &"stoop"
	var phase := 1.0 if caught else night.vine_phase()
	if phase > 0.0 or night.elapsed == 0.0:
		_cast_phase = phase if phase < 1.0 else 0.0
		_dropped = -1.0
	elif _cast_phase > 0.0 and _dropped < 0.0:
		_dropped = night.elapsed
		_spilled.clear()
		for part in [PEG[0], PEG[1], &"spool"]:
			_spilled.append(_weave.get_shader_parameter(part))
	var fall := night.elapsed - _dropped if _dropped >= 0.0 else 0.0
	var spilling := _dropped >= 0.0 and fall < 0.76
	_field.visible = (caught or (look != Look.HIDDEN and (phase > 0.0 or spilling))) and not night.outcome
	if not _field.visible:
		return
	_field.position = Night.Map.point(night.vine_at)
	_field.rotation.y = atan2(night.vine_face.x, night.vine_face.y)
	if _cast_phase > 0.0:
		_throw(villagers[night.vine_owner], fall)
	else:
		_weave.set_shader_parameter(&"unfold", Vector2.ONE)
		_weave.set_shader_parameter(&"settle", 1.0)
	var spring := Night.bow_amount(giant.phase) if caught else 0.0
	var fade := 1.0 - smoothstep(0.83, 1.0, giant.phase) if caught else smoothstep(0.0, 0.38, night.vine_left)
	if caught:
		var facing := -giant.face if giant.face.dot(night.vine_face) < 0.0 else giant.face
		var stance := Transform3D(Basis(Vector3.UP, atan2(facing.x, facing.y)), Night.Map.point(giant.pos + giant.face * 0.13))
		_weave.set_shader_parameter(&"stance", _field.transform.affine_inverse() * stance)
	_weave.set_shader_parameter(&"spring", spring)
	_weave.set_shader_parameter(&"life", 1.0 - smoothstep(0.46, 0.76, fall) if spilling else fade)
	_weave.set_shader_parameter(&"brush", float(look == Look.BRUSH) * (1.0 - spring) * smoothstep(0.82, 1.0, phase))

func _roll(part: int, elapsed: float) -> Transform3D:
	var start := _spilled[part]
	var f := clampf(elapsed / sqrt(2.0 * start.origin.y / 9.81), 0.0, 1.0)
	var axis := Vector3.RIGHT if part == 2 else Vector3.BACK
	var angle := -PI * 0.5 if part == 1 else PI * 0.5
	var landing := Basis(axis, angle)
	var reach := 0.045 if part == 2 else 0.148
	start.basis = start.basis.slerp(landing, smoothstep(0.0, 1.0, f))
	start.origin.y = maxf(0.039 + reach * absf(start.basis.y.y), start.origin.y - 4.905 * elapsed * elapsed)
	return start

func _throw(hero: Gnome, fall: float) -> void:
	var phase := _cast_phase
	var flight := phase + fall / Night.GROW_TIME
	var coil: Transform3D
	if _dropped >= 0.0:
		coil = _roll(2, fall)
	else:
		coil = Transform3D((_field.global_basis.inverse() * hero.torso.global_basis).orthonormalized(), _field.to_local(hero.coil_position()))
	var unfold := Vector2.ZERO
	for index in 2:
		var side := 2 * index - 1
		var release: float = Gnome.RELEASE[index]
		var touch: float = TOUCH[index]
		var peg: Transform3D
		if phase >= release:
			var start := Gnome.CAST * Vector3(side, 1, 1) + Vector3.FORWARD * Night.VINE_REACH
			var fraction := clampf((flight - release) / (touch - release), 0.0, 1.0)
			var duration := Night.GROW_TIME * (touch - release)
			peg.origin = start.lerp(_sockets[index], fraction)
			peg.origin.y += 4.905 * duration * duration * fraction * (1.0 - fraction)
			peg.basis = Basis(Vector3.BACK, -side * 0.54 * sin(PI * fraction))
			unfold[index] = smoothstep(0.055, 0.89, fraction)
		elif _dropped >= 0.0:
			peg = _roll(index, fall)
		else:
			peg.origin = _field.to_local(hero.peg_position(index))
			peg.basis = coil.basis.slerp(Basis.IDENTITY, smoothstep(0.16, release, phase)).scaled(Vector3.ONE * maxf(0.001, smoothstep(0.13, 0.3, phase)))
		_weave.set_shader_parameter(PEG[index], peg)
		if index == 1:
			_weave.set_shader_parameter(&"trailing", peg.origin - _sockets[index])
	_weave.set_shader_parameter(&"spool", coil)
	_weave.set_shader_parameter(&"unfold", unfold)
	_weave.set_shader_parameter(&"payout", smoothstep(0.675, 0.774, phase))
	_weave.set_shader_parameter(&"settle", smoothstep(0.766, 0.984, phase))
