extends Node

const EmberSource := preload("res://scenes/pile/script.gd")

var _host: bool
var _client_peer_id: int = 0
var _client_stages: Dictionary[String, Dictionary] = {}
var _checks: Array[String] = []
var _failed: bool = false
var _placement_sequence: int = 0
var _movement_origin := Vector3.ZERO
var _party_size := 4
var _traffic: Array[int] = []
var _full_lobby := false
var _departure := ""
var _ready_path := ""

func _ready() -> void:
	name = "NetworkRoundScenario"
	_host = OS.get_environment("GOMSTALLE_E2E_ROLE") == "HOST"
	_full_lobby = OS.get_environment("GOMSTALLE_E2E_FULL_LOBBY") == "1"
	_ready_path = OS.get_environment("GOMSTALLE_E2E_READY")
	if not OS.get_environment("GOMSTALLE_E2E_PARTY_SIZE").is_empty():
		_party_size = int(OS.get_environment("GOMSTALLE_E2E_PARTY_SIZE"))
	_run.call_deferred()

func _run() -> void:
	Settings.preferred_role = 1
	Settings.player_name = "Lantern Knight" if _host else "Little Bones"
	if _full_lobby:
		Settings.player_name = OS.get_environment("GOMSTALLE_E2E_ROLE")
	Settings.outfit_index = 2 if _host else 5
	GameState.solo_session = false
	GameState.target_player_count = _party_size if _host else 4
	if _full_lobby:
		if get_tree().current_scene == null:
			get_tree().change_scene_to_file(GameState.main_scene)
			await get_tree().scene_changed
		if _host:
			get_tree().current_scene._host(false, false)
			_run_host()
		else:
			get_tree().current_scene._join_address("127.0.0.1")
			_run_full_client()
		return
	NetworkManager.use_local_backend()
	if _host:
		GameState.create_and_join_lobby(_on_lobby_created)
	else:
		GameState.join_lobby(1, _on_lobby_created)

func _on_lobby_created(success: bool) -> void:
	if not success:
		_fail("The real ENet lobby could not connect.")
		return
	if not _host:
		await get_tree().create_timer(0.5).timeout
	GameState.enter_lobby()
	if _host:
		_run_host()
	else:
		_run_client()

func _world_ready() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.get("round_utils") != null and scene.round_utils.initialized

func _world() -> Node3D:
	return get_tree().current_scene as Node3D

func _player(peer_id: int) -> CharacterBody3D:
	return _world().player_container.get_node(str(peer_id)) as CharacterBody3D

func _local_player() -> CharacterBody3D:
	return _player(multiplayer.get_unique_id())

func _run_host() -> void:
	if not await _wait(_world_ready, "host world and bot navigation"):
		return
	if not _require(_lineup_is_spaced(), "Lobby actors occupy separate slots."):
		return
	var ready_file := FileAccess.open(_ready_path, FileAccess.WRITE)
	ready_file.store_string("hosting")
	ready_file.close()
	print("NETWORK_HOST_READY")
	if not await _wait(func(): return not multiplayer.get_authenticating_peers().is_empty(), "pending ENet connection"):
		return
	if not _require(_world().round_utils.start_selected_round() == ERR_BUSY, "A still-loading player blocks the start."):
		return
	if _full_lobby:
		_run_full_host()
		return
	if not await _wait(func(): return NetworkManager.get_connected_peer_ids().size() == 2, "two real ENet peers"):
		return
	for peer_id in NetworkManager.get_connected_peer_ids():
		if peer_id != multiplayer.get_unique_id():
			_client_peer_id = peer_id
	if not await _wait(func(): return _client_stages.has("world_ready"), "client world contents"):
		return
	if not _require(_world().player_container.get_child_count() == _party_size, "%d participants include two humans and %d bots." % [_party_size, _party_size - 2]):
		return
	if not await _wait(func(): return _player(_client_peer_id).label.text == "Little Bones", "client name on host actor"):
		return
	if not _require(_player(_client_peer_id).looks.outfit_index == 5, "The host displays the client's name and outfit."):
		return
	var client_world := _client_stages["world_ready"]
	if not _require(client_world["wood_piles"] == _world().get_node("Generated").get_child_count()
		and client_world["shrines"] == 3, "Late client received the same generated fuel and active shrines."):
		return
	_pause_bots()
	if not _require(_world().round_utils.start_selected_round() == OK and _local_player().is_hunter, "The host starts as the selected knight."):
		return
	if not _require(is_zero_approx(_local_player().camera.h_offset) and is_zero_approx(_local_player().camera.v_offset), "Kickoff restores the player camera."):
		return
	if not await _wait(func(): return _client_stages.has("hiding"), "remote hiding grace"):
		return
	var connection := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).host
	await get_tree().create_timer(0.35).timeout
	connection.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
	for sample in 5:
		var before := Time.get_ticks_usec()
		await get_tree().create_timer(0.5).timeout
		var elapsed := Time.get_ticks_usec() - before
		_traffic.append(roundi(connection.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA) * 1000000.0 / elapsed))
	print("NETWORK_BYTES_PER_SECOND ", _traffic)
	_set_crouching.rpc_id(_client_peer_id, true)
	if not await _wait(func(): return _player(_client_peer_id).is_crouching, "replicated crouch"):
		return
	_set_crouching.rpc_id(_client_peer_id, false)
	if not await _wait(func(): return not _player(_client_peer_id).is_crouching, "replicated standing stance"):
		return
	_checks.append("The host sees the client crouch and stand.")
	_movement_origin = _player(_client_peer_id).global_position
	_move_client.rpc_id(_client_peer_id)
	if not await _wait(func(): return _client_stages.has("movement"), "remote input movement"):
		return
	var client_end: Vector3 = _client_stages.movement.end
	await _wait(func(): return _player(_client_peer_id).global_position.distance_to(client_end) < 0.1, "remote endpoint convergence", 2.0, false)
	if not _require(client_end.distance_to(_movement_origin) > 1.5 and _player(_client_peer_id).global_position.distance_to(client_end) < 0.1, "The host sees the client's actual movement and endpoint."):
		return
	if not _require(not GameState.can_player_act(multiplayer.get_unique_id()), "Knight cannot move during hiding grace."):
		return
	GameState.advance_round(GameState.remaining_seconds)
	if not await _wait(func(): return _client_stages.has("hunt"), "remote hunt transition"):
		return
	var client := _player(_client_peer_id)
	if not await _wait(func(): return client.is_stunned and client.stun_effect.modulate.a > 0.1, "stun effect on the remote actor"):
		return
	if not await _wait(func(): return _client_stages.has("recovered") and not client.is_stunned, "client recovery"):
		return
	_checks.append("A client stun plays and clears on both peers.")
	var door: Door
	for candidate in get_tree().get_nodes_in_group("interactible"):
		if candidate is Door:
			door = candidate
			break
	if not await _interact_client(door, "door"):
		return
	if not await _wait(func(): return not is_zero_approx(door.open_target_degrees), "authoritative door opens"):
		return
	_checks.append("Door interaction crosses ENet from real client input.")
	for amount in [1, 2]:
		var source: EmberSource
		for candidate in _world().get_node("Generated").get_children():
			var receiver := candidate.get_node("Receiver") as EmberSource
			if receiver.current_amount == amount:
				source = receiver
				break
		if not await _interact_client(source, "draw_%d" % amount):
			return
	if not await _wait(func(): return client.inventory.items[CharacterInventory.InventoryItem.WOOD] == 3, "three authoritative embers"):
		return
	var shrine := get_node(_world().shrine_utils.active_paths[0]) as Interactable
	if not await _interact_client(shrine, "offering"):
		return
	if not await _wait(func(): return shrine.current_amount == 3 and client.inventory.items[CharacterInventory.InventoryItem.WOOD] == 0, "offering consumes embers once"):
		return
	_checks.append("Remote fuel and shrine offering agree on both peers.")
	if not _place_hunter_for_capture():
		return
	Input.action_press("skill_1")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("skill_1")
	if not await _wait(func(): return _client_stages.has("chilled") and client.hunter_power.status == HunterPower.Kind.FROST, "Icefall reaches the remote player"):
		return
	Input.action_press("attack")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("attack")
	if not await _wait(func(): return GameState.captured_peer_ids.has(_client_peer_id) and _client_stages.has("captured"), "host sword capture replicates"):
		return
	for player in _world().player_container.get_children():
		if player.is_bot:
			GameState.record_capture(player.peer_id)
	if not await _wait(func(): return _client_stages.has("first_results"), "knight victory results"):
		return
	_checks.append("Captured skeletons cannot escape and knight victory is shared.")
	GameState.restart_round()
	if not await _wait(func(): return _world_ready() and GameState.game_state == GameState.State.LOBBY and _client_stages.has("rematch_lobby"), "fresh rematch lobby"):
		return
	_pause_bots()
	if not _require(not GameState.portal_active and GameState.captured_peer_ids.is_empty(), "Rematch clears portal and captured roster."):
		return
	if not _require(_world().round_utils.start_selected_round() == OK, "The same host starts a fresh rematch."):
		return
	if not await _wait(func(): return _client_stages.has("second_hiding"), "second round role setup"):
		return
	GameState.advance_round(GameState.remaining_seconds)
	var helper: CharacterBody3D
	for player in _world().player_container.get_children():
		if player.is_bot:
			helper = player
			break
	for shrine_path in _world().shrine_utils.active_paths:
		var active_shrine := get_node(shrine_path) as Interactable
		helper.global_position = _interaction_position(helper, active_shrine)
		helper.inventory.add_item(CharacterInventory.InventoryItem.WOOD, 3)
		active_shrine.interact_for_player(helper, true)
		for attempt in 60:
			if active_shrine.is_filled:
				break
			await get_tree().create_timer(0.15).timeout
			active_shrine.interact_for_player(helper, true)
		if not _require(active_shrine.is_filled, "The host filled " + str(shrine_path)):
			return
		await get_tree().create_timer(0.4).timeout
	if not await _wait(func(): return GameState.portal_active and not GameState.portal_cinematic_active and _client_stages.has("portal"), "all shrines reveal the portal"):
		return
	if not await _place_client(GameState.portal_position + Vector3.UP * 0.2):
		return
	if not await _wait(func(): return GameState.escaped_peer_ids.has(_client_peer_id) and _client_stages.has("escaped"), "remote skeleton escapes through portal"):
		return
	for player in _world().player_container.get_children():
		if player.is_bot:
			GameState.record_capture(player.peer_id)
	if not await _wait(func(): return _client_stages.has("second_results"), "skeleton victory results"):
		return
	_checks.append("A fresh round opens its portal and a remote escape wins.")
	GameState.quit(multiplayer)
	await get_tree().create_timer(0.3).timeout
	_checks.append("Host departure closes the real connection.")
	_finish(true)

func _run_client() -> void:
	if not await _wait(_world_ready, "client world readiness"):
		return
	if not await _wait(func(): return _world().player_container.get_child_count() == _party_size, "complete participant roster on the remote client"):
		return
	if not await _wait(func(): return _player(1).label.text == "Lantern Knight" and NetworkManager.get_player_name(multiplayer.get_unique_id()) == "Little Bones", "host name on client actor"):
		return
	if not _require(_player(1).looks.outfit_index == 2 and GameState.target_player_count == _party_size, "The client receives the host's name, outfit and party size."):
		return
	if not _require(GameState.start_game(multiplayer.get_unique_id()) == ERR_UNAUTHORIZED, "A client cannot start the round."):
		return
	_report_stage("world_ready", {"wood_piles": _world().get_node("Generated").get_child_count(), "shrines": _world().shrine_utils.active_paths.size()})
	if not await _wait(func(): return GameState.game_state == GameState.State.HIDING, "hiding state"):
		return
	if not _require(not _local_player().is_hunter and GameState.can_player_act(multiplayer.get_unique_id()), "Client receives skeleton role before hunting."):
		return
	_report_stage("hiding")
	if not await _wait(func(): return GameState.game_state == GameState.State.STARTED, "hunt state"):
		return
	_report_stage("hunt")
	var player := _local_player()
	player.request_stun(0.8)
	if not await _wait(func(): return player.is_stunned and player.stun_effect.modulate.a > 0.1, "local stun effect"):
		return
	if not await _wait(func(): return not player.is_stunned and is_zero_approx(player.stun_effect.modulate.a), "local recovery"):
		return
	_report_stage("recovered")
	if not await _wait(func(): return player.hunter_power.status == HunterPower.Kind.FROST and player.hunter_power.speed_scale < 0.5, "remote Icefall slow"):
		return
	_report_stage("chilled")
	if not await _wait(func(): return GameState.captured_peer_ids.has(multiplayer.get_unique_id()) and _local_player().is_dead, "local capture state"):
		return
	_report_stage("captured")
	if not await _wait(func(): return GameState.game_state == GameState.State.RESULTS and GameState.winner == 0, "knight result"):
		return
	_report_stage("first_results")
	if not await _wait(func(): return _world_ready() and GameState.game_state == GameState.State.LOBBY, "rematch lobby"):
		return
	_report_stage("rematch_lobby")
	if not await _wait(func(): return GameState.game_state == GameState.State.HIDING, "second hiding state"):
		return
	_report_stage("second_hiding")
	if not await _wait(func(): return GameState.portal_active and not GameState.portal_cinematic_active, "remote portal reveal"):
		return
	_report_stage("portal")
	if not await _wait(func(): return GameState.escaped_peer_ids.has(multiplayer.get_unique_id()), "local escape state"):
		return
	if not _require(not GameState.can_player_act(multiplayer.get_unique_id()), "Escaped players leave active play."):
		return
	_report_stage("escaped")
	if not await _wait(func(): return GameState.game_state == GameState.State.RESULTS and GameState.winner == 1, "skeleton result"):
		return
	_report_stage("second_results")
	if not await _wait(func(): return GameState.game_state == GameState.State.IDLE, "host departure returns client to menu"):
		return
	_checks.append("Host departure returns the client to the menu.")
	_finish(true)

func _lineup_is_spaced() -> bool:
	var players: Array[Node] = _world().player_container.get_children()
	for index in players.size():
		for other in index:
			if players[index].global_position.distance_to(players[other].global_position) < 1.8:
				return false
	return players.size() == _party_size

func _roster_ready(humans: int) -> bool:
	if not _world_ready() or NetworkManager.connected_players_metadata.size() != humans:
		return false
	var actors: Node = _world().player_container
	if not _lineup_is_spaced():
		return false
	for peer in NetworkManager.connected_players_metadata:
		var actor := actors.get_node_or_null(str(peer.peer_id)) as CharacterBody3D
		if not actor or actor.is_bot or actor.label.text != peer.name:
			return false
	for index in _party_size - humans:
		if not actors.has_node(str(-2 - index)):
			return false
	return true

func _everyone_at(stage: String, humans: int) -> bool:
	if multiplayer.get_peers().size() != humans - 1 or GameState.game_state == GameState.State.LOBBY and not _roster_ready(humans):
		return false
	for peer_id in multiplayer.get_peers():
		if not _client_stages.has(stage + str(peer_id)):
			return false
	return true

func _run_full_host() -> void:
	if not await _wait(func(): return _everyone_at("full", _party_size), "full human lobby"):
		return
	for cycle in 2:
		var visitor := multiplayer.get_peers()[0]
		_depart.rpc_id(visitor, "rejoin")
		if not await _wait(func(): return _roster_ready(_party_size - 1), "bot replacing a lobby departure"):
			return
		if not await _wait(func(): return _everyone_at("full", _party_size), "returning player replacing the bot"):
			return
		if not _require(not multiplayer.get_peers().has(visitor), "Lobby rejoin %d replaces the bot without a ghost actor." % (cycle + 1)):
			return
	_pause_bots()
	Settings.preferred_role = 0
	if not _require(_world().round_utils.start_selected_round() == OK and not _local_player().is_hunter, "The host's skeleton preference assigns another human as knight."):
		return
	if not await _wait(func(): return _everyone_at("hiding", _party_size), "one agreed knight"):
		return
	_depart.rpc_id(GameState.hunter_peer_id, "forfeit")
	if not await _wait(func(): return GameState.winner == 1 and _everyone_at("forfeit", _party_size - 1), "knight departure and skeleton victory"):
		return
	_checks.append("The departing knight concedes on every peer.")
	GameState.restart_round()
	GameState.restart_round()
	if not await _wait(func(): return _everyone_at("refilled", _party_size - 1), "single rematch with one replacement bot"):
		return
	_pause_bots()
	Settings.preferred_role = 1
	if not _require(_world().round_utils.start_selected_round() == OK and _local_player().is_hunter, "The rematch honors a new host role."):
		return
	GameState.advance_round(GameState.remaining_seconds)
	if not await _wait(func(): return _everyone_at("hunt", _party_size - 1), "hunt after a rematch"):
		return
	var departing_peer := multiplayer.get_peers()[0]
	_depart.rpc_id(departing_peer, "late")
	if not await _wait(func(): return GameState.captured_peer_ids == [departing_peer] and FileAccess.file_exists(_ready_path + ".denied"), "hider departure and late-join refusal"):
		return
	GameState.advance_round(GameState.remaining_seconds)
	if not await _wait(func(): return GameState.winner == 0 and _everyone_at("timeout", _party_size - 2), "timeout after a hider leaves"):
		return
	_checks.append("Hider departure resolves once, late joins stay out, and timeout agrees on every peer.")
	GameState.quit(multiplayer)
	await get_tree().scene_changed
	_finish(true)

func _run_full_client() -> void:
	if not await _wait(func(): return _roster_ready(_party_size), "every human actor and name"):
		return
	_report_stage("full")
	if not await _wait(func(): return _departure == "rejoin" or GameState.game_state == GameState.State.HIDING, "lobby departure or start"):
		return
	if _departure == "rejoin":
		_departure = ""
		GameState.quit(multiplayer)
		await get_tree().scene_changed
		_run()
		return
	if not _require(_player(GameState.hunter_peer_id).is_hunter and not _player(1).is_hunter, "The knight is a remote human."):
		return
	_report_stage("hiding")
	if not await _wait(func(): return _departure == "forfeit" or GameState.winner == 1, "knight leaves"):
		return
	if _departure == "forfeit":
		GameState.quit(multiplayer)
		await get_tree().scene_changed
		_finish(true)
		return
	_report_stage("forfeit")
	if not await _wait(func(): return GameState.game_state == GameState.State.LOBBY and _roster_ready(_party_size - 1), "rematch with one bot"):
		return
	_report_stage("refilled")
	if not await _wait(func(): return GameState.game_state == GameState.State.STARTED and _player(1).is_hunter, "new host knight"):
		return
	_report_stage("hunt")
	if not await _wait(func(): return _departure == "late" or GameState.winner == 0, "hider leaves"):
		return
	if _departure == "late":
		GameState.quit(multiplayer)
		await get_tree().scene_changed
		for attempt in 3:
			NetworkManager.join_lobby(1)
			var error = await NetworkManager.lobby_joined
			if not _require(error != null and NetworkManager.current_lobby_id() == 0 and multiplayer.multiplayer_peer is OfflineMultiplayerPeer, "Late join %d leaves the client offline." % (attempt + 1)):
				return
			await get_tree().process_frame
		FileAccess.open(_ready_path + ".denied", FileAccess.WRITE).close()
	else:
		if not _require(GameState.captured_peer_ids.size() == 1 and GameState.game_state == GameState.State.RESULTS, "Timeout follows a single hider departure."):
			return
		_report_stage("timeout")
		if not await _wait(func(): return GameState.game_state == GameState.State.IDLE, "clean disconnect"):
			return
	_finish(true)

@rpc("authority", "call_remote", "reliable")
func _depart(reason: String) -> void:
	_departure = reason

func _pause_bots() -> void:
	for player in _world().player_container.get_children():
		if player.is_bot:
			player.set_physics_process(false)

func _interact_client(target: Interactable, stage: String) -> bool:
	var position := _interaction_position(_player(_client_peer_id), target)
	if _failed or not await _place_client(position):
		return false
	_exercise_interaction.rpc_id(_client_peer_id, target.get_path(), stage)
	return await _wait(func(): return _client_stages.has(stage), "client interaction " + stage)

func _interaction_position(player: CharacterBody3D, target: Interactable) -> Vector3:
	var original_position := player.global_position
	var navigation: CastleNavigation = _world().round_utils.navigation
	var candidates: Array[Vector3] = []
	for identifier in navigation.graph.get_point_ids():
		var position := navigation.graph.get_point_position(identifier)
		if Vector2(position.x - target.global_position.x, position.z - target.global_position.z).length() < 2.0 \
			and absf(position.y - target.global_position.y) < 2.0:
			candidates.append(position + Vector3.UP * 0.15)
	candidates.sort_custom(func(first: Vector3, second: Vector3): return first.distance_squared_to(target.global_position) < second.distance_squared_to(target.global_position))
	var diagnostics: Array[Dictionary] = []
	for candidate in candidates:
		player.global_position = candidate
		player.interactions._update_target()
		diagnostics.append({"position": candidate, "can_interact": target.can_player_interact(player, true), "closest": str(player.closest_item)})
		if player.closest_item == target and target.can_player_interact(player, true):
			player.global_position = original_position
			return candidate
	player.global_position = original_position
	_fail("No reachable input position for %s; actor=%s dead=%s stunned=%s held=%s active=%s candidates=%s" % [target.get_path(), player.peer_id, player.is_dead, player.is_stunned, player.item, GameState.can_player_act(player.peer_id), JSON.stringify(diagnostics)])
	return original_position

func _place_client(position: Vector3) -> bool:
	_placement_sequence += 1
	var stage := "placed_%d" % _placement_sequence
	_place_local.rpc_id(_client_peer_id, position, stage)
	return await _wait(func(): return _client_stages.has(stage) and _player(_client_peer_id).global_position.distance_to(position) < 0.6, stage)

func _place_hunter_for_capture() -> bool:
	var hunter := _local_player()
	var target := _player(_client_peer_id)
	var hitbox := hunter.attack_hitbox.get_child(0) as CollisionShape3D
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = hitbox.shape
	query.collision_mask = hunter.attack_hitbox.collision_mask
	for index in 8:
		var angle := float(index) * TAU / 8.0
		var position := target.global_position + Vector3(cos(angle), 0.0, sin(angle)) * 1.5
		var navigation: CastleNavigation = _world().round_utils.navigation
		hunter.global_position = navigation.graph.get_point_position(navigation.graph.get_closest_point(position)) + Vector3.UP * 0.1
		var direction := target.global_position - hunter.global_position
		hunter.model.rotation.y = atan2(direction.x, direction.z)
		if not hunter.can_reach_attack(target):
			continue
		query.transform = hitbox.global_transform
		for hit in hunter.space.intersect_shape(query):
			if hit.collider == target:
				return true
	return _require(false, "A legal sword capture fixture exists.")

@rpc("authority", "call_remote", "reliable")
func _place_local(position: Vector3, stage: String) -> void:
	_local_player().global_position = position
	_local_player().velocity = Vector3.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame
	_report_stage(stage)

@rpc("authority", "call_remote", "reliable")
func _set_crouching(pressed: bool) -> void:
	if pressed:
		Input.action_press("crouch")
	else:
		Input.action_release("crouch")

@rpc("authority", "call_remote", "reliable")
func _move_client() -> void:
	Input.action_press("move_backward")
	await get_tree().create_timer(0.8).timeout
	Input.action_release("move_backward")
	await get_tree().create_timer(0.3).timeout
	_report_stage("movement", {"end": _local_player().global_position})

@rpc("authority", "call_remote", "reliable")
func _exercise_interaction(target_path: NodePath, stage: String) -> void:
	await get_tree().create_timer(0.6).timeout
	var target := get_node(target_path)
	_local_player().interactions._update_target()
	if not _require(_local_player().closest_item == target, "Real input selects " + stage):
		return
	Input.action_press("interact")
	if target is EmberSource:
		if not await _wait(func(): return target.current_amount == 0, "held siphon"):
			return
	else:
		await get_tree().physics_frame
		await get_tree().physics_frame
	Input.action_release("interact")
	await get_tree().create_timer(0.25).timeout
	_report_stage(stage)

func _report_stage(stage: String, data: Dictionary = {}) -> void:
	_checks.append(stage)
	print("NETWORK_STAGE client ", stage)
	_receive_stage.rpc_id(1, stage, data)

@rpc("any_peer", "call_remote", "reliable")
func _receive_stage(stage: String, data: Dictionary) -> void:
	if not _host or multiplayer.get_remote_sender_id() == multiplayer.get_unique_id():
		return
	var key := stage + str(multiplayer.get_remote_sender_id()) if _full_lobby else stage
	_client_stages[key] = data

func _wait(condition: Callable, description: String, timeout: float = 25.0, fail_on_timeout: bool = true) -> bool:
	var deadline := Time.get_ticks_msec() + int(timeout * 1000.0)
	while not condition.call():
		if _failed:
			return false
		if Time.get_ticks_msec() >= deadline:
			if fail_on_timeout:
				_fail("Timed out waiting for " + description)
			return false
		await get_tree().process_frame
	return true

func _require(condition: bool, description: String) -> bool:
	if condition:
		_checks.append(description)
	else:
		_fail(description)
	return condition

func _fail(description: String) -> void:
	if _failed:
		return
	_failed = true
	push_error("NETWORK_FLOW " + description)
	_finish(false)

func _finish(passed: bool) -> void:
	Input.action_release("move_backward")
	Input.action_release("interact")
	Input.action_release("attack")
	var result := {"passed": passed, "checks": _checks, "player_count": _party_size, "game_started": _checks.size() > 2,
		"host_bytes_per_second": _traffic,
		"door_opened": _client_stages.has("door") if _host else _checks.has("door")}
	var result_file := FileAccess.open(OS.get_environment("GOMSTALLE_E2E_RESULT"), FileAccess.WRITE)
	result_file.store_string(JSON.stringify(result))
	result_file.close()
	print("PASS network round" if passed else "FAIL network round")
	await get_tree().process_frame
	await CastleAudio.shutdown()
	get_tree().quit(0 if passed else 1)
