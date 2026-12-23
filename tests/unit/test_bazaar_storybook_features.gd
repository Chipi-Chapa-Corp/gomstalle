extends GutTest

const PlayerScene := preload("res://scenes/player/scene.tscn")
const WorldScene := preload("res://scenes/world/scene.tscn")

func test_clay_statues_shatter_sync_and_reset() -> void:
	var statues := ClayStatues.new()
	add_child_autofree(statues)
	assert_eq(statues.get_state().size(), ClayStatues.SPOTS.size())
	var target_pos: Vector3 = ClayStatues.SPOTS[0]["pos"]
	var facing := Vector3.FORWARD
	var found := statues.find_intact_near(target_pos + Vector3(0.0, 0.0, 1.2), facing, 2.4)
	assert_eq(found, 0)
	var behind := statues.find_intact_near(target_pos + Vector3(0.0, 0.0, -1.2), facing, 2.4)
	assert_eq(behind, -1)
	var origin := statues.shatter(0)
	assert_eq(origin, target_pos)
	assert_false(statues.get_state()[0])
	assert_eq(statues.find_intact_near(target_pos + Vector3(0.0, 0.0, 1.2), facing, 2.4), -1)

	var mirror := ClayStatues.new()
	add_child_autofree(mirror)
	mirror.apply_state(statues.get_state())
	assert_false(mirror.get_state()[0])
	assert_true(mirror.get_state()[1])
	statues.reset()
	assert_true(statues.get_state()[0])

func test_gnome_rig_freezes_into_glazed_statue_and_restores() -> void:
	var rig := GnomeRig.new()
	add_child_autofree(rig)
	rig.setup(2)
	var meshes := rig.model_root.find_children("*", "MeshInstance3D", true, false)
	assert_false(meshes.is_empty())
	var first_mesh := meshes[0] as MeshInstance3D
	var original_override := first_mesh.material_override
	rig.set_frozen_statue(true)
	assert_eq(first_mesh.material_override, ClayStatues.glaze_material())
	assert_not_null(rig.folk_gnome)
	assert_almost_eq(float(rig.folk_gnome.clay), 1.0, 0.001)
	assert_false(rig.hat_badge_ring.visible)
	var anim_pos := rig.anim_player.current_animation_position
	rig.animate(0.25, 4.0, &"freeze", 1.0)
	assert_eq(rig.anim_player.current_animation_position, anim_pos)
	rig.set_frozen_statue(false)
	assert_eq(first_mesh.material_override, original_override)
	assert_almost_eq(float(rig.folk_gnome.clay), 0.0, 0.001)
	assert_true(rig.hat_badge_ring.visible)

func test_bazaar_map_mounts_garlands_sun_door_and_clay_statues() -> void:
	var town := BazaarMap.new()
	add_child_autofree(town)
	assert_not_null(town.clay_statues)
	assert_not_null(town.storybook_dressing)
	assert_not_null(town.storybook_dressing.sunlamp)
	assert_eq(town.storybook_dressing.stalls_root.get_child_count(), StorybookDressing.STALL_SPOTS.size())
	assert_gt(town.storybook_dressing.wildwood_root.get_child_count(), 0)
	assert_gt(town.storybook_dressing.flora_root.get_child_count(), 0)
	assert_not_null(town.get_node_or_null("FestoonGarlands/GarlandBulbs"))
	var gatehouse := town.get_node_or_null("EastBattlementsAndBurrow/EscapeBurrow/SunDoorGatehouse") as Node3D
	assert_not_null(gatehouse)
	town.update_garland_fill(0.67)
	assert_almost_eq(float(town._garland_bulbs.get_shader_parameter(&"fill")), 0.67, 0.001)
	assert_almost_eq(float(town.storybook_dressing.sunlamp._fill), 0.67, 0.001)
	town.set_burrow_open(true)
	town._process(2.0)
	assert_almost_eq(town._burrow_open_progress, 1.0, 0.01)
	assert_gt(gatehouse._wheel.position.x, 2.0)
	town.trigger_sunbreak(BazaarLayout.BURROW_POS)
	assert_gt(town._sunbreak.get_child_count(), 0)
	town.set_dawn_progress(1.0, true)
	assert_almost_eq(town._dawn_progress, 1.0, 0.001)
	assert_almost_eq(float((BazaarMap._materials["sky"] as ShaderMaterial).get_shader_parameter(&"daylight")), 1.0, 0.001)

func test_sentinel_owl_and_braided_vine_snare_mount_cleanly() -> void:
	var npcs := SideNpcsController.new()
	add_child_autofree(npcs)
	assert_not_null(npcs._owl_sentinel)
	assert_eq(npcs._owl_sentinel.name, "SentinelOwlModel")
	var interactables := InteractablesController.new()
	add_child_autofree(interactables)
	interactables.plant_vine_snare(1, Vector3(0.0, 0.0, 20.0), Vector3.FORWARD)
	var snare_node := interactables._snares[0]["node"] as Node3D
	assert_not_null(snare_node.get_node_or_null("BraidedVine"))

func test_frozen_gnome_nerves_drain_and_knight_shatters_clay_statue() -> void:
	var original_solo := GameState.solo_practice_mode
	var original_state := GameState.game_state
	var original_phase := GameState.match_phase
	GameState.solo_practice_mode = true
	GameState.game_state = GameState.State.STARTED
	GameState.match_phase = GameState.MatchPhase.RITUAL

	var world := Node3D.new()
	world.set_script(load("res://scenes/world/script.gd"))
	add_child_autofree(world)
	await get_tree().physics_frame

	var statue_spot: Vector3 = ClayStatues.SPOTS[0]["pos"]
	var knight := PlayerScene.instantiate() as CharacterBody3D
	knight._on_before_spawn({"peer_id": 201, "is_bot": true, "is_hunter": true, "position": statue_spot + Vector3(0.0, 0.0, 1.4)})
	knight.name = "201"
	world.player_container.add_child(knight)
	knight.body_yaw = 0.0
	knight.camera_yaw = 0.0

	var gnome := PlayerScene.instantiate() as CharacterBody3D
	gnome._on_before_spawn({"peer_id": 202, "is_bot": true, "is_hunter": false, "position": statue_spot + Vector3(3.0, 0.0, 0.0)})
	gnome.name = "202"
	world.player_container.add_child(gnome)
	gnome.set_frozen_statue(true)
	assert_true(gnome.is_frozen)

	world._handle_knight_attack(knight, {"position": knight.global_position})
	assert_false(world.bazaar_map.clay_statues.get_state()[0])
	assert_gt(knight.stun_remaining, 0.5)

	world._step_frozen_gnomes(5.0, [knight, gnome])
	assert_lt(gnome.freeze_nerves, 0.5)
	assert_true(gnome.is_frozen)
	world._step_frozen_gnomes(5.0, [knight, gnome])
	assert_false(gnome.is_frozen)
	assert_gt(gnome.freeze_cooldown, 0.0)

	var gnome2 := PlayerScene.instantiate() as CharacterBody3D
	gnome2._on_before_spawn({"peer_id": 203, "is_bot": true, "is_hunter": false, "position": BazaarLayout.PEN_POS})
	gnome2.name = "203"
	world.player_container.add_child(gnome2)

	gnome.set_actor_state(&"caged")
	gnome.teleport_to(BazaarLayout.PEN_POS)
	gnome.is_lockpicking = true
	gnome2.set_actor_state(&"caged")
	gnome2.teleport_to(BazaarLayout.PEN_POS + Vector3(0.6, 0.0, 0.0))
	gnome2.is_lockpicking = false
	knight.teleport_to(BazaarLayout.PEN_POS + Vector3(2.0, 0.0, 0.0))
	world._step_bag_and_pen_rescues(12.0, [knight, gnome, gnome2])
	assert_eq(world._pen_self_lockpick_progress, 0.0)
	knight.teleport_to(Vector3(20.0, 0.0, 20.0))
	world._step_bag_and_pen_rescues(7.5, [knight, gnome, gnome2])
	assert_almost_eq(world._pen_self_lockpick_progress, 0.5, 0.05)
	world._step_bag_and_pen_rescues(8.0, [knight, gnome, gnome2])
	assert_eq(gnome.actor_state, &"free")
	assert_eq(gnome2.actor_state, &"caged")

	gnome.set_actor_state(&"carried")
	knight.teleport_to(BazaarLayout.KNIGHT_SPAWNS[0])
	knight.set_carrying_victim(202, 0.2)
	knight.body_yaw = 0.0
	gnome2.set_actor_state(&"free")
	gnome2.teleport_to(knight.global_position + Vector3(0.0, 0.0, -1.5))
	gnome2.is_interacting = true
	world._step_bag_and_pen_rescues(0.4, [knight, gnome, gnome2])
	var before_rescue := float(world._bag_rescue_progress.get(202, 0.0))
	assert_gt(before_rescue, 0.0)
	world._handle_knight_attack(knight, {"position": knight.global_position})
	assert_lt(float(world._bag_rescue_progress.get(202, 0.0)), before_rescue)
	assert_gt(gnome2.stun_remaining, 0.0)
	assert_eq(knight.carried_victim_id, 202)

	var neutral_scaling := GameState.outnumbered_knight_scaling(4, 2)
	assert_almost_eq(float(neutral_scaling["speed_mult"]), 1.0, 0.001)
	assert_almost_eq(float(neutral_scaling["carry_slow_mult"]), 1.0, 0.001)
	assert_almost_eq(float(neutral_scaling["power_cd_mult"]), 1.0, 0.001)
	var solo_scaling := GameState.outnumbered_knight_scaling(4, 1)
	assert_gt(float(solo_scaling["speed_mult"]), 1.05)
	assert_lt(float(solo_scaling["carry_slow_mult"]), 0.4)
	assert_lt(float(solo_scaling["power_cd_mult"]), 0.9)

	assert_eq(GameState.required_escapes(1), 1)
	assert_eq(GameState.required_escapes(2), 1)
	assert_eq(GameState.required_escapes(3), 2)
	assert_eq(GameState.required_escapes(4), 2)
	assert_eq(GameState.required_escapes(5), 3)

	GameState.solo_practice_mode = original_solo
	GameState.game_state = original_state
	GameState.match_phase = original_phase
