extends Node

const BOT_NAMES := ["Rattle", "Bones", "Moss", "Pip", "Rook", "Ash", "Patch", "Twitch", "Flint"]
const PROTOCOL_VERSION := 2
const NAME_LENGTH := 24
const OUTFIT_COUNT := 6
const LOAD_TIMEOUT := 30.0

enum Admission { LOADING, OPEN, CLOSED }

signal player_joined(peer_id: int)
signal player_left(peer_id: int)
signal peer_list_changed(peers: Array[Dictionary])
signal lobby_created(error)
signal lobby_joined(error)
signal lobby_match_list_updated(lobbies: Array)
signal host_lost(reason: String)
signal server_disconnected
signal client_world_ready(peer_id: int)

var protocol_version := PROTOCOL_VERSION
var connected_players_metadata: Array[Dictionary] = []
var last_error := ""

var _backend: Node
var _is_dev_mode := false
var _admission := Admission.LOADING
var _join_timeout := Timer.new()
var _pending_players: Dictionary[int, Dictionary] = {}
var _ready_world_peers: Array[int] = []

func _ready() -> void:
	_set_backend(OS.get_cmdline_args().has("--steam"))
	_join_timeout.one_shot = true
	_join_timeout.timeout.connect(_connection_failed)
	add_child(_join_timeout)
	multiplayer.auth_callback = _receive_handshake
	multiplayer.auth_timeout = LOAD_TIMEOUT
	multiplayer.peer_authenticating.connect(_peer_authenticating)
	multiplayer.peer_authentication_failed.connect(func(peer_id: int): _pending_players.erase(peer_id))
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func is_dev_mode() -> bool:
	return _is_dev_mode

func is_using_steam() -> bool:
	return not _is_dev_mode

func use_local_backend(address: String = LocalBackend.DEFAULT_HOST) -> void:
	if not _is_dev_mode:
		_set_backend(false)
	(_backend as LocalBackend).host_address = address

func use_steam_backend() -> bool:
	if _is_dev_mode or not is_ready():
		_set_backend(true)
	return is_ready()

func get_player_name(peer_id: int) -> String:
	if peer_id < 0:
		return BOT_NAMES[(absi(peer_id) - 2) % BOT_NAMES.size()]
	for metadata in connected_players_metadata:
		if metadata.peer_id == peer_id:
			return metadata.name
	return "Wanderer %d" % peer_id

func get_peer_name(peer_id: int) -> String:
	for metadata in connected_players_metadata:
		if metadata.peer_id == peer_id and metadata.has("name"):
			return metadata.name
	return _backend.get_peer_name(peer_id)

func get_player_outfit(peer_id: int) -> int:
	for metadata in connected_players_metadata:
		if metadata.peer_id == peer_id:
			return metadata.outfit
	return 0

func _set_backend(use_steam: bool) -> void:
	if is_instance_valid(_backend):
		leave_lobby()
		remove_child(_backend)
		_backend.free()
	_is_dev_mode = not use_steam
	_backend = SteamBackend.new() if use_steam else LocalBackend.new()
	_backend.lobby_created.connect(_on_backend_lobby_created)
	_backend.join_failed.connect(_connection_failed)
	_backend.lobby_match_list_updated.connect(func(lobbies): lobby_match_list_updated.emit(lobbies))
	add_child(_backend)

func is_ready() -> bool:
	return _backend.is_ready()

func is_host() -> bool:
	var multiplayer_api := get_tree().get_multiplayer()
	var peer := multiplayer_api.multiplayer_peer
	return peer != null and not peer is OfflineMultiplayerPeer and multiplayer_api.is_server()

func current_lobby_id() -> int:
	return 0 if not _join_timeout.is_stopped() else _backend.current_lobby_id

func create_lobby() -> void:
	last_error = ""
	leave_lobby()
	_backend.create_lobby()

func join_lobby(lobby_id: int) -> void:
	last_error = ""
	leave_lobby()
	_join_timeout.start(8.0 if _is_dev_mode else LOAD_TIMEOUT)
	_backend.join_lobby(lobby_id)

func leave_lobby() -> void:
	_join_timeout.stop()
	_admission = Admission.LOADING
	_pending_players.clear()
	_ready_world_peers.clear()
	_backend.leave_lobby()
	connected_players_metadata.clear()

func set_match_started(started: bool) -> void:
	set_lobby_open(not started)
	_backend.set_lobby_state("started" if started else "waiting")

func refresh_lobby_list() -> void:
	_backend.refresh_lobby_list()

func reset() -> void:
	if not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		_release_autoload_rpc_paths()
	leave_lobby()

func _release_autoload_rpc_paths() -> void:
	var root := get_tree().root
	for endpoint: Node in [Spawner, GameState, self]:
		var index := endpoint.get_index()
		root.remove_child(endpoint)
		root.add_child(endpoint)
		root.move_child(endpoint, index)

func get_connected_peer_ids() -> Array[int]:
	var peer_ids: Array[int] = []
	for player_metadata in connected_players_metadata:
		if player_metadata.has("peer_id"):
			peer_ids.append(player_metadata["peer_id"])
	return peer_ids

func notify_world_loaded() -> void:
	var multiplayer_api := get_tree().get_multiplayer()
	if multiplayer_api.multiplayer_peer == null or multiplayer_api.is_server():
		return
	_report_world_ready.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER)

func get_ready_world_peers() -> Array[int]:
	return _ready_world_peers.duplicate()

func is_peer_world_ready(peer_id: int) -> bool:
	return _ready_world_peers.has(peer_id)

@rpc("any_peer", "call_remote", "reliable")
func request_local_leave() -> void:
	if not _is_dev_mode or not is_host():
		return
	var sender := multiplayer.get_remote_sender_id()
	if multiplayer.get_peers().has(sender):
		multiplayer.disconnect_peer(sender)
		_on_peer_disconnected(sender)

@rpc("any_peer", "call_remote", "reliable")
func _report_world_ready() -> void:
	if not is_host():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id == 0:
		return
	if not _ready_world_peers.has(sender_id):
		_ready_world_peers.append(sender_id)
	client_world_ready.emit(sender_id)

func _on_backend_lobby_created(error) -> void:
	if error == null:
		connected_players_metadata.append(_build_player_metadata(multiplayer.get_unique_id()))
		peer_list_changed.emit(connected_players_metadata)
	else:
		last_error = error
	lobby_created.emit(error)

func set_lobby_open(open: bool) -> void:
	_admission = Admission.OPEN if open and not GameState.solo_session else Admission.CLOSED
	_backend.set_lobby_joinable(_admission != Admission.CLOSED)
	if open:
		for peer_id in multiplayer.get_authenticating_peers():
			_peer_authenticating(peer_id)

func _peer_authenticating(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	if _admission == Admission.CLOSED or multiplayer.get_peers().size() + multiplayer.get_authenticating_peers().size() >= GameState.target_player_count \
		or _backend is SteamBackend and not _backend.is_lobby_member(peer_id):
		multiplayer.disconnect_peer(peer_id)
		return
	if _admission == Admission.OPEN:
		multiplayer.send_auth(peer_id, PackedByteArray([protocol_version, GameState.target_player_count]))

func _receive_handshake(peer_id: int, packet: PackedByteArray) -> void:
	if multiplayer.is_server():
		if _admission != Admission.OPEN or packet.size() < 2 or packet.size() > 2 + NAME_LENGTH * 4 \
			or packet[0] != protocol_version or packet[1] >= OUTFIT_COUNT or _pending_players.has(peer_id):
			multiplayer.disconnect_peer(peer_id)
			_pending_players.erase(peer_id)
			return
		_pending_players[peer_id] = {"peer_id": peer_id, "name": _display_name(packet.slice(2).get_string_from_utf8(), peer_id), "outfit": packet[1]}
		multiplayer.complete_auth(peer_id)
	elif peer_id == MultiplayerPeer.TARGET_PEER_SERVER and not _join_timeout.is_stopped():
		if packet.size() != 2 or packet[0] != protocol_version or packet[1] < 2 or packet[1] > LocalBackend.MAX_MEMBERS:
			_connection_failed(tr("This lobby uses a different game version."))
			return
		_join_timeout.stop()
		GameState.target_player_count = packet[1]
		lobby_joined.emit(null)

func complete_handshake() -> void:
	var local_player := _build_player_metadata(multiplayer.get_unique_id())
	var packet := PackedByteArray([protocol_version, local_player.outfit])
	packet.append_array(local_player.name.to_utf8_buffer())
	multiplayer.send_auth(MultiplayerPeer.TARGET_PEER_SERVER, packet)
	multiplayer.complete_auth(MultiplayerPeer.TARGET_PEER_SERVER)

func _connection_failed(error: String = "") -> void:
	leave_lobby()
	last_error = error if not error.is_empty() else tr("Could not reach the host.")
	lobby_joined.emit(last_error)

@rpc("authority", "call_remote", "reliable")
func _receive_roster(peers: Array[Dictionary]) -> void:
	connected_players_metadata = peers
	peer_list_changed.emit(connected_players_metadata)

func _on_peer_connected(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	var metadata: Dictionary = _pending_players.get(peer_id, _build_player_metadata(peer_id))
	_pending_players.erase(peer_id)
	connected_players_metadata.append(metadata)
	_receive_roster.rpc(connected_players_metadata)
	peer_list_changed.emit(connected_players_metadata)
	player_joined.emit(peer_id)

func disconnect_peer(peer_id: int) -> void:
	multiplayer.disconnect_peer(peer_id)
	_on_peer_disconnected(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	_ready_world_peers.erase(peer_id)
	for index in connected_players_metadata.size():
		if connected_players_metadata[index].peer_id == peer_id:
			connected_players_metadata.remove_at(index)
			if multiplayer.is_server():
				_receive_roster.rpc(connected_players_metadata)
			peer_list_changed.emit(connected_players_metadata)
			player_left.emit(peer_id)
			return

func _on_server_disconnected() -> void:
	if not _join_timeout.is_stopped():
		_connection_failed()
		return
	last_error = tr("The host left. You can start another game.")
	_ready_world_peers.clear()
	server_disconnected.emit()
	if host_lost.has_connections():
		host_lost.emit(last_error)

func _build_player_metadata(peer_id: int) -> Dictionary:
	var player_name := Settings.player_name if _is_dev_mode else Steam.getPersonaName()
	return {"peer_id": peer_id, "name": _display_name(player_name, peer_id), "outfit": clampi(Settings.outfit_index, 0, OUTFIT_COUNT - 1)}

func _display_name(value: String, peer_id: int) -> String:
	var trimmed := value.strip_escapes().strip_edges().left(NAME_LENGTH)
	return "Wanderer %d" % peer_id if trimmed.is_empty() else trimmed
