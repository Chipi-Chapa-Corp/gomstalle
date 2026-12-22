extends RefCounted

var _skeleton: Skeleton3D
var _swing_start: float
var _thigh: int
var _calf: int
var _foot: int
var _ball: int
var _heel_point: Vector3
var _toe_point: Vector3
var _anchor: Vector3
var _offset := Vector3.ZERO
var _planted := false
var _on_toe := false

func _init(skeleton: Skeleton3D, side: String) -> void:
	_skeleton = skeleton
	_swing_start = 0.61 if side == "l" else 0.11
	_thigh = skeleton.find_bone("thigh_" + side)
	_calf = skeleton.find_bone("calf_" + side)
	_foot = skeleton.find_bone("foot_" + side)
	_ball = skeleton.find_bone("ball_" + side)
	var ankle := skeleton.get_bone_global_rest(_foot)
	var ball := skeleton.get_bone_global_rest(_ball)
	_heel_point = ankle.affine_inverse() * Vector3(ankle.origin.x, -0.004, ankle.origin.z - 0.04)
	_toe_point = ball.affine_inverse() * Vector3(ball.origin.x, -0.004, ball.origin.z + 0.04)

func release() -> void:
	_planted = false
	_offset = Vector3.ZERO

func step(delta: float, ground: Plane, duck: float, cycle: float) -> void:
	var world := _skeleton.global_transform
	var foot := _skeleton.get_bone_global_pose(_foot)
	var heel := world * (foot * _heel_point)
	var toe := world * (_skeleton.get_bone_global_pose(_ball) * _toe_point)
	var heel_height := ground.distance_to(heel)
	var toe_height := ground.distance_to(toe)
	var height := minf(heel_height, toe_height) / ground.normal.y + duck
	var lift := 0.0
	if cycle >= 0.0:
		var swing := fposmod(cycle - _swing_start, 1.0) / 0.49
		if swing < 1.0:
			lift = sin(swing * PI) * 0.048
	if height + lift < 0.016:
		var transfer := _on_toe != (toe_height < heel_height) and absf(toe_height - heel_height) > 0.005
		if not _planted or transfer:
			_on_toe = toe_height < heel_height
			_anchor = (toe if _on_toe else heel) + _offset
			_planted = true
		_offset = _anchor - (toe if _on_toe else heel)
		_offset.y = 0.0
		_offset = _offset.limit_length(0.065)
		_offset.y = minf(-height, 0.08)
	else:
		_planted = false
		_offset *= exp(-delta * 28.0)
		if lift > 0.0:
			_offset.y = lift
	var correction := _offset + Vector3.UP * duck
	if correction.length_squared() < 0.000001:
		return
	var hip := _skeleton.get_bone_global_pose(_thigh)
	var knee := _skeleton.get_bone_global_pose(_calf)
	var upper := knee.origin - hip.origin
	var lower := foot.origin - knee.origin
	var reach := foot.origin + world.basis.inverse() * correction - hip.origin
	var axis := reach.normalized()
	var distance := minf(reach.length(), upper.length() + lower.length() - 0.0001)
	var along := (upper.length_squared() - lower.length_squared() + distance * distance) / (2.0 * distance)
	var bend := upper.slide((upper + lower).normalized()).slide(axis).normalized()
	var bent_upper := axis * along + bend * sqrt(maxf(upper.length_squared() - along * along, 0.0))
	var bent_lower := axis * distance - bent_upper
	var thigh_basis := Basis(Quaternion(upper.normalized(), bent_upper.normalized())) * hip.basis
	var calf_basis := Basis(Quaternion(lower.normalized(), bent_lower.normalized())) * knee.basis
	var pelvis := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(_thigh))
	_skeleton.set_bone_pose_rotation(_thigh, (pelvis.basis.inverse() * thigh_basis).get_rotation_quaternion())
	_skeleton.set_bone_pose_rotation(_calf, (thigh_basis.inverse() * calf_basis).get_rotation_quaternion())
	_skeleton.set_bone_pose_rotation(_foot, (calf_basis.inverse() * foot.basis).get_rotation_quaternion())
