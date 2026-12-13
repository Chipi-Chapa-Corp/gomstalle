extends Node

class SeededGenerator extends "res://globals/Generator.gd":
	var generation_usec := 0

	func _build_spawn_list(_spawn_seed: int) -> Array[Dictionary]:
		var start := Time.get_ticks_usec()
		var layout := super._build_spawn_list(int(OS.get_environment("GOMSTALLE_BOT_SEED")))
		generation_usec = Time.get_ticks_usec() - start
		assert(_navigation._reachable_points().size() == _navigation.graph.get_point_count(), "Generated obstacles disconnected a route.")
		return layout

class MeasuredBot extends CastleBotController:
	var elapsed_usec := 0
	var ticks := 0
	var longest_stall := 0
	var stationary_seconds := 0
	var anchor := Vector3.INF

	func handle(delta: float) -> void:
		var start := Time.get_ticks_usec()
		super.handle(delta)
		elapsed_usec += Time.get_ticks_usec() - start
		ticks += 1

	func _choose_hunter_destination(world: Node3D, navigation: CastleNavigation) -> void:
		super._choose_hunter_destination(world, navigation)
		assert(_target_peer_id == 0 or character.can_see_hider(_target), "A hidden player became the current chase target.")

	func sample_position() -> void:
		if _horizontal_distance(character.global_position, anchor) >= 2.5:
			anchor = character.global_position
			stationary_seconds = 0
		else:
			stationary_seconds += 1
			longest_stall = maxi(longest_stall, stationary_seconds)

var _deadline: int
var _start_msec: int
var _next_sample := 0
var _layout: int
var _first_capture := -1
var _portal_opened := -1
var _lowest_height := INF
var _started: bool = false
var _role := OS.get_environment("GOMSTALLE_BOT_ROLE")
var _seed := OS.get_environment("GOMSTALLE_BOT_SEED")
var _trace := OS.has_environment("GOMSTALLE_BOT_TRACE")

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	await get_tree().process_frame
	if not _seed.is_empty():
		Generator.set_script(SeededGenerator)
		seed(int(_seed))
	Settings.preferred_role = 0 if _role == "HIDER" else 1
	Settings.outfit_index = int(OS.get_environment("GOMSTALLE_BOT_OUTFIT"))
	GameState.solo_session = false
	GameState.target_player_count = int(OS.get_environment("GOMSTALLE_BOT_PLAYERS")) if OS.has_environment("GOMSTALLE_BOT_PLAYERS") else 4
	GameState.create_and_join_lobby(_on_lobby_created)
	_deadline = Time.get_ticks_msec() + 240000

func _on_lobby_created(success: bool) -> void:
	if not success:
		push_error("Bot round could not host.")
		await CastleAudio.shutdown()
		get_tree().quit(1)
		return
	GameState.enter_lobby()
	await get_tree().scene_changed
	var world: Node3D = get_tree().current_scene
	if OS.get_environment("GOMSTALLE_BOT_SHRINE_MODE") == "upper":
		var shrines: Array = world.shrine_utils.shrine_nodes.duplicate()
		shrines.sort_custom(func(first: Node3D, second: Node3D): return first.global_position.y > second.global_position.y)
		var chosen: Array[NodePath] = []
		for index in 3:
			chosen.append(shrines[index].get_path())
		world.shrine_utils.configure_active_shrines(chosen)
	while not world.round_utils.initialized:
		await get_tree().process_frame
	_layout = hash([Generator._spawn_list, world.shrine_utils.active_paths])
	for player in world.player_container.get_children():
		if _role == "ALL" or player.is_bot:
			player.bot_controller = MeasuredBot.new(player)
	if _trace:
		print("BOT_LAYOUT ", world.shrine_utils.active_paths, " ", Generator._spawn_list)
	if world.round_utils.start_selected_round() != OK:
		push_error("Bot round could not start.")
		_finish(1)
		return
	_start_msec = GameState.simulation_msec
	_started = true

func _process(_delta: float) -> void:
	if not _started:
		return
	var elapsed := GameState.simulation_msec - _start_msec
	if GameState.portal_active and _portal_opened == -1:
		_portal_opened = elapsed
	if not GameState.captured_peer_ids.is_empty() and _first_capture == -1:
		_first_capture = elapsed
	if elapsed >= _next_sample:
		_next_sample += 1000
		for player in get_tree().get_nodes_in_group("players"):
			if player.bot_controller and GameState.can_player_act(player.peer_id) and not GameState.portal_cinematic_active:
				player.bot_controller.sample_position()
				_lowest_height = minf(_lowest_height, player.global_position.y)
		if _trace:
			_report()
	if GameState.game_state == GameState.State.RESULTS:
		var usec := 0
		var ticks := 0
		var stall := 0
		for player in get_tree().get_nodes_in_group("players"):
			if player.bot_controller:
				var bot: MeasuredBot = player.bot_controller
				usec += bot.elapsed_usec
				ticks += bot.ticks
				stall = maxi(stall, bot.longest_stall)
		print("BOT_RESULT ", JSON.stringify({
			"seed": _seed, "layout": _layout, "hunter": _hunter_index(),
			"generation_usec": 0 if _seed.is_empty() else (Generator as SeededGenerator).generation_usec,
			"role": _role, "players": GameState.target_player_count,
			"duration_ms": elapsed, "first_capture_ms": _first_capture, "portal_ms": _portal_opened,
			"shrines": GameState.shrines_completed, "captured": GameState.captured_peer_ids.size(),
			"escaped": GameState.escaped_peer_ids.size(), "timeout": GameState.remaining_seconds <= 0.0,
			"max_stall_s": stall, "min_height": _lowest_height, "bot_ticks": ticks, "bot_usec": usec,
		}))
		var complete := GameState.winner == 1 and GameState.shrines_completed == 3 and not GameState.escaped_peer_ids.is_empty()
		if _role == "HIDER":
			complete = GameState.captured_peer_ids.has(1)
		elif _role == "ALL":
			var resolved := GameState.captured_peer_ids.size() + GameState.escaped_peer_ids.size()
			complete = GameState.winner == int(not GameState.escaped_peer_ids.is_empty()) \
				and (GameState.escaped_peer_ids.is_empty() or GameState.shrines_completed == GameState.shrines_total) \
				and (GameState.remaining_seconds <= 0.0 or resolved == GameState.target_player_count - 1)
		complete = complete and _lowest_height > GameState.player_spawn_center.y - 2.0
		print("PASS bot round" if complete else "FAIL bot round")
		_finish(0 if complete else 1)
	elif Time.get_ticks_msec() > _deadline:
		push_error("Bot round timed out.")
		_finish(1)

func _finish(exit_code: int) -> void:
	_started = false
	GameState.quit(multiplayer)
	await get_tree().scene_changed
	await get_tree().process_frame
	await CastleAudio.shutdown()
	get_tree().quit(exit_code)

func _hunter_index() -> int:
	for actor: CharacterBody3D in get_tree().get_nodes_in_group("players"):
		if actor.is_hunter:
			return actor.looks.outfit_index
	return -1

func _report() -> void:
	var players: Array[Dictionary] = []
	for player in get_tree().get_nodes_in_group("players"):
		var collisions: Array[String] = []
		for index in player.get_slide_collision_count():
			collisions.append(str(player.get_slide_collision(index).get_collider().get_path()))
		var details := {"peer": player.peer_id, "position": str(player.global_position), "wood": player.inventory.items[CharacterInventory.InventoryItem.WOOD], "dead": player.is_dead, "collisions": collisions}
		if player.bot_controller:
			details["destination"] = str(player.bot_controller._destination)
			details["target"] = player.bot_controller._target_peer_id
			details["fleeing"] = player.bot_controller._fleeing
			details["stall"] = player.bot_controller.stationary_seconds
			var bot: MeasuredBot = player.bot_controller
			if bot._path_index < bot._path.size():
				details["next"] = str(bot._path[bot._path_index])
			var nearby_doors: Array[Dictionary] = []
			for door in get_tree().get_nodes_in_group("interactible"):
				if door is Door and door.global_position.distance_to(player.global_position) < 4.0:
					nearby_doors.append({"path": str(door.get_path()), "opened": door.open_target_degrees, "accepted": door.can_player_interact(player, true)})
			details["doors"] = nearby_doors
		players.append(details)
	print("BOT_ROUND ", JSON.stringify({"state": GameState.game_state, "remaining": GameState.remaining_seconds,
		"shrines": GameState.shrines_completed, "escaped": GameState.escaped_peer_ids, "players": players}))
