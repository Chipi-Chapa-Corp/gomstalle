extends GutTest

var _previous_peer: MultiplayerPeer
var _previous_error: String
var _previous_solo: bool

func before_each() -> void:
	_previous_peer = multiplayer.multiplayer_peer
	_previous_error = NetworkManager.last_error
	_previous_solo = GameState.solo_session
	NetworkManager.use_local_backend()

func after_each() -> void:
	NetworkManager.leave_lobby()
	NetworkManager.last_error = _previous_error
	GameState.solo_session = _previous_solo
	multiplayer.multiplayer_peer = _previous_peer

func test_failed_join_releases_peer_and_allows_retry() -> void:
	watch_signals(NetworkManager)
	NetworkManager.join_lobby(1)
	var pending := multiplayer.multiplayer_peer
	assert_eq(NetworkManager.current_lobby_id(), 0, "A pending connection is not a joined lobby")
	NetworkManager._connection_failed()
	assert_signal_emit_count(NetworkManager, "lobby_joined", 1, "Connection failure reaches the menu once")
	assert_eq(pending.get_connection_status(), MultiplayerPeer.CONNECTION_DISCONNECTED)
	assert_true(NetworkManager._join_timeout.is_stopped())
	NetworkManager.join_lobby(1)
	assert_eq(multiplayer.multiplayer_peer.get_connection_status(), MultiplayerPeer.CONNECTION_CONNECTING)
	NetworkManager.leave_lobby()
	assert_true(NetworkManager._join_timeout.is_stopped(), "Leaving cancels the pending timeout")

func test_solo_uses_no_lan_socket() -> void:
	GameState.solo_session = true
	NetworkManager.create_lobby()
	assert_true(multiplayer.multiplayer_peer is OfflineMultiplayerPeer)
	assert_eq(NetworkManager.get_connected_peer_ids(), [1])

func test_player_metadata_uses_saved_local_name() -> void:
	var metadata := NetworkManager._build_player_metadata(multiplayer.get_unique_id())
	assert_eq(metadata.name, Settings.player_name)
	assert_eq(metadata.peer_id, multiplayer.get_unique_id())
	assert_eq(metadata.outfit, Settings.outfit_index)

func test_untrusted_display_names_are_single_line_and_bounded() -> void:
	assert_eq(NetworkManager._display_name(" \n\t ", 8), "Wanderer 8")
	assert_eq(NetworkManager._display_name("  Ash\nStone  ", 8), "AshStone")
	assert_eq(NetworkManager._display_name("🌙".repeat(40), 8), "🌙".repeat(24))

func test_steam_owner_entering_their_own_lobby_does_not_replace_the_host() -> void:
	var backend := SteamBackend.new()
	autofree(backend)
	watch_signals(backend)
	backend.current_lobby_id = 42
	backend._on_lobby_joined(42, 0, false, Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS)
	assert_eq(backend.current_lobby_id, 42)
	assert_eq(multiplayer.multiplayer_peer, _previous_peer)
	assert_signal_not_emitted(backend, "join_failed")

func test_steam_join_failure_reaches_the_menu_only_for_the_requested_lobby() -> void:
	var backend := SteamBackend.new()
	autofree(backend)
	watch_signals(backend)
	backend._pending_lobby_id = 42
	backend._on_lobby_joined(41, 0, false, Steam.CHAT_ROOM_ENTER_RESPONSE_FULL)
	assert_signal_not_emitted(backend, "join_failed")
	backend._on_lobby_joined(42, 0, false, Steam.CHAT_ROOM_ENTER_RESPONSE_FULL)
	assert_signal_emit_count(backend, "join_failed", 1)
	assert_eq(backend.current_lobby_id, 0)
