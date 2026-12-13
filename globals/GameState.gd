extends Node

@onready var world_scene := "res://scenes/world/scene.tscn"
@onready var main_scene := "res://scenes/main/scene.tscn"

const player_spawn_center: Vector3 = Vector3.ZERO
const player_spawn_radius: float = 4.0

signal state_changed(state: State)
signal round_changed

const HIDING_SECONDS: float = 12.0
const HUNT_SECONDS: float = 180.0

var is_paused: bool = false

enum State {
	IDLE,
	LOBBY,
	STARTED,
	HIDING,
	RESULTS,
}

enum ReloadStep { NONE, PREPARE, LOAD }

var hunter_peer_id: int = 0
var room_id: int = 0
var game_state: State = State.IDLE
var start_positions: Dictionary = {}
var portal_active: bool = false
var portal_position: Vector3 = Vector3.ZERO
var portal_cinematic_active: bool = false
var remaining_seconds: float = 0.0
var escaped_peer_ids: Array[int] = []
var captured_peer_ids: Array[int] = []
var participant_peer_ids: Array[int] = []
var winner: int = -1
var shrines_completed: int = 0
var shrines_total: int = 0
var target_player_count: int = 6
var solo_session: bool = false
var launch_arguments := OS.get_cmdline_args()
var _clock_publish_time: float = 0.0
var _reload_step := ReloadStep.NONE
var _reload_waiting: Array[int] = []

var _simulation_seconds: float = 0.0
var simulation_msec: int:
	get:
		return roundi(_simulation_seconds * 1000.0)

func _physics_process(delta: float) -> void:
	_simulation_seconds += delta

# --------- PUBLIC API ---------
func create_and_join_lobby(callback: Callable) -> void:
	if _pending_lobby_request:
		return
	_pending_lobby_request = true
	NetworkManager.lobby_created.connect(func(error):
		room_id = NetworkManager.current_lobby_id()
		callback.call(error == null), Object.CONNECT_ONE_SHOT)
	NetworkManager.create_lobby()

func join_lobby(lobby_id: int, callback: Callable) -> void:
	NetworkManager.lobby_joined.connect(func(error):
		room_id = NetworkManager.current_lobby_id()
		callback.call(error == null), Object.CONNECT_ONE_SHOT)
	NetworkManager.join_lobby(lobby_id)

func enter_lobby(loaded_world: PackedScene = null) -> void:
	SceneLoading.visible = true
	if loaded_world == null:
		get_tree().change_scene_to_file(world_scene)
	else:
		get_tree().change_scene_to_packed(loaded_world)
	_set_state(State.LOBBY)

func start_game(preferred_hunter_id: int = 0) -> Error:
	if not multiplayer.is_server() or game_state != State.LOBBY:
		return ERR_UNAUTHORIZED
	if not multiplayer.get_authenticating_peers().is_empty():
		return ERR_BUSY
	var peer_ids: Array[int] = []
	for player in get_tree().get_nodes_in_group("players"):
		peer_ids.append(player.peer_id)
	if peer_ids.size() < 2 or peer_ids.size() != target_player_count:
		return FAILED
	peer_ids.sort()
	if preferred_hunter_id != 0 and not peer_ids.has(preferred_hunter_id):
		return ERR_INVALID_PARAMETER
	participant_peer_ids = peer_ids
	NetworkManager.set_lobby_open(false)
	if preferred_hunter_id != 0:
		hunter_peer_id = preferred_hunter_id
	elif NetworkManager.get_connected_peer_ids().size() == 1:
		hunter_peer_id = peer_ids[0]
	else:
		hunter_peer_id = peer_ids.pick_random()
	_calculate_positions()
	_notify_game_start.rpc(hunter_peer_id, start_positions, participant_peer_ids)
	return OK

func can_player_act(peer_id: int) -> bool:
	if portal_cinematic_active or captured_peer_ids.has(peer_id) or escaped_peer_ids.has(peer_id):
		return false
	return game_state == State.LOBBY or participant_peer_ids.has(peer_id) and (game_state == State.STARTED \
		or game_state == State.HIDING and peer_id != hunter_peer_id)

func advance_round(delta: float) -> void:
	if game_state not in [State.HIDING, State.STARTED] or portal_cinematic_active:
		return
	remaining_seconds = maxf(0.0, remaining_seconds - delta)
	if not multiplayer.is_server():
		return
	_clock_publish_time += delta
	if is_zero_approx(remaining_seconds):
		_clock_publish_time = 0.0
		if game_state == State.HIDING:
			remaining_seconds = HUNT_SECONDS
			_set_state(State.STARTED)
			_publish_round()
		else:
			_finish_round()
	elif _clock_publish_time >= 2.0:
		_clock_publish_time = 0.0
		if not multiplayer.get_peers().is_empty():
			_receive_clock.rpc(game_state, remaining_seconds)

@rpc("authority", "call_remote", "unreliable_ordered")
func _receive_clock(state: State, seconds: float) -> void:
	if state == game_state:
		remaining_seconds = seconds

func record_capture(peer_id: int) -> void:
	if not multiplayer.is_server() or game_state != State.STARTED or portal_cinematic_active or not _is_unresolved_hider(peer_id):
		return
	_release_item(peer_id)
	captured_peer_ids.append(peer_id)
	_resolve_round()

func record_escape(peer_id: int) -> void:
	if not multiplayer.is_server() or game_state != State.STARTED or not portal_active or portal_cinematic_active or not _is_unresolved_hider(peer_id):
		return
	_release_item(peer_id)
	escaped_peer_ids.append(peer_id)
	_resolve_round()

func player_departed(peer_id: int) -> void:
	_reload_waiting.erase(peer_id)
	if not multiplayer.is_server() or game_state not in [State.HIDING, State.STARTED] or not participant_peer_ids.has(peer_id):
		return
	_release_item(peer_id)
	if peer_id == hunter_peer_id:
		_finish_round(1)
		return
	if _is_unresolved_hider(peer_id):
		captured_peer_ids.append(peer_id)
	_resolve_round()

func set_shrine_progress(completed: int, total: int) -> void:
	if not multiplayer.is_server():
		return
	shrines_completed = completed
	shrines_total = total
	_publish_round()

func restart_round() -> void:
	if not multiplayer.is_server() or game_state != State.RESULTS or _reload_step != ReloadStep.NONE:
		return
	if not await _reload_peers(ReloadStep.PREPARE):
		return
	_despawn_players()
	await get_tree().process_frame
	if _reload_step == ReloadStep.PREPARE and await _reload_peers(ReloadStep.LOAD):
		_reload_world()

func _reload_peers(step: ReloadStep) -> bool:
	_reload_step = step
	_reload_waiting.assign(multiplayer.get_peers())
	if step == ReloadStep.PREPARE:
		_prepare_reload.rpc()
	else:
		_reload_world.rpc()
	var deadline := Time.get_ticks_msec() + int(NetworkManager.LOAD_TIMEOUT * 1000)
	while not _reload_waiting.is_empty() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	for peer_id in _reload_waiting.duplicate():
		NetworkManager.disconnect_peer(peer_id)
	return _reload_step == step

@rpc("authority", "call_local", "reliable")
func _prepare_reload() -> void:
	SceneLoading.visible = true
	get_tree().current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	for synchronizer: MultiplayerSynchronizer in get_tree().current_scene.find_children("*", "MultiplayerSynchronizer", true, false):
		if synchronizer.is_multiplayer_authority():
			synchronizer.replication_config = SceneReplicationConfig.new()
	if not multiplayer.is_server():
		_acknowledge_reload.rpc_id(1, ReloadStep.PREPARE)

@rpc("any_peer", "call_remote", "reliable")
func _acknowledge_reload(step: ReloadStep) -> void:
	if multiplayer.is_server() and _reload_step == step:
		_reload_waiting.erase(multiplayer.get_remote_sender_id())

@rpc("authority", "call_remote", "reliable")
func _reload_world() -> void:
	var lobby_id := room_id
	reset(State.LOBBY)
	room_id = lobby_id
	get_tree().reload_current_scene()
	if not multiplayer.is_server():
		await get_tree().scene_changed
		if game_state == State.LOBBY:
			_acknowledge_reload.rpc_id(1, ReloadStep.LOAD)

func _is_unresolved_hider(peer_id: int) -> bool:
	return participant_peer_ids.has(peer_id) and peer_id != hunter_peer_id \
		and not captured_peer_ids.has(peer_id) and not escaped_peer_ids.has(peer_id)

func _release_item(peer_id: int) -> void:
	for player in get_tree().get_nodes_in_group("players"):
		if player.peer_id == peer_id and is_instance_valid(player.item):
			player.item.release_from(player)

func _resolve_round() -> void:
	for peer_id in participant_peer_ids:
		if _is_unresolved_hider(peer_id):
			_publish_round()
			return
	_finish_round()

func _finish_round(result: int = -1) -> void:
	winner = result if result >= 0 else int(not escaped_peer_ids.is_empty())
	_set_state(State.RESULTS)
	_publish_round()

func _publish_round() -> void:
	_receive_round.rpc(game_state, remaining_seconds, escaped_peer_ids, captured_peer_ids, winner, shrines_completed, shrines_total)

@rpc("authority", "call_local", "reliable")
func _receive_round(state: State, seconds: float, escaped: Array[int], captured: Array[int], result: int, completed: int, total: int) -> void:
	remaining_seconds = seconds
	escaped_peer_ids = escaped.duplicate()
	captured_peer_ids = captured.duplicate()
	winner = result
	shrines_completed = completed
	shrines_total = total
	if game_state != state:
		_set_state(state)
	round_changed.emit()

func reset(state: State) -> void:
	is_paused = false
	_pending_lobby_request = false
	start_positions.clear()
	hunter_peer_id = 0
	room_id = 0
	portal_active = false
	portal_position = Vector3.ZERO
	portal_cinematic_active = false
	remaining_seconds = 0.0
	escaped_peer_ids.clear()
	captured_peer_ids.clear()
	participant_peer_ids.clear()
	winner = -1
	shrines_completed = 0
	shrines_total = 0
	_clock_publish_time = 0.0
	_reload_step = ReloadStep.NONE
	_reload_waiting.clear()
	_set_state(state)
	round_changed.emit()

func quit(_multiplayer_api: MultiplayerAPI) -> void:
	SceneLoading.visible = false
	solo_session = false
	_despawn_players()
	NetworkManager.reset()
	Generator.reset()
	Spawner.reset_path()
	reset(State.IDLE)
	get_tree().change_scene_to_file(main_scene)

func _despawn_players() -> void:
	for player in get_tree().get_nodes_in_group("players"):
		player.free()

func set_local_paused(new_is_paused: bool) -> void:
	is_paused = new_is_paused

func _on_server_disconnected() -> void:
	if game_state == State.IDLE:
		return
	Generator.reset()
	Spawner.reset_path()
	reset(State.IDLE)
	get_tree().change_scene_to_file(main_scene)

# --------- UTILS ---------
func _set_state(state: State) -> void:
	game_state = state
	state_changed.emit(game_state)

@rpc("authority", "call_local", "reliable")
func _notify_game_start(new_hunter_peer_id: int, new_positions: Dictionary, participants: Array[int]) -> void:
	participant_peer_ids = participants.duplicate()
	_apply_game_start(new_hunter_peer_id, new_positions)

func _apply_game_start(new_hunter_peer_id: int, new_positions: Dictionary) -> void:
	hunter_peer_id = new_hunter_peer_id
	start_positions = new_positions
	remaining_seconds = HIDING_SECONDS
	escaped_peer_ids.clear()
	captured_peer_ids.clear()
	winner = -1
	_set_state(State.HIDING)
	round_changed.emit()

func _calculate_positions() -> Dictionary:
	start_positions.clear()
	start_positions[hunter_peer_id] = player_spawn_center
	var roster := participant_peer_ids if not participant_peer_ids.is_empty() else NetworkManager.get_connected_peer_ids()
	var hider_ids: Array[int] = roster.filter(func(peer_id: int): return peer_id != hunter_peer_id)
	var hider_count := hider_ids.size()
	if hider_count == 0:
		return start_positions
	var angle_step := TAU / float(hider_count)
	for index in hider_count:
		var peer_id := hider_ids[index]
		var angle := angle_step * index
		var player_position := player_spawn_center + Vector3(cos(angle), 0.0, sin(angle)) * player_spawn_radius
		start_positions[peer_id] = player_position
	return start_positions
