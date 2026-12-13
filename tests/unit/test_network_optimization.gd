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
	OS.set_environment("GOMSTALLE_LOCAL_PORT", "25123")

	backend.create_lobby()
	assert_eq(backend.current_lobby_id, LocalBackend.DEVELOPMENT_LOBBY_ID, "Host should set development lobby id")
	assert_false(backend._peer.refuse_new_connections, "New lobby should accept connections")

	backend.set_lobby_joinable(false)
	assert_true(backend._peer.refuse_new_connections, "Started match should refuse new connections")

	backend.leave_lobby()
	assert_eq(backend.current_lobby_id, 0, "Leaving lobby should clear lobby id")
	assert_eq(backend._pending_join_lobby_id, 0, "Leaving lobby should clear pending join id")
	assert_null(backend._peer, "Leaving lobby should close and clear peer")

func test_generator_deterministic_seed_and_pile_override_tracking() -> void:
	var grid_map := GridMap.new()
	add_child(grid_map)
	_created_nodes.append(grid_map)
	var floor_cells: Array[Vector3i] = []
	for cell_x in range(0, 12):
		for cell_z in range(0, 12):
			floor_cells.append(Vector3i(cell_x, 0, cell_z))

	var first_list := Generator._build_spawn_list(grid_map, floor_cells, 123456)
	var second_list := Generator._build_spawn_list(grid_map, floor_cells, 123456)
	assert_eq(first_list, second_list, "Same seed must produce identical spawn list")
	assert_true(first_list.size() > 0, "Spawn list should populate entries")

	Generator.record_pile_amount(3, 5)
	assert_eq(Generator._pile_amount_overrides.get(3), 5, "Server should record modified pile amount")
	Generator.reset()
	assert_true(Generator._pile_amount_overrides.is_empty(), "Reset should clear pile overrides")

func test_player_inventory_has_deterministic_name_and_server_authority() -> void:
	var player := PlayerScene.instantiate()
	player.peer_id = 42
	player.set_multiplayer_authority(42)
	add_child(player)
	_created_nodes.append(player)

	assert_eq(player.inventory.name, "Inventory", "Inventory node must have deterministic name")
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

func test_door_does_not_broadcast_redundant_interaction_rpc() -> void:
	var door_root := DoorScene.instantiate()
	add_child(door_root)
	_created_nodes.append(door_root)
	var door := door_root.get_node("Receiver")
	var synchronizer: MultiplayerSynchronizer = door_root.get_node("MultiplayerSynchronizer")

	assert_false(door._should_broadcast_interaction(), "Door relies on MultiplayerSynchronizer and must skip redundant broadcast RPC")
	assert_false(synchronizer.public_visibility, "Door synchronizer must gate visibility until client world is ready")
