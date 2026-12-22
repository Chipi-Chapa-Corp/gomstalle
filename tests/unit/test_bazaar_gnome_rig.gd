extends GutTest

const Player := preload("res://scenes/player/script.gd")

var rig: GnomeRig

func before_each() -> void:
	rig = GnomeRig.new()
	add_child_autofree(rig)

func test_each_lobby_hat_has_a_distinct_profile_and_matching_team_color() -> void:
	var crown: MeshInstance3D = rig.skeleton.get_node("Gnome_Hat")
	var profiles: Array[AABB] = []
	assert_eq(GnomeRig.HAT_STYLES.size(), PerkPicker.HAT_OPTIONS.size())
	for option in PerkPicker.HAT_OPTIONS:
		rig.set_hat_color(option["id"])
		var expected: Color = option["color"]
		var actual := rig.hat_badge_material.albedo_color
		assert_lt(absf(angle_difference(expected.h * TAU, actual.h * TAU)), 0.4)
		var bounds := crown.mesh.get_aabb()
		assert_false(profiles.has(bounds))
		profiles.append(bounds)

func test_repeated_outfit_changes_keep_the_same_actor_and_hand_socket() -> void:
	var other := GnomeRig.new()
	add_child_autofree(other)
	var skeleton := rig.skeleton
	var socket := rig.right_hand
	var first_hat: Mesh = skeleton.get_node("Gnome_Hat").mesh
	rig.set_held_visual(&"net")
	rig.setup(3)
	assert_ne(skeleton.get_node("Gnome_Hat").mesh, first_hat)
	assert_eq(other.skeleton.get_node("Gnome_Hat").mesh, first_hat)
	rig.setup(GnomeRig.HAT_STYLES.size())
	assert_eq(skeleton.get_node("Gnome_Hat").mesh, first_hat)
	assert_eq(rig.skeleton, skeleton)
	assert_eq(rig.right_hand, socket)
	assert_true(rig.held_visuals[&"net"].is_visible_in_tree())

func test_all_pickups_use_the_palm_and_only_the_selected_prop_is_visible() -> void:
	var socket := rig.right_hand
	assert_eq(socket.get_parent().bone_name, "hand_r")
	assert_gt(socket.position.y, 0.06)
	for kind: StringName in [&"mushroom", &"relic", &"smoke", &"brew", &"catalyst", &"net", &"whistle", &""]:
		rig.set_held_visual(kind)
		var shown: Array[StringName] = []
		for key in rig.held_visuals:
			if rig.held_visuals[key].is_visible_in_tree():
				shown.append(key)
		assert_eq(shown.size(), 0 if kind == &"" else 1)
		if kind != &"":
			assert_true(shown.has(kind))
			assert_eq(rig.held_visuals[kind].get_parent(), socket)

func test_the_net_stays_in_a_closed_hand_through_a_crouch() -> void:
	var finger := rig.skeleton.find_bone("index_02_r")
	var closed := rig.skeleton.get_bone_pose_rotation(finger)
	rig.set_held_visual(&"net")
	rig.set_crouched(true)
	for tick in 32:
		rig.animate(1.0 / 60.0, 0.0, &"crouch", 0.0)
	assert_lt(closed.angle_to(rig.skeleton.get_bone_pose_rotation(finger)), 0.01)
	assert_true(rig.held_visuals[&"net"].is_visible_in_tree())

func test_shared_run_signal_chooses_gait_from_speed() -> void:
	for sample in [[0.8, &"Walk"], [3.8, &"Jog_Fwd"], [6.1, &"Sprint"]]:
		rig.animate(1.0 / 60.0, sample[0], &"run", 0.0)
		assert_eq(rig.current_anim_name, sample[1])
	rig.set_crouched(true)
	rig.animate(1.0 / 60.0, 2.5, &"run", 0.0)
	assert_eq(rig.current_anim_name, &"Crouch_Fwd")

func test_carry_and_escape_override_stale_movement_and_crouch() -> void:
	rig.set_crouched(true)
	for action: StringName in [&"carried", &"wriggle"]:
		rig.animate(1.0 / 60.0, 3.8, action, 0.0)
		assert_false(rig.hat_badge_ring.is_visible_in_tree())
		assert_eq(rig.current_anim_name, &"Sitting_Idle")
	rig.animate(1.0 / 60.0, 0.0, &"caged", 0.0)
	assert_true(rig.hat_badge_ring.is_visible_in_tree())
	rig.animate(1.0 / 60.0, 0.0, &"channel", 0.0)
	assert_eq(rig.current_anim_name, &"Interact")
	rig.animate(1.0 / 60.0, 0.0, &"cheer", 0.0)
	assert_eq(rig.current_anim_name, &"Dance")

func test_an_airborne_gnome_lands_and_teleports_without_a_second_jump() -> void:
	rig.position.y += 0.08
	rig.animate(1.0 / 60.0, 3.8, &"run", 0.0)
	assert_eq(rig.current_anim_name, &"Jump")
	rig.position.y -= 0.08
	for tick in 6:
		rig.animate(1.0 / 60.0, 0.0, &"idle", 0.0)
	assert_eq(rig.current_anim_name, &"Idle")
	rig.position.y = -3.5
	rig.animate(1.0 / 60.0, 0.0, &"idle", 0.0)
	assert_eq(rig.current_anim_name, &"Idle")

func test_spirit_hides_the_entire_physical_rig_and_preserves_aura_timing() -> void:
	rig.set_held_visual(&"relic")
	rig.set_spirit_mode(true)
	rig.set_aura(Color.CYAN, 0.3)
	rig.animate(1.0 / 60.0, 5.6, &"run", 0.0)
	assert_true(rig.spirit_root.is_visible_in_tree())
	assert_false(rig.hat_badge_ring.is_visible_in_tree())
	assert_false(rig.held_visuals[&"relic"].is_visible_in_tree())
	assert_true(rig.aura_ring.is_visible_in_tree())
	rig._process(0.35)
	assert_false(rig.aura_shell.is_visible_in_tree())
	rig.set_spirit_mode(false)
	assert_true(rig.physical_root.is_visible_in_tree())

func test_walking_up_a_ramp_and_settling_does_not_leave_the_jump_pose_active() -> void:
	var ramp := _slab(-0.06)
	ramp.rotation.z = atan(2.0 / 3.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for tick in 10:
		rig.position += Vector3(0.06, 0.04, 0.0)
		await get_tree().physics_frame
		rig.animate(1.0 / 60.0, 3.8, &"run", 0.0)
	assert_eq(rig.current_anim_name, &"Jog_Fwd")
	rig.position.y += 0.2
	await get_tree().physics_frame
	await get_tree().physics_frame
	rig.animate(1.0 / 60.0, 3.8, &"run", 0.0)
	assert_eq(rig.current_anim_name, &"Jump")
	for tick in 6:
		rig.animate(1.0 / 60.0, 0.0, &"idle", 0.0)
	assert_eq(rig.current_anim_name, &"Idle")

func test_crouching_keeps_all_five_crowns_inside_the_crouched_silhouette() -> void:
	rig.set_crouched(true)
	for tick in 36:
		rig.animate(1.0 / 60.0, 2.5, &"crouch", 0.0)
	for option in PerkPicker.HAT_OPTIONS:
		rig.set_hat_color(option["id"])
		assert_between(_cap_height(), 0.35, Player.GNOME_CROUCH_HEIGHT)

func test_a_standing_gnome_bends_its_knees_under_a_table_without_shrinking() -> void:
	_slab(BazaarLayout.CRAWL_CLEARANCE + 0.06)
	var foot := rig.skeleton.find_bone("foot_l")
	var start := rig.skeleton.global_transform * rig.skeleton.get_bone_global_pose(foot).origin
	await get_tree().physics_frame
	await get_tree().physics_frame
	for tick in 24:
		rig.animate(1.0 / 60.0, 0.0, &"idle", 0.0)
	var planted := rig.skeleton.global_transform * rig.skeleton.get_bone_global_pose(foot).origin
	assert_lt(_cap_height(), BazaarLayout.CRAWL_CLEARANCE)
	assert_almost_eq(start.y, planted.y, 0.012)
	assert_almost_eq(rig.model_root.scale.y, GnomeRig.MODEL_SCALE.y, 0.001)
	assert_false(rig.crouched_state)

func test_a_sneaking_boot_stays_planted_as_the_body_moves_past_it() -> void:
	var toe := rig.skeleton.find_bone("ball_l")
	var rest := rig.skeleton.get_bone_global_rest(toe)
	var sole := rest.affine_inverse() * Vector3(rest.origin.x, 0.0, rest.origin.z + 0.04)
	var previous := Vector3.ZERO
	var contacts := 0
	var steady := 0
	for tick in 100:
		rig.position.z -= 2.5 / 60.0
		rig.animate(1.0 / 60.0, 2.5, &"crouch", 0.0)
		var point := rig.skeleton.global_transform * (rig.skeleton.get_bone_global_pose(toe) * sole)
		if tick >= 12 and maxf(absf(point.y), absf(previous.y)) < 0.012:
			contacts += 1
			if point.distance_to(previous) < 0.008:
				steady += 1
		previous = point
	assert_gt(contacts, 20)
	assert_gt(float(steady), contacts * 0.8)

func test_rescue_reaches_with_both_hands_and_escape_raises_a_fist() -> void:
	var skeleton := rig.skeleton
	var left := skeleton.find_bone("hand_l")
	var right := skeleton.find_bone("hand_r")
	var chest := skeleton.find_bone("spine_03")
	for tick in 27:
		rig.animate(1.0 / 60.0, 0.0, &"channel", 0.0)
	var front := skeleton.get_bone_global_pose(chest).origin.z
	assert_gt(skeleton.get_bone_global_pose(left).origin.z, front + 0.25)
	assert_gt(skeleton.get_bone_global_pose(right).origin.z, front + 0.25)
	for tick in 27:
		rig.animate(1.0 / 60.0, 0.0, &"cheer", 0.0)
	var shoulder := skeleton.find_bone("upperarm_l")
	assert_gt(skeleton.get_bone_global_pose(left).origin.y, skeleton.get_bone_global_pose(shoulder).origin.y)

func test_cuffs_overlap_the_start_of_both_bare_forearms() -> void:
	for joint in [&"lowerarm_l", &"lowerarm_r"]:
		var bind := rig.skeleton.get_bone_global_rest(rig.skeleton.find_bone(joint)).affine_inverse()
		var sleeve_end := -INF
		var arm_start := INF
		for part in ["Male_Peasant_Arms", "Elf_Male_Body"]:
			var skin: MeshInstance3D = rig.skeleton.get_node(part)
			var arrays := skin.mesh.surface_get_arrays(0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			for index in points.size():
				if skin.skin.get_bind_name(bones[index * 4]) != joint:
					continue
				var distance := (bind * points[index]).y
				if part == "Male_Peasant_Arms":
					sleeve_end = maxf(sleeve_end, distance)
				else:
					arm_start = minf(arm_start, distance)
		assert_gt(sleeve_end, arm_start)

func _slab(height: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position.y = height
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0, 0.12, 3.0)
	collision.shape = shape
	body.add_child(collision)
	add_child_autofree(body)
	return body

func _cap_height() -> float:
	var trim: MeshInstance3D = rig.skeleton.get_node("Gnome_HatTrim")
	var head := rig.skeleton.find_bone("Head")
	var pose := rig.skeleton.global_transform * rig.skeleton.get_bone_global_pose(head)
	var surface := trim.mesh.surface_get_arrays(0)
	var bind := pose * trim.skin.get_bind_pose(surface[Mesh.ARRAY_BONES][0])
	var height := 0.0
	for point: Vector3 in surface[Mesh.ARRAY_VERTEX]:
		height = maxf(height, (bind * point).y)
	return height
