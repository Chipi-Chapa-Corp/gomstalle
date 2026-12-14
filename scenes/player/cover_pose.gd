extends RefCounted

const GRASP := 0.56
const HOOP := 0.033
const CROWN := 0.8225
const THUMB := 4

static var _pads: Array[PackedVector3Array] = []

var normal := Vector3.ZERO
var weight := 0.0
var _fold := 0.0
var _settled := 0.0
var _peek := 0.0
var _gaze := Vector3.ZERO
var _lean := 0.0
var _phase := 0.0
var _time := 0.0
var _home := Vector3.ZERO
var _grip := Transform3D.IDENTITY
var _turn := 0.0
var _attached := false
var _interrupted := 0.0
var _entering := false
var _entry := Transform3D.IDENTITY
var _distance := 0.0
var _outfit: MeshInstance3D
var _flex := Vector4.ZERO
var _pressure := 0.0

func advance(character: CharacterBody3D, available: bool, motion: float, delta: float) -> void:
	if not character.is_inside_tree():
		return
	if _phase == 0.0:
		if not available or motion > 0.08:
			return
		_seek(character)
		if not _attached:
			return
	var offset := character.global_position - _home
	if _attached and (not available or offset.length() > 0.19 or absf(offset.dot(normal)) > 0.12):
		_interrupted = _phase if _phase < GRASP else 0.0
		_attached = false
	_time += delta
	if _attached:
		_phase = minf(1.0, _phase + delta / 0.66)
		_settled = smoothstep(0.52, 1.0, _phase)
	else:
		_phase = maxf(0.0, minf(_phase, 0.62) - delta / 0.54)
		if not character.is_crouching:
			_settled = move_toward(_settled, 0.0, delta * 4.5)
	weight = smoothstep(0.0, 0.52, _phase)
	if weight == 0.0:
		release()
	_fold = weight * (2.0 - weight)
	var watch := _time + absf(character.peer_id % 7) * 0.23
	var rest := smoothstep(0.48, 1.36, _time)
	match CharacterLooks.ADVENTURERS[character.looks.outfit_index]:
		"Star Mage":
			_peek = _glance(watch, 5.3, 12.6)
			_lean = 0.06
			_gaze = Vector3(-0.065 - 0.06 * _peek, 0.18 * rest - 0.29 * _peek, -0.09)
		"Moss Rogue":
			_peek = _glance(watch, 2.8, 7.7)
			_lean = 0.12 + 0.02 * _peek
			_gaze = Vector3(0.08 - 0.11 * _peek, 0.36 * rest - 0.67 * _peek, -0.09 + 0.13 * _peek)
		CharacterRig.DAWN_KNIGHT:
			_peek = _glance(watch, 6.4, 14.8)
			_lean = 0.055
			_gaze = Vector3(0.16 - 0.12 * rest, -0.56 + 0.92 * rest - 0.25 * _peek, -0.07)
		"Bear Barbarian":
			_peek = 0.0
			_lean = 0.02
			_gaze = Vector3(0.17 + 0.028 * sin(watch * 1.4), -0.11 + 0.12 * rest, 0.08)
		"Sun Alchemist":
			_peek = _glance(watch, 3.9, 9.4)
			_lean = 0.11
			_gaze = Vector3(0.19 - 0.17 * _peek, -0.16 * rest + 0.4 * _peek, 0.14 - 0.18 * _peek)
		"Storm Bard":
			_peek = _glance(watch, 4.7, 11.2)
			_lean = 0.035
			_gaze = Vector3(0.09 - 0.07 * rest, 0.23 - 0.39 * _peek, -0.12 - 0.09 * _peek)

func _glance(time: float, delay: float, interval: float) -> float:
	var beat := fposmod(time - delay, interval)
	return smoothstep(0.0, 0.83, beat) - smoothstep(1.57, 2.86, beat)

func _seek(character: CharacterBody3D) -> void:
	var cover := character.get_node_or_null("../../CastleCover")
	if not cover:
		return
	_home = character.global_position
	_distance = 0.73
	var closest: CollisionShape3D
	for stack: StaticBody3D in cover.get_children():
		if stack.global_position.distance_squared_to(_home) > 9.0:
			continue
		for obstacle in stack.get_children():
			if obstacle is not CollisionShape3D:
				continue
			var local: Vector3 = obstacle.to_local(_home)
			local.y = 0.0
			var shape: Shape3D = obstacle.shape
			var contact: Vector3 = local.normalized() * shape.radius if shape is CylinderShape3D else local.clamp(-shape.size * 0.5, shape.size * 0.5)
			var distance := contact.distance_to(local)
			if distance > 0.0 and distance < _distance:
				closest = obstacle
				_distance = distance
				normal = obstacle.global_basis * contact.direction_to(local)
	if not closest:
		return
	var rim: Vector3
	var front := normal
	var shape := closest.shape
	if shape is CylinderShape3D:
		front = normal.rotated(Vector3.UP, -0.54)
		var radius: float = (shape.radius - HOOP) * CROWN
		rim = closest.global_position + front * radius + Vector3.UP * shape.height * 0.5
	else:
		var half: Vector3 = shape.size * 0.5
		var out := closest.global_basis.inverse() * normal
		var face := Vector3.RIGHT * signf(out.x) if absf(out.x) > absf(out.z) else Vector3.BACK * signf(out.z)
		var axis := face.cross(Vector3.UP)
		var limit := half.dot(axis.abs()) - 0.12
		var along := clampf(closest.to_local(_home).dot(axis) + 0.285, -limit, limit)
		rim = closest.to_global(half * face + axis * along + Vector3.UP * half.y)
		front = closest.global_basis * face
	set_grip(rim, front, character.hider_parts.get_node("Outfit"), closest.get_parent().get_node_or_null("Freight"))
	_attached = true
	_entering = true
	_time = 0.0
	_turn = 0.0

func set_grip(rim: Vector3, front: Vector3, outfit: MeshInstance3D, freight: MeshInstance3D) -> void:
	var facing := (-front * 0.89 + Vector3.UP * 0.456).normalized()
	var across := front.cross(Vector3.DOWN)
	var palm := Basis(across, facing, across.cross(facing)).rotated(front, 0.31)
	_grip = Transform3D(palm, rim + front * 0.057 - Vector3.UP * 0.005)
	_outfit = outfit
	_flex = Vector4.ZERO
	if not freight:
		return
	if _pads.is_empty():
		_read_pads(outfit)
	var surface := freight.mesh.generate_triangle_mesh()
	var local := freight.global_transform.affine_inverse()
	var pinch := _contact(surface, local * _grip, local.basis * front, THUMB)
	_grip.origin += front * clampf(pinch, -0.01, 0.015)
	var frame := local * _grip
	for digit in 4:
		_flex[digit] = _contact(surface, frame, local.basis * Vector3.UP, digit)

static func _contact(surface: TriangleMesh, frame: Transform3D, axis: Vector3, digit: int) -> float:
	var offset := -INF
	var stride := axis * 0.06
	var projection := axis / axis.length_squared()
	for pad in _pads[digit]:
		var point := frame * pad
		var hit := surface.intersect_segment(point + stride, point - stride)
		if hit:
			offset = maxf(offset, projection.dot(hit.position - point))
	return clampf(offset, -0.035, 0.035) if is_finite(offset) else 0.0

static func _read_pads(outfit: MeshInstance3D) -> void:
	var skeleton := outfit.get_node(outfit.skeleton) as Skeleton3D
	var socket := skeleton.get_bone_rest(skeleton.find_bone("handslot.r"))
	var local := skeleton.get_bone_global_rest(skeleton.find_bone("hand.r")).translated_local(socket.origin).affine_inverse()
	var arrays := outfit.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	_pads.resize(5)
	for index in points.size():
		var point := points[index]
		if point.x > -0.88 or outfit.skin.get_bind_name(bones[index * 4]) != &"hand.r":
			continue
		var thumb := point.y < 1.014 and point.z > 0.05
		if not thumb and point.x > -0.955:
			continue
		var digit := THUMB if thumb else floori(1.96 - point.z * 20.0)
		var pad := local * point
		if not _pads[digit].has(pad):
			_pads[digit].append(pad)

func release() -> void:
	if _pressure > 0.0:
		_outfit.set_instance_shader_parameter(&"finger_flex", Vector4.ZERO)
		_pressure = 0.0
	weight = 0.0

func seat() -> Vector3:
	var height := _grip.origin.y - _home.y
	var shift := clampf(0.44 - _distance - 0.055 * _settled, -0.23, -0.02)
	var low := 0.052 + maxf(0.0, height - 1.08) * 0.62
	var seat := Vector3(shift, lerpf(0.28, low, _settled), -0.18 - 0.022 * _settled)
	return seat + Vector3(0.012, 0.018, 0.013) * _peek

func posture(rig: CharacterRig, breath: float) -> void:
	_tilt(rig, rig.spine, Vector3(0.11 + _lean * _settled + 0.013 * breath, -0.05, -0.08 - 0.06 * _settled))
	_tilt(rig, rig.chest, Vector3(0.065, 0.21 + 0.16 * _gaze.y, -0.22))
	rig.orient(rig.head, Quaternion.from_euler(_gaze), _fold)

func _tilt(rig: CharacterRig, bone: int, rotation: Vector3) -> void:
	var pose := rig.skeleton.get_bone_pose_rotation(bone)
	rig.skeleton.set_bone_pose_rotation(bone, pose.slerp(Quaternion.from_euler(rotation), _fold))

func plant(rig: CharacterRig) -> void:
	var skeleton := rig.skeleton
	if not skeleton.is_inside_tree():
		return
	var tangent := normal.cross(Vector3.UP)
	var arm := rig.right
	if _entering:
		_entry = skeleton.global_transform * skeleton.get_bone_global_pose(arm.wrist)
		_entering = false
	var angle := skeleton.global_basis.z.signed_angle_to(tangent, Vector3.UP)
	_turn = angle if weight == 1.0 else _turn + angle_difference(_turn, angle)
	rig.tilt(skeleton.get_bone_parent(rig.hips), Vector3(0.0, _turn * weight, 0.0))
	var shoulder := skeleton.get_bone_global_pose(arm.arm).origin
	var grip := smoothstep(0.0, GRASP, _phase)
	var pressure := smoothstep(0.63, 1.0, grip)
	if pressure != _pressure:
		_pressure = pressure
		_outfit.set_instance_shader_parameter(&"finger_flex", _flex * pressure)
	var approach := 1.0 if _attached else 0.0
	if not _attached and _interrupted > 0.0:
		approach = smoothstep(0.0, _interrupted, _phase)
	var rest := skeleton.global_transform * skeleton.get_bone_global_pose(arm.wrist)
	var start := rest.interpolate_with(_entry, approach)
	var sweep := (-normal * 0.14 * (1.0 - grip)).lerp(tangent * 0.22, approach)
	var hand := skeleton.global_basis.inverse() * start.basis.slerp(_grip.basis, smoothstep(0.0, 0.86, grip))
	var wrist := _grip.origin - _grip.basis * (skeleton.get_bone_rest(arm.hand).origin + skeleton.get_bone_rest(arm.grip).origin)
	sweep += normal * 0.08 + Vector3.UP * 0.19
	wrist = start.origin.lerp(wrist, grip) + sweep * sin(PI * grip)
	var pole := skeleton.global_basis.inverse() * (tangent * 0.85 + Vector3.DOWN * 0.65 - normal * 0.24)
	pole = (skeleton.get_bone_global_pose(arm.forearm).origin - shoulder).normalized().lerp(pole, grip * grip)
	rig.reach(arm, skeleton.to_local(wrist), pole, hand)
