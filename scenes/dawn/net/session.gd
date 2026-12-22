extends Node

const Night := preload("../night.gd")
const PRESSES := Night.POWER | Night.JUMP | Night.GRAB | Night.PLANT
const PROTOCOL_VERSION := 7
const GNOMES := 5
const SERVER := MultiplayerPeer.TARGET_PEER_SERVER

enum Role { OFFLINE, HOST, GUEST }

signal roster_changed(names: Array[String], hats: Array[int])
signal started(slot: int, hats: Array[int])
signal controls(slot: int, move: Vector2, aim: Vector2, flags: int)
signal snapshot(state: PackedFloat32Array)
signal departed(slot: int)
signal closed(reason: String)

class InputFrame:
	var number := -1
	var move: Vector2
	var aim: Vector2
	var held: int

var _role := Role.OFFLINE
var _hunter := false
var _kind := 0
var _playing := false
var _slots: Dictionary[int, int] = {}
var _latest: Dictionary[int, InputFrame] = {}
var _previous_outfit: int
var _previous_count: int
var _previous_solo: bool
var _previous_relay: bool

func host(hunter: bool, hat: int) -> void:
	if not _begin(Role.HOST, hat, OS.get_cmdline_args().has("--steam")):
		return
	_hunter = hunter
	_kind = hat if hunter else randi() % Night.Abilities.COOLDOWN.size()
	GameState.target_player_count = GNOMES + int(hunter)
	NetworkManager.create_lobby()

func join(address: String, hat: int) -> void:
	var target := address.strip_edges()
	var steam := target.begins_with("steam://") or OS.get_cmdline_args().has("--steam") and target.is_valid_int()
	if _begin(Role.GUEST, hat, steam, target):
		NetworkManager.join_lobby(target.trim_prefix("steam://").to_int() if steam else LocalBackend.DEVELOPMENT_LOBBY_ID)

func launch() -> void:
	if not is_hosting() or _playing or NetworkManager.current_lobby_id() == 0:
		return
	NetworkManager.set_lobby_open(false)
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.server_relay = false
	for peer_id in multiplayer.get_authenticating_peers():
		multiplayer.disconnect_peer(peer_id)
	var hats: Array[int] = [0, 1, 2, 3, 4, _kind]
	var peers := NetworkManager.connected_players_metadata
	for index in peers.size():
		var peer_id: int = peers[index].peer_id
		var slot := GNOMES if _hunter and peer_id == SERVER else index - int(_hunter)
		_slots[peer_id] = slot
		if slot < GNOMES:
			hats[slot] = _hat(peers[index])
	for peer_id in _slots:
		if peer_id != SERVER:
			_latest[peer_id] = InputFrame.new()
			_start.rpc_id(peer_id, _slots[peer_id], hats)
	_start(_slots[SERVER], hats)

func leave() -> void:
	if not online():
		return
	_role = Role.OFFLINE
	_playing = false
	_slots.clear()
	_latest.clear()
	NetworkManager.host_lost.disconnect(_close)
	NetworkManager.lobby_created.disconnect(_connected)
	NetworkManager.lobby_joined.disconnect(_connected)
	NetworkManager.player_left.disconnect(_player_left)
	if NetworkManager.peer_list_changed.is_connected(_roster):
		NetworkManager.peer_list_changed.disconnect(_roster)
	NetworkManager.leave_lobby()
	multiplayer.server_relay = _previous_relay
	NetworkManager.protocol_version = NetworkManager.PROTOCOL_VERSION
	Settings.outfit_index = _previous_outfit
	GameState.target_player_count = _previous_count
	GameState.solo_session = _previous_solo

func send_input(move: Vector2, aim: Vector2, flags: int) -> void:
	if _role == Role.GUEST and _playing:
		var number := Engine.get_physics_frames()
		if flags & PRESSES:
			_press_from_guest.rpc_id(SERVER, number, move, aim, flags)
		else:
			_input_from_guest.rpc_id(SERVER, number, move, aim, flags)

func broadcast(state: PackedFloat32Array) -> void:
	if is_hosting() and _slots.size() > 1:
		_state_from_host.rpc(state)

func finish(state: PackedFloat32Array) -> void:
	if _slots.size() > 1:
		_final_state.rpc(state)

func online() -> bool:
	return _role != Role.OFFLINE

func is_hosting() -> bool:
	return _role == Role.HOST

func _begin(role: Role, hat: int, steam: bool, address: String = LocalBackend.DEFAULT_HOST) -> bool:
	leave()
	_role = role
	_previous_outfit = Settings.outfit_index
	_previous_count = GameState.target_player_count
	_previous_solo = GameState.solo_session
	_previous_relay = multiplayer.server_relay
	Settings.outfit_index = clampi(hat, 0, GNOMES - 1)
	GameState.solo_session = false
	NetworkManager.protocol_version = PROTOCOL_VERSION
	NetworkManager.host_lost.connect(_close)
	NetworkManager.lobby_created.connect(_connected)
	NetworkManager.lobby_joined.connect(_connected)
	NetworkManager.player_left.connect(_player_left)
	if not steam:
		NetworkManager.use_local_backend(address)
	elif not NetworkManager.use_steam_backend():
		_close(tr("Steam is unavailable."))
		return false
	return true

func _connected(error: Variant) -> void:
	if error != null:
		_close(error)
		return
	NetworkManager.peer_list_changed.connect(_roster)
	if is_hosting():
		NetworkManager.set_lobby_open(true)
		_roster(NetworkManager.connected_players_metadata)
	else:
		NetworkManager.complete_handshake()

func _hat(peer: Dictionary) -> int:
	return clampi(peer.outfit, 0, GNOMES - 1)

func _roster(peers: Array[Dictionary]) -> void:
	if _playing or peers.is_empty() or peers[0].peer_id != SERVER:
		return
	var names: Array[String] = []
	var hats: Array[int] = []
	for peer in peers:
		names.append(peer.name)
		hats.append(_hat(peer))
	roster_changed.emit(names, hats)

func _player_left(peer_id: int) -> void:
	if _slots.has(peer_id):
		var slot := _slots[peer_id]
		_slots.erase(peer_id)
		_latest.erase(peer_id)
		departed.emit(slot)

func _close(reason: String) -> void:
	leave()
	closed.emit(reason)

func _exit_tree() -> void:
	leave()

@rpc("authority", "call_remote", "reliable")
func _start(slot: int, hats: Array[int]) -> void:
	_playing = true
	started.emit(slot, hats)

@rpc("any_peer", "call_remote", "reliable")
func _press_from_guest(number: int, move: Vector2, aim: Vector2, flags: int) -> void:
	_input_from_guest(number, move, aim, flags)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _input_from_guest(number: int, move: Vector2, aim: Vector2, flags: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if _latest.has(sender) and move.is_finite() and aim.is_finite():
		var frame := _latest[sender]
		if number > frame.number:
			frame.number = number
			frame.move = move.limit_length()
			frame.aim = aim.normalized()
			frame.held = flags & ~PRESSES
		controls.emit(_slots[sender], frame.move, frame.aim, frame.held | (flags & PRESSES))

@rpc("authority", "call_remote", "unreliable_ordered")
func _state_from_host(state: PackedFloat32Array) -> void:
	if _playing:
		snapshot.emit(state)

@rpc("authority", "call_remote", "reliable")
func _final_state(state: PackedFloat32Array) -> void:
	_playing = false
	snapshot.emit(state)
