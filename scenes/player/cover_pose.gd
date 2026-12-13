extends RefCounted

const GRASP := 0.56
const HOOP := 0.033
const CROWN := 0.8225

var normal := Vector3.ZERO
var weight := 0.0
var _settled := 0.0
var _peek := 0.0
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
		_settled = smoothstep(0.47, 1.0, _phase)
	else:
		_phase = maxf(0.0, minf(_phase, 0.62) - delta / 0.54)
		if not character.is_crouching:
			_settled = move_toward(_settled, 0.0, delta * 4.5)
	weight = smoothstep(0.0, 0.52, _phase)
	var cycle := fposmod(_time, 4.8)
	_peek = _settled * (smoothstep(0.69, 1.02, cycle) - smoothstep(1.57, 2.03, cycle))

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
	var facing := (-front * 0.89 + Vector3.UP * 0.456).normalized()
	var across := front.cross(Vector3.DOWN)
	_grip = Transform3D(Basis(across, facing, across.cross(facing)), rim + front * 0.067 + Vector3.UP * 0.019)
	_attached = true
	_entering = true
	_time = 0.0
	_turn = 0.0

func seat() -> Vector3:
	var height := _grip.origin.y - _home.y
	var shift := clampf(0.44 - _distance - 0.055 * _settled, -0.23, -0.02)
	var low := 0.136 + maxf(0.0, height - 1.08) * 0.62
	var seat := Vector3(shift, lerpf(0.30, low, _settled), -0.21 - 0.058 * _settled)
	return seat + Vector3(0.034, 0.051, 0.093) * _peek

func posture(rig: CharacterRig, breath: float) -> void:
	_tilt(rig, rig.spine, Vector3(0.18 + 0.29 * _settled + 0.025 * breath, -0.05, -0.08 - 0.06 * _settled))
	_tilt(rig, rig.chest, Vector3(0.19, 0.21, -0.22))
	var look := -0.36 + 1.05 * _settled - 1.22 * _peek - 0.35 * smoothstep(0.7, 1.0, sin(_time * 2.6))
	rig.orient(rig.head, Quaternion.from_euler(Vector3(0.21 - 0.14 * _settled - 0.11 * _peek, look, -0.18 + 0.06 * _peek)), weight)

func _tilt(rig: CharacterRig, bone: int, rotation: Vector3) -> void:
	var pose := rig.skeleton.get_bone_pose_rotation(bone)
	rig.skeleton.set_bone_pose_rotation(bone, pose.slerp(Quaternion.from_euler(rotation), weight))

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
