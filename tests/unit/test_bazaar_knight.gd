extends GutTest

var rig: KnightRig
var player: CharacterBody3D

func before_each() -> void:
	player = CharacterBody3D.new()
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
