extends Node
class_name LocalBackend

const DEFAULT_SERVER_PORT: int = 24545
const DEFAULT_HOST: String = "127.0.0.1"
const DEVELOPMENT_LOBBY_ID: int = 1
const DEVELOPMENT_LOBBY_NAME: String = "Development Lobby"

signal lobby_created(error)
signal join_failed(error: String)
signal lobby_match_list_updated(lobbies: Array)

var current_lobby_id: int = 0
var host_address: String = DEFAULT_HOST
var _peer: MultiplayerPeer

var _lobby_state: String = "waiting"

func _server_port() -> int:
	var override := OS.get_environment("GOMSTALLE_LOCAL_PORT")
	if override.is_valid_int() and int(override) > 0 and int(override) <= 65535:
		return int(override)
	return DEFAULT_SERVER_PORT

func is_ready() -> bool:
	return is_node_ready()

func create_lobby() -> void:
	if GameState.solo_session:
		_peer = OfflineMultiplayerPeer.new()
	else:
		var server := ENetMultiplayerPeer.new()
		var error := server.create_server(_server_port(), GameState.target_player_count - 1)
		if error != OK:
			lobby_created.emit("Failed to create lobby: " + error_string(error))
			return
		server.host.compress(ENetConnection.COMPRESS_FASTLZ)
		_peer = server
	multiplayer.multiplayer_peer = _peer
	current_lobby_id = DEVELOPMENT_LOBBY_ID
	lobby_created.emit(null)

func join_lobby(_lobby_id: int) -> void:
	var client := ENetMultiplayerPeer.new()
	var error := client.create_client(host_address, _server_port())
	if error != OK:
		join_failed.emit(tr("Could not reach the host."))
		return
	client.host.compress(ENetConnection.COMPRESS_FASTLZ)
	_peer = client
	multiplayer.multiplayer_peer = _peer
	current_lobby_id = DEVELOPMENT_LOBBY_ID

func leave_lobby() -> void:
	if _peer:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		_peer.close()
		_peer = null
	current_lobby_id = 0

func set_lobby_joinable(joinable: bool) -> void:
	if _peer != null:
		_peer.refuse_new_connections = not joinable

func set_lobby_state(state: String) -> void:
	_lobby_state = state

func get_peer_name(peer_id: int) -> String:
	return str(peer_id)

func refresh_lobby_list() -> void:
	lobby_match_list_updated.emit([{
		"id": DEVELOPMENT_LOBBY_ID,
		"name": DEVELOPMENT_LOBBY_NAME,
		"state": "waiting",
		"num_members": 1 + multiplayer.get_peers().size(),
		"max_members": GameState.target_player_count,
	}])
