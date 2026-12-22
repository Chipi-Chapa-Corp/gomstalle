extends GutTest

var _original_metadata: Array[Dictionary] = []
var _original_hunter_id: int = 0
var _original_hunter_ids: Array[int] = []
var _original_state: GameState.State = GameState.State.IDLE
var _original_phase: GameState.MatchPhase = GameState.MatchPhase.WAITING
var _original_positions: Dictionary = {}
var _original_room_id: int = 0
var _original_is_paused := false
var _original_solo_mode := false
var _original_desired_hunters := 0
var _original_role_pref := "auto"
var _original_peer_perks: Dictionary = {}
var _original_peer_roles: Dictionary = {}

func before_each() -> void:
	_original_metadata = NetworkManager.connected_players_metadata.duplicate(true)
	_original_hunter_id = GameState.hunter_peer_id
	_original_hunter_ids = GameState.hunter_peer_ids.duplicate()
	_original_state = GameState.game_state
	_original_phase = GameState.match_phase
	_original_positions = GameState.start_positions.duplicate(true)
	_original_room_id = GameState.room_id
	_original_is_paused = GameState.is_paused
	_original_solo_mode = GameState.solo_practice_mode
	_original_desired_hunters = GameState.desired_hunter_count
	_original_role_pref = GameState.local_role_preference
	_original_peer_perks = GameState.peer_perks.duplicate(true)
	_original_peer_roles = GameState.peer_roles.duplicate(true)
	GameState.solo_practice_mode = false
	GameState.desired_hunter_count = 0
	GameState.local_role_preference = "auto"

func after_each() -> void:
	NetworkManager.connected_players_metadata.clear()
	for metadata in _original_metadata:
		NetworkManager.connected_players_metadata.append(metadata)
	GameState.hunter_peer_id = _original_hunter_id
	GameState.hunter_peer_ids = _original_hunter_ids.duplicate()
	GameState.game_state = _original_state
	GameState.match_phase = _original_phase
	GameState.start_positions = _original_positions.duplicate(true)
	GameState.room_id = _original_room_id
	GameState.is_paused = _original_is_paused
	GameState.solo_practice_mode = _original_solo_mode
	GameState.desired_hunter_count = _original_desired_hunters
	GameState.local_role_preference = _original_role_pref
	GameState.peer_perks = _original_peer_perks.duplicate(true)
	GameState.peer_roles = _original_peer_roles.duplicate(true)

func _set_peers(peer_ids: Array[int]) -> void:
	NetworkManager.connected_players_metadata.clear()
	for peer_id in peer_ids:
		NetworkManager.connected_players_metadata.append({"peer_id": peer_id})

func test_calculate_positions_places_knights_and_gnomes_at_bazaar_spawns() -> void:
	var peer_ids: Array[int] = [1, 2, 3, 4]
	GameState.hunter_peer_ids = [1, 3]
	GameState.hunter_peer_id = 1

	var positions := GameState._calculate_positions(peer_ids)
	assert_eq(positions.size(), 4, "Every peer should receive a start position")
	assert_eq(positions[1], BazaarLayout.KNIGHT_SPAWNS[0], "First knight uses knight spawn 0")
	assert_eq(positions[3], BazaarLayout.KNIGHT_SPAWNS[1], "Second knight uses knight spawn 1")
	assert_eq(positions[2], BazaarLayout.GNOME_SPAWNS[0], "First gnome uses gnome spawn 0")
	assert_eq(positions[4], BazaarLayout.GNOME_SPAWNS[1], "Second gnome uses gnome spawn 1")

func test_apply_game_start_sets_state_phase_hunters_and_perks() -> void:
	var positions := {1: BazaarLayout.GNOME_SPAWNS[0], 2: BazaarLayout.KNIGHT_SPAWNS[0]}
	var synced_perks := {2: {"knight": [PerkCatalog.KNIGHT_RUIN_KICK, PerkCatalog.KNIGHT_IRON_LOCK]}}
	GameState._apply_game_start([2], positions, synced_perks)

	assert_eq(GameState.hunter_peer_id, 2, "Apply start should set primary hunter id")
	assert_eq(GameState.hunter_peer_ids, [2], "Apply start should set hunter ids array")
	assert_true(GameState.is_peer_hunter(2), "Hunter peer must report as hunter")
	assert_false(GameState.is_peer_hunter(1), "Gnome peer must not report as hunter")
	assert_eq(GameState.start_positions, positions, "Apply start should set positions")
	assert_eq(GameState.game_state, GameState.State.STARTED, "Apply start should set STARTED state")
	assert_eq(GameState.match_phase, GameState.MatchPhase.RITUAL, "Apply start should enter RITUAL phase")
	assert_false(GameState.burrow_open, "Burrow must start closed")

func test_reset_clears_match_and_lobby_state() -> void:
	GameState.is_paused = true
	GameState.hunter_peer_id = 7
	GameState.hunter_peer_ids = [7, 8]
	GameState.room_id = 42
	GameState.start_positions = {1: Vector3(1, 0, 0)}
	GameState.burrow_open = true
	GameState.sunstone_progress = PackedFloat32Array([1.0, 1.0, 1.0, 0.5])
	GameState.escaped_peer_ids = [2]
	GameState.match_phase = GameState.MatchPhase.ENDGAME

	GameState.reset(GameState.State.LOBBY)

	assert_false(GameState.is_paused, "Reset should clear pause")
	assert_eq(GameState.hunter_peer_id, 0, "Reset should clear hunter id")
	assert_true(GameState.hunter_peer_ids.is_empty(), "Reset should clear hunter ids array")
	assert_eq(GameState.room_id, 0, "Reset should clear room id")
	assert_eq(GameState.start_positions.size(), 0, "Reset should clear positions")
	assert_false(GameState.burrow_open, "Reset should close burrow")
	assert_eq(GameState.lit_sunstone_count(), 0, "Reset should zero sunstones")
	assert_true(GameState.escaped_peer_ids.is_empty(), "Reset should clear escaped list")
	assert_eq(GameState.match_phase, GameState.MatchPhase.WAITING, "Reset should restore WAITING phase")
	assert_eq(GameState.game_state, GameState.State.LOBBY, "Reset should set requested state")

func test_start_game_rejects_non_host() -> void:
	_set_peers([1, 2])
	GameState.solo_practice_mode = false
	var result := GameState.start_game()
	assert_eq(result, ERR_UNAUTHORIZED, "Non-host should not be allowed to start game")

func test_start_game_succeeds_in_solo_practice_mode() -> void:
	GameState.solo_practice_mode = true
	GameState.local_role_preference = "knight"
	var result := GameState.start_game()
	assert_eq(result, OK, "Solo practice should start cleanly without network host")
	assert_eq(GameState.game_state, GameState.State.STARTED, "Solo start enters STARTED state")
	assert_eq(GameState.match_phase, GameState.MatchPhase.RITUAL, "Solo start enters RITUAL phase")
	assert_true(GameState.is_peer_hunter(1), "Knight preference assigns local player as hunter")

func test_full_lobby_has_separate_spawns_for_each_hunter_quota() -> void:
	var peers: Array[int] = []
	for index in LocalBackend.MAX_MEMBERS:
		peers.append(index + 1)
	for quota in [1, 2]:
		GameState.hunter_peer_ids = peers.slice(0, quota)
		var starts := GameState._calculate_positions(peers)
		var distinct := {}
		for peer_id in peers:
			distinct[starts[peer_id]] = peer_id
		assert_eq(distinct.size(), peers.size())
