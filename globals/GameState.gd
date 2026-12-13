extends Node

@onready var world_scene := "res://scenes/world/scene.tscn"
@onready var main_scene := "res://scenes/main/scene.tscn"

const player_spawn_center: Vector3 = Vector3.ZERO
const player_spawn_radius: float = 4.0

signal state_changed(state: State)

var is_paused: bool = false

enum State {
	IDLE,
	LOBBY,
	STARTED,
}

var hunter_peer_id: int = 0
var room_id: int = 0
var game_state: State = State.IDLE
var start_positions: Dictionary = {}
var portal_active: bool = false
var portal_position: Vector3 = Vector3.ZERO
var portal_cinematic_active: bool = false

var _pending_lobby_request := false

func _ready() -> void:
	NetworkManager.server_disconnected.connect(_on_server_disconnected)

func create_and_join_lobby(callback: Callable) -> void:
	if _pending_lobby_request:
		return
	_pending_lobby_request = true
	NetworkManager.lobby_created.connect(func(error):
		_pending_lobby_request = false
		if error:
			push_error("Failed to create lobby: %s" % error)
			callback.call(false)
			return
		room_id = NetworkManager.current_lobby_id()
		callback.call(true), Object.CONNECT_ONE_SHOT)
	NetworkManager.create_lobby()

func join_lobby(lobby_id: int, callback: Callable) -> void:
	if _pending_lobby_request:
		return
	_pending_lobby_request = true
	GameState.room_id = lobby_id
	NetworkManager.lobby_joined.connect(func(error):
		_pending_lobby_request = false
		if error:
			push_error("Failed to join lobby: %s" % error)
			callback.call(false)
			return
		room_id = NetworkManager.current_lobby_id()
		callback.call(true), Object.CONNECT_ONE_SHOT)
	NetworkManager.join_lobby(lobby_id)

func enter_lobby() -> void:
	get_tree().change_scene_to_file(world_scene)
	_set_state(State.LOBBY)

func start_game() -> Error:
	if not NetworkManager.is_host():
		return ERR_UNAUTHORIZED
	var peer_ids := NetworkManager.get_connected_peer_ids()
	if peer_ids.is_empty():
		return FAILED
	var index = randi() % peer_ids.size()
	hunter_peer_id = peer_ids[index]
	_calculate_positions()
	NetworkManager.set_match_started(true)
	rpc("_notify_game_start", hunter_peer_id, start_positions)
	_apply_game_start(hunter_peer_id, start_positions)
	return OK

func reset(state: State) -> void:
	is_paused = false
	_pending_lobby_request = false
	start_positions.clear()
	hunter_peer_id = 0
	room_id = 0
	portal_active = false
	portal_position = Vector3.ZERO
	portal_cinematic_active = false
	_set_state(state)

func quit(_multiplayer_api: MultiplayerAPI) -> void:
	NetworkManager.reset()
	Generator.reset()
	Spawner.reset_path()
	reset(State.IDLE)
	get_tree().change_scene_to_file(main_scene)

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

@rpc("authority", "call_remote", "reliable")
func _notify_game_start(new_hunter_peer_id: int, new_positions: Dictionary) -> void:
	_apply_game_start(new_hunter_peer_id, new_positions)

func _apply_game_start(new_hunter_peer_id: int, new_positions: Dictionary) -> void:
	hunter_peer_id = new_hunter_peer_id
	start_positions = new_positions
	_set_state(State.STARTED)

func _calculate_positions() -> Dictionary:
	start_positions.clear()
	start_positions[hunter_peer_id] = player_spawn_center
	var hider_ids: Array[int] = NetworkManager.get_connected_peer_ids().filter(func(id): return id != hunter_peer_id)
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
