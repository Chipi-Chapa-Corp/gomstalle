extends Node

@onready var world_scene := "res://scenes/world/scene.tscn"
@onready var main_scene := "res://scenes/main/scene.tscn"

const SUNSTONES_REQUIRED := 3
const NIGHT_DURATION := 240.0
const ENDGAME_DURATION := 40.0
const BURROW_ESCAPE_RADIUS := 2.6
const MAX_CAPTURES_BEFORE_SPIRIT := 3

signal state_changed(state: State)
signal match_phase_changed(phase: MatchPhase)
signal loadouts_changed()
signal match_settings_changed()
signal match_finished(gnomes_won: bool, summary: Dictionary)

enum State {
	IDLE,
	LOBBY,
	STARTED,
}

enum MatchPhase {
	WAITING,
	RITUAL,
	ENDGAME,
	FINISHED,
}

enum KnightArchetype {
	OLD_MOSS,
	CRAG_HOWLER,
	BOG_LEAPER,
	ROYAL_KNIGHT,
}

var is_paused: bool = false
var hunter_peer_id: int = 0
var hunter_peer_ids: Array[int] = []
var room_id: int = 0
var game_state: State = State.IDLE
var match_phase: MatchPhase = MatchPhase.WAITING
var match_id := 0
var start_positions: Dictionary = {}
var peer_perks: Dictionary = {}
var peer_roles: Dictionary = {}
var peer_archetypes: Dictionary = {}
var peer_hats: Dictionary = {}
var desired_hunter_count: int = 0
var fill_with_bots: bool = true
var solo_practice_mode: bool = false
var target_player_count: int = 6
var solo_session: bool = false
var local_role_preference: String = "auto"
var local_knight_archetype: int = KnightArchetype.ROYAL_KNIGHT
var local_gnome_hat: int = 0
var local_gnome_perks: Array[StringName] = PerkCatalog.default_loadout(false)
var local_knight_perks: Array[StringName] = PerkCatalog.default_loadout(true)

var sunstone_progress: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var burrow_open: bool = false
var phase_timer: float = NIGHT_DURATION
var escaped_peer_ids: Array[int] = []
var captured_counts: Dictionary = {}
var match_winner: String = ""
var last_match_summary: Dictionary = {}

var _pending_lobby_request := false

func _ready() -> void:
	NetworkManager.server_disconnected.connect(_on_server_disconnected)
	NetworkManager.player_joined.connect(_send_local_loadout)
	NetworkManager.player_left.connect(remove_peer)

func create_and_join_lobby(callback: Callable) -> void:
	if _pending_lobby_request:
		return
	solo_practice_mode = false
	solo_session = false
	target_player_count = LocalBackend.MAX_MEMBERS
	NetworkManager.protocol_version = NetworkManager.PROTOCOL_VERSION
	_pending_lobby_request = true
	NetworkManager.lobby_created.connect(func(error):
		_pending_lobby_request = false
		if error:
			push_error("Failed to create lobby: %s" % error)
			callback.call(false)
			return
		NetworkManager.set_lobby_open(true)
		room_id = NetworkManager.current_lobby_id()
		callback.call(true), Object.CONNECT_ONE_SHOT)
	NetworkManager.create_lobby()

func join_lobby(lobby_id: int, callback: Callable) -> void:
	if _pending_lobby_request:
		return
	solo_practice_mode = false
	solo_session = false
	NetworkManager.protocol_version = NetworkManager.PROTOCOL_VERSION
	_pending_lobby_request = true
	GameState.room_id = lobby_id
	NetworkManager.lobby_joined.connect(func(error):
		_pending_lobby_request = false
		if error:
			push_error("Failed to join lobby: %s" % error)
			callback.call(false)
			return
		NetworkManager.complete_handshake()
		room_id = NetworkManager.current_lobby_id()
		callback.call(true), Object.CONNECT_ONE_SHOT)
	NetworkManager.join_lobby(lobby_id)

func start_solo_practice(play_as_knight: bool) -> void:
	NetworkManager.reset()
	Spawner.reset_path()
	reset(State.IDLE)
	solo_practice_mode = true
	fill_with_bots = true
	local_role_preference = "knight" if play_as_knight else "gnome"
	enter_lobby()

func enter_lobby() -> void:
	get_tree().change_scene_to_file(world_scene)
	_set_state(State.LOBBY)
	set_local_perks(false, local_gnome_perks)

func is_peer_hunter(target_peer_id: int) -> bool:
	return hunter_peer_ids.has(target_peer_id) or target_peer_id == hunter_peer_id

func resolved_hunter_count(total_players: int) -> int:
	if desired_hunter_count == 1:
		return 1
	if desired_hunter_count == 2:
		return 2 if total_players >= 3 else 1
	return 2 if total_players >= 6 else 1

static func required_escapes(total_gnomes: int) -> int:
	return maxi(1, ceili(float(total_gnomes) * 0.5))

static func outnumbered_knight_scaling(gnome_count: int, hunter_count: int) -> Dictionary:
	var ratio := 2.0 if hunter_count <= 0 else float(maxi(gnome_count, 1)) / float(hunter_count)
	var excess := clampf(ratio - 2.0, 0.0, 2.5)
	return {
		"speed_mult": 1.0 + excess * 0.038,
		"carry_slow_mult": clampf(1.0 - excess * 0.32, 0.30, 1.0),
		"power_cd_mult": clampf(1.0 - excess * 0.075, 0.80, 1.0),
	}

func set_local_perks(is_knight: bool, perks: Array) -> void:
	var clean := PerkCatalog.sanitize_loadout(is_knight, perks)
	if is_knight:
		local_knight_perks = clean
	else:
		local_gnome_perks = clean
	var local_id := _local_peer_id()
	peer_perks[local_id] = {
		"gnome": local_gnome_perks.duplicate(),
		"knight": local_knight_perks.duplicate(),
	}
	peer_roles[local_id] = local_role_preference
	peer_archetypes[local_id] = local_knight_archetype
	peer_hats[local_id] = local_gnome_hat
	loadouts_changed.emit()
	if not solo_practice_mode and not multiplayer.get_peers().is_empty():
		_send_local_loadout(MultiplayerPeer.TARGET_PEER_BROADCAST)

func _send_local_loadout(target_peer_id: int) -> void:
	if game_state == State.LOBBY:
		_sync_peer_loadout.rpc_id(target_peer_id, _local_peer_id(), _names_to_strings(local_gnome_perks), _names_to_strings(local_knight_perks), local_role_preference, local_knight_archetype, local_gnome_hat)

func remove_peer(peer_id: int) -> void:
	peer_perks.erase(peer_id)
	peer_roles.erase(peer_id)
	peer_archetypes.erase(peer_id)
	peer_hats.erase(peer_id)
	start_positions.erase(peer_id)
	hunter_peer_ids.erase(peer_id)
	hunter_peer_id = hunter_peer_ids[0] if not hunter_peer_ids.is_empty() else 0

func get_peer_perks(target_peer_id: int, is_knight: bool) -> Array[StringName]:
	var entry: Dictionary = peer_perks.get(target_peer_id, {})
	var key := "knight" if is_knight else "gnome"
	if entry.has(key):
		return PerkCatalog.sanitize_loadout(is_knight, entry[key])
	if target_peer_id == _local_peer_id():
		return local_knight_perks if is_knight else local_gnome_perks
	return PerkCatalog.default_loadout(is_knight)

func has_pending_local_profile() -> bool:
	if game_state != State.STARTED or solo_practice_mode:
		return false
	var local_id := _local_peer_id()
	return (
		peer_roles.get(local_id, "auto") != local_role_preference
		or peer_archetypes.get(local_id, KnightArchetype.ROYAL_KNIGHT) != local_knight_archetype
		or peer_hats.get(local_id, 0) != local_gnome_hat
		or get_peer_perks(local_id, false) != local_gnome_perks
		or get_peer_perks(local_id, true) != local_knight_perks
	)

func start_game() -> Error:
	if not solo_practice_mode and not NetworkManager.is_host():
		return ERR_UNAUTHORIZED
	var peer_ids: Array[int] = []
	if solo_practice_mode:
		peer_ids.append(1)
	else:
		peer_ids = NetworkManager.get_connected_peer_ids()
	if peer_ids.is_empty():
		return FAILED
	if not fill_with_bots and peer_ids.size() < 2:
		return ERR_UNAVAILABLE
	for previous_id in peer_hats.keys():
		if not peer_ids.has(previous_id):
			remove_peer(previous_id)
	var total_actors := maxi(peer_ids.size(), WorldPlayerListUtils.MIN_BOT_MATCH_ACTORS) if fill_with_bots else peer_ids.size()
	var hunter_quota := resolved_hunter_count(total_actors)
	hunter_peer_ids = _pick_hunters(peer_ids, hunter_quota)
	hunter_peer_id = hunter_peer_ids[0] if not hunter_peer_ids.is_empty() else 0
	_calculate_positions(peer_ids)
	match_id += 1
	if not solo_practice_mode:
		for peer_id in peer_ids:
			if not peer_perks.has(peer_id):
				peer_perks[peer_id] = {"gnome": PerkCatalog.default_loadout(false), "knight": PerkCatalog.default_loadout(true)}
				peer_archetypes[peer_id] = KnightArchetype.ROYAL_KNIGHT
				peer_hats[peer_id] = absi(peer_id) % GnomeRig.HAT_STYLES.size()
		NetworkManager.set_match_started(true)
		_notify_game_start.rpc(match_id, hunter_peer_ids, start_positions, peer_perks, peer_archetypes, peer_hats, peer_roles)
	_apply_game_start(hunter_peer_ids, start_positions, peer_perks)
	return OK

func lit_sunstone_count() -> int:
	var count := 0
	for progress in sunstone_progress:
		if progress >= 1.0:
			count += 1
	return count

func set_match_phase(next_phase: MatchPhase) -> void:
	if match_phase == next_phase:
		return
	match_phase = next_phase
	if next_phase == MatchPhase.ENDGAME:
		burrow_open = true
		phase_timer = ENDGAME_DURATION
	match_phase_changed.emit(match_phase)

func finish_match(gnomes_won: bool, reason: String, extra_stats: Dictionary = {}) -> void:
	if match_phase == MatchPhase.FINISHED:
		return
	var summary := {
		"gnomes_won": gnomes_won,
		"reason": reason,
		"sunstones": lit_sunstone_count(),
		"escaped": escaped_peer_ids.size(),
	}
	for stat_key in extra_stats.keys():
		summary[stat_key] = extra_stats[stat_key]
	if not solo_practice_mode and NetworkManager.is_host():
		rpc("_notify_match_finished", gnomes_won, summary)
	_apply_match_finished(gnomes_won, summary)

func return_to_lobby() -> Error:
	if not solo_practice_mode and not NetworkManager.is_host():
		return ERR_UNAUTHORIZED
	if not solo_practice_mode:
		NetworkManager.set_match_started(false)
		rpc("_notify_return_to_lobby")
	_apply_return_to_lobby()
	return OK

func reset(state: State) -> void:
	is_paused = false
	_pending_lobby_request = false
	peer_perks.clear()
	peer_roles.clear()
	peer_archetypes.clear()
	peer_hats.clear()
	start_positions.clear()
	hunter_peer_id = 0
	hunter_peer_ids.clear()
	room_id = 0
	burrow_open = false
	phase_timer = NIGHT_DURATION
	sunstone_progress = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	escaped_peer_ids.clear()
	captured_counts.clear()
	match_winner = ""
	last_match_summary.clear()
	match_phase = MatchPhase.WAITING
	_set_state(state)

func quit(_multiplayer_api: MultiplayerAPI) -> void:
	NetworkManager.reset()
	Spawner.reset_path()
	solo_practice_mode = false
	reset(State.IDLE)
	get_tree().change_scene_to_file(main_scene)

func set_local_paused(new_is_paused: bool) -> void:
	is_paused = new_is_paused

func _on_server_disconnected() -> void:
	if game_state == State.IDLE:
		return
	Spawner.reset_path()
	solo_practice_mode = false
	reset(State.IDLE)
	get_tree().change_scene_to_file(main_scene)

func _set_state(state: State) -> void:
	game_state = state
	state_changed.emit(game_state)

func _local_peer_id() -> int:
	if solo_practice_mode or multiplayer.multiplayer_peer == null:
		return 1
	return multiplayer.get_unique_id()

func _names_to_strings(items: Array[StringName]) -> PackedStringArray:
	var result := PackedStringArray()
	for item in items:
		result.append(String(item))
	return result

@rpc("any_peer", "call_remote", "reliable")
func _sync_peer_loadout(sender_peer_id: int, gnome_list: PackedStringArray, knight_list: PackedStringArray, role_pref: String, archetype: int, hat_index: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender != 0 and (sender != sender_peer_id or game_state == State.STARTED):
		return
	peer_perks[sender_peer_id] = {
		"gnome": PerkCatalog.sanitize_loadout(false, Array(gnome_list)),
		"knight": PerkCatalog.sanitize_loadout(true, Array(knight_list)),
	}
	peer_roles[sender_peer_id] = role_pref if role_pref in ["gnome", "knight"] else "auto"
	peer_archetypes[sender_peer_id] = clampi(archetype, KnightArchetype.OLD_MOSS, KnightArchetype.ROYAL_KNIGHT)
	peer_hats[sender_peer_id] = clampi(hat_index, 0, GnomeRig.HAT_STYLES.size() - 1)
	loadouts_changed.emit()

@rpc("authority", "call_remote", "reliable")
func _notify_game_start(round_id: int, new_hunter_ids: Array, new_positions: Dictionary, synced_perks: Dictionary, archetypes: Dictionary, hats: Dictionary, roles: Dictionary) -> void:
	match_id = round_id
	peer_archetypes = archetypes
	peer_hats = hats
	peer_roles = roles
	var typed_hunters: Array[int] = []
	for item in new_hunter_ids:
		typed_hunters.append(int(item))
	_apply_game_start(typed_hunters, new_positions, synced_perks)

@rpc("authority", "call_remote", "reliable")
func _notify_match_finished(gnomes_won: bool, summary: Dictionary) -> void:
	_apply_match_finished(gnomes_won, summary)

@rpc("authority", "call_remote", "reliable")
func _notify_return_to_lobby() -> void:
	_apply_return_to_lobby()

func _apply_game_start(new_hunter_ids: Array[int], new_positions: Dictionary, synced_perks: Dictionary) -> void:
	is_paused = false
	hunter_peer_ids = new_hunter_ids.duplicate()
	hunter_peer_id = hunter_peer_ids[0] if not hunter_peer_ids.is_empty() else 0
	start_positions = new_positions.duplicate()
	peer_perks = synced_perks.duplicate(true)
	burrow_open = false
	phase_timer = NIGHT_DURATION
	sunstone_progress = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	escaped_peer_ids.clear()
	captured_counts.clear()
	match_winner = ""
	last_match_summary.clear()
	match_phase = MatchPhase.RITUAL
	match_phase_changed.emit(match_phase)
	_set_state(State.STARTED)

func _apply_match_finished(gnomes_won: bool, summary: Dictionary) -> void:
	if match_phase == MatchPhase.FINISHED:
		return
	is_paused = false
	match_winner = "gnomes" if gnomes_won else "knights"
	match_phase = MatchPhase.FINISHED
	last_match_summary = summary.duplicate(true)
	match_phase_changed.emit(match_phase)
	match_finished.emit(gnomes_won, last_match_summary)

func _apply_return_to_lobby() -> void:
	match_id += 1
	is_paused = false
	hunter_peer_id = 0
	hunter_peer_ids.clear()
	start_positions.clear()
	burrow_open = false
	phase_timer = NIGHT_DURATION
	sunstone_progress = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	escaped_peer_ids.clear()
	captured_counts.clear()
	match_winner = ""
	last_match_summary.clear()
	match_phase = MatchPhase.WAITING
	match_phase_changed.emit(match_phase)
	_set_state(State.LOBBY)
	if not solo_practice_mode:
		set_local_perks(false, local_gnome_perks)

func _pick_hunters(peer_ids: Array[int], hunter_quota: int) -> Array[int]:
	var chosen: Array[int] = []
	var preferred_knights: Array[int] = []
	var flexible_peers: Array[int] = []
	var preferred_gnomes: Array[int] = []
	var local_id := _local_peer_id()
	peer_roles[local_id] = local_role_preference
	for candidate_id in peer_ids:
		var pref: String = peer_roles.get(candidate_id, "auto")
		if pref == "knight":
			preferred_knights.append(candidate_id)
		elif pref == "gnome":
			preferred_gnomes.append(candidate_id)
		else:
			flexible_peers.append(candidate_id)
	preferred_knights.shuffle()
	flexible_peers.shuffle()
	for candidate_id in preferred_knights:
		if chosen.size() < hunter_quota:
			chosen.append(candidate_id)
	for candidate_id in flexible_peers:
		if chosen.size() < hunter_quota:
			chosen.append(candidate_id)
	var bot_slots := maxi(0, WorldPlayerListUtils.MIN_BOT_MATCH_ACTORS - peer_ids.size()) if fill_with_bots else 0
	preferred_gnomes.shuffle()
	for candidate_id in preferred_gnomes:
		if chosen.size() + bot_slots < hunter_quota:
			chosen.append(candidate_id)
	return chosen

func _calculate_positions(peer_ids: Array[int]) -> Dictionary:
	start_positions.clear()
	var knight_index := 0
	var gnome_index := 0
	for target_peer_id in peer_ids:
		if is_peer_hunter(target_peer_id):
			start_positions[target_peer_id] = BazaarLayout.KNIGHT_SPAWNS[knight_index % BazaarLayout.KNIGHT_SPAWNS.size()]
			knight_index += 1
		else:
			start_positions[target_peer_id] = BazaarLayout.GNOME_SPAWNS[gnome_index % BazaarLayout.GNOME_SPAWNS.size()]
			gnome_index += 1
	return start_positions
