extends GutTest

const PlayerScene = preload("res://scenes/player/scene.tscn")
const ChairScene = preload("res://scenes/chair/scene.tscn")
const DoorScene = preload("res://scenes/door/scene.tscn")

var _created_nodes: Array[Node] = []
var _original_metadata: Array[Dictionary] = []

func before_each() -> void:
	_original_metadata = NetworkManager.connected_players_metadata.duplicate(true)
	NetworkManager.connected_players_metadata.clear()
	Generator.reset()

func after_each() -> void:
	for node in _created_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_created_nodes.clear()
	NetworkManager.connected_players_metadata.clear()
	for metadata in _original_metadata:
		NetworkManager.connected_players_metadata.append(metadata)
	Generator.reset()

func test_network_manager_connected_peers_cleanup_on_disconnect() -> void:
	NetworkManager.connected_players_metadata.append({"peer_id": 10, "name": "Moss", "outfit": 0})
	NetworkManager.connected_players_metadata.append({"peer_id": 20, "name": "Pip", "outfit": 1})
	NetworkManager._on_peer_disconnected(10)
	assert_eq(NetworkManager.get_connected_peer_ids(), [20], "Disconnected peer should be removed while the remaining peer stays tracked")

func test_local_backend_lobby_joinable_and_leave_cleanup() -> void:
	var backend := LocalBackend.new()
	add_child(backend)
	_created_nodes.append(backend)
	OS.set_environment("GOMSTALLE_LOCAL_PORT", "25123")

	backend.create_lobby()
	assert_eq(backend.current_lobby_id, LocalBackend.DEVELOPMENT_LOBBY_ID, "Host should set development lobby id")
	assert_false(backend._peer.refuse_new_connections, "New lobby should accept connections")

	backend.set_lobby_joinable(false)
	assert_true(backend._peer.refuse_new_connections, "Started match should refuse new connections")

	backend.leave_lobby()
	assert_eq(backend.current_lobby_id, 0, "Leaving lobby should clear lobby id")
	assert_null(backend._peer, "Leaving lobby should close and clear peer")

func test_player_inventory_has_deterministic_name_and_server_authority() -> void:
	var player := PlayerScene.instantiate()
	player.peer_id = 42
	player.set_multiplayer_authority(42)
	add_child(player)
	_created_nodes.append(player)

	assert_eq(player.inventory.name, "CharacterInventory", "Inventory node must have deterministic name")
	assert_eq(player.inventory.get_multiplayer_authority(), MultiplayerPeer.TARGET_PEER_SERVER, "Inventory must be server-authoritative")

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

func test_chair_prevents_double_pickup_and_unauthorized_drop() -> void:
	var chair_root := ChairScene.instantiate()
	add_child(chair_root)
	_created_nodes.append(chair_root)
	var chair := chair_root.get_node("RigidBody3D")

	var first_hider := PlayerScene.instantiate()
	first_hider.peer_id = 10
	add_child(first_hider)
	_created_nodes.append(first_hider)

	var second_hider := PlayerScene.instantiate()
	second_hider.peer_id = 20
	add_child(second_hider)
	_created_nodes.append(second_hider)

	assert_true(chair._can_interact(true, {"peer_id": 10}), "Unheld chair should allow pickup")
	chair._holder_peer_id = 10
	assert_false(chair._can_interact(true, {"peer_id": 20}), "Held chair must reject second player pickup")
	assert_false(chair._can_interact(false, {"peer_id": 20}), "Non-holder must not be able to drop held chair")
	assert_true(chair._can_interact(false, {"peer_id": 10}), "Holder must be allowed to drop held chair")

func test_chair_breaks_for_server_run_bot_hunter() -> void:
	var chair_root := ChairScene.instantiate()
	add_child(chair_root)
	_created_nodes.append(chair_root)
	var chair := chair_root.get_node("RigidBody3D")

	var bot_hunter := PlayerScene.instantiate()
	bot_hunter.peer_id = -2
	add_child(bot_hunter)
	_created_nodes.append(bot_hunter)
	var previous_hunter := GameState.hunter_peer_id
	GameState.hunter_peer_id = -2

	chair._request_attack()
	GameState.hunter_peer_id = previous_hunter
	assert_true(chair._is_destroyed, "A bot knight run by the host must be able to break a chair")

func test_door_does_not_broadcast_redundant_interaction_rpc() -> void:
	var door_root := DoorScene.instantiate()
	add_child(door_root)
	_created_nodes.append(door_root)
	var door := door_root.get_node("Receiver")

	assert_false(door._should_broadcast_interaction(), "Door relies on MultiplayerSynchronizer and must skip redundant broadcast RPC")
