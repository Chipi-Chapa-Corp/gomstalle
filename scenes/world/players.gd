extends Node
class_name WorldPlayerListUtils

const BOT_PEER_START := 9001
const MIN_BOT_MATCH_ACTORS := 6

const GNOME_BOT_NAMES: Array[String] = [
	"Грибник",
	"Фонарщик",
	"Сквозняк",
	"Хитрюга",
	"Топотун",
	"Моховичок",
]

const KNIGHT_BOT_NAMES: Array[String] = [
	"Сэр Бастион",
	"Сэр Латник",
]

var world: Node3D
var _spawned_peer_ids: Array[int] = []
var _bot_peer_ids: Array[int] = []
var _bot_roles: Dictionary = {}
var _bot_names: Dictionary = {}
var _next_bot_peer_id: int = BOT_PEER_START

func _init(target_world: Node3D) -> void:
	world = target_world

func is_world_authority() -> bool:
	if GameState.solo_practice_mode:
		return true
	if NetworkManager.is_host():
		return true
	return world.multiplayer.multiplayer_peer != null and world.multiplayer.is_server()

func spawn_existing_players() -> void:
	if not is_world_authority():
		return
	if GameState.solo_practice_mode:
		_spawn_player(1, _lobby_position_for(0), false, GameState.is_peer_hunter(1))
		return
	var host_id := world.multiplayer.get_unique_id()
	_spawn_player(host_id, _lobby_position_for(0), false, GameState.is_peer_hunter(host_id))
	for ready_peer_id in NetworkManager.get_ready_world_peers():
		handle_client_world_ready(ready_peer_id)

func handle_client_world_ready(peer_id: int) -> void:
	if not is_world_authority():
		return
	_set_world_synchronizer_visibility(peer_id, true)
	if world.has_method("sync_world_state_to_peer"):
		world.call("sync_world_state_to_peer", peer_id)
	var spawn_pos: Vector3 = GameState.start_positions.get(peer_id, _lobby_position_for(_spawned_peer_ids.size()))
	_spawn_player(peer_id, spawn_pos, false, GameState.is_peer_hunter(peer_id))

func handle_player_left(peer_id: int) -> void:
	if not is_world_authority():
		return
	_spawned_peer_ids.erase(peer_id)
	if world.has_method("handle_player_disconnected"):
		world.call("handle_player_disconnected", peer_id)
	var player_node: Node = world.player_container.get_node_or_null(str(peer_id))
	if player_node != null:
		player_node.queue_free()

func handle_peer_list_changed(peers: Array[Dictionary]) -> void:
	if world.has_method("refresh_lobby_peers"):
		world.call("refresh_lobby_peers", peers)

func spawn_bots_for_match(human_peer_ids: Array[int]) -> Array[int]:
	clear_bots()
	if not is_world_authority() or not GameState.fill_with_bots:
		return []
	var target_total := maxi(human_peer_ids.size(), MIN_BOT_MATCH_ACTORS)
	var needed_bots := target_total - human_peer_ids.size()
	if needed_bots <= 0:
		return []

	var hunter_quota := GameState.resolved_hunter_count(target_total)
	var human_hunters := 0
	for human_id in human_peer_ids:
		if GameState.is_peer_hunter(human_id):
			human_hunters += 1
	var needed_bot_hunters := maxi(0, hunter_quota - human_hunters)
	var knight_spawn_index := human_hunters
	var gnome_spawn_index := human_peer_ids.size() - human_hunters

	const BOT_GNOME_LOADOUTS: Array[Array] = [
		[PerkCatalog.GNOME_SOFT_LANDING, PerkCatalog.GNOME_CUTPURSE],
		[PerkCatalog.GNOME_QUICK_SNARE, PerkCatalog.GNOME_IRON_WRIGGLE],
		[PerkCatalog.GNOME_OWL_BLINDSPOT, PerkCatalog.GNOME_DRY_BOOTS],
		[PerkCatalog.GNOME_STEADY_HANDS, PerkCatalog.GNOME_BLACK_MARKET_VIP],
		[PerkCatalog.GNOME_GHOST_HEM, PerkCatalog.GNOME_FAKE_CRANK],
	]
	const BOT_KNIGHT_LOADOUTS: Array[Array] = [
		[PerkCatalog.KNIGHT_SIEGE_BREAKER, PerkCatalog.KNIGHT_PIERCING_BEAM],
		[PerkCatalog.KNIGHT_RUIN_KICK, PerkCatalog.KNIGHT_IRON_LOCK],
		[PerkCatalog.KNIGHT_SNARE_SNAPPER, PerkCatalog.KNIGHT_NO_ESCAPE],
		[PerkCatalog.KNIGHT_PLUNGE_CRUSH, PerkCatalog.KNIGHT_BLOODHOUND],
	]
	var knight_spawn_offset := GameState.match_id % BazaarLayout.KNIGHT_SPAWNS.size()
	var gnome_spawn_offset := (GameState.match_id * 3) % BazaarLayout.GNOME_SPAWNS.size()
	var knight_bot_cursor := 0
	var gnome_bot_cursor := 0

	for bot_slot in range(needed_bots):
		while _spawned_peer_ids.has(_next_bot_peer_id) or human_peer_ids.has(_next_bot_peer_id) or world.player_container.get_node_or_null(str(_next_bot_peer_id)) != null:
			_next_bot_peer_id += 1
		var bot_peer_id := _next_bot_peer_id
		_next_bot_peer_id += 1

		var bot_is_hunter := bot_slot < needed_bot_hunters
		var spawn_pos: Vector3
		var bot_display_name: String
		var archetype := GameState.KnightArchetype.ROYAL_KNIGHT
		var hat_index := gnome_bot_cursor % GnomeRig.HAT_STYLES.size()

		if bot_is_hunter:
			if not GameState.hunter_peer_ids.has(bot_peer_id):
				GameState.hunter_peer_ids.append(bot_peer_id)
			if GameState.hunter_peer_id == 0:
				GameState.hunter_peer_id = bot_peer_id
			spawn_pos = BazaarLayout.KNIGHT_SPAWNS[(knight_spawn_offset + knight_spawn_index) % BazaarLayout.KNIGHT_SPAWNS.size()]
			archetype = (GameState.match_id + knight_bot_cursor) % 4
			GameState.peer_perks[bot_peer_id] = {
				"knight": BOT_KNIGHT_LOADOUTS[(GameState.match_id + knight_bot_cursor) % BOT_KNIGHT_LOADOUTS.size()].duplicate(),
				"gnome": PerkCatalog.default_loadout(false),
			}
			knight_spawn_index += 1
			bot_display_name = KNIGHT_BOT_NAMES[knight_bot_cursor % KNIGHT_BOT_NAMES.size()]
			knight_bot_cursor += 1
		else:
			spawn_pos = BazaarLayout.GNOME_SPAWNS[(gnome_spawn_offset + gnome_spawn_index) % BazaarLayout.GNOME_SPAWNS.size()]
			GameState.peer_perks[bot_peer_id] = {
				"gnome": BOT_GNOME_LOADOUTS[(GameState.match_id + gnome_bot_cursor) % BOT_GNOME_LOADOUTS.size()].duplicate(),
				"knight": PerkCatalog.default_loadout(true),
			}
			gnome_spawn_index += 1
			bot_display_name = GNOME_BOT_NAMES[gnome_bot_cursor % GNOME_BOT_NAMES.size()]
			gnome_bot_cursor += 1

		GameState.start_positions[bot_peer_id] = spawn_pos
		GameState.peer_archetypes[bot_peer_id] = archetype
		GameState.peer_hats[bot_peer_id] = hat_index
		_bot_peer_ids.append(bot_peer_id)
		_bot_roles[bot_peer_id] = bot_is_hunter
		_bot_names[bot_peer_id] = bot_display_name
		_spawn_player(bot_peer_id, spawn_pos, true, bot_is_hunter, archetype, hat_index)

	return _bot_peer_ids.duplicate()

func clear_bots() -> void:
	for bot_peer_id in _bot_peer_ids:
		_spawned_peer_ids.erase(bot_peer_id)
		GameState.remove_peer(bot_peer_id)
		var bot_node: Node = world.player_container.get_node_or_null(str(bot_peer_id))
		if bot_node != null:
			bot_node.queue_free()
	_bot_peer_ids.clear()
	_bot_roles.clear()
	_bot_names.clear()

func reset_human_players_for_lobby() -> void:
	var humans: Array[Node3D] = []
	for child in world.player_container.get_children():
		if not child.is_bot and not child.is_queued_for_deletion():
			humans.append(child)
	humans.sort_custom(func(first: Node3D, second: Node3D) -> bool: return first.peer_id < second.peer_id)
	for slot_index in humans.size():
		humans[slot_index].teleport_to(_lobby_position_for(slot_index), 0)

func is_bot_peer(peer_id: int) -> bool:
	return _bot_peer_ids.has(peer_id)

func get_bot_name(peer_id: int) -> String:
	return String(_bot_names.get(peer_id, "Бот %d" % peer_id))

func get_spawned_peer_ids() -> Array[int]:
	return _spawned_peer_ids.duplicate()

func cleanup() -> void:
	clear_bots()
	_spawned_peer_ids.clear()

func _lobby_position_for(slot_index: int) -> Vector3:
	return BazaarLayout.GNOME_SPAWNS[slot_index % BazaarLayout.GNOME_SPAWNS.size()]

func _set_world_synchronizer_visibility(peer_id: int, is_visible: bool) -> void:
	for interactable in world.get_tree().get_nodes_in_group("interactible"):
		var parent_node := interactable.get_parent()
		if parent_node == null:
			continue
		var synchronizer := parent_node.get_node_or_null("MultiplayerSynchronizer")
		if synchronizer is MultiplayerSynchronizer and synchronizer.is_multiplayer_authority():
			synchronizer.set_visibility_for(peer_id, is_visible)

func _spawn_player(
	peer_id: int,
	spawn_pos: Vector3,
	is_bot: bool,
	is_hunter: bool,
	archetype: int = GameState.KnightArchetype.ROYAL_KNIGHT,
	hat_index: int = 0
) -> void:
	if _spawned_peer_ids.has(peer_id):
		return
	_spawned_peer_ids.append(peer_id)
	var spawn_data: Dictionary = {
		"peer_id": peer_id,
		"position": spawn_pos,
		"is_bot": is_bot,
		"is_hunter": is_hunter,
		"name": get_bot_name(peer_id) if is_bot else NetworkManager.get_peer_name(peer_id),
	}
	if is_bot:
		spawn_data["archetype"] = archetype
		spawn_data["hat_index"] = hat_index
	Spawner.spawn_entity("player", spawn_data)
