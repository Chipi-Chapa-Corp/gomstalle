extends Node
class_name WorldRoundUtils

const ESCAPE_RADIUS: float = 1.65

var world: Node3D
var navigation: CastleNavigation
var initialized: bool = false

func _init(node: Node3D) -> void:
	world = node
	name = "Round"

func initialize() -> void:
	NetworkManager.player_left.connect(world.player_list_utils.handle_player_left)
	for sync: MultiplayerSynchronizer in world.find_children("*", "MultiplayerSynchronizer", true, false):
		if not sync.get_parent().is_in_group("players"):
			sync.replication_interval = 0.05
			sync.delta_interval = 0.05
	if multiplayer.is_server():
		NetworkManager.player_joined.connect(_send_world)
		world.shrine_utils.choose_active_shrines()
		world.player_list_utils.ensure_bot_count(GameState.target_player_count)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if multiplayer.is_server():
		navigation = CastleNavigation.new(world)
		navigation.build()
		Generator.generate_for_world(world)
		await get_tree().physics_frame
		await get_tree().physics_frame
		initialized = true
		for peer_id in multiplayer.get_peers():
			_send_world(peer_id)
		NetworkManager.set_lobby_open(true)
		if GameState.solo_session:
			start_selected_round()
	elif multiplayer.get_authenticating_peers().has(MultiplayerPeer.TARGET_PEER_SERVER):
		NetworkManager.client_world_ready()

func can_start() -> bool:
	return initialized and multiplayer.is_server() and GameState.game_state == GameState.State.LOBBY \
		and multiplayer.get_authenticating_peers().is_empty() and world.player_container.get_child_count() == GameState.target_player_count

func start_selected_round() -> Error:
	if not can_start():
		return ERR_BUSY
	var local_id := multiplayer.get_unique_id()
	if Settings.preferred_role == 1:
		return GameState.start_game(local_id)
	var candidates: Array[int] = []
	for player in world.player_container.get_children():
		if player.peer_id != local_id:
			candidates.append(player.peer_id)
	if candidates.is_empty():
		return FAILED
	return GameState.start_game(candidates.pick_random())

func _physics_process(delta: float) -> void:
	if not initialized:
		return
	GameState.advance_round(delta)
	if not multiplayer.is_server() or GameState.game_state != GameState.State.STARTED or not GameState.portal_active or GameState.portal_cinematic_active:
		return
	for player in world.player_container.get_children():
		if player.is_hunter or not GameState.can_player_act(player.peer_id):
			continue
		var offset: Vector3 = player.global_position - GameState.portal_position
		if Vector2(offset.x, offset.z).length() <= ESCAPE_RADIUS and absf(offset.y) <= 2.0:
			GameState.record_escape(player.peer_id)

func _send_world(peer_id: int) -> void:
	Generator.synchronize_peer(peer_id)
	_configure_shrines.rpc_id(peer_id, world.shrine_utils.active_paths)

@rpc("authority", "call_remote", "reliable")
func _configure_shrines(paths: Array[NodePath]) -> void:
	world.shrine_utils.configure_active_shrines(paths)
	GameState.shrines_total = paths.size()
	initialized = true

func _exit_tree() -> void:
	NetworkManager.player_left.disconnect(world.player_list_utils.handle_player_left)
