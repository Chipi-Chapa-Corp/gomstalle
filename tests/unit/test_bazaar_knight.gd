extends GutTest

var rig: KnightRig

func before_each() -> void:
	rig = KnightRig.new()
	add_child_autofree(rig)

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
	rig.animate(1.0 / 60.0, 5.2, &"attack", 0.0)
	rig.anim_player.advance(0.22)
	await get_tree().process_frame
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
