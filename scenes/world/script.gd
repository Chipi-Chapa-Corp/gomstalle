extends Node3D

const SunRelic := preload("res://scenes/actors/sun_relic.gd")
const SUNSTONE_CHARGE_DURATION := 23.0
const SUNSTONE_INTERACT_RADIUS := 2.95
const RELIC_DEPOSIT_BONUS := 0.30
const CATALYST_BONUS := 0.30
const RELIC_PICKUP_RADIUS := 2.4
const SKILL_CHECK_INTERVAL := 5.5
const SKILL_CHECK_READY_TIMEOUT := 0.5
const SKILL_CHECK_MAX_DRIFT := 0.15
const SKILL_CHECK_SPEED := 0.92
const SKILL_CHECK_BASE_ZONE := 0.16
const SKILL_CHECK_GREAT_WIDTH := 0.048
const SKILL_CHECK_MISS_PENALTY := 0.05

const BAG_CAPTURE_RADIUS := 2.45
const BAG_UNTIE_DURATION := 1.00
const BAG_UNTIE_RADIUS := 2.55
const BAG_SHOVE_RADIUS := 2.35
const BAG_SHOVE_STUN := 0.45
const PEN_STASH_RADIUS := 3.1
const PEN_AUTO_STASH_RADIUS := 1.85
const PEN_UNLOCK_DURATION := 2.5
const PEN_UNLOCK_RADIUS := 3.25
const PEN_REMOTE_PING_DISTANCE := 14.0
const PEN_SELF_LOCKPICK_DURATION := 15.0
const PEN_LOCKPICK_GUARD_RADIUS := 6.0
const BURROW_WARMUP_DURATION := 3.5
const FREEZE_NERVE_DURATION := 9.0
const FREEZE_NERVE_RADIUS := 6.5
const STATUE_SHATTER_STUN := 1.5
const STATUE_HIT_RADIUS := 2.45

const WRIGGLE_STEP := 0.125
const WRIGGLE_BREAK_STUN := 1.6
const BLOODHOUND_PING_INTERVAL := 1.5
const PLUNGE_SHOCKWAVE_RADIUS := 2.5
const PLUNGE_SHOCKWAVE_DURATION := 2.2
const PLUNGE_SHOCKWAVE_SLOW := 0.58
const NET_STUN_RADIUS := 4.5
const NET_STUN_DURATION := 2.8

const SNAPSHOT_SYNC_INTERVAL := 0.1
const MAX_SNAPSHOT_BYTES := 32 * 1024
const HUD_REFRESH_INTERVAL := 0.05

const COLOR_GOLD := Color("f3c465")
const COLOR_GNOME := Color("4de094")
const COLOR_KNIGHT := Color("f4665c")
const COLOR_CYAN := Color("57dcf2")
const COLOR_PURPLE := Color("be86ff")

var player_container: Node3D
var bazaar_map: Node3D
var clue_effects: Node3D
var interactables_controller: Node3D
var side_npcs_controller: Node3D
var match_hud: CanvasLayer
var player_list_utils: WorldPlayerListUtils
var bots_controller: BotsController

var _relic_root: Node3D
var _relic_nodes: Array[Node3D] = []
var _relic_available: Array[bool] = []
var _sunstone_spark_timers: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _pen_unlock_progress: float = 0.0
var _pen_self_lockpick_progress: float = 0.0
var _pen_remote_ping_cd: float = 0.0
var _bag_rescue_progress: Dictionary = {}
var _wriggle_progress: Dictionary = {}
var _skill_check_cooldowns: Dictionary = {}
var _active_skill_checks: Dictionary = {}
var _skill_check_serial := 0
var _last_attempted_check := 0
var _active_reveals: Array[Dictionary] = []
var _active_noise_pings: Array[Dictionary] = []
var _delayed_pings: Array[Dictionary] = []
var _bloodhound_timers: Dictionary = {}
var _curtain_touch_cooldowns: Dictionary = {}

var _gnome_buff_timer: float = 0.0
var _knight_buff_timer: float = 0.0
var _burrow_warmup_timer: float = 0.0
var _match_elapsed: float = 0.0
var _total_captures: int = 0
var _snapshot_accumulator: float = 0.0
var _hud_accumulator: float = 0.0
var _pending_profile_shown := false
var _relic_anim_time: float = 0.0
var _practice_paused := false
var _cached_lobby_peers: Array[Dictionary] = []

func _ready() -> void:
	player_container = Node3D.new()
	player_container.name = "Players"
	add_child(player_container)
	player_container.child_entered_tree.connect(_on_player_node_entered)

	_mount_subsystem_nodes()
	_build_relic_nodes()

	player_list_utils = WorldPlayerListUtils.new(self)
	player_list_utils.name = "PlayerListUtils"
	add_child(player_list_utils)

	bots_controller = BotsController.new()
	bots_controller.name = "BotsController"
	add_child(bots_controller)

	Spawner.set_path(player_container.get_path())
	NetworkManager.client_world_ready.connect(player_list_utils.handle_client_world_ready)
	NetworkManager.player_left.connect(player_list_utils.handle_player_left)
	NetworkManager.peer_list_changed.connect(player_list_utils.handle_peer_list_changed)
	GameState.state_changed.connect(_on_game_state_changed)
	GameState.match_phase_changed.connect(_on_match_phase_changed)
	GameState.match_finished.connect(_on_match_finished)
	GameState.loadouts_changed.connect(_on_loadouts_changed)

	_cached_lobby_peers = NetworkManager.connected_players_metadata.duplicate(true)

	if GameState.solo_practice_mode:
		player_list_utils.spawn_existing_players()
		match_hud.set_hud_visible(true)
		call_deferred("_on_start_pressed")
	elif player_list_utils.is_world_authority():
		player_list_utils.spawn_existing_players()
		match_hud.set_hud_visible(false)
		match_hud.show_lobby_panel(true, _cached_lobby_peers, _on_start_pressed, _on_quit_pressed)
		_refresh_start_readiness()
	else:
		match_hud.set_hud_visible(false)
		match_hud.show_lobby_panel(false, _cached_lobby_peers, _on_start_pressed, _on_quit_pressed)
		NetworkManager.notify_world_loaded()

func _exit_tree() -> void:
	if _practice_paused:
		get_tree().paused = false
		GameState.set_local_paused(false)
	if NetworkManager.client_world_ready.is_connected(player_list_utils.handle_client_world_ready):
		NetworkManager.client_world_ready.disconnect(player_list_utils.handle_client_world_ready)
	if NetworkManager.player_left.is_connected(player_list_utils.handle_player_left):
		NetworkManager.player_left.disconnect(player_list_utils.handle_player_left)
	if NetworkManager.peer_list_changed.is_connected(player_list_utils.handle_peer_list_changed):
		NetworkManager.peer_list_changed.disconnect(player_list_utils.handle_peer_list_changed)
	if GameState.state_changed.is_connected(_on_game_state_changed):
		GameState.state_changed.disconnect(_on_game_state_changed)
	if GameState.match_phase_changed.is_connected(_on_match_phase_changed):
		GameState.match_phase_changed.disconnect(_on_match_phase_changed)
	if GameState.match_finished.is_connected(_on_match_finished):
		GameState.match_finished.disconnect(_on_match_finished)
	if GameState.loadouts_changed.is_connected(_on_loadouts_changed):
		GameState.loadouts_changed.disconnect(_on_loadouts_changed)
	if player_list_utils != null:
		player_list_utils.cleanup()

func _refresh_start_readiness() -> bool:
	if match_hud == null or not player_list_utils.is_world_authority():
		return false
	var players := NetworkManager.get_connected_peer_ids()
	var loaded := true
	for peer_id in players:
		if _find_player(peer_id) == null:
			loaded = false
			break
	var enough := GameState.fill_with_bots or players.size() >= 2
	match_hud.set_start_readiness(loaded, enough)
	return loaded and enough

func _on_start_pressed() -> void:
	if not _refresh_start_readiness():
		return
	var result := GameState.start_game()
	if result == ERR_UNAVAILABLE:
		match_hud.push_toast("Дождитесь второго игрока или включите ботов.", COLOR_GOLD)
	elif result != OK:
		push_error("Failed to start match: %s" % error_string(result))

func _on_quit_pressed() -> void:
	_set_pause_menu_open(false)
	GameState.quit(multiplayer)

func _on_replay_pressed() -> void:
	if not player_list_utils.is_world_authority():
		return
	_set_pause_menu_open(false)
	_on_start_pressed()

func _on_return_to_lobby_pressed() -> void:
	if not player_list_utils.is_world_authority():
		return
	_set_pause_menu_open(false)
	var result := GameState.return_to_lobby()
	if result != OK:
		push_error("Failed to return to lobby: %s" % error_string(result))

func _set_pause_menu_open(open: bool) -> void:
	GameState.set_local_paused(open)
	if _practice_paused or GameState.solo_practice_mode:
		_practice_paused = open
		get_tree().paused = open
	if match_hud != null:
		if open:
			var lobby_cb := Callable(self, "_on_return_to_lobby_pressed") if player_list_utils.is_world_authority() else Callable()
			match_hud.show_pause_menu(Callable(self, "_on_resume_pressed"), lobby_cb, Callable(self, "_on_quit_pressed"))
		else:
			match_hud.hide_pause_menu()
	if DisplayServer.get_name() != "headless":
		var should_capture := not open and GameState.game_state == GameState.State.STARTED and GameState.match_phase != GameState.MatchPhase.FINISHED
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if should_capture else Input.MOUSE_MODE_VISIBLE)

func _on_resume_pressed() -> void:
	_set_pause_menu_open(false)

func _resolved_lobby_peers() -> Array[Dictionary]:
	if GameState.solo_practice_mode and _cached_lobby_peers.is_empty():
		return [{"peer_id": 1, "name": "Вы"}]
	return _cached_lobby_peers

func refresh_lobby_peers(peers: Array[Dictionary]) -> void:
	_cached_lobby_peers = peers.duplicate(true)
	if GameState.game_state == GameState.State.LOBBY and match_hud != null:
		match_hud.show_lobby_panel(player_list_utils.is_world_authority(), _resolved_lobby_peers(), _on_start_pressed, _on_quit_pressed)
	_refresh_start_readiness()

func handle_player_disconnected(disconnected_peer_id: int) -> void:
	if GameState.match_phase not in [GameState.MatchPhase.RITUAL, GameState.MatchPhase.ENDGAME]:
		return
	_bag_rescue_progress.erase(disconnected_peer_id)
	_wriggle_progress.erase(disconnected_peer_id)
	_skill_check_cooldowns.erase(disconnected_peer_id)
	_active_skill_checks.erase(disconnected_peer_id)
	_bloodhound_timers.erase(disconnected_peer_id)
	var has_gnomes := false
	var has_knights := false
	for actor in _get_all_players():
		if actor.peer_id == disconnected_peer_id:
			continue
		if actor.is_hunter:
			has_knights = true
		else:
			has_gnomes = true
		if int(actor.carried_victim_id) == disconnected_peer_id:
			actor.set_carrying_victim(-1, 0.0)
	var leaver := _find_player(disconnected_peer_id)
	if leaver != null:
		if int(leaver.carried_victim_id) != -1:
			_release_carried_gnome(leaver, null)
		_return_held_relic(leaver)
	if (not has_gnomes or not has_knights) and GameState.escaped_peer_ids.is_empty():
		_cancel_empty_match.call_deferred(GameState.match_id)

func _cancel_empty_match(round_id: int) -> void:
	if round_id != GameState.match_id or GameState.match_phase not in [GameState.MatchPhase.RITUAL, GameState.MatchPhase.ENDGAME] or not _is_online_authority():
		return
	GameState.return_to_lobby()
	_broadcast_toast("Соперник вышел. Охота прервана.", COLOR_GOLD)

func sync_world_state_to_peer(target_peer_id: int) -> void:
	if not _is_online_authority():
		return
	if GameState.game_state == GameState.State.LOBBY and match_hud != null:
		match_hud._update_lobby_balance()
	if interactables_controller != null:
		interactables_controller.sync_to_peer(target_peer_id)
	if GameState.game_state == GameState.State.LOBBY:
		_sync_lobby_round.rpc_id(target_peer_id, GameState.match_id)
		return
	_rpc_apply_match_snapshot.rpc_id(target_peer_id, _build_match_snapshot(), _active_skill_checks.get(target_peer_id, {}))
	if GameState.match_phase == GameState.MatchPhase.FINISHED and not GameState.last_match_summary.is_empty():
		GameState._notify_match_finished.rpc_id(target_peer_id, bool(GameState.last_match_summary.get("gnomes_won", false)), GameState.last_match_summary)

@rpc("authority", "call_remote", "reliable")
func _sync_lobby_round(round_id: int) -> void:
	if GameState.game_state == GameState.State.LOBBY:
		GameState.match_id = round_id

func _unhandled_input(event: InputEvent) -> void:
	if GameState.game_state != GameState.State.STARTED or GameState.match_phase == GameState.MatchPhase.FINISHED:
		return
	if event.is_action_pressed("menu"):
		_set_pause_menu_open(not GameState.is_paused)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("jump") and not GameState.is_paused:
		var local_id := _local_peer_id()
		if _active_skill_checks.has(local_id):
			_find_player(local_id).consumed_jump = true
			_resolve_skill_check_attempt(local_id)
			get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	_animate_relics(delta)
	_step_local_visuals(delta)

	if GameState.game_state != GameState.State.STARTED:
		return

	var active_phase := GameState.match_phase == GameState.MatchPhase.RITUAL or GameState.match_phase == GameState.MatchPhase.ENDGAME
	if player_list_utils.is_world_authority() and active_phase:
		_step_authoritative_match(delta)

	_hud_accumulator += delta
	if _hud_accumulator >= HUD_REFRESH_INTERVAL:
		_hud_accumulator = 0.0
		_refresh_local_hud()
	_refresh_skill_check()
	_refresh_local_markers()

func _mount_subsystem_nodes() -> void:
	var map_script: Script = load("res://scenes/map/bazaar_map.gd")
	if map_script != null:
		bazaar_map = map_script.new()
		bazaar_map.name = "BazaarMap"
		add_child(bazaar_map)

	var clue_script: Script = load("res://scenes/actors/clue_effects.gd")
	if clue_script != null:
		clue_effects = clue_script.new()
		clue_effects.name = "ClueEffects"
		add_child(clue_effects)

	var interactables_script: Script = load("res://scenes/mechanics/interactables_controller.gd")
	if interactables_script != null:
		interactables_controller = interactables_script.new()
		interactables_controller.name = "InteractablesController"
		add_child(interactables_controller)
		interactables_controller.noise_event.connect(_on_interactable_noise_event)
		interactables_controller.snare_triggered.connect(_on_snare_triggered)

	var npcs_script: Script = load("res://scenes/npcs/side_npcs_controller.gd")
	if npcs_script != null:
		side_npcs_controller = npcs_script.new()
		side_npcs_controller.name = "SideNpcsController"
		add_child(side_npcs_controller)
		side_npcs_controller.npc_announcement.connect(_on_npc_announcement)
		side_npcs_controller.reveal_requested.connect(_on_npc_reveal_requested)
		side_npcs_controller.gadget_granted.connect(_on_npc_gadget_granted)
		side_npcs_controller.global_buff_applied.connect(_on_npc_global_buff_applied)

	var hud_script: Script = load("res://scenes/ui/match_hud.gd")
	if hud_script != null:
		match_hud = hud_script.new()
		match_hud.name = "MatchHud"
		add_child(match_hud)

func _build_relic_nodes() -> void:
	_relic_root = Node3D.new()
	_relic_root.name = "Relics"
	add_child(_relic_root)
	_relic_nodes.clear()
	_relic_available.clear()

	for relic_index in range(BazaarLayout.RELIC_SPAWNS.size()):
		var holder := Node3D.new()
		holder.name = "Relic_%d" % relic_index
		holder.position = BazaarLayout.RELIC_SPAWNS[relic_index] + Vector3(0.0, 0.65, 0.0)
		_relic_root.add_child(holder)

		var mesh_node := MeshInstance3D.new()
		mesh_node.mesh = SunRelic.mesh()
		holder.add_child(mesh_node)

		var light := OmniLight3D.new()
		light.light_color = COLOR_GOLD
		light.light_energy = 1.6
		light.omni_range = 4.2
		holder.add_child(light)

		_relic_nodes.append(holder)
		_relic_available.append(true)

func _animate_relics(delta: float) -> void:
	_relic_anim_time += delta
	for relic_index in range(_relic_nodes.size()):
		var holder := _relic_nodes[relic_index]
		holder.visible = not GameState.burrow_open and relic_index < _relic_available.size() and _relic_available[relic_index]
		if holder.visible:
			var base_pos: Vector3 = BazaarLayout.RELIC_SPAWNS[relic_index]
			holder.position.y = base_pos.y + 0.68 + sin(_relic_anim_time * 2.4 + float(relic_index) * 1.1) * 0.14
			holder.rotation.y += delta * 1.4

func _step_local_visuals(delta: float) -> void:
	var local_player := _find_player(_local_peer_id())
	if local_player != null and interactables_controller != null:
		interactables_controller.update_snare_visibility(local_player.global_position, local_player.is_hunter)

	if not player_list_utils.is_world_authority():
		_tick_ephemeral_lists(delta)
		_step_carried_gnomes(_get_all_players())
		var check: Dictionary = _active_skill_checks.get(_local_peer_id(), {})
		if not check.is_empty():
			check["cursor"] = minf(1.0, float(check["cursor"]) + SKILL_CHECK_SPEED * delta)

func _on_player_node_entered(node: Node) -> void:
	if not node.has_signal("action_requested"):
		return
	if not node.action_requested.is_connected(_on_player_action_requested):
		node.action_requested.connect(_on_player_action_requested)
	if not node.footprint_stepped.is_connected(_on_player_footprint_stepped):
		node.footprint_stepped.connect(_on_player_footprint_stepped)
	if not node.afk_giggled.is_connected(_on_player_afk_giggled):
		node.afk_giggled.connect(_on_player_afk_giggled)
	if not node.plunge_shockwave.is_connected(_on_player_plunge_shockwave):
		node.plunge_shockwave.connect(_on_player_plunge_shockwave)
	call_deferred("_sync_local_loadout_hud")
	if GameState.game_state == GameState.State.LOBBY:
		_refresh_start_readiness.call_deferred()

func _on_game_state_changed(state: GameState.State) -> void:
	if state != GameState.State.STARTED:
		GameState.set_local_paused(false)
		if side_npcs_controller != null:
			side_npcs_controller.stop_match_clock()
		_reset_match_runtime_state()
		if state == GameState.State.LOBBY:
			player_list_utils.clear_bots()
			player_list_utils.reset_human_players_for_lobby()
		if match_hud != null:
			match_hud.set_hud_visible(false)
			match_hud.hide_pause_menu()
			match_hud.hide_results()
			if state == GameState.State.LOBBY:
				match_hud.show_lobby_panel(player_list_utils.is_world_authority(), _resolved_lobby_peers(), _on_start_pressed, _on_quit_pressed)
				_refresh_start_readiness()
		return

	GameState.set_local_paused(false)
	_reset_match_runtime_state()
	if match_hud != null:
		match_hud.hide_lobby_panel()
		match_hud.hide_pause_menu()
		match_hud.hide_results()
		match_hud.set_hud_visible(true)

	if player_list_utils.is_world_authority():
		var human_ids: Array[int] = []
		if GameState.solo_practice_mode:
			human_ids.append(1)
		else:
			human_ids = NetworkManager.get_connected_peer_ids()
		player_list_utils.spawn_bots_for_match(human_ids)
		if side_npcs_controller != null:
			side_npcs_controller.start_match_clock()
		_broadcast_toast("Охота началась! Три из четырёх Камней откроют Нору.", COLOR_GOLD)

	call_deferred("_sync_local_loadout_hud")

func _on_match_phase_changed(phase: GameState.MatchPhase) -> void:
	if phase == GameState.MatchPhase.ENDGAME:
		_active_skill_checks.clear()
		_skill_check_cooldowns.clear()
		if match_hud != null:
			match_hud.set_skill_check(false, 0.0, 0.4, 0.6, 0.45, 0.5)
			match_hud.set_prompt("")
		if bazaar_map != null:
			bazaar_map.set_burrow_open(true)
			bazaar_map.update_garland_fill(1.0)
			bazaar_map.trigger_sunbreak(BazaarLayout.BURROW_POS)
	elif phase == GameState.MatchPhase.RITUAL:
		if bazaar_map != null:
			bazaar_map.set_burrow_open(false)
			bazaar_map.set_dawn_progress(0.0, true)

func _on_match_finished(gnomes_won: bool, summary: Dictionary) -> void:
	GameState.set_local_paused(false)
	_active_skill_checks.clear()
	if bazaar_map != null:
		bazaar_map.set_dawn_progress(1.0 if gnomes_won else 0.0)
		if gnomes_won:
			bazaar_map.trigger_sunbreak(BazaarLayout.PEN_WELL_TOP)
	if clue_effects != null:
		clue_effects.sounds.play_match_end(gnomes_won)
	if _is_online_authority():
		_rpc_apply_final_snapshot.rpc(_build_match_snapshot())
	if side_npcs_controller != null:
		side_npcs_controller.stop_match_clock()
	if match_hud == null:
		return
	match_hud.hide_pause_menu()
	match_hud.set_skill_check(false, 0.0, 0.4, 0.6, 0.45, 0.5)
	var is_authority := player_list_utils.is_world_authority()
	var replay_cb := Callable(self, "_on_replay_pressed") if is_authority else Callable()
	var lobby_cb := Callable(self, "_on_return_to_lobby_pressed") if is_authority else Callable()
	match_hud.show_results(gnomes_won, summary, replay_cb, lobby_cb, Callable(self, "_on_quit_pressed"))
	_refresh_start_readiness()

func _on_loadouts_changed() -> void:
	if GameState.game_state == GameState.State.LOBBY:
		refresh_lobby_peers(_cached_lobby_peers)
	_sync_local_loadout_hud()

func _reset_match_runtime_state() -> void:
	_pending_profile_shown = false
	_snapshot_accumulator = 0.0
	_skill_check_serial = 0
	_last_attempted_check = 0
	_sunstone_spark_timers = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	_pen_unlock_progress = 0.0
	_pen_self_lockpick_progress = 0.0
	_pen_remote_ping_cd = 0.0
	_bag_rescue_progress.clear()
	_wriggle_progress.clear()
	_skill_check_cooldowns.clear()
	_active_skill_checks.clear()
	_active_reveals.clear()
	_active_noise_pings.clear()
	_delayed_pings.clear()
	_bloodhound_timers.clear()
	_curtain_touch_cooldowns.clear()
	_gnome_buff_timer = 0.0
	_knight_buff_timer = 0.0
	_burrow_warmup_timer = 0.0
	_match_elapsed = 0.0
	_total_captures = 0
	for relic_index in range(_relic_available.size()):
		_relic_available[relic_index] = true
	if bots_controller != null:
		bots_controller.reset_memory()
	if side_npcs_controller != null:
		side_npcs_controller.reset_npcs()
	if interactables_controller != null:
		interactables_controller.reset_interactables()
	if clue_effects != null:
		clue_effects.clear_all()
	if bazaar_map != null:
		bazaar_map.set_burrow_open(false)
		bazaar_map.update_garland_fill(0.0)
		bazaar_map.set_dawn_progress(0.0, true)
		if bazaar_map.clay_statues != null:
			bazaar_map.clay_statues.reset()
		for stone_index in range(BazaarLayout.SUNSTONES.size()):
			bazaar_map.update_sunstone_visual(stone_index, 0.0, false)
	if match_hud != null:
		match_hud.clear_round_messages()
		match_hud.set_skill_check(false, 0.0, 0.4, 0.6, 0.45, 0.5)

func _step_authoritative_match(delta: float) -> void:
	var players := _get_all_players()
	_match_elapsed += delta
	GameState.phase_timer = maxf(0.0, GameState.phase_timer - delta)
	_gnome_buff_timer = maxf(0.0, _gnome_buff_timer - delta)
	_knight_buff_timer = maxf(0.0, _knight_buff_timer - delta)
	_burrow_warmup_timer = maxf(0.0, _burrow_warmup_timer - delta)
	_pen_remote_ping_cd = maxf(0.0, _pen_remote_ping_cd - delta)

	for stone_index in range(_sunstone_spark_timers.size()):
		if _sunstone_spark_timers[stone_index] > 0.0:
			_sunstone_spark_timers[stone_index] = maxf(0.0, _sunstone_spark_timers[stone_index] - delta)

	_tick_ephemeral_lists(delta)
	_step_delayed_pings(delta)
	_step_carried_gnomes(players)
	_step_frozen_gnomes(delta, players)
	_step_sunstones_and_skill_checks(delta, players)
	_step_bag_and_pen_rescues(delta, players)
	_step_proximity_mechanics(delta, players)
	_step_npcs_and_bloodhound(delta, players)

	if bots_controller != null:
		bots_controller.step_bots(delta, players, {
			"sunstone_progress": GameState.sunstone_progress,
			"burrow_open": GameState.burrow_open,
			"mouse_king_freed": side_npcs_controller != null and side_npcs_controller.mouse_king_freed,
			"relic_positions": _get_available_relic_positions(),
			"noise_pings": _active_noise_pings,
			"reveals": _active_reveals,
		})

	_check_phase_and_win_conditions(players)

	_snapshot_accumulator += delta
	if _is_online_authority() and _snapshot_accumulator >= SNAPSHOT_SYNC_INTERVAL:
		_snapshot_accumulator = 0.0
		var snapshot := _build_match_snapshot()
		for peer_id in multiplayer.get_peers():
			_rpc_apply_match_snapshot.rpc_id(peer_id, snapshot, _active_skill_checks.get(peer_id, {}))

func _tick_ephemeral_lists(delta: float) -> void:
	var reveal_index := _active_reveals.size() - 1
	while reveal_index >= 0:
		_active_reveals[reveal_index]["remaining"] = float(_active_reveals[reveal_index]["remaining"]) - delta
		if float(_active_reveals[reveal_index]["remaining"]) <= 0.0:
			_active_reveals.remove_at(reveal_index)
		reveal_index -= 1

	var ping_index := _active_noise_pings.size() - 1
	while ping_index >= 0:
		_active_noise_pings[ping_index]["remaining"] = float(_active_noise_pings[ping_index]["remaining"]) - delta
		if float(_active_noise_pings[ping_index]["remaining"]) <= 0.0:
			_active_noise_pings.remove_at(ping_index)
		ping_index -= 1

	for touch_key in _curtain_touch_cooldowns.keys():
		var next_cd := float(_curtain_touch_cooldowns[touch_key]) - delta
		if next_cd <= 0.0:
			_curtain_touch_cooldowns.erase(touch_key)
		else:
			_curtain_touch_cooldowns[touch_key] = next_cd

func _step_delayed_pings(delta: float) -> void:
	var index := _delayed_pings.size() - 1
	while index >= 0:
		var entry: Dictionary = _delayed_pings[index]
		entry["delay"] = float(entry["delay"]) - delta
		if float(entry["delay"]) <= 0.0:
			_emit_noise_ping(entry["pos"], entry["color"], entry["label"], float(entry["duration"]))
			_delayed_pings.remove_at(index)
		index -= 1

func _step_carried_gnomes(players: Array) -> void:
	var authoritative := player_list_utils.is_world_authority()
	for actor in players:
		if not actor.is_hunter or int(actor.carried_victim_id) == -1:
			continue
		var victim := _find_player(int(actor.carried_victim_id))
		if victim == null or victim.actor_state != &"carried":
			if authoritative:
				actor.set_carrying_victim(-1, 0.0)
			continue
		var forward := Vector3(-sin(actor.body_yaw), 0.0, -cos(actor.body_yaw))
		victim.global_position = actor.global_position + Vector3(0.0, 1.32, 0.0) - forward * 0.62
		victim.velocity = Vector3.ZERO
		if bool(victim.gnome_mods.get("wriggle_aura", false)) and (authoritative or not GameState.is_peer_hunter(_local_peer_id())):
			_show_reveal("gnome", int(actor.peer_id), 0.35, COLOR_KNIGHT, "НЕСЁТ ГНОМА")
		if not authoritative:
			continue
		if actor.stun_remaining <= 0.0:
			_resolve_delivery(actor, actor.global_position)

func _resolve_delivery(carrier: CharacterBody3D, endpoint: Vector3, press_frame: int = -1) -> void:
	var path: PackedVector3Array = carrier.take_carry_path(endpoint, press_frame)
	for index in range(1, path.size()):
		var previous := path[index - 1]
		var point := path[index]
		if previous == point:
			continue
		if previous.distance_to(BazaarLayout.PEN_POS) <= PEN_AUTO_STASH_RADIUS:
			_stash_carried_gnome_in_pen(carrier)
			return
		var crossing := Geometry3D.segment_intersects_sphere(previous, point, BazaarLayout.PEN_POS, PEN_AUTO_STASH_RADIUS)
		if not crossing.is_empty():
			point = crossing[0].move_toward(previous, 0.001)
		if _tripped_on_segment(carrier, previous, point):
			return
		if not crossing.is_empty():
			_stash_carried_gnome_in_pen(carrier)
			return
	if press_frame >= 0 or endpoint.distance_to(BazaarLayout.PEN_POS) <= PEN_AUTO_STASH_RADIUS:
		_stash_carried_gnome_in_pen(carrier)

func _tripped_on_segment(carrier: CharacterBody3D, previous: Vector3, endpoint: Vector3) -> bool:
	if interactables_controller == null:
		return false
	var start := Vector2(previous.x, previous.z)
	var finish := Vector2(endpoint.x, endpoint.z)
	var contacts: Array[float] = []
	for snare in interactables_controller.get_active_snares():
		var center := Vector2(snare.pos.x, snare.pos.z)
		var radius := InteractablesController.SNARE_TRIGGER_RADIUS
		var fraction := 0.0 if start.distance_to(center) <= radius else Geometry2D.segment_intersects_circle(start, finish, center, radius - 0.0001)
		if fraction >= 0.0:
			contacts.append(fraction)
	contacts.sort()
	var multiplier := float(carrier.knight_mods.get("snare_duration_mult", 1.0))
	for fraction in contacts:
		var contact := previous.lerp(endpoint, fraction)
		if interactables_controller.check_knight_snare_trip(carrier.peer_id, contact, multiplier).tripped:
			carrier.teleport_to(contact, carrier.teleport_revision)
			return true
	return false

func _ritual_open() -> bool:
	return GameState.match_phase == GameState.MatchPhase.RITUAL and GameState.lit_sunstone_count() < GameState.SUNSTONES_REQUIRED

func _advance_sunstone(stone_index: int, amount: float) -> void:
	if not _ritual_open() or GameState.sunstone_progress[stone_index] >= 1.0:
		return
	GameState.sunstone_progress[stone_index] = minf(1.0, GameState.sunstone_progress[stone_index] + amount)
	if GameState.sunstone_progress[stone_index] >= 1.0:
		_sunstone_spark_timers[stone_index] = 0.0
		if bazaar_map != null:
			bazaar_map.update_sunstone_visual(stone_index, 1.0, false)
			bazaar_map.update_garland_fill(float(GameState.lit_sunstone_count()) / float(GameState.SUNSTONES_REQUIRED))
		var stone: Dictionary = BazaarLayout.SUNSTONES[stone_index]
		_emit_noise_ping(stone.pos, COLOR_GOLD, "КАМЕНЬ ЗАЖЖЁН!", 5.0)
		_broadcast_toast("%s пробуждён! (%d/%d)" % [stone.name, GameState.lit_sunstone_count(), GameState.SUNSTONES_REQUIRED], COLOR_GOLD)

func _deposit_relic(charger: Node3D, stone_index: int) -> void:
	charger.deposited_this_hold = true
	charger.set_held_relic(false)
	_emit_noise_ping(BazaarLayout.SUNSTONES[stone_index].pos, COLOR_GOLD, "РЕЛИКВИЯ +30%!", 4.5)
	_broadcast_toast("Реликвия внесена в Солнечный Камень! (+30%)", COLOR_GOLD)
	_advance_sunstone(stone_index, RELIC_DEPOSIT_BONUS)

func _step_sunstones_and_skill_checks(delta: float, players: Array) -> void:
	if GameState.match_phase != GameState.MatchPhase.RITUAL:
		return
	var total_gnomes := 0
	var total_knights := 0
	for actor in players:
		if actor.is_hunter:
			total_knights += 1
		else:
			total_gnomes += 1
	var ratio := 2.0 if total_knights == 0 else float(maxi(total_gnomes, 1)) / float(total_knights)
	var ratio_scale := clampf(1.0 + maxf(0.0, ratio - 2.0) * 0.45, 1.0, 1.95)
	var charge_duration := SUNSTONE_CHARGE_DURATION * ratio_scale
	var active_chargers: Dictionary = {}
	for stone_index in range(BazaarLayout.SUNSTONES.size()):
		if GameState.lit_sunstone_count() >= GameState.SUNSTONES_REQUIRED:
			break
		var stone_pos: Vector3 = BazaarLayout.SUNSTONES[stone_index]["pos"]
		if GameState.sunstone_progress[stone_index] >= 1.0:
			if bazaar_map != null:
				bazaar_map.update_sunstone_visual(stone_index, 1.0, false)
			continue

		var chargers: Array = []
		for actor in players:
			if actor.is_hunter or actor.actor_state != &"free" or not actor.is_interacting:
				continue
			if _can_reach_stone(actor, stone_pos, SUNSTONE_INTERACT_RADIUS, actor.interaction_position):
				chargers.append(actor)

		if not chargers.is_empty():
			if _sunstone_spark_timers[stone_index] > 0.0:
				_sunstone_spark_timers[stone_index] = 0.0
				_emit_noise_ping(stone_pos, COLOR_KNIGHT, "ИСКРЫ КАМНЯ!", 4.2)

			for charger in chargers:
				if GameState.sunstone_progress[stone_index] >= 1.0:
					break
				if charger.held_relic:
					_deposit_relic(charger, stone_index)
				elif charger.held_gadget == &"catalyst" and not charger.deposited_this_hold:
					charger.set_held_gadget(&"")
					_advance_sunstone(stone_index, CATALYST_BONUS)
					_broadcast_toast("Катализатор Ведьмы ускорил Камень! (+30%)", COLOR_GNOME)

			var coop_mult := 1.0 + 0.55 * float(chargers.size() - 1)
			var buff_mult := 1.4 if _gnome_buff_timer > 0.0 else 1.0
			var step_amount := (delta / charge_duration) * coop_mult * buff_mult
			_advance_sunstone(stone_index, step_amount)

			for charger in chargers:
				if GameState.sunstone_progress[stone_index] < 1.0:
					if charger.is_bot:
						_tick_bot_skill_check(charger, stone_index, delta)
					else:
						active_chargers[int(charger.peer_id)] = stone_index
						_tick_skill_check_for_charger(charger, stone_index, delta)

		if bazaar_map != null:
			bazaar_map.update_sunstone_visual(stone_index, GameState.sunstone_progress[stone_index], _sunstone_spark_timers[stone_index] > 0.0)

	for tracked_peer_id in _active_skill_checks.keys():
		if not active_chargers.has(tracked_peer_id):
			_active_skill_checks.erase(tracked_peer_id)

func _tick_bot_skill_check(charger: Node3D, stone_index: int, delta: float) -> void:
	var actor_id := int(charger.peer_id)
	var next_cd := float(_skill_check_cooldowns.get(actor_id, SKILL_CHECK_INTERVAL * 0.75)) - delta
	if next_cd > 0.0:
		_skill_check_cooldowns[actor_id] = next_cd
		return
	_skill_check_cooldowns[actor_id] = SKILL_CHECK_INTERVAL
	var steady := float(charger.gnome_mods.get("skill_check_zone_mult", 1.0)) > 1.1
	var miss_chance := 0.09 if steady else 0.16
	var great_chance := 0.28 if steady else 0.16
	var roll := randf()
	if roll < miss_chance:
		_apply_skill_check_miss(charger, stone_index)
	elif roll < miss_chance + great_chance:
		var bonus := float(charger.gnome_mods.get("skill_check_great_bonus", 0.03))
		_advance_sunstone(stone_index, bonus)

func _tick_skill_check_for_charger(charger: Node3D, stone_index: int, delta: float) -> void:
	var actor_id := int(charger.peer_id)
	if _active_skill_checks.has(actor_id):
		var check: Dictionary = _active_skill_checks[actor_id]
		if check.has("ready_timeout"):
			check["ready_timeout"] -= delta
			if check["ready_timeout"] > 0.0:
				return
			check.erase("ready_timeout")
		check["cursor"] = float(check["cursor"]) + SKILL_CHECK_SPEED * delta
		if float(check["cursor"]) > 1.0:
			_apply_skill_check_miss(charger, stone_index)
			_active_skill_checks.erase(actor_id)
			_skill_check_cooldowns[actor_id] = SKILL_CHECK_INTERVAL
		return

	var next_cd := float(_skill_check_cooldowns.get(actor_id, SKILL_CHECK_INTERVAL * 0.65)) - delta
	if next_cd <= 0.0:
		var zone_mult := float(charger.gnome_mods.get("skill_check_zone_mult", 1.0))
		var zone_width := minf(0.32, SKILL_CHECK_BASE_ZONE * zone_mult)
		var zone_start := randf_range(0.32, 0.72 - zone_width)
		var zone_end := zone_start + zone_width
		_skill_check_serial += 1
		_active_skill_checks[actor_id] = {
			"id": _skill_check_serial,
			"stone_index": stone_index,
			"cursor": 0.0,
			"zone_start": zone_start,
			"zone_end": zone_end,
			"great_start": zone_start,
			"great_end": minf(zone_end, zone_start + SKILL_CHECK_GREAT_WIDTH),
		}
		if _is_online_authority() and not charger.is_multiplayer_authority():
			_active_skill_checks[actor_id]["ready_timeout"] = SKILL_CHECK_READY_TIMEOUT
		_skill_check_cooldowns[actor_id] = SKILL_CHECK_INTERVAL
	else:
		_skill_check_cooldowns[actor_id] = next_cd

func _resolve_skill_check_attempt(actor_peer_id: int, pressed_frame: int = -1) -> void:
	if not _active_skill_checks.has(actor_peer_id):
		return
	var check: Dictionary = _active_skill_checks[actor_peer_id]
	if not player_list_utils.is_world_authority():
		_last_attempted_check = int(check["id"])
		_active_skill_checks.erase(actor_peer_id)
		_rpc_request_skill_check.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, GameState.match_id, _last_attempted_check, Engine.get_physics_frames())
		return
	var charger := _find_player(actor_peer_id)
	var stone_index := int(check["stone_index"])
	var cursor := float(check["cursor"])
	if check.has("ready_frame") and pressed_frame >= int(check.ready_frame):
		var elapsed := float(pressed_frame - int(check.ready_frame)) / Engine.physics_ticks_per_second
		if absf(elapsed - cursor / SKILL_CHECK_SPEED) <= SKILL_CHECK_MAX_DRIFT:
			cursor = elapsed * SKILL_CHECK_SPEED
	var zone_start := float(check["zone_start"])
	var zone_end := float(check["zone_end"])
	var great_start := float(check["great_start"])
	var great_end := float(check["great_end"])
	_active_skill_checks.erase(actor_peer_id)
	_skill_check_cooldowns[actor_peer_id] = SKILL_CHECK_INTERVAL

	if charger == null or charger.actor_state != &"free" or not charger.is_interacting:
		return
	if GameState.sunstone_progress[stone_index] >= 1.0 or not _can_reach_stone(charger, BazaarLayout.SUNSTONES[stone_index]["pos"], SUNSTONE_INTERACT_RADIUS, charger.interaction_position):
		return
	if cursor >= great_start and cursor <= great_end:
		var bonus := float(charger.gnome_mods.get("skill_check_great_bonus", 0.03))
		_advance_sunstone(stone_index, bonus)
		_broadcast_toast("Идеальная руна! +%d%% заряда!" % roundi(bonus * 100.0), COLOR_GNOME)
	elif cursor >= zone_start and cursor <= zone_end:
		_broadcast_toast("Руна поймана!", COLOR_GOLD)
	else:
		_apply_skill_check_miss(charger, stone_index)

func _apply_skill_check_miss(charger: Node3D, stone_index: int) -> void:
	GameState.sunstone_progress[stone_index] = maxf(0.0, GameState.sunstone_progress[stone_index] - SKILL_CHECK_MISS_PENALTY)
	var stone_pos: Vector3 = BazaarLayout.SUNSTONES[stone_index]["pos"]
	var delay_sec := float(charger.gnome_mods.get("skill_check_ping_delay", 0.0))
	if delay_sec > 0.0:
		_delayed_pings.append({
			"delay": delay_sec,
			"pos": stone_pos,
			"color": COLOR_KNIGHT,
			"label": "ДЗЫНЬ!",
			"duration": 4.2,
		})
	else:
		_emit_noise_ping(stone_pos, COLOR_KNIGHT, "ДЗЫНЬ!", 4.2)
	_broadcast_toast("Промах руны! Камень звякнул (-5%)", COLOR_KNIGHT)

func _step_bag_and_pen_rescues(delta: float, players: Array) -> void:
	var caged_gnomes: Array = []
	var max_pen_lock_mult := 1.0
	var knights: Array = []
	for actor in players:
		if actor.is_hunter:
			knights.append(actor)
			max_pen_lock_mult = maxf(max_pen_lock_mult, float(actor.knight_mods.get("pen_lock_mult", 1.0)))
		elif actor.actor_state == &"caged":
			caged_gnomes.append(actor)

	for carrier in knights:
		if int(carrier.carried_victim_id) == -1:
			continue
		var victim_id := int(carrier.carried_victim_id)
		var being_untied := false
		for rescuer in players:
			if rescuer.is_hunter or rescuer.actor_state != &"free" or not rescuer.is_interacting:
				continue
			if rescuer.global_position.distance_to(carrier.global_position) <= BAG_UNTIE_RADIUS and _can_reach_gnome(carrier, rescuer):
				being_untied = true
				var speed_mult := float(rescuer.gnome_mods.get("rescue_speed_mult", 1.0))
				var progress := float(_bag_rescue_progress.get(victim_id, 0.0)) + (delta / BAG_UNTIE_DURATION) * speed_mult
				_bag_rescue_progress[victim_id] = progress
				if progress >= 1.0:
					_bag_rescue_progress.erase(victim_id)
					_release_carried_gnome(carrier, rescuer)
				break
		if not being_untied:
			_bag_rescue_progress.erase(victim_id)

	if caged_gnomes.is_empty():
		_pen_unlock_progress = 0.0
		_pen_self_lockpick_progress = 0.0
		return

	var unlocking := false
	var primary_rescuer: Node3D = null
	var mouse_bonus := float(side_npcs_controller.pen_unlock_speed_bonus) if side_npcs_controller != null else 1.0
	for rescuer in players:
		if rescuer.is_hunter or rescuer.actor_state != &"free" or not rescuer.is_interacting:
			continue
		if rescuer.global_position.distance_to(BazaarLayout.PEN_POS) <= PEN_UNLOCK_RADIUS:
			unlocking = true
			primary_rescuer = rescuer
			var rescuer_mult := float(rescuer.gnome_mods.get("rescue_speed_mult", 1.0))
			var unlock_rate := (rescuer_mult * mouse_bonus) / (PEN_UNLOCK_DURATION * max_pen_lock_mult)
			_pen_unlock_progress = minf(1.0, _pen_unlock_progress + delta * unlock_rate)

			if _pen_remote_ping_cd <= 0.0:
				for knight in knights:
					if bool(knight.knight_mods.get("pen_remote_ping", false)) and knight.global_position.distance_to(BazaarLayout.PEN_POS) > PEN_REMOTE_PING_DISTANCE:
						_pen_remote_ping_cd = 6.0
						_emit_noise_ping(BazaarLayout.PEN_POS, COLOR_KNIGHT, "ВЗЛОМ ЗАГОНА!", 4.5)
						break

			if _pen_unlock_progress >= 1.0:
				_pen_unlock_progress = 0.0
				_pen_self_lockpick_progress = 0.0
				_free_all_caged_gnomes(caged_gnomes, primary_rescuer)
			break

	if not unlocking:
		_pen_unlock_progress = maxf(0.0, _pen_unlock_progress - delta * 0.25)
		var knight_guarding := _is_knight_guarding_pen(knights)
		var self_picking := false
		if not knight_guarding:
			for prisoner in caged_gnomes:
				if prisoner.is_lockpicking:
					self_picking = true
					_pen_self_lockpick_progress = minf(1.0, _pen_self_lockpick_progress + delta / (PEN_SELF_LOCKPICK_DURATION * max_pen_lock_mult))
					if _pen_self_lockpick_progress >= 1.0:
						_pen_self_lockpick_progress = 0.0
						if caged_gnomes.size() <= 1:
							_pen_unlock_progress = 0.0
						_free_single_caged_gnome(prisoner)
					break
		if not self_picking and not knight_guarding:
			_pen_self_lockpick_progress = maxf(0.0, _pen_self_lockpick_progress - delta * 0.05)

func _is_knight_guarding_pen(knights: Array) -> bool:
	for knight in knights:
		if knight.global_position.distance_to(BazaarLayout.PEN_POS) <= PEN_LOCKPICK_GUARD_RADIUS:
			return true
	return false

func _step_frozen_gnomes(delta: float, players: Array) -> void:
	var knights: Array = []
	for actor in players:
		if actor.is_hunter:
			knights.append(actor)
	for actor in players:
		if actor.is_hunter or actor.actor_state != &"free" or not actor.is_frozen:
			continue
		var knight_near := false
		for knight in knights:
			if knight.global_position.distance_to(actor.global_position) <= FREEZE_NERVE_RADIUS:
				knight_near = true
				break
		if knight_near:
			actor.freeze_nerves = maxf(0.0, actor.freeze_nerves - delta / FREEZE_NERVE_DURATION)
		else:
			actor.freeze_nerves = minf(1.0, actor.freeze_nerves + delta / (FREEZE_NERVE_DURATION * 0.6))
		if actor.freeze_nerves <= 0.0:
			actor.set_frozen_statue(false)
			actor.freeze_cooldown = actor.FREEZE_COOLDOWN
			_emit_noise_ping(actor.global_position, COLOR_GOLD, "АПЧХИ!", 4.5, true)
			_broadcast_toast("Замерший гном чихнул от нервов!", COLOR_GOLD)

func _step_proximity_mechanics(delta: float, players: Array) -> void:
	for actor in players:
		if actor.is_hunter:
			if interactables_controller != null:
				var snare_mult := float(actor.knight_mods.get("snare_duration_mult", 1.0))
				interactables_controller.check_knight_snare_trip(int(actor.peer_id), actor.global_position, snare_mult)
			if actor.is_interacting and interactables_controller != null:
				var nearby: Dictionary = interactables_controller.find_nearest_interaction(actor.global_position, true)
				if nearby.get("kind", "") == "breakable":
					var break_mult := float(actor.knight_mods.get("break_speed_mult", 1.0))
					interactables_controller.damage_breakable(String(nearby["id"]), delta, break_mult, int(actor.peer_id))
			if actor.is_interacting and side_npcs_controller != null:
				var npc_near: Dictionary = side_npcs_controller.find_nearest_npc_interaction(actor.global_position, true)
				if npc_near.get("id", "") == "goblin" and bool(npc_near.get("ready", false)):
					var free_bribe := bool(actor.knight_mods.get("free_goblin_bribe", false))
					side_npcs_controller.interact_goblin(int(actor.peer_id), true, 0, 0, free_bribe, _collect_free_gnome_positions(players), delta)
		else:
			if actor.actor_state != &"free":
				continue
			if GameState.burrow_open and _burrow_warmup_timer <= 0.0 and actor.global_position.distance_to(BazaarLayout.BURROW_POS) <= GameState.BURROW_ESCAPE_RADIUS:
				_mark_gnome_escaped(actor)
				continue
			if side_npcs_controller != null:
				if side_npcs_controller.try_pickup_mushroom(actor.global_position, 1.35):
					actor.set_mushroom_count(actor.mushroom_count + 1)
				if actor.is_interacting and not side_npcs_controller.mouse_king_freed:
					var mouse_pos: Vector3 = BazaarLayout.SIDE_NPCS["mouse_king"]["pos"]
					if actor.global_position.distance_to(mouse_pos) <= 2.8:
						var free_mult := float(actor.gnome_mods.get("mouse_free_mult", 1.0))
						side_npcs_controller.interact_mouse_king(int(actor.peer_id), delta, free_mult)

		_check_curtain_brush(actor)

func _check_curtain_brush(actor: Node3D) -> void:
	if interactables_controller == null:
		return
	var flat_speed := Vector2(actor.velocity.x, actor.velocity.z).length()
	if flat_speed < 0.8:
		return
	for stall_def in BazaarLayout.CURTAIN_STALLS:
		var stall_pos: Vector3 = stall_def["pos"]
		var stall_size: Vector3 = stall_def["size"]
		if absf(actor.global_position.y - stall_pos.y) > 1.6:
			continue
		if absf(actor.global_position.x - stall_pos.x) <= stall_size.x * 0.5 and absf(actor.global_position.z - stall_pos.z) <= stall_size.z * 0.55:
			var is_back := actor.global_position.z > stall_pos.z
			var touch_key := "%d:%s:%d" % [actor.peer_id, stall_def["id"], int(is_back)]
			if _curtain_touch_cooldowns.has(touch_key):
				return
			var silent_hem: bool = not actor.is_hunter and bool(actor.gnome_mods.get("ghost_hem", false)) and bool(actor.is_crouched)
			interactables_controller.brush_curtain(String(stall_def["id"]), is_back, silent_hem)
			_curtain_touch_cooldowns[touch_key] = 0.9
			return

func _step_npcs_and_bloodhound(delta: float, players: Array) -> void:
	var gnome_owl_states: Array[Dictionary] = []
	var knight_positions: Dictionary = {}
	var owl_radius_mult := 1.0
	var has_bloodhound := false

	for actor in players:
		if actor.is_hunter:
			knight_positions[int(actor.peer_id)] = actor.global_position
			owl_radius_mult = maxf(owl_radius_mult, float(actor.knight_mods.get("owl_radius_mult", 1.0)))
			if bool(actor.knight_mods.get("bloodhound", false)):
				has_bloodhound = true
		else:
			var horiz_speed := Vector2(actor.velocity.x, actor.velocity.z).length()
			gnome_owl_states.append({
				"peer_id": int(actor.peer_id),
				"pos": actor.global_position,
				"sprinting": horiz_speed > 4.5,
				"crouching": actor.is_crouched,
				"owl_immune": bool(actor.gnome_mods.get("owl_immune", false)),
				"captured": actor.actor_state == &"carried" or actor.actor_state == &"caged",
				"escaped": actor.actor_state == &"escaped" or actor.actor_state == &"spirit",
			})

	if side_npcs_controller != null:
		side_npcs_controller.step_owl(delta, gnome_owl_states, owl_radius_mult)
		side_npcs_controller.check_knights_in_cellar(knight_positions)

	if has_bloodhound:
		for actor in players:
			if actor.is_hunter or actor.actor_state != &"free":
				continue
			if not actor.held_relic and actor.capture_count <= 0:
				continue
			var actor_id := int(actor.peer_id)
			var next_ping := float(_bloodhound_timers.get(actor_id, BLOODHOUND_PING_INTERVAL)) - delta
			if next_ping <= 0.0:
				_bloodhound_timers[actor_id] = BLOODHOUND_PING_INTERVAL
				var ping_label := "РЕЛИКВИЯ!" if actor.held_relic else "РАНЕНИЕ!"
				_emit_noise_ping(actor.global_position, COLOR_GOLD, ping_label, 1.8)
			else:
				_bloodhound_timers[actor_id] = next_ping

func _check_phase_and_win_conditions(players: Array) -> void:
	if GameState.match_phase == GameState.MatchPhase.RITUAL and GameState.lit_sunstone_count() >= GameState.SUNSTONES_REQUIRED:
		GameState.set_match_phase(GameState.MatchPhase.ENDGAME)
		_burrow_warmup_timer = BURROW_WARMUP_DURATION
		if bazaar_map != null:
			bazaar_map.set_burrow_open(true)
		_broadcast_toast("РАССВЕТ! Врата Солнца открываются (3.5с) — 40с на побег!", COLOR_GOLD)

	var total_gnomes := 0
	var free_gnomes := 0
	var carried_gnomes := 0
	var caged_gnomes := 0
	var present_escaped := 0
	var escaped_gnomes := GameState.escaped_peer_ids.size()

	for actor in players:
		if actor.is_hunter:
			continue
		total_gnomes += 1
		match actor.actor_state:
			&"free":
				free_gnomes += 1
			&"carried":
				carried_gnomes += 1
			&"caged":
				caged_gnomes += 1
			&"escaped":
				present_escaped += 1

	var total_participating := total_gnomes + maxi(0, escaped_gnomes - present_escaped)
	if total_participating == 0:
		return

	var required := GameState.required_escapes(total_participating)
	var match_stats := {
		"captured": _total_captures,
		"duration": int(_match_elapsed),
		"required_escapes": required,
	}

	if free_gnomes == 0 and carried_gnomes == 0 and caged_gnomes == 0:
		if escaped_gnomes >= required:
			GameState.finish_match(true, "Все оставшиеся гномы сбежали в Лесную Нору!", match_stats)
		else:
			GameState.finish_match(false, "Рыцари перехватили большинство гномов (%d/%d)!" % [escaped_gnomes, required], match_stats)
		return

	if free_gnomes == 0 and carried_gnomes == 0 and escaped_gnomes == 0:
		GameState.finish_match(false, "Все гномы пойманы Рыцарями!", match_stats)
		return

	if GameState.phase_timer <= 0.0:
		if GameState.match_phase == GameState.MatchPhase.RITUAL:
			GameState.finish_match(false, "Ночь закончилась до пробуждения 3 Солнечных Камней!", match_stats)
		elif GameState.match_phase == GameState.MatchPhase.ENDGAME:
			if escaped_gnomes >= required:
				var result := "Рассвет! До Норы добрался один гном."
				if escaped_gnomes > 1:
					var runners := "гнома" if escaped_gnomes <= 4 else "гномов"
					result = "Рассвет! До Норы добрались %d %s." % [escaped_gnomes, runners]
				GameState.finish_match(true, result, match_stats)
			elif escaped_gnomes > 0:
				GameState.finish_match(false, "Обвал Ночи! Сбежало недостаточно гномов (%d/%d)!" % [escaped_gnomes, required], match_stats)
			else:
				GameState.finish_match(false, "Обвал Ночи! Никто не успел добежать до Норы!", match_stats)

func _on_player_action_requested(actor_peer_id: int, action_name: StringName, payload: Dictionary) -> void:
	if GameState.game_state != GameState.State.STARTED or GameState.match_phase == GameState.MatchPhase.FINISHED:
		return
	if not player_list_utils.is_world_authority():
		var actor := _find_player(actor_peer_id)
		if action_name not in [&"soft_landing", &"hay_land"]:
			actor.submit_action(action_name)
		return
	_execute_authoritative_action(actor_peer_id, action_name, payload)

func _execute_authoritative_action(actor_peer_id: int, action_name: StringName, payload: Dictionary) -> void:
	var actor := _find_player(actor_peer_id)
	if actor == null:
		return

	match action_name:
		&"attack":
			_handle_knight_attack(actor, payload)
		&"knight_power":
			_handle_knight_power(actor, payload)
		&"interact":
			_handle_tap_interact(actor, payload)
		&"plant_snare":
			if interactables_controller != null:
				var snare_pos: Vector3 = payload.get("position", actor.global_position)
				var facing := Vector3(-sin(actor.body_yaw), 0.0, -cos(actor.body_yaw))
				var stealth_range := float(payload.get("stealth_range", 99.0))
				interactables_controller.plant_vine_snare(actor_peer_id, snare_pos, facing, stealth_range)
		&"use_gadget":
			_handle_gnome_gadget(actor, payload)
		&"wriggle":
			_handle_gnome_wriggle(actor, payload)
		&"freeze":
			if clue_effects != null:
				clue_effects.sounds.play_glaze(actor.global_position)

func _can_reach_gnome(knight: Node3D, gnome: Node3D, from_position: Vector3 = Vector3.INF) -> bool:
	var feet := knight.global_position if from_position == Vector3.INF else from_position
	var query := PhysicsRayQueryParameters3D.create(feet + knight.collider.position, gnome.collider.global_position, 1)
	return knight.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _can_reach_stone(actor: Node3D, stone_pos: Vector3, radius: float = SUNSTONE_INTERACT_RADIUS, from_position: Vector3 = Vector3.INF) -> bool:
	if not _ritual_open():
		return false
	var feet := actor.global_position if from_position == Vector3.INF else from_position
	if feet.distance_squared_to(stone_pos) > radius * radius:
		return false
	var query := PhysicsRayQueryParameters3D.create(feet + actor.collider.position, stone_pos + Vector3.UP * 0.52, 1)
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider.name == &"MonolithCollider"

func _handle_knight_attack(knight: Node3D, payload: Dictionary) -> void:
	if not knight.is_hunter:
		return
	var origin: Vector3 = payload.get("position", knight.global_position)
	var players := _get_all_players()

	if int(knight.carried_victim_id) == -1:
		var best_prey: Node3D = null
		var best_dist := BAG_CAPTURE_RADIUS
		for candidate in players:
			if candidate.is_hunter or candidate.actor_state != &"free":
				continue
			var candidate_dist := origin.distance_to(candidate.global_position)
			if candidate_dist <= best_dist and _can_reach_gnome(knight, candidate, origin):
				best_dist = candidate_dist
				best_prey = candidate
		if best_prey != null:
			best_prey.set_actor_state(&"carried")
			knight.set_carrying_victim(int(best_prey.peer_id), 0.0)
			_wriggle_progress[int(best_prey.peer_id)] = 0.0
			if clue_effects != null:
				clue_effects.sounds.play_catch(best_prey.global_position)
			_broadcast_toast("Рыцарь схватил гнома в мешок! Несите в Загон!", COLOR_KNIGHT)
			return
		if bazaar_map != null and bazaar_map.clay_statues != null:
			var flat_forward := Vector3(-sin(knight.body_yaw), 0.0, -cos(knight.body_yaw))
			var statue_idx: int = bazaar_map.clay_statues.find_intact_near(origin, flat_forward, STATUE_HIT_RADIUS)
			if statue_idx != -1:
				var shattered_pos: Vector3 = bazaar_map.clay_statues.shatter(statue_idx)
				knight.apply_stun(STATUE_SHATTER_STUN)
				_emit_noise_ping(shattered_pos, COLOR_GOLD, "СТАТУЯ РАЗБИТА!", 3.2)
				_broadcast_toast("Глиняная статуя разбилась! Рыцарь оглушён!", COLOR_GOLD)
				return
	else:
		var flat_forward := Vector3(-sin(knight.body_yaw), 0.0, -cos(knight.body_yaw))
		var best_meddler: Node3D = null
		var best_meddler_dist := BAG_SHOVE_RADIUS
		for candidate in players:
			if candidate.is_hunter or candidate.actor_state != &"free":
				continue
			var candidate_dist := origin.distance_to(candidate.global_position)
			if candidate_dist > best_meddler_dist:
				continue
			var to_candidate: Vector3 = (candidate.global_position - origin).slide(Vector3.UP)
			if to_candidate.length_squared() > 0.01 and flat_forward.dot(to_candidate.normalized()) < 0.2:
				continue
			if _can_reach_gnome(knight, candidate, origin):
				best_meddler_dist = candidate_dist
				best_meddler = candidate
		if best_meddler != null:
			var victim_id := int(knight.carried_victim_id)
			var next_rescue := float(_bag_rescue_progress.get(victim_id, 0.0)) - 0.5
			if next_rescue <= 0.0:
				_bag_rescue_progress.erase(victim_id)
			else:
				_bag_rescue_progress[victim_id] = next_rescue
			var away: Vector3 = (best_meddler.global_position - origin).slide(Vector3.UP)
			away = away.normalized() if away.length_squared() > 0.001 else flat_forward
			best_meddler.velocity += away * 6.4 + Vector3.UP * 1.8
			best_meddler.apply_stun(BAG_SHOVE_STUN)
			if clue_effects != null:
				clue_effects.sounds.play_catch(best_meddler.global_position)
			_broadcast_toast("Рыцарь отмахнулся от спасателя!", COLOR_KNIGHT)
			return

	for stone_index in range(BazaarLayout.SUNSTONES.size()):
		var stone_pos: Vector3 = BazaarLayout.SUNSTONES[stone_index]["pos"]
		var current_progress := GameState.sunstone_progress[stone_index]
		if current_progress > 0.0 and current_progress < 1.0 and _can_reach_stone(knight, stone_pos, SUNSTONE_INTERACT_RADIUS, origin):
			var kick_regress := float(payload.get("kick_regress", knight.knight_mods.get("kick_regress", 0.05)))
			var kick_spark_sec := float(payload.get("kick_spark_sec", knight.knight_mods.get("kick_spark_sec", 0.0)))
			GameState.sunstone_progress[stone_index] = maxf(0.0, current_progress - kick_regress)
			if kick_spark_sec > 0.0:
				_sunstone_spark_timers[stone_index] = kick_spark_sec
			if bazaar_map != null:
				bazaar_map.update_sunstone_visual(stone_index, GameState.sunstone_progress[stone_index], _sunstone_spark_timers[stone_index] > 0.0)
			_emit_noise_ping(stone_pos, COLOR_KNIGHT, "УДАР ПО КАМНЮ!", 3.2)
			_broadcast_toast("Рыцарь сбил заряд Камня (-%d%%)!" % roundi(kick_regress * 100.0), COLOR_KNIGHT)
			return

	if interactables_controller != null:
		var nearby: Dictionary = interactables_controller.find_nearest_interaction(origin, true, 2.9)
		var kind := String(nearby.get("kind", ""))
		if kind == "awning_rope":
			interactables_controller.slash_awning_rope(String(nearby["id"]), int(knight.peer_id))
		elif kind == "breakable":
			var break_mult := float(payload.get("break_speed_mult", knight.knight_mods.get("break_speed_mult", 1.0)))
			interactables_controller.damage_breakable(String(nearby["id"]), 0.65, break_mult, int(knight.peer_id))

func _handle_knight_power(knight: Node3D, payload: Dictionary) -> void:
	if not knight.is_hunter:
		return
	var origin: Vector3 = payload.get("position", knight.global_position)
	var power_id: StringName = StringName(payload.get("power", &""))
	var radius := float(payload.get("radius", 16.0))
	var players := _get_all_players()
	if power_id == &"sniff":
		var spotted := 0
		for candidate in players:
			if candidate.is_hunter or candidate.actor_state != &"free":
				continue
			if origin.distance_to(candidate.global_position) <= radius:
				_add_or_refresh_reveal("knight", int(candidate.peer_id), 3.5, COLOR_GNOME, "ЧУТЬЁ")
				spotted += 1
		if spotted > 0:
			_broadcast_toast("Старый Мох учуял гномов рядом!", COLOR_GOLD)
	elif power_id == &"roar":
		_emit_noise_ping(origin, COLOR_KNIGHT, "РЁВ СКАЛЫ!", 3.5)
		for candidate in players:
			if candidate.is_hunter or candidate.actor_state != &"free":
				continue
			if origin.distance_to(candidate.global_position) <= radius:
				candidate.apply_slow(2.0, 0.74)
				_add_or_refresh_reveal("knight", int(candidate.peer_id), 2.2, COLOR_KNIGHT, "ОГЛУШЁН")
	elif power_id == &"shield_charge" and interactables_controller != null:
		var nearby: Dictionary = interactables_controller.find_nearest_interaction(origin, true, 3.0)
		if String(nearby.get("kind", "")) == "breakable":
			interactables_controller.damage_breakable(String(nearby["id"]), 2.5, 2.0, int(knight.peer_id))

func _handle_tap_interact(actor: Node3D, payload: Dictionary) -> void:
	var tap_position: Vector3 = payload.get("position", actor.global_position)
	if actor.is_hunter:
		if int(actor.carried_victim_id) != -1 and tap_position.distance_to(BazaarLayout.PEN_POS) <= PEN_STASH_RADIUS:
			_resolve_delivery(actor, tap_position, int(payload.get("frame", 0)))
			return
		if side_npcs_controller != null:
			var npc_hit: Dictionary = side_npcs_controller.find_nearest_npc_interaction(tap_position, true)
			var npc_id := String(npc_hit.get("id", ""))
			if npc_id == "wizard_ghost":
				side_npcs_controller.claim_wizard_ghost(int(actor.peer_id), true)
				return
			elif npc_id == "goblin":
				var free_bribe := bool(payload.get("free_goblin_bribe", actor.knight_mods.get("free_goblin_bribe", false)))
				side_npcs_controller.interact_goblin(int(actor.peer_id), true, 0, 0, free_bribe, _collect_free_gnome_positions(_get_all_players()), 0.5)
				return
		if interactables_controller != null:
			var prop_hit: Dictionary = interactables_controller.find_nearest_interaction(tap_position, true)
			_dispatch_interactable_hit(actor, prop_hit, payload)
		return

	if actor.actor_state != &"free":
		return

	var ritual_active := _ritual_open()
	if ritual_active:
		for stone_index in BazaarLayout.SUNSTONES.size():
			var target: Vector3 = BazaarLayout.SUNSTONES[stone_index].pos
			if GameState.sunstone_progress[stone_index] < 1.0 and _can_reach_stone(actor, target, SUNSTONE_INTERACT_RADIUS, tap_position):
				if actor.held_relic:
					_deposit_relic(actor, stone_index)
				return
	if ritual_active and not actor.held_relic:
		for relic_index in range(_relic_available.size()):
			if not _relic_available[relic_index]:
				continue
			if tap_position.distance_to(BazaarLayout.RELIC_SPAWNS[relic_index]) <= RELIC_PICKUP_RADIUS:
				_relic_available[relic_index] = false
				actor.set_held_relic(true, relic_index)
				_emit_noise_ping(tap_position, COLOR_GOLD, "РЕЛИКВИЯ ВЗЯТА!", 3.2)
				_broadcast_toast("Гном несёт Реликвию! Она даёт Камню +40%.", COLOR_GOLD)
				return

	if side_npcs_controller != null:
		var npc_hit: Dictionary = side_npcs_controller.find_nearest_npc_interaction(tap_position, false)
		var npc_id := String(npc_hit.get("id", ""))
		if npc_id == "mushroom":
			if side_npcs_controller.try_pickup_mushroom(tap_position, 2.8):
				actor.set_mushroom_count(actor.mushroom_count + 1)
				return
		elif npc_id == "mouse_tunnel_a" or npc_id == "mouse_tunnel_b":
			var tunnel_result: Dictionary = side_npcs_controller.try_use_mouse_tunnel(int(actor.peer_id), tap_position, false)
			if bool(tunnel_result.get("ok", false)):
				actor.teleport_to(tunnel_result["destination"])
				_broadcast_toast("Шмыг по тайному ходу Мышиного Короля!", COLOR_GOLD)
				return
		elif npc_id == "witch":
			var npc_cost := int(payload.get("npc_cost", actor.gnome_mods.get("npc_cost", 2)))
			var witch_result: Dictionary = side_npcs_controller.interact_witch(int(actor.peer_id), actor.mushroom_count, npc_cost)
			if bool(witch_result.get("ok", false)):
				actor.set_mushroom_count(actor.mushroom_count - int(witch_result["consumed"]))
				_show_witch_mist(GameState.match_id)
				return
		elif npc_id == "goblin":
			var goblin_cost := int(payload.get("npc_cost", actor.gnome_mods.get("npc_cost", 2)))
			var goblin_result: Dictionary = side_npcs_controller.interact_goblin(int(actor.peer_id), false, actor.mushroom_count, goblin_cost, false, {})
			if bool(goblin_result.get("ok", false)):
				actor.set_mushroom_count(actor.mushroom_count - int(goblin_result["consumed"]))
				return
		elif npc_id == "wizard_ghost":
			if side_npcs_controller.claim_wizard_ghost(int(actor.peer_id), false):
				return

	if interactables_controller != null:
		var prop_hit: Dictionary = interactables_controller.find_nearest_interaction(tap_position, false)
		_dispatch_interactable_hit(actor, prop_hit, payload)

func _dispatch_interactable_hit(actor: Node3D, prop_hit: Dictionary, payload: Dictionary) -> void:
	if prop_hit.is_empty():
		return
	var kind := String(prop_hit.get("kind", ""))
	var prop_id := String(prop_hit.get("id", ""))
	if kind == "awning_rope":
		interactables_controller.slash_awning_rope(prop_id, int(actor.peer_id))
	elif kind == "dumbwaiter":
		var fake_crank := bool(payload.get("fake_crank", actor.gnome_mods.get("fake_crank", false)))
		interactables_controller.crank_dumbwaiter(int(prop_hit.get("target_floor", 1)), int(actor.peer_id), fake_crank)
	elif kind == "cask_drop":
		interactables_controller.drop_cask_barricade(prop_id, int(actor.peer_id))
	elif kind == "curtain":
		var silent_hem: bool = not actor.is_hunter and bool(actor.gnome_mods.get("ghost_hem", false)) and bool(actor.is_crouched)
		interactables_controller.brush_curtain(prop_id, bool(prop_hit.get("is_back_side", false)), silent_hem)
	elif kind == "breakable" and actor.is_hunter:
		var break_mult := float(actor.knight_mods.get("break_speed_mult", 1.0))
		interactables_controller.damage_breakable(prop_id, 0.45, break_mult, int(actor.peer_id))

func _handle_gnome_gadget(gnome: Node3D, payload: Dictionary) -> void:
	var gadget_id: StringName = StringName(payload.get("gadget", gnome.held_gadget))
	var pos: Vector3 = payload.get("position", gnome.global_position)
	var direction: Vector3 = payload.get("direction", Vector3.FORWARD)
	if gadget_id == &"smoke":
		gnome.set_held_gadget(&"")
		_show_smoke(pos, 4.6, 4.5, COLOR_PURPLE)
		_broadcast_toast("Дымовуха Ведьмы накрыла площадь!", COLOR_PURPLE)
	elif gadget_id == &"catalyst":
		for stone_index in range(BazaarLayout.SUNSTONES.size()):
			var stone_pos: Vector3 = BazaarLayout.SUNSTONES[stone_index]["pos"]
			if GameState.sunstone_progress[stone_index] < 1.0 and _can_reach_stone(gnome, stone_pos, 3.8, pos):
				gnome.set_held_gadget(&"")
				_advance_sunstone(stone_index, CATALYST_BONUS)
				if bazaar_map != null:
					bazaar_map.update_sunstone_visual(stone_index, GameState.sunstone_progress[stone_index], false)
				_broadcast_toast("Катализатор Ведьмы зарядил Камень на +35%!", COLOR_GNOME)
				return
	elif gadget_id == &"net":
		gnome.set_held_gadget(&"")
		for candidate in _get_all_players():
			if not candidate.is_hunter:
				continue
			if pos.distance_to(candidate.global_position) <= NET_STUN_RADIUS:
				candidate.apply_stun(NET_STUN_DURATION)
				if int(candidate.carried_victim_id) != -1:
					_release_carried_gnome(candidate, gnome)
				_broadcast_toast("БОНК! Розовый сачок оглушил Рыцаря!", Color("ff80c8"))
				return
		_broadcast_toast("Сачок просвистел мимо!", COLOR_GOLD)
	elif gadget_id == &"whistle":
		gnome.set_held_gadget(&"")
		var flat_dir := Vector3(direction.x, 0.0, direction.z).normalized()
		var decoy_pos := pos + (flat_dir if flat_dir.length_squared() > 0.01 else Vector3.FORWARD) * 9.0
		if side_npcs_controller != null:
			side_npcs_controller.distract_owl(decoy_pos)
		_emit_noise_ping(decoy_pos, COLOR_CYAN, "СВИСТОК-ОБМАНКА!", 4.0)

func _handle_gnome_wriggle(gnome: Node3D, payload: Dictionary) -> void:
	if gnome.actor_state != &"carried":
		return
	var carrier: Node3D = null
	for candidate in _get_all_players():
		if candidate.is_hunter and int(candidate.carried_victim_id) == int(gnome.peer_id):
			carrier = candidate
			break
	if carrier == null:
		gnome.set_actor_state(&"free")
		return

	var wriggle_mult := float(payload.get("wriggle_mult", gnome.gnome_mods.get("wriggle_mult", 1.0)))
	var resist := float(carrier.knight_mods.get("carry_wriggle_resist", 1.0))
	var progress := float(_wriggle_progress.get(int(gnome.peer_id), 0.0)) + WRIGGLE_STEP * wriggle_mult * resist
	_wriggle_progress[int(gnome.peer_id)] = progress
	carrier.set_carrying_victim(int(gnome.peer_id), clampf(progress, 0.2, 1.0))

	if progress >= 1.0:
		_wriggle_progress.erase(int(gnome.peer_id))
		carrier.apply_stun(WRIGGLE_BREAK_STUN)
		_release_carried_gnome(carrier, null)
		_broadcast_toast("Гном вырвался из мешка!", COLOR_GNOME)

func _return_held_relic(actor: Node3D) -> void:
	if not actor.held_relic:
		return
	if actor.held_relic_index >= 0:
		_relic_available[actor.held_relic_index] = true
	actor.set_held_relic(false)

func _stash_carried_gnome_in_pen(knight: Node3D) -> void:
	var victim := _find_player(int(knight.carried_victim_id))
	knight.set_carrying_victim(-1, 0.0)
	if victim == null:
		return
	_wriggle_progress.erase(int(victim.peer_id))
	_bag_rescue_progress.erase(int(victim.peer_id))
	victim.capture_count += 1
	_total_captures += 1
	GameState.captured_counts[int(victim.peer_id)] = victim.capture_count
	_return_held_relic(victim)

	if victim.capture_count >= GameState.MAX_CAPTURES_BEFORE_SPIRIT:
		victim.set_actor_state(&"spirit")
		victim.teleport_to(BazaarLayout.PEN_WELL_TOP + Vector3(0.0, 1.2, 0.0))
		_broadcast_toast("3-я поимка! Гном стал духом-светлячком!", COLOR_CYAN)
	else:
		victim.set_actor_state(&"caged")
		var cage_offset := Vector3(randf_range(-1.1, 1.1), 0.0, randf_range(-1.1, 1.1))
		victim.teleport_to(BazaarLayout.PEN_POS + cage_offset)
		_broadcast_toast("Гном заперт в Загоне! (%d/%d)" % [victim.capture_count, GameState.MAX_CAPTURES_BEFORE_SPIRIT], COLOR_KNIGHT)

func _release_carried_gnome(carrier: Node3D, rescuer: Node3D) -> void:
	var victim := _find_player(int(carrier.carried_victim_id))
	carrier.set_carrying_victim(-1, 0.0)
	if victim == null:
		return
	_bag_rescue_progress.erase(int(victim.peer_id))
	_wriggle_progress.erase(int(victim.peer_id))
	victim.set_actor_state(&"free")
	var behind := Vector3(sin(carrier.body_yaw), 0.0, cos(carrier.body_yaw)) * 1.1
	var drop_position := carrier.global_position
	for angle in [0.0, PI * 0.5, -PI * 0.5, PI]:
		var offset := behind.rotated(Vector3.UP, angle)
		if not victim.test_move(carrier.global_transform, offset):
			drop_position += offset
			break
	victim.teleport_to(drop_position)
	if rescuer != null:
		var haste_sec := float(rescuer.gnome_mods.get("rescue_haste_sec", 0.0))
		if haste_sec > 0.0:
			rescuer.apply_speed_boost(haste_sec, 1.15)
			victim.apply_speed_boost(haste_sec, 1.15)
		_broadcast_toast("Мешок развязан со спины!", COLOR_GNOME)

func _free_single_caged_gnome(prisoner: Node3D) -> void:
	prisoner.set_actor_state(&"free")
	prisoner.is_lockpicking = false
	prisoner.teleport_to(BazaarLayout.PEN_POS + Vector3(0.0, 0.0, -2.6))
	_emit_noise_ping(BazaarLayout.PEN_POS, COLOR_GNOME, "ОТМЫЧКА!", 4.0)
	_broadcast_toast("Пленник взломал замок Загона изнутри!", COLOR_GNOME)

func _free_all_caged_gnomes(caged_gnomes: Array, rescuer: Node3D) -> void:
	var haste_sec := float(rescuer.gnome_mods.get("rescue_haste_sec", 0.0)) if rescuer != null else 0.0
	if haste_sec > 0.0 and rescuer != null:
		rescuer.apply_speed_boost(haste_sec, 1.15)
	for gnome in caged_gnomes:
		gnome.set_actor_state(&"free")
		gnome.teleport_to(BazaarLayout.PEN_POS + Vector3(0.0, 0.0, -2.6))
		if haste_sec > 0.0:
			gnome.apply_speed_boost(haste_sec, 1.15)
	_emit_noise_ping(BazaarLayout.PEN_POS, COLOR_GNOME, "ЗАГОН ОТКРЫТ!", 4.0)
	_broadcast_toast("Загон взломан! Пленники на свободе!", COLOR_GNOME)

func _mark_gnome_escaped(gnome: Node3D) -> void:
	gnome.set_actor_state(&"escaped")
	var escaped_id := int(gnome.peer_id)
	if not GameState.escaped_peer_ids.has(escaped_id):
		GameState.escaped_peer_ids.append(escaped_id)
	_broadcast_toast("Гном сбежал в Лесную Нору! (%d)" % GameState.escaped_peer_ids.size(), COLOR_GNOME)

func _on_player_footprint_stepped(_actor_peer_id: int, step_position: Vector3, step_yaw: float, lifetime: float, bright: bool) -> void:
	_rpc_spawn_footprint(GameState.match_id, step_position, step_yaw, lifetime, bright)
	if _is_online_authority():
		_rpc_spawn_footprint.rpc(GameState.match_id, step_position, step_yaw, lifetime, bright)

func _on_player_afk_giggled(_actor_peer_id: int, actor_position: Vector3) -> void:
	if not player_list_utils.is_world_authority():
		return
	_emit_noise_ping(actor_position, COLOR_GOLD, "ХИ-ХИ!", 4.5, true)

func _on_player_plunge_shockwave(actor_peer_id: int, impact_position: Vector3) -> void:
	if not player_list_utils.is_world_authority():
		return
	_show_smoke(impact_position, PLUNGE_SHOCKWAVE_RADIUS, 1.6, COLOR_KNIGHT)
	for candidate in _get_all_players():
		if int(candidate.peer_id) == actor_peer_id or candidate.is_hunter or candidate.actor_state != &"free":
			continue
		if impact_position.distance_to(candidate.global_position) <= PLUNGE_SHOCKWAVE_RADIUS:
			candidate.apply_slow(PLUNGE_SHOCKWAVE_DURATION, PLUNGE_SHOCKWAVE_SLOW)

func _on_interactable_noise_event(world_pos: Vector3, color: Color, tag: String, is_loud: bool) -> void:
	if not player_list_utils.is_world_authority():
		return
	_emit_noise_ping(world_pos, color, tag, 4.2 if is_loud else 2.6)
	if world_pos.y < 1.5:
		for knight in _get_all_players():
			if knight.is_hunter and bool(knight.knight_mods.get("belfry_watch", false)) and knight.global_position.y >= 2.8:
				var nearest_gnome: Node3D = null
				var best_dist := 8.5
				for candidate in _get_all_players():
					if candidate.is_hunter or candidate.actor_state != &"free":
						continue
					var dist: float = candidate.global_position.distance_to(world_pos)
					if dist < best_dist:
						best_dist = dist
						nearest_gnome = candidate
				if nearest_gnome != null:
					_add_or_refresh_reveal("knight", int(nearest_gnome.peer_id), 3.0, COLOR_GOLD, "ЯСТРЕБ")
				break

func _on_snare_triggered(snare_owner_id: int, victim_peer_id: int, _world_pos: Vector3, duration: float) -> void:
	var victim := _find_player(victim_peer_id)
	if victim != null:
		victim.apply_stun(duration)
	if not player_list_utils.is_world_authority():
		return
	if victim != null:
		var reveal_sec := float(victim.knight_mods.get("snare_reveal_sec", 0.0))
		if reveal_sec > 0.0:
			_add_or_refresh_reveal("knight", snare_owner_id, reveal_sec, COLOR_KNIGHT, "ПОНОЖИ")
	_broadcast_toast("Рыцарь угодил в лиану на %.1fс!" % duration, COLOR_GNOME)

func _on_npc_announcement(title: String, color: Color, world_pos: Vector3) -> void:
	_broadcast_toast(title, color)
	_emit_noise_ping(world_pos, color, title, 4.0)

func _on_npc_reveal_requested(target_role: String, target_peer_id: int, duration: float, color: Color, reason: String) -> void:
	_add_or_refresh_reveal(target_role, target_peer_id, duration, color, reason)

func _on_npc_gadget_granted(target_peer_id: int, gadget_id: StringName) -> void:
	var receiver := _find_player(target_peer_id)
	if receiver != null:
		receiver.set_held_gadget(gadget_id)

func _on_npc_global_buff_applied(side: String, duration: float) -> void:
	if side == "gnomes":
		_gnome_buff_timer = maxf(_gnome_buff_timer, duration)
		for knight in _get_all_players():
			if knight.is_hunter:
				_add_or_refresh_reveal("gnome", int(knight.peer_id), duration, COLOR_CYAN, "КОРОЛЬ МАГОВ")
	elif side == "knights":
		_knight_buff_timer = maxf(_knight_buff_timer, duration)
		for gnome in _get_all_players():
			if not gnome.is_hunter and gnome.actor_state == &"free":
				_add_or_refresh_reveal("knight", int(gnome.peer_id), duration, COLOR_KNIGHT, "КОРОЛЬ МАГОВ")

func _add_or_refresh_reveal(viewer_role: String, target_peer_id: int, duration: float, color: Color, reason: String) -> void:
	_show_reveal(viewer_role, target_peer_id, duration, color, reason)
	if _is_online_authority():
		for peer_id in multiplayer.get_peers():
			if GameState.is_peer_hunter(peer_id) == (viewer_role == "knight"):
				_show_reveal.rpc_id(peer_id, viewer_role, target_peer_id, duration, color, reason)

@rpc("authority", "call_remote", "reliable")
func _show_reveal(viewer_role: String, target_peer_id: int, duration: float, color: Color, reason: String) -> void:
	var target := _find_player(target_peer_id)
	if target != null and GameState.is_peer_hunter(_local_peer_id()) == (viewer_role == "knight"):
		target.trigger_aura(color, duration)
	for entry in _active_reveals:
		if String(entry["viewer_role"]) == viewer_role and int(entry["target_peer_id"]) == target_peer_id:
			entry["remaining"] = maxf(float(entry["remaining"]), duration)
			entry["color"] = color
			entry["reason"] = reason
			return
	_active_reveals.append({
		"viewer_role": viewer_role,
		"target_peer_id": target_peer_id,
		"remaining": duration,
		"color": color,
		"reason": reason,
	})

@rpc("authority", "call_remote", "reliable")
func _show_witch_mist(round_id: int) -> void:
	if round_id != GameState.match_id:
		return
	var witch: Dictionary = BazaarLayout.SIDE_NPCS["witch"]
	if clue_effects != null:
		clue_effects.spawn_mist_zone(witch.pos, witch.mist_radius, witch.mist_height, side_npcs_controller.WITCH_MIST_DURATION)
	if _is_online_authority():
		_show_witch_mist.rpc(round_id)

@rpc("authority", "call_remote", "reliable")
func _show_smoke(world_pos: Vector3, radius: float, duration: float, color: Color) -> void:
	if clue_effects != null:
		clue_effects.spawn_smoke_cloud(world_pos, radius, duration, color)
	if _is_online_authority():
		_show_smoke.rpc(world_pos, radius, duration, color)

func _emit_noise_ping(world_pos: Vector3, color: Color, label_text: String, duration: float, moths: bool = false) -> void:
	_rpc_noise_ping(GameState.match_id, world_pos, color, label_text, duration, moths)
	if _is_online_authority():
		_rpc_noise_ping.rpc(GameState.match_id, world_pos, color, label_text, duration, moths)

func _broadcast_toast(text: String, color: Color) -> void:
	if match_hud != null:
		match_hud.push_toast(text, color)
	if _is_online_authority():
		_rpc_toast.rpc(text, color)

func _sync_local_loadout_hud() -> void:
	if match_hud == null:
		return
	var local_player := _find_player(_local_peer_id())
	if local_player == null:
		return
	var subtitle := ""
	if local_player.is_hunter:
		subtitle = _archetype_name(local_player.knight_archetype)
	match_hud.set_player_loadout(local_player.is_hunter, local_player.active_perks, subtitle)
	if not _pending_profile_shown and GameState.has_pending_local_profile():
		_pending_profile_shown = true
		match_hud.push_toast("Охота началась с прежним выбором. Новый применится при возврате в лобби.", COLOR_GOLD)

func _refresh_local_hud() -> void:
	if match_hud == null:
		return
	var players := _get_all_players()
	var captive_count := 0
	for actor in players:
		if not actor.is_hunter and (actor.actor_state == &"caged" or actor.actor_state == &"carried"):
			captive_count += 1

	match_hud.update_top_bar(
		GameState.match_phase,
		GameState.phase_timer,
		GameState.lit_sunstone_count(),
		GameState.sunstone_progress.size(),
		captive_count,
		GameState.escaped_peer_ids.size()
	)

	var local_player := _find_player(_local_peer_id())
	if local_player == null:
		return

	match_hud.update_stamina(local_player.stamina / local_player.MAX_STAMINA)
	match_hud.update_abilities({
		"power_label": _power_label_for(local_player),
		"power_cd": local_player.ability_cooldown,
		"snare_visible": not local_player.is_hunter,
		"snare_label": "Лиана",
		"snare_cd": local_player.snare_cooldown,
		"freeze_visible": not local_player.is_hunter and local_player.actor_state == &"free",
		"freeze_active": local_player.is_frozen,
		"freeze_cd": local_player.freeze_cooldown,
		"gadget_name": _gadget_label(local_player.held_gadget),
		"gadget_icon": _gadget_icon(local_player.held_gadget),
		"cam_visible": local_player.is_hunter,
		"cam_mode": "1-е лицо" if local_player.first_person_mode else "3-е лицо",
		"mushrooms": local_player.mushroom_count,
		"relics": 1 if local_player.held_relic else 0,
	})
	match_hud.set_prompt(_compute_local_prompt(local_player, players))

func _refresh_skill_check() -> void:
	var local_id := _local_peer_id()
	if _active_skill_checks.has(local_id):
		var check: Dictionary = _active_skill_checks[local_id]
		match_hud.set_skill_check(
			true,
			float(check["cursor"]),
			float(check["zone_start"]),
			float(check["zone_end"]),
			float(check["great_start"]),
			float(check["great_end"])
		)
	else:
		match_hud.set_skill_check(false, 0.0, 0.4, 0.6, 0.45, 0.5)

func _refresh_local_markers() -> void:
	if match_hud == null:
		return
	var local_player := _find_player(_local_peer_id())
	if local_player == null or local_player.camera == null:
		return

	var markers: Array[Dictionary] = []
	for stone_index in range(BazaarLayout.SUNSTONES.size()):
		if GameState.burrow_open:
			break
		var stone_def: Dictionary = BazaarLayout.SUNSTONES[stone_index]
		var progress := GameState.sunstone_progress[stone_index]
		var pct := mini(99, roundi(progress * 100.0))
		var is_lit := progress >= 1.0
		var stone_label := "Камень %d" % (stone_index + 1)
		if is_lit:
			stone_label = "✦ %s" % stone_def["name"]
		elif pct > 0:
			stone_label += " · %d%%" % pct
		markers.append({
			"pos": stone_def["pos"],
			"floor_hint": true,
			"height": 2.2,
			"label": stone_label,
			"color": COLOR_GOLD if is_lit else (COLOR_KNIGHT if _sunstone_spark_timers[stone_index] > 0.0 else COLOR_CYAN),
			"clamp": not is_lit,
		})

	var any_caged := false
	for actor in _get_all_players():
		if not actor.is_hunter and actor.actor_state == &"caged":
			any_caged = true
			break
	if local_player.is_hunter or any_caged:
		markers.push_front({
			"pos": BazaarLayout.PEN_POS,
			"floor_hint": true,
			"height": 2.0,
			"label": "ЗАГОН (%d%%)" % roundi(_pen_unlock_progress * 100.0) if _pen_unlock_progress > 0.01 else "ЗАГОН",
			"color": COLOR_KNIGHT if any_caged else COLOR_GOLD,
			"clamp": any_caged or int(local_player.carried_victim_id) != -1,
		})

	if local_player.is_hunter:
		for ping in _active_noise_pings:
			markers.append({
				"pos": ping["pos"],
				"height": 1.4,
				"label": String(ping["label"]),
				"color": ping["color"],
				"clamp": true,
			})
	elif bool(local_player.gnome_mods.get("npc_aura", false)) and side_npcs_controller != null:
		for npc_aura in side_npcs_controller.get_npc_aura_positions():
			markers.append({
				"pos": npc_aura["pos"],
				"height": 1.9,
				"label": String(npc_aura["name"]),
				"color": npc_aura["color"],
				"clamp": false,
			})

	var viewer_role := "knight" if local_player.is_hunter else "gnome"
	for reveal in _active_reveals:
		if String(reveal["viewer_role"]) != viewer_role:
			continue
		var target := _find_player(int(reveal["target_peer_id"]))
		if target == null:
			continue
		markers.push_front({
			"pos": target.global_position,
			"height": 1.8,
			"label": String(reveal["reason"]),
			"color": reveal["color"],
			"clamp": true,
		})

	if GameState.burrow_open:
		markers.push_front({
			"pos": BazaarLayout.BURROW_POS,
			"floor_hint": true,
			"height": 2.4,
			"label": "ЛЕСНАЯ НОРА",
			"color": COLOR_GNOME,
			"clamp": true,
		})

	match_hud.update_markers(local_player.camera, local_player.global_position, markers)

func _compute_local_prompt(local_player: Node3D, players: Array) -> String:
	if local_player.actor_state == &"carried":
		var pct := roundi(float(_wriggle_progress.get(int(local_player.peer_id), 0.0)) * 100.0)
		return "[F] Брыкаться в мешке (%d%%)" % pct
	if local_player.actor_state == &"caged":
		var knights: Array = []
		for candidate in players:
			if candidate.is_hunter:
				knights.append(candidate)
		var pick_pct := roundi(_pen_self_lockpick_progress * 100.0)
		if _is_knight_guarding_pen(knights):
			return "Рыцарь у Загона — отмычка на паузе (%d%%)" % pick_pct
		return "Удерживайте [E] — Взломать замок изнутри (%d%%)" % pick_pct
	if local_player.actor_state == &"spirit":
		return "Вы дух-светлячок — освещайте путь команде!"
	if local_player.actor_state == &"escaped":
		return "Вы спаслись в Лесной Норе!"
	if not local_player.is_hunter and local_player.is_frozen:
		return "Статуя · Выдержка %d%% · [C] или шаг — отмена" % roundi(local_player.freeze_nerves * 100.0)

	if local_player.is_hunter:
		if int(local_player.carried_victim_id) != -1:
			if local_player.global_position.distance_to(BazaarLayout.PEN_POS) <= PEN_STASH_RADIUS:
				return "[E] Посадить гнома в Загон"
			return "Отнесите гнома в Загон под Часовой Башней"
		for candidate in players:
			if not candidate.is_hunter and candidate.actor_state == &"free" and local_player.global_position.distance_to(candidate.global_position) <= BAG_CAPTURE_RADIUS and _can_reach_gnome(local_player, candidate):
				return "[ЛКМ] Схватить гнома в мешок"
		for stone_index in range(BazaarLayout.SUNSTONES.size()):
			var stone_pos: Vector3 = BazaarLayout.SUNSTONES[stone_index]["pos"]
			var progress := GameState.sunstone_progress[stone_index]
			if progress > 0.0 and progress < 1.0 and _can_reach_stone(local_player, stone_pos):
				return "[ЛКМ] Ударить Солнечный Камень"
	else:
		for candidate in players:
			if candidate.is_hunter and int(candidate.carried_victim_id) != -1 and local_player.global_position.distance_to(candidate.global_position) <= BAG_UNTIE_RADIUS and _can_reach_gnome(candidate, local_player):
				var rescue_pct := roundi(float(_bag_rescue_progress.get(int(candidate.carried_victim_id), 0.0)) * 100.0)
				return "Удерживайте [E] — Развязать мешок (%d%%)" % rescue_pct
		for candidate in players:
			if not candidate.is_hunter and candidate.actor_state == &"caged" and local_player.global_position.distance_to(BazaarLayout.PEN_POS) <= PEN_UNLOCK_RADIUS:
				return "Удерживайте [E] — Взломать Загон (%d%%)" % roundi(_pen_unlock_progress * 100.0)
		for stone_index in range(BazaarLayout.SUNSTONES.size()):
			var stone_pos: Vector3 = BazaarLayout.SUNSTONES[stone_index]["pos"]
			var progress := GameState.sunstone_progress[stone_index]
			if progress < 1.0 and _can_reach_stone(local_player, stone_pos):
				var warning := " · Будет шумно!" if _sunstone_spark_timers[stone_index] > 0.0 else ""
				if local_player.held_relic:
					return "[E] Внести Реликвию (+40%)" + warning
				return "Удерживайте [E] — Зарядить Камень (%d%%)" % mini(99, roundi(progress * 100.0)) + warning
		if _ritual_open() and not local_player.held_relic:
			for relic_index in range(_relic_available.size()):
				if _relic_available[relic_index] and local_player.global_position.distance_to(BazaarLayout.RELIC_SPAWNS[relic_index]) <= RELIC_PICKUP_RADIUS:
					return "[E] Поднять Реликвию (+40% к Камню)"

	if side_npcs_controller != null:
		var npc_near: Dictionary = side_npcs_controller.find_nearest_npc_interaction(local_player.global_position, local_player.is_hunter)
		if not npc_near.is_empty():
			return String(npc_near.get("prompt", ""))

	if interactables_controller != null:
		var prop_near: Dictionary = interactables_controller.find_nearest_interaction(local_player.global_position, local_player.is_hunter)
		if not prop_near.is_empty():
			return String(prop_near.get("prompt", ""))

	return ""

func _build_match_snapshot() -> PackedByteArray:
	var player_states: Dictionary = {}
	for actor in _get_all_players():
		var entry := {
			"state": String(actor.actor_state),
			"captures": actor.capture_count,
			"carried": int(actor.carried_victim_id),
			"relic": actor.held_relic,
			"gadget": String(actor.held_gadget),
			"mushrooms": actor.mushroom_count,
		}
		if actor.teleport_revision > 0:
			entry["revision"] = actor.teleport_revision
			entry["position"] = actor.teleport_destination
		if actor.gadget_revision > 0:
			entry["inventory"] = actor.gadget_revision
		if actor.stun_remaining > 0.0:
			entry["stun"] = actor.stun_remaining
			if actor.landing_end_frame > 0:
				entry["landing"] = actor.landing_end_frame
		if actor.slow_remaining > 0.0:
			entry["slow"] = Vector2(actor.slow_remaining, actor.slow_multiplier)
		if actor.speed_boost_timer > 0.0:
			entry["boost"] = Vector2(actor.speed_boost_timer, actor.speed_boost_multiplier)
		player_states[int(actor.peer_id)] = entry
	var snapshot := {
		"match_id": GameState.match_id,
		"hunters": GameState.hunter_peer_ids,
		"wriggle": _wriggle_progress,
		"untie": _bag_rescue_progress,
		"phase": GameState.match_phase,
		"timer": GameState.phase_timer,
		"burrow_open": GameState.burrow_open,
		"sunstones": Array(GameState.sunstone_progress),
		"sparks": Array(_sunstone_spark_timers),
		"relics": _relic_available,
		"pen_progress": _pen_unlock_progress,
		"pen_self_progress": _pen_self_lockpick_progress,
		"clay_statues": bazaar_map.clay_statues.get_state() if (bazaar_map != null and bazaar_map.clay_statues != null) else [],
		"npcs": side_npcs_controller.get_public_state() if side_npcs_controller != null else {},
		"escaped": GameState.escaped_peer_ids,
		"players": player_states,
	}
	return var_to_bytes(snapshot).compress(FileAccess.COMPRESSION_DEFLATE)

@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_apply_match_snapshot(packet: PackedByteArray, check: Dictionary) -> void:
	if GameState.game_state == GameState.State.STARTED and GameState.match_phase != GameState.MatchPhase.FINISHED:
		_apply_match_snapshot(packet, check)

@rpc("authority", "call_remote", "reliable")
func _rpc_apply_final_snapshot(packet: PackedByteArray) -> void:
	if GameState.match_phase == GameState.MatchPhase.FINISHED:
		_apply_match_snapshot(packet, {})

func _apply_match_snapshot(packet: PackedByteArray, check: Dictionary) -> void:
	var snapshot: Dictionary = bytes_to_var(packet.decompress_dynamic(MAX_SNAPSHOT_BYTES, FileAccess.COMPRESSION_DEFLATE))
	if snapshot["match_id"] != GameState.match_id or int(snapshot["phase"]) < GameState.match_phase:
		return
	var next_phase: GameState.MatchPhase = int(snapshot.get("phase", GameState.match_phase)) as GameState.MatchPhase
	if next_phase == GameState.MatchPhase.ENDGAME and GameState.match_phase == GameState.MatchPhase.RITUAL:
		GameState.set_match_phase(next_phase)
	GameState.phase_timer = float(snapshot["timer"])
	var local_id := _local_peer_id()
	if next_phase != GameState.MatchPhase.RITUAL or check.is_empty() or int(check["id"]) <= _last_attempted_check:
		_active_skill_checks.erase(local_id)
	elif _active_skill_checks.get(local_id, {}).get("id", 0) != check["id"]:
		_active_skill_checks[local_id] = check
		if check.has("ready_timeout"):
			_rpc_skill_check_ready.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, GameState.match_id, check["id"], Engine.get_physics_frames())
	GameState.burrow_open = bool(snapshot.get("burrow_open", GameState.burrow_open))
	if bazaar_map != null:
		bazaar_map.set_burrow_open(GameState.burrow_open)

	var raw_sunstones: Array = snapshot.get("sunstones", [])
	var raw_sparks: Array = snapshot.get("sparks", [])
	for stone_index in range(mini(raw_sunstones.size(), GameState.sunstone_progress.size())):
		GameState.sunstone_progress[stone_index] = float(raw_sunstones[stone_index])
		if stone_index < raw_sparks.size():
			_sunstone_spark_timers[stone_index] = float(raw_sparks[stone_index])
		if bazaar_map != null:
			bazaar_map.update_sunstone_visual(stone_index, GameState.sunstone_progress[stone_index], _sunstone_spark_timers[stone_index] > 0.0)

	var raw_relics: Array = snapshot.get("relics", [])
	for relic_index in range(mini(raw_relics.size(), _relic_available.size())):
		_relic_available[relic_index] = bool(raw_relics[relic_index])

	_pen_unlock_progress = float(snapshot.get("pen_progress", _pen_unlock_progress))
	_pen_self_lockpick_progress = float(snapshot.get("pen_self_progress", _pen_self_lockpick_progress))
	if bazaar_map != null:
		bazaar_map.update_garland_fill(float(GameState.lit_sunstone_count()) / float(GameState.SUNSTONES_REQUIRED))
		if bazaar_map.clay_statues != null and snapshot.has("clay_statues"):
			bazaar_map.clay_statues.apply_state(snapshot["clay_statues"])
	if side_npcs_controller != null:
		side_npcs_controller.apply_public_state(snapshot["npcs"])
	var previous_wriggle := _wriggle_progress
	_wriggle_progress = snapshot["wriggle"]
	_bag_rescue_progress = snapshot["untie"]
	GameState.hunter_peer_ids.assign(snapshot["hunters"])
	GameState.hunter_peer_id = GameState.hunter_peer_ids[0] if not GameState.hunter_peer_ids.is_empty() else 0
	var raw_escaped: Array = snapshot.get("escaped", [])
	GameState.escaped_peer_ids.clear()
	for escaped_id in raw_escaped:
		GameState.escaped_peer_ids.append(int(escaped_id))

	var player_states: Dictionary = snapshot.get("players", {})
	for raw_peer_id in player_states.keys():
		var actor := _find_player(int(raw_peer_id))
		if actor == null:
			continue
		var entry: Dictionary = player_states[raw_peer_id]
		var target_state := StringName(entry.get("state", "free"))
		if actor.actor_state != target_state:
			actor.set_actor_state(target_state)
		if target_state == &"carried" and not actor.is_multiplayer_authority() and _wriggle_progress.get(raw_peer_id, 0.0) > previous_wriggle.get(raw_peer_id, 0.0):
			actor._set_action_anim(&"wriggle", 0.35)
		var revision := int(entry.get("revision", 0))
		if revision > actor.teleport_revision:
			actor.teleport_to(entry["position"], revision)
		if actor.is_multiplayer_authority():
			if entry.has("stun"):
				var remaining := float(entry["stun"])
				if entry.has("landing"):
					remaining = minf(remaining, float(int(entry.landing) - Engine.get_physics_frames()) / Engine.physics_ticks_per_second)
				if remaining > 0.0:
					actor.apply_stun(remaining)
			if entry.has("slow"):
				var slow: Vector2 = entry["slow"]
				actor.apply_slow(slow.x, slow.y)
			if entry.has("boost"):
				var boost: Vector2 = entry["boost"]
				actor.apply_speed_boost(boost.x, boost.y)
		actor.capture_count = int(entry.get("captures", 0))
		if actor.capture_count > 0:
			GameState.captured_counts[int(raw_peer_id)] = actor.capture_count
		var carried_id := int(entry.get("carried", -1))
		var wriggle := float(_wriggle_progress.get(carried_id, 0.0))
		var sway := maxf(0.2, wriggle) if wriggle > 0.0 else 0.0
		if int(actor.carried_victim_id) != carried_id or actor.wriggle_sway_strength != sway:
			actor.set_carrying_victim(carried_id, sway)
		actor.set_held_relic(bool(entry.get("relic", false)))
		actor.set_held_gadget(StringName(entry.get("gadget", "")), int(entry.get("inventory", 0)))
		actor.set_mushroom_count(int(entry.get("mushrooms", 0)))

@rpc("any_peer", "call_remote", "reliable")
func _rpc_skill_check_ready(round_id: int, check_id: int, ready_frame: int) -> void:
	if not player_list_utils.is_world_authority() or round_id != GameState.match_id:
		return
	var check: Dictionary = _active_skill_checks.get(multiplayer.get_remote_sender_id(), {})
	if check.get("id") == check_id and check.has("ready_timeout") and ready_frame >= 0:
		check.erase("ready_timeout")
		check["ready_frame"] = ready_frame

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_skill_check(round_id: int, check_id: int, pressed_frame: int = -1) -> void:
	if not player_list_utils.is_world_authority() or round_id != GameState.match_id:
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var check: Dictionary = _active_skill_checks.get(sender_id, {})
	if check.get("id") == check_id and not check.has("ready_timeout"):
		_resolve_skill_check_attempt(sender_id, pressed_frame)

@rpc("authority", "call_remote", "reliable")
func _rpc_toast(text: String, color: Color) -> void:
	if match_hud != null:
		match_hud.push_toast(text, color)

@rpc("authority", "call_remote", "unreliable")
func _rpc_noise_ping(round_id: int, world_pos: Vector3, color: Color, label_text: String, duration: float, moths: bool) -> void:
	if round_id != GameState.match_id:
		return
	if clue_effects != null:
		clue_effects.spawn_noise_ping(world_pos, color, label_text, duration)
		if moths:
			clue_effects.spawn_moth_burst(world_pos)
	_active_noise_pings.append({
		"pos": world_pos,
		"color": color,
		"label": label_text,
		"remaining": duration,
	})

@rpc("authority", "call_remote", "unreliable")
func _rpc_spawn_footprint(round_id: int, step_position: Vector3, step_yaw: float, lifetime: float, bright: bool) -> void:
	if round_id != GameState.match_id:
		return
	var local_player := _find_player(_local_peer_id())
	var bonus_sec := float(local_player.knight_mods.get("extra_track_sec", 0.0)) if (local_player != null and local_player.is_hunter) else 0.0
	if clue_effects != null:
		clue_effects.spawn_footprint(step_position, step_yaw, lifetime + bonus_sec, bright)

func _get_all_players() -> Array:
	var result: Array = []
	if player_container == null:
		return result
	for child in player_container.get_children():
		if is_instance_valid(child) and child is CharacterBody3D and not child.is_queued_for_deletion():
			result.append(child)
	return result

func _find_player(target_peer_id: int) -> Node3D:
	if player_container == null:
		return null
	var candidate := player_container.get_node_or_null(str(target_peer_id))
	if candidate is Node3D and is_instance_valid(candidate):
		return candidate
	return null

func _get_available_relic_positions() -> Array[Vector3]:
	var positions: Array[Vector3] = []
	for relic_index in range(_relic_available.size()):
		if _relic_available[relic_index]:
			positions.append(BazaarLayout.RELIC_SPAWNS[relic_index])
	return positions

func _collect_free_gnome_positions(players: Array) -> Dictionary:
	var result: Dictionary = {}
	for actor in players:
		if not actor.is_hunter and actor.actor_state == &"free":
			result[int(actor.peer_id)] = actor.global_position
	return result

func _is_online_authority() -> bool:
	if GameState.solo_practice_mode:
		return false
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		return false
	return multiplayer.is_server()

func _local_peer_id() -> int:
	if GameState.solo_practice_mode or multiplayer.multiplayer_peer == null:
		return 1
	return multiplayer.get_unique_id()

func _archetype_name(archetype: int) -> String:
	match archetype:
		GameState.KnightArchetype.OLD_MOSS:
			return "Старый Мох"
		GameState.KnightArchetype.CRAG_HOWLER:
			return "Скальный Ревун"
		GameState.KnightArchetype.BOG_LEAPER:
			return "Болотный Прыгун"
		_:
			return "Королевский Рыцарь"

func _power_label_for(actor: Node3D) -> String:
	if not actor.is_hunter:
		return "Брыкаться" if actor.actor_state == &"carried" else "Рывок"
	match actor.knight_archetype:
		GameState.KnightArchetype.OLD_MOSS:
			return "Чутьё"
		GameState.KnightArchetype.CRAG_HOWLER:
			return "Рёв"
		GameState.KnightArchetype.BOG_LEAPER:
			return "Прыжок"
		_:
			return "Таран"

func _gadget_label(gadget_id: StringName) -> String:
	match gadget_id:
		&"smoke":
			return "Дымовуха"
		&"brew":
			return "Тихий Спринт"
		&"catalyst":
			return "Катализатор"
		&"net":
			return "Розовый Сачок"
		&"whistle":
			return "Свисток"
		_:
			return "Пусто"

func _gadget_icon(gadget_id: StringName) -> String:
	match gadget_id:
		&"smoke":
			return "💨"
		&"brew":
			return "🧪"
		&"catalyst":
			return "✨"
		&"net":
			return "🥅"
		&"whistle":
			return "📯"
		_:
			return "🎒"
