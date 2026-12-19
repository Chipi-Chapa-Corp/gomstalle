extends GutTest

const PlayerScene = preload("res://scenes/player/scene.tscn")

var _created_nodes: Array[Node] = []
var _original_metadata: Array[Dictionary] = []

func before_each() -> void:
	_original_metadata = NetworkManager.connected_players_metadata.duplicate(true)
	NetworkManager.connected_players_metadata.clear()

func after_each() -> void:
	for node in _created_nodes:
		if is_instance_valid(node):
			node.free()
	_created_nodes.clear()
	NetworkManager.connected_players_metadata.clear()
	for metadata in _original_metadata:
		NetworkManager.connected_players_metadata.append(metadata)

func test_network_manager_ready_world_peers_cleanup_on_disconnect() -> void:
	NetworkManager._ready_world_peers = [10, 20]
	assert_true(NetworkManager.is_peer_world_ready(10), "Peer 10 should be tracked as ready")
	NetworkManager._on_peer_disconnected(10)
	assert_false(NetworkManager.is_peer_world_ready(10), "Disconnected peer should be removed from ready list")
	assert_eq(NetworkManager.get_ready_world_peers(), [20], "Remaining ready peer should stay tracked")
	NetworkManager._ready_world_peers.clear()

func test_local_backend_lobby_joinable_and_leave_cleanup() -> void:
	var backend := LocalBackend.new()
	add_child(backend)
	_created_nodes.append(backend)
	var port_key := "GOMSTALLE_LOCAL_PORT"
	var loopback_key := "GOMSTALLE_LOCAL_LOOPBACK"
	var original_environment := {}
	for key: String in [port_key, loopback_key]:
		if OS.has_environment(key):
			original_environment[key] = OS.get_environment(key)
	OS.set_environment(port_key, str(randi_range(20000, 29999)))
	OS.set_environment(loopback_key, "1")
	backend.create_lobby()
	for key: String in [port_key, loopback_key]:
		if original_environment.has(key):
			OS.set_environment(key, original_environment[key])
		else:
			OS.unset_environment(key)
	assert_not_null(backend._peer, "Local backend should open on loopback")
	if backend._peer == null:
		return
	assert_eq(backend.current_lobby_id, LocalBackend.DEVELOPMENT_LOBBY_ID, "Host should set development lobby id")
	assert_false(backend._peer.refuse_new_connections, "New lobby should accept connections")

	backend.set_lobby_joinable(false)
	assert_true(backend._peer.refuse_new_connections, "Started match should refuse new connections")

	backend.leave_lobby()
	assert_eq(backend.current_lobby_id, 0, "Leaving lobby should clear lobby id")
	assert_eq(backend._pending_join_lobby_id, 0, "Leaving lobby should clear pending join id")
	assert_null(backend._peer, "Leaving lobby should close and clear peer")

func test_player_before_spawn_assigns_authority_for_human_and_bot() -> void:
	var human_player := PlayerScene.instantiate()
	human_player._on_before_spawn({"peer_id": 42, "is_bot": false, "is_hunter": false, "position": Vector3(2.0, 0.0, 3.0)})
	add_child(human_player)
	_created_nodes.append(human_player)

	assert_eq(human_player.peer_id, 42, "Human player must retain assigned peer_id")
	assert_eq(human_player.get_multiplayer_authority(), 42, "Human player authority must match its peer_id")
	assert_false(human_player.is_bot, "Human player must not be flagged as bot")

	var bot_player := PlayerScene.instantiate()
	bot_player._on_before_spawn({"peer_id": 9001, "is_bot": true, "is_hunter": true, "position": Vector3(-2.0, 0.0, 1.0)})
	add_child(bot_player)
	_created_nodes.append(bot_player)

	assert_true(bot_player.is_bot, "Bot player must be flagged as bot")
	assert_true(bot_player.is_hunter, "Bot knight must keep hunter flag")
	assert_eq(bot_player.get_multiplayer_authority(), 1, "Bot authority must remain on server peer 1")

func test_player_remote_interpolation_converges_and_snaps_on_teleport() -> void:
	var player := PlayerScene.instantiate()
	player.peer_id = 99
	player.set_multiplayer_authority(99)
	add_child(player)
	_created_nodes.append(player)

	player.position = Vector3.ZERO
	player._remote_target_position = Vector3(1.0, 0.0, 0.0)
	player._process(0.1)
	assert_true(player.position.x > 0.5 and player.position.x < 1.0, "Remote player should smoothly interpolate short moves")

	player._remote_target_position = Vector3(10.0, 0.0, 0.0)
	player._process(0.016)
	assert_eq(player.position, Vector3(10.0, 0.0, 0.0), "Remote player should snap on large teleports")
