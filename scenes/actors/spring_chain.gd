class_name SpringChainSolver
extends RefCounted

var skeleton: Skeleton3D
var chains: Array[Dictionary] = []

func _init(target_skeleton: Skeleton3D) -> void:
	skeleton = target_skeleton

func add_chain(bone_names: Array[String], stiffness: float = 28.0, damping: float = 7.5, gravity_weight: float = 0.35, max_angle_rad: float = 0.65, axis_hint: Vector3 = Vector3(0.0, 1.0, 0.0)) -> void:
	if skeleton == null:
		return
	var bone_ids: Array[int] = []
	var rest_quats: Array[Quaternion] = []
	var rest_dirs: Array[Vector3] = []
	var lengths: Array[float] = []
	for bone_name in bone_names:
		var bone_idx: int = skeleton.find_bone(bone_name)
		if bone_idx < 0:
			continue
		bone_ids.append(bone_idx)
		rest_quats.append(skeleton.get_bone_rest(bone_idx).basis.get_rotation_quaternion())
		rest_dirs.append(axis_hint.normalized())
		lengths.append(0.18)
	if bone_ids.is_empty():
		return
	for chain_idx in range(bone_ids.size()):
		var cur_pose: Transform3D = skeleton.get_bone_global_rest(bone_ids[chain_idx])
		if chain_idx + 1 < bone_ids.size():
			var next_pose: Transform3D = skeleton.get_bone_global_rest(bone_ids[chain_idx + 1])
			var local_vec: Vector3 = cur_pose.basis.inverse() * (next_pose.origin - cur_pose.origin)
			if local_vec.length() > 0.01:
				lengths[chain_idx] = local_vec.length()
				rest_dirs[chain_idx] = local_vec.normalized()
	var tip_positions: Array[Vector3] = []
	var tip_velocities: Array[Vector3] = []
	var skel_global: Transform3D = skeleton.global_transform if skeleton.is_inside_tree() else Transform3D.IDENTITY
	for chain_idx in range(bone_ids.size()):
		var bone_global: Transform3D = skel_global * skeleton.get_bone_global_pose(bone_ids[chain_idx])
		var tip_world: Vector3 = bone_global * (rest_dirs[chain_idx] * lengths[chain_idx])
		tip_positions.append(tip_world)
		tip_velocities.append(Vector3.ZERO)
	chains.append({
		"bone_ids": bone_ids,
		"rest_quats": rest_quats,
		"rest_dirs": rest_dirs,
		"lengths": lengths,
		"tip_positions": tip_positions,
		"tip_velocities": tip_velocities,
		"stiffness": stiffness,
		"damping": damping,
		"gravity_weight": gravity_weight,
		"max_angle": max_angle_rad,
		"impulse": Vector3.ZERO,
	})

func add_impulse(world_impulse: Vector3) -> void:
	for chain_entry in chains:
		chain_entry["impulse"] = chain_entry["impulse"] + world_impulse

func reset() -> void:
	if skeleton == null or not skeleton.is_inside_tree():
		return
	var skel_global: Transform3D = skeleton.global_transform if skeleton.is_inside_tree() else Transform3D.IDENTITY
	for chain_entry in chains:
		var bone_ids: Array = chain_entry["bone_ids"]
		var rest_dirs: Array = chain_entry["rest_dirs"]
		var lengths: Array = chain_entry["lengths"]
		var tip_positions: Array = chain_entry["tip_positions"]
		var tip_velocities: Array = chain_entry["tip_velocities"]
		for chain_idx in range(bone_ids.size()):
			var bone_idx: int = bone_ids[chain_idx]
			skeleton.set_bone_pose_rotation(bone_idx, chain_entry["rest_quats"][chain_idx])
			var bone_global: Transform3D = skel_global * skeleton.get_bone_global_pose(bone_idx)
			tip_positions[chain_idx] = bone_global * (rest_dirs[chain_idx] * lengths[chain_idx])
			tip_velocities[chain_idx] = Vector3.ZERO

func step(delta: float, external_wind: Vector3 = Vector3.ZERO) -> void:
	if skeleton == null or not skeleton.is_inside_tree():
		return
	var safe_delta: float = clampf(delta, 0.0005, 0.04)
	var skel_global: Transform3D = skeleton.global_transform if skeleton.is_inside_tree() else Transform3D.IDENTITY
	for chain_entry in chains:
		var bone_ids: Array = chain_entry["bone_ids"]
		var rest_quats: Array = chain_entry["rest_quats"]
		var rest_dirs: Array = chain_entry["rest_dirs"]
		var lengths: Array = chain_entry["lengths"]
		var tip_positions: Array = chain_entry["tip_positions"]
		var tip_velocities: Array = chain_entry["tip_velocities"]
		var stiffness: float = chain_entry["stiffness"]
		var damping: float = chain_entry["damping"]
		var gravity_weight: float = chain_entry["gravity_weight"]
		var max_angle: float = chain_entry["max_angle"]
		var pending_impulse: Vector3 = chain_entry["impulse"]
		chain_entry["impulse"] = Vector3.ZERO
		for chain_idx in range(bone_ids.size()):
			var bone_idx: int = bone_ids[chain_idx]
			var parent_idx: int = skeleton.get_bone_parent(bone_idx)
			var parent_world: Transform3D = skel_global
			if parent_idx >= 0:
				parent_world = skel_global * skeleton.get_bone_global_pose(parent_idx)
			var rest_local: Transform3D = skeleton.get_bone_rest(bone_idx)
			var anim_rot: Quaternion = rest_quats[chain_idx]
			var base_local: Transform3D = Transform3D(Basis(anim_rot), rest_local.origin)
			var bone_world: Transform3D = parent_world * base_local
			var seg_len: float = lengths[chain_idx]
			var rest_dir_local: Vector3 = rest_dirs[chain_idx]
			var target_tip: Vector3 = bone_world * (rest_dir_local * seg_len)
			var current_tip: Vector3 = tip_positions[chain_idx]
			var current_vel: Vector3 = tip_velocities[chain_idx] + pending_impulse
			if current_tip.distance_squared_to(target_tip) > seg_len * seg_len * 25.0:
				current_tip = target_tip
				current_vel = Vector3.ZERO
			var spring_force: Vector3 = (target_tip - current_tip) * stiffness
			var gravity_force: Vector3 = Vector3(0.0, -9.81 * gravity_weight * seg_len, 0.0) + external_wind * seg_len
			var accel: Vector3 = spring_force + gravity_force - current_vel * damping
			current_vel += accel * safe_delta
			current_tip += current_vel * safe_delta
			var to_tip_world: Vector3 = current_tip - bone_world.origin
			if to_tip_world.length_squared() < 0.00001:
				to_tip_world = bone_world.basis * rest_dir_local
			else:
				to_tip_world = to_tip_world.normalized()
			var constrained_tip: Vector3 = bone_world.origin + to_tip_world * seg_len
			var inv_basis: Basis = bone_world.basis.orthonormalized().inverse()
			var desired_local_dir: Vector3 = (inv_basis * to_tip_world).normalized()
			var delta_quat: Quaternion = Quaternion(rest_dir_local, desired_local_dir)
			var delta_angle: float = delta_quat.get_angle()
			if delta_angle > max_angle and delta_angle > 0.0001:
				var delta_axis: Vector3 = delta_quat.get_axis()
				if delta_axis.length_squared() > 0.0001:
					delta_quat = Quaternion(delta_axis.normalized(), max_angle)
					var clamped_world_dir: Vector3 = (bone_world.basis.orthonormalized() * (Basis(delta_quat) * rest_dir_local)).normalized()
					constrained_tip = bone_world.origin + clamped_world_dir * seg_len
			tip_positions[chain_idx] = constrained_tip
			tip_velocities[chain_idx] = current_vel * exp(-damping * safe_delta * 0.25)
			var final_rot: Quaternion = (anim_rot * delta_quat).normalized()
			skeleton.set_bone_pose_rotation(bone_idx, final_rot)
