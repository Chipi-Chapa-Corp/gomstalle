extends Node3D

const Elder := preload("troll.gd")
const Paths := preload("../paths.gd")
const CAMERA_MARGIN := 0.78
const VIEW_LAYER := 1 << 19
const SELF_LAYER := 1 << 18

var _elder: Elder
var _lens: Camera3D
var _rest: Vector3
var _lean := Vector3.ZERO
var _solids := Paths.new()._troll.solids

func setup(elder: Elder) -> void:
	_elder = elder
	_lens = get_parent()
	_rest = _eyes()
	elder.dressed.connect(func() -> void: _rest = _eyes())
	var body: MeshInstance3D = elder._body
	var head: MeshInstance3D = elder._head
	body.layers = SELF_LAYER
	head.layers = SELF_LAYER
	for part: MeshInstance3D in head.find_children("*", "MeshInstance3D", true, false):
		part.layers = SELF_LAYER

func _eyes() -> Vector3:
	var center := (_elder._sides[0].eye.global_position + _elder._sides[1].eye.global_position) * 0.5
	return _elder.to_local(center)

func sniff(phase: float) -> void:
	var lift := smoothstep(0.0, 0.22, phase) * (1.0 - smoothstep(0.74, 1.0, phase))
	var inhale := lift * (0.68 + 0.32 * sin((phase - 0.12) * TAU * 3.6))
	_elder._body.rotation.x -= 0.03 * inhale
	_elder._head.rotation.x -= 0.16 * inhale
	_elder._head.rotation.y += 0.09 * lift * sin(phase * TAU)
	_elder._jaw.rotation.x += 0.064 * inhale
	for side in _elder._sides:
		side.step(_elder._body.transform, 0.0)
		side.brow.position.y += 0.022 * inhale
		side.eye.scale.y *= 1.0 - 0.36 * inhale

func pose(speed: float, action: StringName, phase: float, delta: float, target := Vector3.INF) -> void:
	var motion := _eyes() - _rest
	var crouch := smoothstep(0.18, 0.48, phase) * (1.0 - smoothstep(0.64, 0.88, phase)) if action == &"grab" else 0.0
	var follow := lerpf(0.33, 0.17, smoothstep(0.0, 3.3, speed))
	var offset := Vector3(
		clampf(motion.x * lerpf(0.15, 0.66, crouch), -1.17, 0.22),
		maxf(-0.88, motion.y * lerpf(follow, 0.82, crouch)),
		0.96 + 0.16 * motion.z - 0.28 * crouch
	)
	if target != Vector3.INF:
		var waist := _elder.to_local(target)
		var clearance := waist.z - (_rest.y + offset.y - waist.y) * 0.65
		offset.z = lerpf(offset.z, clampf(clearance, -0.09, offset.z), crouch)
		offset.x = maxf(offset.x, -0.48 - offset.z)
	offset.z += 0.29 * smoothstep(0.7, 1.42, -_lens.rotation.x)
	_lean = _lean.lerp(offset, 1.0 - exp(-delta * 24)) if delta > 0 else offset
	var shift := _elder.global_basis * _lean
	var origin := Vector2(_lens.global_position.x, _lens.global_position.z)
	var drift := Vector2(shift.x, shift.z)
	var reach := drift.length()
	for solid in _solids:
		var normal := solid.push(origin, reach + CAMERA_MARGIN) - origin
		if normal != Vector2.ZERO:
			var room := maxf(0.0, reach - normal.length())
			var toward := -drift.dot(normal.normalized())
			if toward > room:
				drift *= room / toward
	_lens.global_position += Vector3(drift.x, shift.y, drift.y)
