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
