extends Node
class_name LocalBackend

const MAX_MEMBERS: int = 10
const DEFAULT_SERVER_PORT: int = 24545
const DEFAULT_HOST: String = "127.0.0.1"
const JOIN_RESPONSE_SUCCESS: int = 1
const DEVELOPMENT_LOBBY_ID: int = 1
const DEVELOPMENT_LOBBY_NAME: String = "Development Lobby"

signal lobby_created(error)
signal lobby_joined(error)
signal join_failed(error: String)
signal lobby_match_list_updated(lobbies: Array)

var current_lobby_id: int = 0
var host_address: String = DEFAULT_HOST

var _ready_ok: bool = false
var _peer: MultiplayerPeer
var _leaving_clients: Dictionary[ENetMultiplayerPeer, int] = {}
var _known_lobbies: Dictionary = {}
var _pending_join_lobby_id: int = 0
var _lobby_state: String = "waiting"

func _server_port() -> int:
	var override := OS.get_environment("GOMSTALLE_LOCAL_PORT")
	if override.is_valid_int() and int(override) > 0 and int(override) <= 65535:
		return int(override)
	return DEFAULT_SERVER_PORT

func is_ready() -> bool:
	return _ready_ok or is_node_ready()

func create_lobby() -> void:
	leave_lobby()

	if GameState.solo_session:
		_peer = OfflineMultiplayerPeer.new()
	else:
		var server := ENetMultiplayerPeer.new()
		if OS.get_environment("GOMSTALLE_LOCAL_LOOPBACK") == "1":
			server.set_bind_ip(DEFAULT_HOST)
		var max_clients := clampi(GameState.target_player_count - 1, 1, MAX_MEMBERS)
		var error := server.create_server(_server_port(), max_clients)
		if error != OK:
			server.close()
			lobby_created.emit("Failed to create lobby: " + error_string(error))
			return
		server.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
		_peer = server

	get_tree().get_multiplayer().multiplayer_peer = _peer
	current_lobby_id = DEVELOPMENT_LOBBY_ID
	_lobby_state = "waiting"
	_known_lobbies[DEVELOPMENT_LOBBY_ID] = _describe_lobby(_lobby_state, 1)
	lobby_created.emit(null)

func join_lobby(_lobby_id: int) -> void:
	leave_lobby()

	var client := ENetMultiplayerPeer.new()
	var error := client.create_client(host_address, _server_port())
	if error != OK:
		client.close()
		join_failed.emit(tr("Could not reach the host."))
		return

	client.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	_peer = client
	_pending_join_lobby_id = DEVELOPMENT_LOBBY_ID
	current_lobby_id = DEVELOPMENT_LOBBY_ID
	get_tree().get_multiplayer().multiplayer_peer = _peer

func leave_lobby() -> void:
	_pending_join_lobby_id = 0
	_lobby_state = "waiting"
	if _peer != null:
		if _peer is ENetMultiplayerPeer and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and _peer.get_unique_id() != MultiplayerPeer.TARGET_PEER_SERVER and get_tree().get_multiplayer().get_peers().has(MultiplayerPeer.TARGET_PEER_SERVER):
			NetworkManager.request_local_leave.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER)
			_finish_client_leave(_peer)
		else:
			_peer.close()
		_peer = null
	get_tree().get_multiplayer().multiplayer_peer = OfflineMultiplayerPeer.new()
	current_lobby_id = 0

func _finish_client_leave(client: ENetMultiplayerPeer) -> void:
	client.host.flush()
	_leaving_clients[client] = Time.get_ticks_msec() + 1000
	set_process(true)

func _process(_delta: float) -> void:
	for client in _leaving_clients.keys():
		client.poll()
		if client.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED or Time.get_ticks_msec() >= _leaving_clients[client]:
			client.close()
			_leaving_clients.erase(client)
	if _leaving_clients.is_empty():
		set_process(false)

func set_lobby_joinable(joinable: bool) -> void:
	if _peer != null:
		_peer.refuse_new_connections = not joinable
	elif get_tree().get_multiplayer().multiplayer_peer != null:
		get_tree().get_multiplayer().multiplayer_peer.refuse_new_connections = not joinable

func set_lobby_state(state: String) -> void:
	_lobby_state = state

func get_peer_name(peer_id: int) -> String:
	return str(peer_id)

func refresh_lobby_list() -> void:
	var multiplayer_api := get_tree().get_multiplayer()
	var member_count := 1
	if multiplayer_api.multiplayer_peer and multiplayer_api.is_server():
		member_count = 1 + multiplayer_api.get_peers().size()
	_known_lobbies[DEVELOPMENT_LOBBY_ID] = _describe_lobby(_lobby_state, member_count)
	lobby_match_list_updated.emit([_known_lobbies[DEVELOPMENT_LOBBY_ID]])

func _ready() -> void:
	set_process(false)
	_ready_ok = true

func _describe_lobby(state: String, member_count: int) -> Dictionary:
	return {
		"id": DEVELOPMENT_LOBBY_ID,
		"name": DEVELOPMENT_LOBBY_NAME,
		"state": state,
		"num_members": member_count,
		"max_members": GameState.target_player_count,
	}
