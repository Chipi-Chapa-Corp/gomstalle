extends GutTest

var _original_desired_hunters := 0
var _original_phase: GameState.MatchPhase = GameState.MatchPhase.WAITING
var _original_burrow_open := false
var _original_timer := 0.0
var _original_sunstones := PackedFloat32Array()
var _original_peer_perks: Dictionary = {}
var _original_peer_roles: Dictionary = {}
var _original_peer_archetypes: Dictionary = {}
var _original_peer_hats: Dictionary = {}
var _original_escaped: Array[int] = []
var _original_winner := ""
var _original_solo_mode := false
var _original_room_id := 0
var _original_state: GameState.State = GameState.State.IDLE
var _original_last_summary: Dictionary = {}

func before_each() -> void:
	_original_desired_hunters = GameState.desired_hunter_count
	_original_phase = GameState.match_phase
	_original_burrow_open = GameState.burrow_open
	_original_timer = GameState.phase_timer
	_original_sunstones = GameState.sunstone_progress.duplicate()
	_original_peer_perks = GameState.peer_perks.duplicate(true)
	_original_peer_roles = GameState.peer_roles.duplicate(true)
	_original_peer_archetypes = GameState.peer_archetypes.duplicate(true)
	_original_peer_hats = GameState.peer_hats.duplicate(true)
	_original_escaped = GameState.escaped_peer_ids.duplicate()
	_original_winner = GameState.match_winner
	_original_solo_mode = GameState.solo_practice_mode
	_original_room_id = GameState.room_id
	_original_state = GameState.game_state
	_original_last_summary = GameState.last_match_summary.duplicate(true)
	GameState.reset(GameState.State.STARTED)

func after_each() -> void:
	GameState.desired_hunter_count = _original_desired_hunters
	GameState.match_phase = _original_phase
	GameState.burrow_open = _original_burrow_open
	GameState.phase_timer = _original_timer
	GameState.sunstone_progress = _original_sunstones.duplicate()
	GameState.peer_perks = _original_peer_perks.duplicate(true)
	GameState.peer_roles = _original_peer_roles.duplicate(true)
	GameState.peer_archetypes = _original_peer_archetypes.duplicate(true)
	GameState.peer_hats = _original_peer_hats.duplicate(true)
	GameState.escaped_peer_ids = _original_escaped.duplicate()
	GameState.match_winner = _original_winner
	GameState.solo_practice_mode = _original_solo_mode
	GameState.room_id = _original_room_id
	GameState.game_state = _original_state
	GameState.last_match_summary = _original_last_summary.duplicate(true)
	GameState.is_paused = false

func test_hunter_scaling_auto_and_manual_overrides() -> void:
	GameState.desired_hunter_count = 0
	assert_eq(GameState.resolved_hunter_count(2), 1, "2 players auto-scales to 1 hunter")
	assert_eq(GameState.resolved_hunter_count(4), 1, "4 players auto-scales to 1 hunter")
	assert_eq(GameState.resolved_hunter_count(5), 1, "5 players auto-scales to 1 hunter (1v4)")
	assert_eq(GameState.resolved_hunter_count(6), 2, "6 players auto-scales to 2 hunters (2v4)")
	assert_eq(GameState.resolved_hunter_count(8), 2, "8 players auto-scales to 2 hunters (2v6)")

	GameState.desired_hunter_count = 1
	assert_eq(GameState.resolved_hunter_count(8), 1, "Manual 1-hunter cap must hold even with 8 players")

	GameState.desired_hunter_count = 2
	assert_eq(GameState.resolved_hunter_count(2), 1, "Manual 2-hunter mode still clamps to 1 when under 3 players")
	assert_eq(GameState.resolved_hunter_count(3), 2, "Manual 2-hunter mode activates at 3+ players")
	assert_eq(GameState.resolved_hunter_count(6), 2, "Manual 2-hunter mode allows 2 hunters at 6 players")

func test_three_of_four_sunstones_trigger_endgame_phase() -> void:
	GameState.sunstone_progress = PackedFloat32Array([1.0, 1.0, 0.4, 0.0])
	assert_eq(GameState.lit_sunstone_count(), 2, "Two full sunstones should not meet threshold")
	assert_true(GameState.lit_sunstone_count() < GameState.SUNSTONES_REQUIRED, "Threshold requires 3 sunstones")

	GameState.sunstone_progress[2] = 1.0
	assert_eq(GameState.lit_sunstone_count(), 3, "Three full sunstones satisfy SUNSTONES_REQUIRED")

	var phase_events: Array[int] = []
	var phase_listener := func(next_phase: GameState.MatchPhase):
		phase_events.append(next_phase)
	GameState.match_phase_changed.connect(phase_listener)
	GameState.set_match_phase(GameState.MatchPhase.ENDGAME)
	GameState.match_phase_changed.disconnect(phase_listener)

	assert_eq(GameState.match_phase, GameState.MatchPhase.ENDGAME, "Phase must become ENDGAME")
	assert_true(GameState.burrow_open, "Endgame transition must open the burrow")
	assert_almost_eq(GameState.phase_timer, GameState.ENDGAME_DURATION, 0.001, "Endgame timer must reset to 45s")
	assert_eq(phase_events, [GameState.MatchPhase.ENDGAME], "match_phase_changed signal must fire once")

func test_perk_loadout_rpc_sanitizes_remote_peer_data() -> void:
	var dirty_gnome := PackedStringArray([
		String(PerkCatalog.GNOME_CUTPURSE),
		String(PerkCatalog.KNIGHT_BLOODHOUND),
		String(PerkCatalog.GNOME_CUTPURSE),
		String(PerkCatalog.GNOME_FAKE_CRANK),
		String(PerkCatalog.GNOME_DRY_BOOTS),
	])
	var dirty_knight := PackedStringArray([
		"fake_perk_id",
		String(PerkCatalog.KNIGHT_ROYAL_BRIBE),
	])
	GameState._sync_peer_loadout(77, dirty_gnome, dirty_knight, "knight", GameState.KnightArchetype.BOG_LEAPER, 3)

	var gnome_loadout := GameState.get_peer_perks(77, false)
	assert_eq(gnome_loadout.size(), 2, "Synced gnome loadout must be clamped to 2 perks")
	assert_eq(gnome_loadout[0], PerkCatalog.GNOME_CUTPURSE, "First valid gnome perk kept")
	assert_eq(gnome_loadout[1], PerkCatalog.GNOME_FAKE_CRANK, "Second valid unique gnome perk kept")

	var knight_loadout := GameState.get_peer_perks(77, true)
	assert_eq(knight_loadout.size(), 2, "Synced knight loadout must fill 2 perks")
	assert_eq(knight_loadout[0], PerkCatalog.KNIGHT_ROYAL_BRIBE, "Valid knight perk preserved")
	assert_true(PerkCatalog.find_perk(knight_loadout[1])["role"] == PerkCatalog.ROLE_KNIGHT, "Fallback slot must be a valid knight perk")
	assert_eq(GameState.peer_roles[77], "knight", "Synced role preference recorded")
	assert_eq(GameState.peer_archetypes[77], GameState.KnightArchetype.BOG_LEAPER, "Synced archetype recorded")
	assert_eq(GameState.peer_hats[77], 3, "Synced hat index recorded")

func test_finish_match_emits_summary_once() -> void:
	GameState.sunstone_progress = PackedFloat32Array([1.0, 1.0, 1.0, 0.0])
	GameState.escaped_peer_ids = [10, 11]
	GameState.set_local_paused(true)
	var finished_calls: Array[Dictionary] = []
	var finish_listener := func(gnomes_won: bool, summary: Dictionary):
		finished_calls.append({"won": gnomes_won, "summary": summary})
	GameState.match_finished.connect(finish_listener)
	GameState.finish_match(true, "Escaped", {"captured": 2, "duration": 95})
	GameState.finish_match(false, "Duplicate ignored", {"captured": 99})
	GameState.match_finished.disconnect(finish_listener)

	assert_eq(finished_calls.size(), 1, "finish_match must be idempotent once FINISHED")
	assert_true(finished_calls[0]["won"], "Winner flag must match first call")
	assert_eq(finished_calls[0]["summary"]["sunstones"], 3, "Summary reports lit sunstone count")
	assert_eq(finished_calls[0]["summary"]["escaped"], 2, "Summary reports escaped gnome count")
	assert_eq(finished_calls[0]["summary"]["captured"], 2, "Summary preserves extra captured count")
	assert_eq(finished_calls[0]["summary"]["duration"], 95, "Summary preserves match duration")
	assert_eq(GameState.match_winner, "gnomes", "match_winner records winning team")
	assert_false(GameState.is_paused, "Finishing a match must clear local pause state")

func test_remote_finish_and_return_to_lobby_rpcs_sync_state() -> void:
	GameState.room_id = 4242
	GameState.peer_roles[7] = "knight"
	GameState.hunter_peer_ids = [7]
	GameState.hunter_peer_id = 7
	GameState.burrow_open = true
	GameState.sunstone_progress = PackedFloat32Array([1.0, 1.0, 1.0, 0.5])
	GameState.set_local_paused(true)

	var finished_events: Array[Dictionary] = []
	var finish_listener := func(gnomes_won: bool, summary: Dictionary):
		finished_events.append({"won": gnomes_won, "summary": summary})
	GameState.match_finished.connect(finish_listener)
	GameState._notify_match_finished(false, {"reason": "All caught", "sunstones": 2, "escaped": 0, "captured": 4, "duration": 140})
	GameState.match_finished.disconnect(finish_listener)

	assert_eq(finished_events.size(), 1, "Remote finish RPC must emit match_finished on clients")
	assert_false(finished_events[0]["won"], "Remote finish must propagate winner side")
	assert_eq(finished_events[0]["summary"]["captured"], 4, "Remote finish must propagate summary stats")
	assert_eq(GameState.match_phase, GameState.MatchPhase.FINISHED, "Remote finish must set FINISHED phase")
	assert_false(GameState.is_paused, "Remote finish must clear pause state")

	var state_events: Array[int] = []
	var state_listener := func(next_state: GameState.State):
		state_events.append(next_state)
	GameState.state_changed.connect(state_listener)
	GameState._notify_return_to_lobby()
	GameState.state_changed.disconnect(state_listener)

	assert_eq(GameState.game_state, GameState.State.LOBBY, "Return-to-lobby RPC must enter LOBBY")
	assert_eq(GameState.match_phase, GameState.MatchPhase.WAITING, "Return-to-lobby must reset match phase to WAITING")
	assert_eq(GameState.room_id, 4242, "Return-to-lobby must preserve active lobby room_id")
	assert_eq(GameState.peer_roles[7], "knight", "Return-to-lobby must preserve peer role preferences")
	assert_true(GameState.hunter_peer_ids.is_empty(), "Return-to-lobby must clear assigned hunters")
	assert_false(GameState.burrow_open, "Return-to-lobby must close the escape burrow")
	assert_eq(GameState.lit_sunstone_count(), 0, "Return-to-lobby must reset sunstone progress")
	assert_true(GameState.last_match_summary.is_empty(), "Return-to-lobby must clear previous summary")
	assert_eq(state_events, [GameState.State.LOBBY], "state_changed must fire once for LOBBY")

func test_return_to_lobby_authorization_and_solo_flow() -> void:
	GameState.solo_practice_mode = false
	assert_eq(GameState.return_to_lobby(), ERR_UNAUTHORIZED, "Non-host client cannot force return_to_lobby")

	GameState.solo_practice_mode = true
	GameState.hunter_peer_ids = [1]
	assert_eq(GameState.return_to_lobby(), OK, "Solo practice can return to lobby")
	assert_eq(GameState.game_state, GameState.State.LOBBY, "Solo return_to_lobby enters LOBBY state")
	assert_true(GameState.solo_practice_mode, "Solo return_to_lobby keeps solo_practice_mode active")

func test_match_hud_pause_and_results_overlays() -> void:
	var hud := MatchHud.new()
	add_child_autofree(hud)

	var callbacks := {
		"resumed": false,
		"lobby": false,
		"quit": false,
		"replayed": false,
	}

	hud.show_pause_menu(
		func(): callbacks["resumed"] = true,
		func(): callbacks["lobby"] = true,
		func(): callbacks["quit"] = true
	)
	assert_true(hud._pause_overlay.visible, "Pause overlay must become visible")
	assert_true(hud._pause_lobby_button.visible, "Host pause menu must expose return-to-lobby button")
	hud._pause_resume_button.pressed.emit()
	assert_true(callbacks["resumed"], "Resume button must invoke resume callback")

	hud.show_pause_menu(func(): pass, Callable(), func(): pass)
	assert_false(hud._pause_lobby_button.visible, "Client pause menu must hide host-only lobby button")

	hud.show_results(
		true,
		{"reason": "Escaped", "sunstones": 3, "escaped": 2, "captured": 1, "duration": 88},
		func(): callbacks["replayed"] = true,
		func(): callbacks["lobby"] = true,
		func(): callbacks["quit"] = true
	)
	assert_false(hud._pause_overlay.visible, "Showing results must hide pause overlay")
	assert_true(hud._results_overlay.visible, "Results overlay must be visible")
	assert_true(hud._results_replay_button.visible, "Host results must show replay button")
	assert_true(hud._results_lobby_button.visible, "Host results must show lobby button")
	assert_false(hud._results_waiting_label.visible, "Host results must not show waiting label")

	hud._results_replay_button.pressed.emit()
	hud._results_lobby_button.pressed.emit()
	hud._results_menu_button.pressed.emit()
	assert_true(callbacks["replayed"], "Replay button must invoke replay callback")
	assert_true(callbacks["lobby"], "Lobby button must invoke return-to-lobby callback")
	assert_true(callbacks["quit"], "Menu button must invoke quit callback")

	hud.show_results(false, {"reason": "Caught", "sunstones": 1, "escaped": 0}, Callable(), Callable(), func(): pass)
	assert_false(hud._results_replay_button.visible, "Client results must hide replay button")
	assert_false(hud._results_lobby_button.visible, "Client results must hide lobby button")
	assert_true(hud._results_waiting_label.visible, "Client results must indicate waiting on host")

func test_interactables_reset_restores_clean_match_state() -> void:
	var controller := InteractablesController.new()
	add_child_autofree(controller)
	var first_awning_id: String = controller._awnings.keys()[0]
	var first_breakable_id: String = controller._breakables.keys()[0]
	var first_cask_id: String = controller._casks.keys()[0]

	controller.slash_awning_rope(first_awning_id, 1)
	controller.damage_breakable(first_breakable_id, 10.0, 2.0, 1)
	controller.drop_cask_barricade(first_cask_id, 1)
	controller.plant_vine_snare(1, Vector3(2.0, 0.0, 2.0), Vector3.FORWARD)

	assert_true(controller.is_awning_collapsed(first_awning_id), "Awning collapses before reset")
	assert_true(controller.is_breakable_broken(first_breakable_id), "Breakable breaks before reset")
	assert_eq(controller.get_cask_state(first_cask_id), "dropped", "Cask drops before reset")
	assert_eq(controller.get_active_snares().size(), 1, "Snare exists before reset")

	controller.reset_interactables()

	assert_false(controller.is_awning_collapsed(first_awning_id), "Reset restores awning")
	assert_false(controller.is_breakable_broken(first_breakable_id), "Reset restores breakable")
	assert_eq(controller.get_cask_state(first_cask_id), "raised", "Reset raises cask")
	assert_true(controller.get_active_snares().is_empty(), "Reset clears all snares")
