extends Skeleton3D

enum Bone {
	TORSO, HEAD, HAT_LOW, HAT_MID, HAT_TIP, BEARD, BROW, BROW_RIGHT, LID, LID_RIGHT, EYE, EYE_RIGHT, MOUTH, MOUTH_RIGHT,
	ARM, ARM_RIGHT, FORE, FORE_RIGHT, HAND, HAND_RIGHT, TIP, TIP_RIGHT, THIGH, THIGH_RIGHT, SHIN, SHIN_RIGHT, BOOT, BOOT_RIGHT,
	CAPE, CAPE_TIP, BRAID, BRAID_RIGHT, BRAID_TIP, BRAID_TIP_RIGHT,
}
const SEGMENT := 8.8

static var cloth := ShaderMaterial.new()

var body := MeshInstance3D.new()
var joints := PackedVector3Array()


static func _static_init() -> void:
	cloth.shader = preload("folk.gdshader")
	cloth.set_shader_parameter(&"grain", ImageTexture.create_from_image(preload("../forest/grain.res")))


static func segment(start: Vector3, end: Vector3) -> Transform3D:
	var offset := end - start
	return Transform3D(Basis(Quaternion(Vector3.DOWN, offset.normalized())).scaled_local(Vector3(1, offset.length() / SEGMENT, 1)), start)


func _init() -> void:
	body.material_override = cloth
	add_child(body)
	for bone: String in Bone:
		add_bone(bone)


func wear(mesh: ArrayMesh) -> void:
	joints = mesh.get_meta(&"joints")
	for bone in Bone.size():
		set_bone_rest(bone, Transform3D(Basis.IDENTITY, joints[bone]))
	for index in 2:
		set_bone_rest(Bone.THIGH + index, segment(joints[Bone.THIGH + index], joints[Bone.SHIN + index]))
		set_bone_rest(Bone.SHIN + index, segment(joints[Bone.SHIN + index], joints[Bone.BOOT + index]))
	reset_bone_poses()
	body.mesh = mesh
	body.skin = create_skin_from_rest_transforms()


func span(from: int, to: int) -> Vector3:
	return joints[to] - joints[from]


func follow(bone: int, parent: Transform3D, anchor: int, turn := Basis.IDENTITY) -> Transform3D:
	var pose := parent * Transform3D(turn, span(anchor, bone))
	set_bone_pose(bone, pose)
	return pose
