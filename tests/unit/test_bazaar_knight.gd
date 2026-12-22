extends GutTest

class Carrier extends CharacterBody3D:
	var carried_victim_id := -1

var rig: KnightRig
var player: Carrier

func before_each() -> void:
	player = Carrier.new()
	add_child_autofree(player)
	var visual := Node3D.new()
	player.add_child(visual)
	rig = KnightRig.new()
	visual.add_child(rig)

func test_grips_stay_in_view_while_aiming_and_stooping() -> void:
	var camera := Camera3D.new()
	camera.near = 0.08
	camera.fov = 76.0
	add_child_autofree(camera)
	camera.make_current()
	rig.set_first_person(true)
	for pitch: float in [-1.35, 0.0, 1.35]:
		camera.position.y = 1.45 if pitch < 0.0 else 1.95
		camera.rotation = Vector3(pitch, 0.71, 0.0)
		rig.animate(1.0 / 60.0, 3.2, &"stoop" if pitch < 0.0 else &"run", 0.0)
		rig._process(0.0)
		var left := camera.to_local(rig.fp_left_pivot.global_position)
		var right := camera.to_local(rig.fp_right_pivot.global_position)
		assert_lt(left.z, -camera.near)
		assert_lt(right.z, -camera.near)
		assert_between(left.x / -left.z, -1.02, -0.5)
		assert_between(right.x / -right.z, 0.5, 1.02)

func test_swing_clears_the_near_plane_and_walls() -> void:
	var camera := Camera3D.new()
	camera.near = 0.08
	add_child_autofree(camera)
	camera.make_current()
	rig.set_first_person(true)
	rig._process(0.0)
	var blade: MeshInstance3D = rig.fp_right_pivot.find_child("Sword_Bronze", true, false)
	var points: PackedVector3Array = blade.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var nearest := INF
	var farthest := 0.0
	for frame in 26:
		rig.animate(1.0 / 60.0, 7.6, &"attack", frame / 25.0)
		for vertex in points:
			var point := camera.to_local(blade.to_global(vertex))
			nearest = minf(nearest, -point.z)
			farthest = maxf(farthest, point.length())
	assert_gt(nearest, camera.near)
	assert_lt(farthest, 0.42)

func test_sleeves_clear_the_wide_camera_during_tracking_and_charge() -> void:
	var camera := Camera3D.new()
	camera.near = 0.08
	camera.fov = 82.0
	add_child_autofree(camera)
	camera.make_current()
	rig.set_first_person(true)
	rig._process(0.0)
	var lens := Plane(Vector3.FORWARD, camera.near)
	var half_height := camera.near * tan(deg_to_rad(camera.fov * 0.5))
	for tracking: bool in [true, false]:
		rig.set_archetype(GameState.KnightArchetype.OLD_MOSS if tracking else GameState.KnightArchetype.ROYAL_KNIGHT)
		for frame in 16:
			rig.animate(1.0 / 60.0, 0.0 if tracking else 10.5, &"roar" if tracking else &"smash", 0.0)
		var sleeve: MeshInstance3D = rig.fp_left_pivot if tracking else rig.fp_right_pivot
		var transform := camera.global_transform.affine_inverse() * sleeve.global_transform
		var triangles := transform * sleeve.mesh.get_faces()
		var margin := INF
		for index in triangles.size():
			var neighbor := index + 1 if index % 3 < 2 else index - 2
			var crossing: Variant = lens.intersects_segment(triangles[index], triangles[neighbor])
			if crossing != null:
				margin = minf(margin, maxf(absf(crossing.x) / 2.4, absf(crossing.y)) - half_height)
		assert_gt(margin, 0.0)

func test_sword_lowers_at_a_wall_and_returns_when_turning_away() -> void:
	var camera := Camera3D.new()
	player.add_child(camera)
	camera.position.y = 1.95
	camera.make_current()
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0, 3.0, 0.2)
	collider.shape = shape
	wall.add_child(collider)
	wall.position = Vector3(0.0, 1.5, -0.54)
	add_child_autofree(wall)
	rig.set_first_person(true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for frame in 10:
		rig.animate(1.0 / 60.0, 0.0, &"idle", 0.0)
	var lowered := rig.fp_right_pivot.position.y
	camera.rotation.y = PI
	for frame in 10:
		rig.animate(1.0 / 60.0, 0.0, &"idle", 0.0)
	assert_gt(rig.fp_right_pivot.position.y, lowered + 0.07)

func test_lantern_hangs_from_the_hand_through_an_attack() -> void:
	for frame in 13:
		rig.animate(1.0 / 60.0, 5.2, &"attack", frame / 25.0)
	var wrist := rig.skeleton.get_bone_global_pose(rig.skeleton.find_bone("hand_l"))
	var socket := wrist.affine_inverse() * rig.lantern_pivot.position
	assert_between(socket.y, 0.065, 0.11)
	assert_gt(rig.lantern_pivot.global_position.y - rig.lantern_omni.global_position.y, 0.24)

func test_switching_views_preserves_carry_and_beam_state() -> void:
	rig.set_carrying_gnome(true, 1.0)
	rig.set_piercing_beam(true)
	rig.set_first_person(true)
	assert_false(rig.model_root.is_visible_in_tree())
	assert_false(rig.sack_mesh.is_visible_in_tree())
	assert_true(rig.first_person_root.is_visible_in_tree())
	assert_true(rig.lantern_spot.is_visible_in_tree())
	rig.set_first_person(false)
	assert_true(rig.sack_mesh.is_visible_in_tree())
	assert_false(rig.first_person_root.is_visible_in_tree())
	rig.set_carrying_gnome(false)
	rig.set_piercing_beam(false)
	assert_false(rig.sack_mesh.is_visible_in_tree())
	assert_false(rig.lantern_spot.is_visible_in_tree())

func test_only_the_owning_camera_fades_the_knight_against_a_wall() -> void:
	var camera := Camera3D.new()
	player.add_child(camera)
	camera.position = Vector3(0.0, 1.75, 0.45)
	camera.make_current()
	rig.set_aura(Color.RED, 0.85)
	rig._process(0.0)
	assert_eq(rig.body_meshes[0].transparency, 1.0)
	assert_false(rig.aura_shell.visible)
	camera.position.z = 3.4
	rig._process(0.0)
	assert_eq(rig.body_meshes[0].transparency, 0.0)
	assert_true(rig.aura_shell.visible)
	camera.reparent(self)
	autofree(camera)
	camera.position.z = 0.45
	camera.make_current()
	rig._process(0.0)
	assert_eq(rig.body_meshes[0].transparency, 0.0)
	rig.set_first_person(true)
	assert_false(rig.aura_shell.visible)
	assert_true(rig.aura_ring.visible)
	assert_eq(rig.fp_glass.emission, Color.RED)
	rig._process(1.0)
	assert_eq(rig.fp_glass.emission, KnightRig.FLAME)
	assert_false(rig.aura_ring.visible)

func test_sack_follows_the_carried_gnome_when_the_knight_turns() -> void:
	rig.set_carrying_gnome(true, 1.0)
	rig.position = Vector3(3.0, 0.0, -6.0)
	rig.rotation.y = 1.31
	for frame in 20:
		rig.animate(1.0 / 60.0, 4.47, &"run", frame * 0.05)
	var anchor := rig.global_position + Vector3.UP * 1.32 + rig.global_basis.z * 0.62
	assert_almost_eq(rig.sack_mesh.global_position, anchor, Vector3.ONE * 0.01)
	assert_true(rig.sling.global_transform.is_finite())

func test_sack_tracks_the_seated_gnome_between_movement_updates() -> void:
	var gnome := Node3D.new()
	gnome.name = "45"
	add_child_autofree(gnome)
	player.carried_victim_id = 45
	rig.set_carrying_gnome(true)
	rig.animate(1.0 / 60.0, 0.0, &"attack", 0.0)
	assert_eq(rig.sack_mesh.position, KnightRig.SACK_ANCHOR)
	gnome.global_position = rig.to_global(KnightRig.SACK_ANCHOR)
	player.position.z -= 0.11
	rig.animate(1.0 / 60.0, 6.5, &"run", 0.0)
	assert_almost_eq(rig.sack_mesh.global_position, gnome.global_position, Vector3.ONE * 0.001)
	assert_eq(gnome.global_position, KnightRig.SACK_ANCHOR)

func test_grab_settles_before_the_next_attack() -> void:
	var slashed := false
	var deepest := INF
	for frame in 65:
		rig.set_carrying_gnome(true, minf(frame / 30.0, 1.0))
		rig.animate(1.0 / 60.0, 0.0, &"attack", frame / 25.0)
		slashed = slashed or rig.current_anim_name == &"Sword_Attack"
		deepest = minf(deepest, rig.skeleton.get_bone_global_pose(rig.head).origin.y)
	assert_false(slashed)
	assert_gt(rig.skeleton.get_bone_global_pose(rig.head).origin.y, deepest + 0.04)
	rig.animate(1.0 / 60.0, 0.0, &"idle", 0.0)
	rig.animate(1.0 / 60.0, 0.0, &"attack", 0.0)
	assert_eq(rig.current_anim_name, &"Sword_Attack")

func test_the_load_stays_attached_at_the_shoulders_and_hips() -> void:
	assert_lt(rig.belt.position.y, rig.sling.position.y - 0.2)
	assert_eq(rig.belt.position, rig.yoke.position)
	rig.set_carrying_gnome(true, 1.0)
	var largest_gap := 0.0
	for frame in 90:
		var action := &"run" if frame < 60 else &"stoop"
		rig.animate(1.0 / 60.0, 6.5 if frame < 60 else 3.22, action, frame / 60.0)
		for strap: Node3D in [rig.sling, rig.belt, rig.yoke]:
			var bone := rig.pelvis if strap == rig.belt else rig.chest
			var anchor := rig.skeleton.to_global(rig.skeleton.get_bone_global_pose(bone).origin)
			largest_gap = maxf(largest_gap, strap.to_global(Vector3.FORWARD * 0.47).distance_to(anchor))
	assert_lt(largest_gap, 0.002)
	var seat := rig.skeleton.to_local(rig.sack_mesh.global_position)
	assert_almost_eq(rig.cape_material.get_shader_parameter("sack_origin"), seat, Vector3.ONE * 0.001)
	rig.set_carrying_gnome(false)
	assert_eq(rig.cape_material.get_shader_parameter("sack_origin"), Vector3.ZERO)

func test_stooping_keeps_the_lamp_above_the_floor() -> void:
	for frame in 30:
		rig.animate(1.0 / 60.0, 0.0, &"stoop", frame * 0.04)
	var lamp: Node3D = rig.lantern_pivot.get_node("HeldLanternProp")
	assert_gt(lamp.global_position.y, 0.03)

func test_a_remote_swing_reaches_recovery_before_the_action_ends() -> void:
	rig.animate(1.0 / 60.0, 1.4, &"run", 9.0)
	assert_eq(rig.current_anim_name, &"Walk")
	rig.animate(1.0 / 60.0, 5.2, &"run", 10.0)
	assert_eq(rig.current_anim_name, &"Jog_Fwd")
	for frame in 25:
		rig.animate(1.0 / 60.0, 6.5, &"attack", 11.0 + frame * 0.1)
	assert_gt(rig.anim_player.current_animation_position, 0.95)
	rig.animate(1.0 / 60.0, 6.5, &"run", 14.0)
	assert_eq(rig.current_anim_name, &"Sprint")

func test_powers_use_distinct_poses() -> void:
	var poses: Array[StringName] = []
	for archetype in 4:
		rig.set_archetype(archetype)
		rig.animate(0.1, 0.0, &"idle", 0.0)
		var action: StringName = [&"roar", &"roar", &"leap", &"smash"][archetype]
		for frame in 16:
			rig.animate(1.0 / 60.0, 10.5 if action == &"smash" else 0.0, action, frame / 51.0)
		assert_false(poses.has(rig.current_anim_name))
		poses.append(rig.current_anim_name)

func test_royal_plunge_and_charge_have_distinct_poses() -> void:
	rig.set_archetype(GameState.KnightArchetype.ROYAL_KNIGHT)
	rig.set_aura(Color.RED, 0.65)
	rig.animate(1.0 / 60.0, 0.0, &"smash", 0.0)
	assert_eq(rig.current_anim_name, &"Sword_Attack")
	rig.animate(1.0 / 60.0, 0.0, &"idle", 0.0)
	rig.set_aura(Color.RED, 0.9)
	rig.animate(1.0 / 60.0, 10.5, &"smash", 0.0)
	assert_eq(rig.current_anim_name, &"Sprint")

func test_loaded_cape_settles_gradually_after_braking() -> void:
	rig.set_carrying_gnome(true)
	rig.animate(1.0 / 60.0, 0.0, &"idle", 0.0)
	var resting: float = rig.cape_material.get_shader_parameter("bustle")
	rig.animate(1.0 / 60.0, 5.2, &"run", 0.0)
	var running: float = rig.cape_material.get_shader_parameter("bustle")
	for frame in 6:
		rig.animate(1.0 / 60.0, 0.0, &"idle", 0.0)
	var braking: float = rig.cape_material.get_shader_parameter("bustle")
	assert_gt(braking, lerpf(resting, running, 0.5))
	assert_lt(braking, running)
	for frame in 36:
		rig.animate(1.0 / 60.0, 0.0, &"idle", 0.0)
	assert_almost_eq(rig.cape_material.get_shader_parameter("bustle"), resting, 0.001)

func test_running_keeps_the_blade_clear_and_knees_bending_forward() -> void:
	await _place_ground(0.0)
	rig.set_carrying_gnome(true, 0.6)
	var clearance := INF
	var minimum_bend := INF
	for frame in 120:
		if frame == 60:
			rig.set_carrying_gnome(false)
		rig.animate(1.0 / 60.0, 4.47 if frame < 60 else 6.5, &"run", 0.0)
		var hand := rig.skeleton.get_bone_global_pose(rig.sword_hand)
		var hilt := hand * KnightRig.SWORD_GRIP
		var face := rig.skeleton.get_bone_global_pose(rig.head).origin
		var blade := Geometry3D.get_closest_point_to_segment(face, hilt, hilt + hand.basis.z * 1.07)
		clearance = minf(clearance, blade.distance_to(face))
		for toe: int in [rig.left_toe, rig.right_toe]:
			var ankle := rig.skeleton.get_bone_parent(toe)
			var knee := rig.skeleton.get_bone_parent(ankle)
			var hip := rig.skeleton.get_bone_global_pose(rig.skeleton.get_bone_parent(knee)).origin
			var axis := rig.skeleton.get_bone_global_pose(ankle).origin - hip
			var thigh := rig.skeleton.get_bone_global_pose(knee).origin - hip
			minimum_bend = minf(minimum_bend, thigh.slide(axis.normalized()).z)
	assert_gt(clearance, 0.16)
	assert_gt(minimum_bend, -0.02)

func test_boot_contact_tracks_the_cellar_ramp() -> void:
	var ramp := await _place_ground(-0.71883)
	var minimum := INF
	var contacts := 0
	for frame in 64:
		rig.animate(1.0 / 60.0, 5.2, &"run", frame / 60.0)
		var lower := INF
		for toe: int in [rig.left_toe, rig.right_toe]:
			var ball := rig.skeleton.get_bone_global_pose(toe)
			lower = minf(lower, rig.skeleton.to_global(ball.origin).dot(ramp.global_basis.y))
		minimum = minf(minimum, lower)
		if lower < 0.05:
			contacts += 1
	assert_gte(minimum, -0.01)
	assert_gt(contacts, 12)

func test_lantern_wire_runs_across_the_knuckles() -> void:
	var alignment := 1.0
	for frame in 42:
		rig.animate(1.0 / 60.0, 6.5, &"run", frame / 60.0)
		var hand := rig.skeleton.get_bone_global_pose(rig.lantern_hand)
		var handle := rig.lantern_pivot.basis.x
		alignment = minf(alignment, absf(handle.dot(hand.basis.z)))
	assert_gt(alignment, 0.95)

func test_carrying_does_not_accumulate_skeleton_offsets() -> void:
	rig.set_carrying_gnome(true, 0.6)
	var lowest := INF
	var scale_error := 0.0
	for frame in 900:
		rig.animate(1.0 / 60.0, 4.47, &"run", frame / 60.0)
		var head := rig.skeleton.get_bone_global_pose(rig.head)
		lowest = minf(lowest, head.origin.y)
		scale_error = maxf(scale_error, absf(head.basis.determinant() - 1.0))
	assert_gt(lowest, 1.1)
	assert_lt(scale_error, 0.001)

func _place_ground(incline: float) -> StaticBody3D:
	var ramp := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var surface := BoxShape3D.new()
	surface.size = Vector3(8.0, 0.2, 8.0)
	shape.shape = surface
	shape.position.y = -0.1
	ramp.add_child(shape)
	ramp.rotation.x = incline
	add_child_autofree(ramp)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return ramp
