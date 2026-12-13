extends RefCounted
class_name CharacterRig

const DAWN_KNIGHT := "Dawn Knight"

class Limbs:
	var sign: float
	var thigh: int
	var shin: int
	var foot: int
	var arm: int
	var forearm: int
	var wrist: int
	var hand: int
	var grip: int

	func _init(rig: Skeleton3D, suffix: String, direction: float) -> void:
		sign = direction
		thigh = rig.find_bone("upperleg." + suffix)
		shin = rig.find_bone("lowerleg." + suffix)
		foot = rig.find_bone("foot." + suffix)
		arm = rig.find_bone("upperarm." + suffix)
		forearm = rig.find_bone("lowerarm." + suffix)
		wrist = rig.find_bone("wrist." + suffix)
		hand = rig.find_bone("hand." + suffix)
		grip = rig.find_bone("handslot." + suffix)

var skeleton: Skeleton3D
var hips: int
var spine: int
var chest: int
var head: int
var left: Limbs
var right: Limbs
var _original_frame: Transform3D

func _init(rig: Skeleton3D) -> void:
	skeleton = rig
	hips = rig.find_bone("hips")
	spine = rig.find_bone("spine")
	chest = rig.find_bone("chest")
	head = rig.find_bone("head")
	left = Limbs.new(rig, "l", 1.0)
	right = Limbs.new(rig, "r", -1.0)

func tilt(bone: int, rotation: Vector3) -> void:
	skeleton.set_bone_pose_rotation(bone, Quaternion.from_euler(rotation) * skeleton.get_bone_pose_rotation(bone))

func orient(bone: int, rotation: Quaternion, weight := 1.0) -> void:
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(parent.inverse() * rotation, weight))

func aim(bone: int, direction: Vector3, weight := 1.0) -> void:
	var basis := skeleton.get_bone_global_pose(bone).basis.orthonormalized()
	orient(bone, Quaternion(basis.y, direction.normalized()) * basis.get_rotation_quaternion(), weight)

func place_hand(limb: Limbs, thumb := Vector3.ZERO, weight := 0.0, shield := false, roll := 0.0) -> void:
	var forearm := skeleton.get_bone_global_pose(limb.forearm).basis.y.normalized()
	var palm := skeleton.get_bone_global_pose(limb.hand).basis.orthonormalized()
	var straight := Quaternion(palm.y, forearm)
	var slot := skeleton.get_bone_rest(limb.grip)
	var socket := slot.basis.get_rotation_quaternion()
	var rotation := Quaternion.IDENTITY.slerp(straight, 0.56) * palm.get_rotation_quaternion()
	rotation *= skeleton.get_bone_pose_rotation(limb.grip) * socket.inverse()
	if thumb != Vector3.ZERO and not shield:
		var upright := smoothstep(0.1, 0.6, palm.z.x * limb.sign)
		rotation = Quaternion(Vector3.RIGHT, 0.12 * upright) * rotation * Quaternion(Vector3.UP, -limb.sign * 0.36 * upright)
	if weight > 0.0:
		var across := thumb.normalized() * limb.sign
		var back := across.cross(forearm).normalized()
		var target := Basis(across, back.cross(across), back)
		rotation = rotation.slerp(target.get_rotation_quaternion(), weight)
	orient(limb.wrist, rotation)
	skeleton.reset_bone_pose(limb.hand)
	skeleton.set_bone_pose_position(limb.grip, slot.origin)
	skeleton.set_bone_pose_rotation(limb.grip, Quaternion(Vector3.RIGHT, roll) if shield else socket * Quaternion(Vector3.UP, roll))

func shift(position: Vector3, rotation: Vector3, weight := 1.0) -> void:
	var original := skeleton.get_bone_global_pose(hips)
	skeleton.set_bone_pose_position(hips, skeleton.get_bone_pose_position(hips).lerp(position, weight))
	skeleton.set_bone_pose_rotation(hips, skeleton.get_bone_pose_rotation(hips).slerp(Quaternion.from_euler(rotation), weight))
	_original_frame = original * skeleton.get_bone_global_pose(hips).affine_inverse()

func plant(side: Limbs, ankle: Vector3, pitch := 0.0, weight := 1.0) -> void:
	var hip := skeleton.get_bone_global_pose(side.thigh).origin
	var pole := Vector3(side.sign * 0.55, 0.0, 1.0).normalized()
	var sole := Quaternion(Vector3.UP, side.sign * 0.29) * Quaternion(Vector3.RIGHT, 2.37 + pitch)
	if weight < 1.0:
		var start := _original_frame * skeleton.get_bone_global_pose(side.foot)
		var starting_axis := (start.origin - _original_frame * hip).normalized()
		var upper := _original_frame.basis * (skeleton.get_bone_global_pose(side.shin).origin - hip)
		pole = upper.slide(starting_axis).normalized().lerp(pole, weight)
		ankle = start.origin.lerp(ankle, weight)
		sole = start.basis.get_rotation_quaternion().slerp(sole, weight)
	_bend(side.thigh, side.shin, side.foot, ankle - hip, pole, 1.0)
	orient(side.foot, sole)

func reach(limb: Limbs, wrist: Vector3, pole: Vector3, palm: Basis, weight := 1.0) -> void:
	var shoulder := skeleton.get_bone_global_pose(limb.arm).origin
	_bend(limb.arm, limb.forearm, limb.wrist, wrist - shoulder, pole, weight)
	orient(limb.wrist, palm.get_rotation_quaternion(), weight)

func _bend(start: int, joint: int, tip: int, offset: Vector3, pole: Vector3, weight: float) -> void:
	var upper := skeleton.get_bone_rest(joint).origin.length()
	var lower := skeleton.get_bone_rest(tip).origin.length()
	var length := clampf(offset.length(), absf(upper - lower), upper + lower)
	var axis := offset.normalized() if not offset.is_zero_approx() else -pole.normalized()
	var projection := (upper * upper - lower * lower + length * length) / (2.0 * length)
	var bend := sqrt(maxf(0.0, upper * upper - projection * projection))
	var plane := pole.slide(axis)
	if plane.is_zero_approx():
		plane = axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT)
	var hinge := axis * projection + plane.normalized() * bend
	aim(start, hinge, weight)
	aim(joint, axis * length - hinge, weight)
