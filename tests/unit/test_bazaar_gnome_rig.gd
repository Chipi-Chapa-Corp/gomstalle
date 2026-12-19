extends GutTest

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
	for tick in 15:
		rig.position += Vector3(0.06, 0.04, 0.0)
		rig.animate(1.0 / 60.0, 3.8, &"run", 0.0)
	assert_eq(rig.current_anim_name, &"Jog_Fwd")
	rig.position.y += 0.08
	rig.animate(1.0 / 60.0, 3.8, &"run", 0.0)
	assert_eq(rig.current_anim_name, &"Jump")
	for tick in 6:
		rig.animate(1.0 / 60.0, 0.0, &"idle", 0.0)
	assert_eq(rig.current_anim_name, &"Idle")

func test_crouching_keeps_all_five_crowns_below_the_crawl_opening() -> void:
	rig.set_crouched(true)
	for tick in 36:
		rig.animate(1.0 / 60.0, 2.5, &"crouch", 0.0)
	var trim: MeshInstance3D = rig.skeleton.get_node("Gnome_HatTrim")
	var head := rig.skeleton.find_bone("Head")
	var pose := rig.skeleton.global_transform * rig.skeleton.get_bone_global_pose(head)
	for option in PerkPicker.HAT_OPTIONS:
		rig.set_hat_color(option["id"])
		var surface := trim.mesh.surface_get_arrays(0)
		var bind := pose * trim.skin.get_bind_pose(surface[Mesh.ARRAY_BONES][0])
		var height := 0.0
		for point: Vector3 in surface[Mesh.ARRAY_VERTEX]:
			height = maxf(height, (bind * point).y)
		assert_between(height, 0.35, BazaarLayout.GNOME_CROUCH_HEIGHT)
