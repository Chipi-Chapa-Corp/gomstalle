extends Node
class_name SteamBackend

const APP_LOBBY_TAG: String = "gomstalle"

signal lobby_created(error)
signal join_failed(error: String)
signal lobby_match_list_updated(lobbies: Array)

var current_lobby_id: int = 0

var _ready_ok: bool = false
var _pending_lobby_id := 0
var _peer: SteamMultiplayerPeer

func is_ready() -> bool:
	return _ready_ok

func create_lobby() -> void:
	Steam.createLobby(Steam.LOBBY_TYPE_PUBLIC, GameState.target_player_count)

func join_lobby(lobby_id: int) -> void:
	_pending_lobby_id = lobby_id
	Steam.joinLobby(lobby_id)

func leave_lobby() -> void:
	_pending_lobby_id = 0
	if _peer:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		_peer.close()
		_peer = null
	if current_lobby_id != 0:
		Steam.leaveLobby(current_lobby_id)
	current_lobby_id = 0

func set_lobby_open(open: bool) -> void:
	Steam.setLobbyJoinable(current_lobby_id, open)
	Steam.setLobbyData(current_lobby_id, "state", "waiting" if open else "playing")

func is_lobby_member(peer_id: int) -> bool:
	var steam_id := _peer.get_steam_id_for_peer_id(peer_id)
	for index in Steam.getNumLobbyMembers(current_lobby_id):
		if Steam.getLobbyMemberByIndex(current_lobby_id, index) == steam_id:
			return true
	return false

func refresh_lobby_list() -> void:
	if not _ready_ok:
		return
	Steam.addRequestLobbyListDistanceFilter(Steam.LOBBY_DISTANCE_FILTER_WORLDWIDE)
	Steam.addRequestLobbyListStringFilter("_app_id", APP_LOBBY_TAG, Steam.LOBBY_COMPARISON_EQUAL)
	Steam.addRequestLobbyListStringFilter("protocol", str(NetworkManager.PROTOCOL_VERSION), Steam.LOBBY_COMPARISON_EQUAL)
	Steam.addRequestLobbyListStringFilter("state", "waiting", Steam.LOBBY_COMPARISON_EQUAL)
	Steam.addRequestLobbyListFilterSlotsAvailable(1)
	Steam.requestLobbyList()

func set_lobby_joinable(joinable: bool) -> void:
	if _ready_ok and current_lobby_id != 0:
		Steam.setLobbyJoinable(current_lobby_id, joinable)
	var peer := get_tree().get_multiplayer().multiplayer_peer
	if peer != null:
		peer.refuse_new_connections = not joinable

func set_lobby_state(state: String) -> void:
	if _ready_ok and current_lobby_id != 0:
		Steam.setLobbyData(current_lobby_id, "state", state)

func get_peer_name(peer_id: int) -> String:
	if not _ready_ok:
		return str(peer_id)
	var multiplayer_api := get_tree().get_multiplayer()
	if peer_id == multiplayer_api.get_unique_id():
		var local_name := Steam.getPersonaName()
		return local_name if not local_name.is_empty() else str(peer_id)
	var peer := multiplayer_api.multiplayer_peer
	if peer is SteamMultiplayerPeer:
		var steam_peer := peer as SteamMultiplayerPeer
		var steam_id: int = steam_peer.get_steam_id_for_peer_id(peer_id)
		if steam_id > 0:
			var remote_name := Steam.getFriendPersonaName(steam_id)
			if not remote_name.is_empty():
				return remote_name
	return str(peer_id)

func _ready() -> void:
	_ready_ok = Steam.steamInit()
	set_process(_ready_ok)
	if not _ready_ok:
		return
	Steam.lobby_created.connect(_on_lobby_created)
	Steam.lobby_joined.connect(_on_lobby_joined)
	Steam.lobby_match_list.connect(_on_lobby_match_list)

func _process(_delta: float) -> void:
	Steam.run_callbacks()

func _on_lobby_created(lobby_connect: int, lobby_id: int) -> void:
	if lobby_connect != 1:
		lobby_created.emit("Failed to create lobby: " + str(lobby_connect))
		return

	current_lobby_id = lobby_id
	Steam.setLobbyJoinable(lobby_id, false)
	Steam.setLobbyData(lobby_id, "_app_id", APP_LOBBY_TAG)
	Steam.setLobbyData(lobby_id, "protocol", str(NetworkManager.PROTOCOL_VERSION))
	Steam.setLobbyData(lobby_id, "name", Steam.getPersonaName())

	_peer = SteamMultiplayerPeer.new()
	_peer.server_relay = true
	var error := _peer.create_host()
	if error != OK:
		leave_lobby()
		lobby_created.emit("Failed to host lobby: " + error_string(error))
		return
	multiplayer.multiplayer_peer = _peer
	lobby_created.emit(null)

func _on_lobby_match_list(lobby_ids: Array) -> void:
	var list = lobby_ids.map(func(lobby_id: int):
		return {
			"id": lobby_id,
			"name": Steam.getLobbyData(lobby_id, "name"),
			"state": Steam.getLobbyData(lobby_id, "state"),
			"num_members": Steam.getNumLobbyMembers(lobby_id),
			"max_members": Steam.getLobbyMemberLimit(lobby_id),
		}
	)
	lobby_match_list_updated.emit(list)

func _on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	if lobby_id != _pending_lobby_id:
		if response == Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS and lobby_id != current_lobby_id and Steam.getLobbyOwner(lobby_id) != Steam.getSteamID():
			Steam.leaveLobby(lobby_id)
		return
	_pending_lobby_id = 0
	if response != Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
		join_failed.emit(_describe_join_failure(response))
		return

	current_lobby_id = lobby_id
	if Steam.getLobbyData(lobby_id, "_app_id") != APP_LOBBY_TAG or Steam.getLobbyData(lobby_id, "protocol") != str(NetworkManager.PROTOCOL_VERSION):
		join_failed.emit(tr("This castle uses a different game version."))
		return
	_peer = SteamMultiplayerPeer.new()
	_peer.server_relay = true
	var error := _peer.create_client(Steam.getLobbyOwner(lobby_id))
	if error != OK:
		join_failed.emit("Failed to connect to lobby: " + error_string(error))
		return
	_peer.refuse_new_connections = true
	multiplayer.multiplayer_peer = _peer

func _describe_join_failure(response: int) -> String:
	match response:
		Steam.CHAT_ROOM_ENTER_RESPONSE_DOESNT_EXIST: return "This lobby no longer exists."
		Steam.CHAT_ROOM_ENTER_RESPONSE_NOT_ALLOWED: return "You don't have permission to join this lobby."
		Steam.CHAT_ROOM_ENTER_RESPONSE_FULL: return "The lobby is now full."
		Steam.CHAT_ROOM_ENTER_RESPONSE_BANNED: return "You are banned from this lobby."
		Steam.CHAT_ROOM_ENTER_RESPONSE_LIMITED: return "You cannot join due to having a limited account."
		Steam.CHAT_ROOM_ENTER_RESPONSE_CLAN_DISABLED: return "This lobby is locked or disabled."
		Steam.CHAT_ROOM_ENTER_RESPONSE_COMMUNITY_BAN: return "This lobby is community locked."
		Steam.CHAT_ROOM_ENTER_RESPONSE_MEMBER_BLOCKED_YOU: return "A user in the lobby has blocked you from joining."
		Steam.CHAT_ROOM_ENTER_RESPONSE_YOU_BLOCKED_MEMBER: return "A user you have blocked is in the lobby."
	return tr("Could not join this lobby.")
