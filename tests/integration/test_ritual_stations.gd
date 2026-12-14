extends GutTest

const STATION := preload("res://scenes/shrine/scene.tscn")
const PLAYER := preload("res://scenes/player/scene.tscn")
const WOOD := CharacterInventory.InventoryItem.WOOD

var arena: Node3D
var player: CharacterBody3D
var original_state: GameState.State

func before_each() -> void:
	original_state = GameState.game_state
	GameState.reset(GameState.State.HIDING)
	GameState.participant_peer_ids = [1, -2]
	arena = Node3D.new()
	add_child_autofree(arena)
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(12, 1, 12)
	floor_shape.shape = slab
	floor_body.add_child(floor_shape)
	floor_body.position.y = -0.5
	arena.add_child(floor_body)
	player = _actor(1, 1.6)

func after_each() -> void:
	Input.action_release("interact")
	for action in RitualStation.ARROWS:
		Input.action_release(action)
	GameState.reset(original_state)

func _actor(peer_id: int, depth: float) -> CharacterBody3D:
	var actor: CharacterBody3D = PLAYER.instantiate()
	actor._on_before_spawn({"peer_id": peer_id, "position": Vector3(0, 0.02, depth), "is_bot": peer_id < 0})
	arena.add_child(actor)
	actor.set_physics_process(false)
	return actor

func _station(kind: RitualArtwork.Kind) -> RitualStation:
	var station: RitualArtwork = STATION.instantiate()
	station.kind = kind
	arena.add_child(station)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return station.get_node("Receiver")

func test_match_activates_one_objective_of_each_kind_and_removes_unused_obstacles() -> void:
	var world: Node3D = load("res://scenes/world/scene.tscn").instantiate()
	var candidates := world.get_node("Shrines")
	candidates.owner = null
	world.remove_child(candidates)
	arena.add_child(candidates)
	world.free()
	var roster := WorldShrineUtils.new(arena)
	arena.add_child(roster)
	roster.register_shrines()
	roster.choose_active_shrines()
	var chosen: Array[int] = []
	for station: RitualStation in roster.shrine_nodes:
		assert_eq(station.is_active, roster.active_paths.has(station.get_path()))
		assert_eq(station.is_active, station.artwork.visible)
		assert_eq(station.is_active, station.artwork.get_node("Base").collision_layer != 0)
		if station.is_active:
			chosen.append(station.kind)
	chosen.sort()
	assert_eq(chosen, RitualArtwork.Kind.values())
	assert_eq(candidates.get_node("Library").kind, RitualArtwork.Kind.GRIMOIRE)
	assert_eq(candidates.get_node("Laboratory").kind, RitualArtwork.Kind.CAULDRON)
	roster.cleanup()

func test_a_second_offering_cannot_skip_a_game_and_bots_play_every_step() -> void:
	var helper := _actor(-2, -1.6)
	player.inventory.add_item(WOOD, 12)
	helper.inventory.add_item(WOOD, 3)
	for kind in RitualArtwork.Kind.values():
		var station := await _station(kind)
		watch_signals(station)
		station.interact(true, {})
		GameState._physics_process(0.35)
		station.interact(true, {})
		station.interact(true, {"ritual": true, "work": 60000})
		assert_eq(station.current_amount, 3)
		assert_eq(station.step, 0)
		for attempt in 30:
			GameState._physics_process(0.31)
			var before := station.step
			station.interact_for_player(helper, true)
			assert_lte(station.step, before + 1)
			if station.is_filled:
				break
		assert_true(station.is_filled, station.task_name)
		station.interact_for_player(helper, true)
		assert_eq(station.current_amount, station.required_amount)
		assert_signal_emit_count(station, "filled", 1)
		station.artwork.queue_free()
	assert_eq(helper.inventory.items[WOOD], 3)
	assert_eq(player.inventory.items[WOOD], 3)

func test_three_page_turns_may_be_shared_but_must_be_grounded_and_in_reach() -> void:
	var helper := _actor(-2, -1.6)
	var station := await _station(RitualArtwork.Kind.GRIMOIRE)
	helper.inventory.add_item(WOOD, 3)
	station.interact_for_player(helper, true)
	assert_same(station.artwork.participant, helper)
	var turn := {"arrow": station.runes[0], "step": 0}
	player.position.y = 0.6
	station.interact(true, turn)
	player.position = Vector3(0, 0, 5)
	station.interact(true, turn)
	player.position.z = 1.6
	player.is_stunned = true
	station.interact(true, turn)
	assert_eq(station.step, 0)
	player.is_stunned = false
	station.interact(true, turn)
	assert_same(station.artwork.participant, player)
	assert_true(station.recalling)
	GameState._physics_process(0.31)
	station.interact(true, turn)
	assert_eq(station.step, 1, "An old move cannot erase a teammate's work")
	station.interact_for_player(helper, true)
	assert_eq(station.page, 1)
	assert_false(station.recalling)
	GameState._physics_process(0.31)
	station.interact(true, {"arrow": station.runes[2], "step": 2})
	assert_eq(station.step, 3)
	GameState._physics_process(1.81)
	assert_false(station.recalling, "The spell is shown again after an interruption")
	station.interact(true, {"arrow": (station.runes[3] + 1) % 4, "step": 3})
	assert_eq(station.step, 2, "Only the unfinished page resets")
	assert_eq(station.page, 1)
	assert_eq(player.inventory.items[WOOD], 0)

func test_orrery_checks_server_phase_and_rejects_an_unlit_or_inactive_station() -> void:
	var station := await _station(RitualArtwork.Kind.ORRERY)
	var calibration := {"arrow": 3, "step": 0, "alignment": 0.23, "work": 3}
	station.interact(true, calibration)
	player.inventory.add_item(WOOD, 3)
	player.is_hunter = true
	station.interact(true, {})
	player.is_hunter = false
	station.set_active(false)
	station.interact(true, {})
	assert_eq(station.current_amount, 0)
	assert_eq(player.inventory.items[WOOD], 3)
	station.set_active(true)
	station.interact(true, {})
	assert_eq(station.current_amount, 3)
	GameState._physics_process(1.6)
	station.interact(true, calibration)
	assert_eq(station.step, 0, "Sending a perfect alignment at the far end of the dial must fail")
	GameState._physics_process(1.067)
	station.interact(true, calibration)
	assert_eq(station.step, 1)
	assert_false(station.is_filled)
	GameState._physics_process(1.6)
	assert_eq(station.next_move(), &"ui_right")
	station.interact(true, {"arrow": 3, "step": 1})
	assert_eq(station.step, 1, "Correct timing alone cannot lock the wrong side")

func test_real_input_traces_both_directions_instead_of_holding_a_key() -> void:
	var station := await _station(RitualArtwork.Kind.CAULDRON)
	player.inventory.add_item(WOOD, 3)
	player.set_physics_process(true)
	await get_tree().create_timer(0.15).timeout
	assert_eq(player.closest_item, station)
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	assert_eq(station.current_amount, 3)
	Input.action_press("ui_down")
	await get_tree().create_timer(1.6).timeout
	Input.action_release("ui_down")
	assert_eq(station.step, 0)
	assert_null(player.task_focus)
	for action in [&"ui_up", &"ui_right", &"ui_down", &"ui_left", &"ui_down", &"ui_right", &"ui_up", &"ui_left"]:
		assert_eq(station.next_move(), action)
		Input.action_press(action)
		await get_tree().create_timer(0.16).timeout
		Input.action_release(action)
		await get_tree().physics_frame
	assert_true(station.is_filled)
	assert_eq(player.inventory.items[WOOD], 0)
	assert_null(player.closest_item)

func test_dragging_across_the_compass_hits_each_mark_only_once() -> void:
	var station := await _station(RitualArtwork.Kind.CAULDRON)
	player.inventory.add_item(WOOD, 3)
	player.set_physics_process(true)
	await get_tree().create_timer(0.15).timeout
	station.interact(true, {})
	await get_tree().create_timer(0.35).timeout
	player.set_physics_process(false)
	var camera: Camera3D = player.camera
	var meter: Node3D = station.artwork.get_node("Meter")
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = true
	button.position = camera.unproject_position(meter.global_position)
	Input.parse_input_event(button)
	await get_tree().create_timer(0.2).timeout
	assert_eq(station.artwork.trace_arrow(button.position), -1)
	var directions := [Vector3.UP, Vector3.RIGHT, Vector3.DOWN, Vector3.LEFT]
	for arrow in RitualStation.STIR:
		var point := camera.unproject_position(meter.global_position + camera.global_basis * directions[arrow] * 0.53)
		assert_eq(station.artwork.trace_arrow(point), arrow)
		assert_eq(station.artwork.trace_arrow(point), -1)
	button.pressed = false
	Input.parse_input_event(button)
	assert_eq(station.artwork.trace_arrow(button.position), -1)

func test_free_hand_drives_the_ladle_and_wheel_from_opposite_sides() -> void:
	var skeleton := player.model.get_node("Skeleton3D") as Skeleton3D
	var grip := skeleton.find_bone("handslot.r")
	player.inventory.add_item(WOOD, 6)
	player.set_physics_process(true)
	for kind: RitualArtwork.Kind in [RitualArtwork.Kind.CAULDRON, RitualArtwork.Kind.ORRERY]:
		var station := await _station(kind)
		var art := station.artwork
		var stirring := kind == RitualArtwork.Kind.CAULDRON
		player.position = Vector3(1.43 if stirring else -2.13, 0.02, 0)
		await get_tree().physics_frame
		station.interact(true, {})
		await get_tree().create_timer(0.39).timeout
		var path := AABB(art.hand_target, Vector3.ZERO)
		var error := 0.0
		var span := art._ladle.basis.y.length() if stirring else 0.0
		var stretch := 0.0
		for frame in 72:
			if stirring and frame % 18 == 0:
				station.interact(true, {"arrow": station.step, "step": station.step})
			await skeleton.skeleton_updated
			var hand := skeleton.to_global(skeleton.get_bone_global_pose(grip).origin)
			var handle := art._ladle.to_global(Vector3.DOWN * 0.123) if stirring else art._wheel.to_global(Vector3(0.273, 0.173, 0))
			if stirring:
				stretch = maxf(stretch, absf(art._ladle.basis.y.length() - span))
			error = maxf(error, hand.distance_to(handle))
			path = path.expand(hand)
			await get_tree().physics_frame
		assert_lt(error, 0.025, station.task_name)
		assert_gt(path.size.z if stirring else path.size.y, 0.22, station.task_name)
		if stirring:
			assert_gt(path.size.x, 0.29)
			assert_lt(stretch, 0.001)
		assert_gt(player.model.global_basis.z.dot(-player.position.normalized()), 0.99)
		arena.remove_child(art)
		await get_tree().physics_frame
		assert_null(player.task_focus)
		art.free()

func test_only_a_complete_spell_lifts_the_page_and_reveals_its_seal() -> void:
	var station := await _station(RitualArtwork.Kind.GRIMOIRE)
	var art := station.artwork
	var skeleton := player.model.get_node("Skeleton3D") as Skeleton3D
	player.inventory.add_item(WOOD, 3)
	player.set_physics_process(true)
	station.interact(true, {})
	await get_tree().create_timer(0.4).timeout
	await skeleton.skeleton_updated
	var palm := skeleton.get_bone_global_pose(skeleton.find_bone("handslot.r")).origin
	var finger := skeleton.get_bone_global_pose(skeleton.find_bone("hand.r")).basis * Vector3(0, 0.125, -0.052)
	var corner := art._book.to_global(Vector3(0.47, 0.145, 0.46))
	assert_lt(skeleton.to_global(palm + finger).distance_to(corner), 0.025)
	assert_false(art._page.visible)
	for index in RitualStation.PAGES:
		for glyph in index + 2:
			assert_eq(station.page, index)
			station.interact(true, {"arrow": station.runes[station.step], "step": station.step})
			if glyph < index + 1:
				await get_tree().create_timer(0.18).timeout
		assert_eq(station.page, index + 1)
		await get_tree().create_timer(0.335).timeout
		assert_true(art._page.visible)
		assert_true(art._sigils[index + 1].is_visible_in_tree())
	await get_tree().create_timer(0.49).timeout
	assert_false(art._page.visible)
	assert_true(art._sigils.back().is_visible_in_tree())
	assert_true(station.is_filled)
