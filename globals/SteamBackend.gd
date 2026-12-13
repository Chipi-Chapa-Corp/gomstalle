extends Node
class_name SteamBackend

const APP_LOBBY_TAG: String = "gomstalle"
const MAX_MEMBERS: int = 10

signal lobby_created(error)
signal lobby_joined(error)
signal lobby_match_list_updated(lobbies: Array)

var current_lobby_id: int = 0

var _ready_ok: bool = false

func is_ready() -> bool:
	return _ready_ok

func create_lobby() -> void:
	if not _ready_ok:
		lobby_created.emit("Steam is not initialized.")
		return
	leave_lobby()
	Steam.createLobby(Steam.LOBBY_TYPE_PUBLIC, MAX_MEMBERS)

func join_lobby(lobby_id: int) -> void:
	if not _ready_ok:
		lobby_joined.emit("Steam is not initialized.")
		return
	leave_lobby()
	Steam.joinLobby(lobby_id)

func leave_lobby() -> void:
	var multiplayer_api := get_tree().get_multiplayer()
	if multiplayer_api.multiplayer_peer != null and not multiplayer_api.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer_api.multiplayer_peer.close()
	multiplayer_api.multiplayer_peer = OfflineMultiplayerPeer.new()
	if _ready_ok and current_lobby_id != 0:
		Steam.leaveLobby(current_lobby_id)
	current_lobby_id = 0

func refresh_lobby_list() -> void:
	if not _ready_ok:
		return
	Steam.addRequestLobbyListDistanceFilter(Steam.LOBBY_DISTANCE_FILTER_WORLDWIDE)
	Steam.addRequestLobbyListStringFilter("_app_id", APP_LOBBY_TAG, Steam.LOBBY_COMPARISON_EQUAL)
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
	set_process(false)
	if not Steam:
		push_error("Steam singleton not found. You need `SteamGodot SteamMultiplayerPeer` version of editor.")
		return
	if not Steam.steamInit():
		push_error("Error: Failed to initialize Steam. Is Steam app running and logged in?")
		return
	_listen()
	set_process(true)
	_ready_ok = true

func _process(_delta: float) -> void:
	if Steam and Steam.has_method("run_callbacks"):
		Steam.run_callbacks()

func _listen() -> void:
	Steam.lobby_created.connect(_on_lobby_created)
	Steam.lobby_joined.connect(_on_lobby_joined)
	Steam.lobby_match_list.connect(_on_lobby_match_list)

func _on_lobby_created(lobby_connect: int, lobby_id: int) -> void:
	if lobby_connect != 1:
		lobby_created.emit("Failed to create lobby: " + str(lobby_connect))
		return

	current_lobby_id = lobby_id
	Steam.setLobbyJoinable(lobby_id, true)
	Steam.setLobbyData(lobby_id, "_app_id", APP_LOBBY_TAG)
	Steam.setLobbyData(lobby_id, "name", Steam.getPersonaName())
	Steam.setLobbyData(lobby_id, "state", "waiting")

	var peer := SteamMultiplayerPeer.new()
	peer.no_nagle = true
	var error := peer.host_with_lobby(lobby_id)
	if error != OK:
		peer.close()
		lobby_created.emit("Failed to host lobby: " + error_string(error))
		return
	get_tree().get_multiplayer().multiplayer_peer = peer
	lobby_created.emit(null)

func _on_lobby_match_list(lobby_ids: Array) -> void:
	var list = lobby_ids.map(func(lobby_id: int):
		return {
			"id": lobby_id,
			"name": Steam.getLobbyData(lobby_id, "name"),
			"state": Steam.getLobbyData(lobby_id, "state"),
			"num_members": Steam.getNumLobbyMembers(lobby_id),
		}
	)
	lobby_match_list_updated.emit(list)

func _on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	if response != Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
		push_error("Failed to join lobby: %s" % response)
		refresh_lobby_list()
		lobby_joined.emit(_describe_join_failure(response))
		return

	current_lobby_id = lobby_id
	var peer := SteamMultiplayerPeer.new()
	peer.no_nagle = true
	var error := peer.connect_to_lobby(lobby_id)
	if error != OK:
		peer.close()
		lobby_joined.emit("Failed to connect to lobby: " + error_string(error))
		return
	get_tree().get_multiplayer().multiplayer_peer = peer
	lobby_joined.emit(null)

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
	return "Uh... something unexpected happened!"
