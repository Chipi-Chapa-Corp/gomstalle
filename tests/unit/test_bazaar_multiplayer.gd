extends GutTest

const PlayerScene := preload("res://scenes/player/scene.tscn")
const WorldScript := preload("res://scenes/world/script.gd")

class RecordedSession extends MultiplayerAPIExtension:
	var local_id := 22
	var messages: Array[Dictionary] = []
	var transport := ENetMultiplayerPeer.new()

	func _get_unique_id() -> int:
		return local_id

	func _get_multiplayer_peer() -> MultiplayerPeer:
		return transport

	func _get_peer_ids() -> PackedInt32Array:
		return PackedInt32Array([1 if local_id != 1 else 22])

	func _get_remote_sender_id() -> int:
		return MultiplayerPeer.TARGET_PEER_SERVER

	func _rpc(_recipient: int, _object: Object, method: StringName, arguments: Array) -> Error:
		messages.append({"method": method, "arguments": arguments})
		return OK

var _world: Node3D
var _previous: Dictionary = {}

func before_each() -> void:
	for field in [
		"solo_practice_mode", "game_state", "match_phase", "match_id", "phase_timer",
		"sunstone_progress", "burrow_open", "escaped_peer_ids", "captured_counts",
		"hunter_peer_id", "hunter_peer_ids", "local_role_preference", "peer_roles",
		"fill_with_bots", "match_winner", "last_match_summary", "is_paused",
	]:
		_previous[field] = GameState.get(field)
	GameState.solo_practice_mode = true
	GameState.game_state = GameState.State.STARTED
	GameState.match_phase = GameState.MatchPhase.RITUAL
	GameState.phase_timer = GameState.NIGHT_DURATION
	GameState.sunstone_progress = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	GameState.burrow_open = false
	GameState.escaped_peer_ids = []
	GameState.captured_counts = {}
	GameState.hunter_peer_ids = []
	GameState.hunter_peer_id = 0
	GameState.peer_roles = {}
	_world = autofree(WorldScript.new())
	_world.player_container = add_child_autofree(Node3D.new())
	_world.player_list_utils = autofree(WorldPlayerListUtils.new(_world))

func after_each() -> void:
	if _world.player_container.multiplayer is RecordedSession:
		get_tree().set_multiplayer(null, _world.player_container.get_path())
	for field in _previous:
		GameState.set(field, _previous[field])

func _player(peer_id: int, knight: bool = false) -> CharacterBody3D:
	var actor := PlayerScene.instantiate() as CharacterBody3D
	actor.name = str(peer_id)
	actor._on_before_spawn({"peer_id": peer_id, "is_hunter": knight, "position": BazaarLayout.SUNSTONES[0].pos})
	_world.player_container.add_child(actor)
	actor.action_requested.connect(_world._on_player_action_requested)
	return actor

func _record_host() -> void:
	var session := RecordedSession.new()
	session.local_id = 1
	get_tree().set_multiplayer(session, _world.player_container.get_path())

func test_guest_hold_charges_and_release_stops_without_motion() -> void:
	var guest := _player(22)
	guest._request_action(GameState.match_id, 0, &"interact", 0.0)
	_world._step_sunstones_and_skill_checks(1.0, [guest])
	var expected_step: float = 1.0 / _world.SUNSTONE_CHARGE_DURATION
	assert_almost_eq(GameState.sunstone_progress[0], expected_step, 0.0001)
	guest._request_action(GameState.match_id, 0, &"release", 0.0)
	_world._step_sunstones_and_skill_checks(1.0, [guest])
	assert_almost_eq(GameState.sunstone_progress[0], expected_step, 0.0001)
	guest._request_action(GameState.match_id - 1, 0, &"interact", 0.0)
	assert_false(guest.is_interacting)
	guest.apply_stun(1.0)
	guest._request_action(GameState.match_id, guest.teleport_revision, &"interact", 0.0)
	assert_false(guest.is_interacting)
	guest._tick_timers(1.0)
	guest.set_actor_state(&"caged")
	guest._request_action(GameState.match_id, guest.teleport_revision, &"interact", 0.0)
	assert_false(guest.is_interacting)

func test_a_one_frame_relic_tap_uses_the_input_pose_and_does_not_hold() -> void:
	var guest := _player(22)
	_world._relic_available.assign([false, true, false, false, false])
	var pickup: Vector3 = BazaarLayout.RELIC_SPAWNS[1]
	guest.teleport_to(pickup + Vector3.RIGHT * 2.6)
	var pose := pickup + Vector3.RIGHT * 2.3
	guest._request_action(GameState.match_id, 1, &"interact", 0.0, 21, 0, pose)
	assert_eq(guest.position, pickup + Vector3.RIGHT * 2.6)
	guest._request_action(GameState.match_id, 1, &"release", 0.0)
	assert_true(guest.held_relic)
	assert_eq(guest.held_relic_index, 1)
	assert_false(_world._relic_available[1])
	guest.teleport_to(BazaarLayout.SUNSTONES[1].pos + Vector3.RIGHT * 1.7)
	guest._request_action(GameState.match_id, 2, &"interact", 0.0)
	guest._request_action(GameState.match_id, 2, &"release", 0.0)
	_world._step_sunstones_and_skill_checks(1.0, [guest])
	assert_false(guest.is_interacting)
	assert_false(guest.held_relic)
	assert_almost_eq(GameState.sunstone_progress[1], _world.RELIC_DEPOSIT_BONUS, 0.0001)
	assert_true(_world._active_skill_checks.is_empty())

func test_overtaken_taps_use_their_own_position_without_rewinding_motion() -> void:
	var guest := _player(22)
	var pickup: Vector3 = BazaarLayout.RELIC_SPAWNS[1]
	for moving_out in [true, false]:
		_world._relic_available.assign([false, true, false, false, false])
		var tap := pickup + Vector3.RIGHT * (2.39 if moving_out else 2.45)
		var latest := tap + Vector3.RIGHT * (0.28 if moving_out else -0.28)
		guest.teleport_to(tap)
		guest.set_held_relic(false)
		var revision: int = guest.teleport_revision
		guest._receive_kinematics(GameState.match_id, revision, 103, latest, 0.0, 5.6, false, &"run")
		guest._process(0.5)
		guest._request_action(GameState.match_id, revision, &"interact", 0.0, 100, 0, tap)
		guest._request_action(GameState.match_id, revision, &"release", 0.0)
		assert_eq(guest.held_relic, moving_out)
		assert_eq(guest.position, latest)

func test_a_delayed_press_still_channels_without_repeating_the_tap() -> void:
	var guest := _player(22)
	var stone: Vector3 = BazaarLayout.SUNSTONES[0].pos
	var at_press := stone + Vector3.RIGHT * 2.7
	guest.teleport_to(at_press)
	guest._receive_kinematics(GameState.match_id, 1, 112, stone + Vector3.RIGHT * 1.5, 0.0, 6.0, false, &"run")
	watch_signals(guest)
	guest._request_action(GameState.match_id, 1, &"interact", 0.0, 100, 0, at_press)
	assert_true(guest.is_interacting)
	assert_signal_not_emitted(guest, "action_requested")
	for tick in 240:
		_world._step_sunstones_and_skill_checks(1.0 / 60.0, [guest])
	assert_almost_eq(GameState.sunstone_progress[0], 4.0 / _world.SUNSTONE_CHARGE_DURATION, 0.0001)
	assert_true(_world._active_skill_checks.has(22))

func test_wine_cask_press_cannot_finish_the_ritual_from_the_previous_pose() -> void:
	var guest := _player(22)
	_world.interactables_controller = add_child_autofree(InteractablesController.new())
	GameState.sunstone_progress = PackedFloat32Array([1.0, 1.0, 0.0, 0.7])
	GameState.phase_timer = 0.0
	var prior := Vector3(-8, -3.5, 18.1)
	var press := prior + Vector3.BACK * 0.102
	guest.teleport_to(prior)
	guest.set_held_relic(true, 1)
	guest._receive_kinematics(GameState.match_id, 1, 100, prior, 0.0, 6.1, false, &"run")
	guest._request_action(GameState.match_id, 1, &"interact", 0.0, 101, 0, press)
	_world._step_sunstones_and_skill_checks(1.0 / 60.0, [guest])
	_world._check_phase_and_win_conditions([guest])
	assert_eq(_world.interactables_controller.get_cask_state("cask_b"), "dropped")
	assert_true(guest.held_relic)
	assert_eq(GameState.lit_sunstone_count(), 2)
	assert_eq(GameState.match_winner, "knights")
	assert_eq(guest.position, prior)

func test_one_interaction_deposits_the_relic_and_keeps_the_catalyst() -> void:
	var guest := _player(22)
	for ticks in [0, 1, 30]:
		GameState.sunstone_progress[0] = 0.55
		guest.set_held_relic(true)
		guest.set_held_gadget(&"catalyst")
		guest._request_action(GameState.match_id, 0, &"interact", 0.0)
		for tick in ticks:
			_world._step_sunstones_and_skill_checks(1.0 / 60.0, [guest])
		guest._request_action(GameState.match_id, 0, &"release", 0.0)
		assert_false(guest.held_relic)
		assert_eq(guest.held_gadget, &"catalyst")
		assert_almost_eq(GameState.sunstone_progress[0], 0.55 + _world.RELIC_DEPOSIT_BONUS + (float(ticks) / 60.0) / _world.SUNSTONE_CHARGE_DURATION, 0.0001)
	guest._request_action(GameState.match_id, 0, &"use_gadget", 0.0, 0, guest.gadget_revision)
	assert_eq(guest.held_gadget, &"")
	assert_eq(GameState.sunstone_progress[0], 1.0)

func test_perfect_rune_completes_the_second_stone_once() -> void:
	var guest := _player(22)
	GameState.sunstone_progress[1] = 1.0
	GameState.sunstone_progress[0] = 0.98
	guest.is_interacting = true
	_world._tick_skill_check_for_charger(guest, 0, 5.0)
	var check: Dictionary = _world._active_skill_checks[22]
	check.cursor = check.great_start
	_world._resolve_skill_check_attempt(22)
	_world._resolve_skill_check_attempt(22)
	assert_eq(GameState.lit_sunstone_count(), 2)
	assert_eq(_world._active_noise_pings.size(), 1)
	assert_eq(_world._active_noise_pings[0].pos, BazaarLayout.SUNSTONES[0].pos)

func test_guest_uses_only_equipped_gadget_in_an_active_round() -> void:
	var guest := _player(22)
	guest._request_action(GameState.match_id, 0, &"use_gadget", 0.0, 0, guest.gadget_revision)
	assert_eq(GameState.sunstone_progress[0], 0.0)
	guest.set_held_gadget(&"catalyst")
	guest._request_action(GameState.match_id, 0, &"use_gadget", 0.0, 0, guest.gadget_revision)
	assert_almost_eq(GameState.sunstone_progress[0], _world.CATALYST_BONUS, 0.0001)
	assert_eq(guest.held_gadget, &"")
	guest._tick_timers(1.0)
	guest.set_held_gadget(&"catalyst")
	GameState.match_phase = GameState.MatchPhase.FINISHED
	guest._request_action(GameState.match_id, 0, &"use_gadget", 0.0, 0, guest.gadget_revision)
	assert_almost_eq(GameState.sunstone_progress[0], _world.CATALYST_BONUS, 0.0001)
	assert_eq(guest.held_gadget, &"catalyst")

func test_trade_invalidates_even_a_matching_item_and_old_inventory_snapshots() -> void:
	var guest := _player(22)
	guest.set_held_gadget(&"brew")
	var original: int = guest.gadget_revision
	guest.set_held_gadget(&"brew")
	guest._request_action(GameState.match_id, 0, &"use_gadget", 0.0, 0, original)
	assert_eq(guest.held_gadget, &"brew")
	assert_eq(guest.speed_boost_timer, 0.0)
	assert_eq(guest.silent_sprint_timer, 0.0)
	assert_eq(guest._gadget_cooldown, 0.0)
	guest.set_held_gadget(&"smoke", original)
	assert_eq(guest.held_gadget, &"brew")
	var current: int = guest.gadget_revision
	guest._request_action(GameState.match_id, 0, &"use_gadget", 0.0, 0, current)
	assert_eq(guest.held_gadget, &"")
	assert_eq(guest.speed_boost_timer, guest.BREW_DURATION)
	assert_eq(guest.silent_sprint_timer, guest.BREW_DURATION)
	assert_eq(guest.gnome_rig.aura_remaining, 0.0)
	guest.set_held_gadget(&"brew", current)
	assert_eq(guest.held_gadget, &"")

func test_a_rejected_lunge_and_old_dash_cannot_move_the_owner() -> void:
	var guest := _player(22, true)
	guest.action_requested.disconnect(_world._on_player_action_requested)
	get_tree().set_multiplayer(RecordedSession.new(), _world.player_container.get_path())
	guest._apply_free_actions(Vector3.ZERO, true, false, false, false, false)
	guest.submit_action(&"attack")
	var frame := Engine.get_physics_frames()
	assert_eq(guest._lunge_timer, 0.0)
	guest._action_result(GameState.match_id, frame, &"attack", false, 0.05, false, &"", 0)
	assert_eq(guest._lunge_timer, 0.0)
	assert_eq(guest.attack_cooldown, 0.05)
	guest.apply_role_and_perks(false, [PerkCatalog.GNOME_DRY_BOOTS, PerkCatalog.GNOME_BLACK_MARKET_VIP])
	guest._apply_free_actions(Vector3.ZERO, false, false, true, false, false)
	guest.submit_action(&"dash")
	guest.teleport_to(Vector3.ZERO, 1)
	guest._action_result(GameState.match_id, frame, &"dash", false, 0.0, false, &"", 0)
	assert_eq(guest._dash_timer, 0.0)
	assert_eq(guest.silent_sprint_timer, 0.0)
	assert_eq(guest.ability_cooldown, 0.0)

func test_dry_boots_follow_the_approved_movement_frames() -> void:
	var runner := _player(22)
	runner.apply_role_and_perks(false, [PerkCatalog.GNOME_DRY_BOOTS, PerkCatalog.GNOME_BLACK_MARKET_VIP])
	_record_host()
	runner._request_action(GameState.match_id, 0, &"dash", 0.0, 100)
	var tracks: Array[int] = []
	runner.footprint_stepped.connect(func(_peer: int, _pos: Vector3, _yaw: float, _life: float, _bright: bool) -> void: tracks.append(runner._last_motion_frame))
	for frame in [109, 112, 259, 262]:
		var before := runner.position
		runner._step_distance_accum = 1.20
		var start := -1 if frame < 112 else 112
		runner._receive_kinematics(GameState.match_id, 0, frame, before + Vector3.RIGHT * 0.305, 0.0, 6.1, false, &"run", start)
		runner._update_footprints_and_afk(0.05, before, true, true)
		runner._tick_timers(2.55)
	assert_eq(tracks, [109, 262])

func test_brew_tracks_match_only_the_approved_six_seconds() -> void:
	var runner := _player(22)
	_record_host()
	runner.set_held_gadget(&"brew")
	runner._request_action(GameState.match_id, 0, &"use_gadget", 0.0, 100, runner.gadget_revision)
	var tracks: Array[int] = []
	runner.footprint_stepped.connect(func(_peer: int, _pos: Vector3, _yaw: float, _life: float, _bright: bool) -> void: tracks.append(runner._last_motion_frame))
	for frame in [109, 112, 468, 471, 472]:
		var before := runner.position
		runner._step_distance_accum = 1.20
		var start := -1 if frame < 112 else 112
		if frame == 472:
			start = 472
		runner._receive_kinematics(GameState.match_id, 0, frame, before + Vector3.RIGHT * 0.4, 0.0, 8.0, false, &"run", -1, start)
		runner._update_footprints_and_afk(0.05, before, true, true)
		runner._tick_timers(6.03)
	assert_eq(tracks, [109, 472])

func test_buffered_power_requires_the_same_round_pose_and_actor_state() -> void:
	var guest := _player(22)
	guest.ability_cooldown = 0.08
	guest._request_action(GameState.match_id, 0, &"dash", 0.0)
	guest.set_actor_state(&"carried")
	guest._tick_timers(0.08)
	assert_eq(guest.ability_cooldown, 0.0)
	assert_eq(guest._dash_timer, 0.0)
	guest.set_actor_state(&"free")
	guest.ability_cooldown = 0.08
	guest._request_action(GameState.match_id, 0, &"dash", 0.0)
	guest.teleport_to(Vector3.ZERO)
	guest._tick_timers(0.08)
	assert_eq(guest.ability_cooldown, 0.0)
	guest.ability_cooldown = 0.08
	guest._request_action(GameState.match_id, 1, &"dash", 0.0)
	GameState.match_id += 1
	guest._tick_timers(0.08)
	assert_eq(guest.ability_cooldown, 0.0)
	guest.ability_cooldown = 0.08
	guest._request_action(GameState.match_id, 1, &"dash", 0.0)
	guest._tick_timers(0.07)
	assert_eq(guest._dash_timer, 0.0)
	guest._tick_timers(0.01)
	assert_eq(guest.ability_cooldown, guest.GNOME_DASH_COOLDOWN)

func test_stale_movement_cannot_undo_relocation_or_overtake_a_settle() -> void:
	var guest := _player(22)
	guest.teleport_to(BazaarLayout.PEN_POS)
	guest._receive_kinematics(GameState.match_id, 0, 6, Vector3.ZERO, 0.0, 0.0, false, &"idle")
	guest._receive_kinematics_settled(GameState.match_id - 1, 1, 7, Vector3.ZERO, 0.0, 0.0, false, &"idle")
	assert_eq(guest._remote_target_position, BazaarLayout.PEN_POS)
	var destination := BazaarLayout.PEN_POS + Vector3.RIGHT
	guest._receive_kinematics_settled(GameState.match_id, 1, 10, destination, 0.0, 0.0, false, &"idle")
	guest._receive_kinematics(GameState.match_id, 1, 9, Vector3.ZERO, 0.0, 0.0, false, &"run")
	assert_eq(guest._remote_target_position, destination)
	guest.set_actor_state(&"carried")
	guest._receive_kinematics(GameState.match_id, 1, 11, Vector3.ZERO, 0.0, 0.0, false, &"run")
	guest._process(0.1)
	assert_eq(guest.global_position, destination)

func test_guest_fall_stagger_uses_landing_pose_and_yields_to_a_real_snare() -> void:
	var hunter := _player(22, true)
	var landing := Vector3(14, 0, 21)
	hunter._handle_fall_and_landing(false, landing + Vector3.UP * 4.4)
	hunter._receive_kinematics(GameState.match_id, 0, 180, landing, 0.0, 0.0, false, &"idle")
	hunter._handle_fall_and_landing(true, landing)
	assert_eq(hunter.position, landing)
	assert_eq(hunter.stun_remaining, hunter.KNIGHT_FALL_STAGGER)
	assert_eq(hunter.teleport_revision, 0)
	assert_eq(hunter.landing_end_frame, 180 + Engine.physics_ticks_per_second)
	hunter._receive_kinematics(GameState.match_id, 0, 190, Vector3.ZERO, 0.0, 2.0, false, &"run")
	assert_eq(hunter._remote_target_position, landing)
	hunter.apply_stun(1.7)
	assert_eq(hunter.stun_remaining, 1.7)
	assert_eq(hunter.landing_end_frame, 0)
	assert_eq(hunter.teleport_revision, 1)

func test_a_late_landing_snapshot_only_restores_unelapsed_time() -> void:
	var hunter := _player(1, true)
	hunter.stun_remaining = 0.98
	hunter.landing_end_frame = Engine.get_physics_frames() + 15
	var packet: PackedByteArray = _world._build_match_snapshot()
	hunter.stun_remaining = 0.0
	_world._rpc_apply_match_snapshot(packet, {})
	assert_almost_eq(hunter.stun_remaining, 15.0 / Engine.physics_ticks_per_second, 0.001)
	hunter.stun_remaining = 1.2
	_world._rpc_apply_match_snapshot(packet, {})
	assert_eq(hunter.stun_remaining, 1.2)

func test_stunned_guest_cannot_slide_the_sack_into_the_pen() -> void:
	var hunter := _player(22, true)
	var captive := _player(33)
	captive.set_actor_state(&"carried")
	hunter.set_carrying_victim(33)
	var start := BazaarLayout.PEN_POS + Vector3.RIGHT * 2.3
	hunter.teleport_to(start)
	hunter.apply_stun(0.6)
	hunter._receive_kinematics(GameState.match_id, 1, 4, BazaarLayout.PEN_POS, 0.0, 5.0, false, &"run")
	hunter._receive_kinematics_settled(GameState.match_id, 2, 5, BazaarLayout.PEN_POS, 0.0, 0.0, false, &"idle")
	hunter._process(0.5)
	_world._step_carried_gnomes([hunter, captive])
	assert_eq(hunter.position, start)
	assert_eq(captive.actor_state, &"carried")
	hunter._tick_timers(0.7)
	hunter._receive_kinematics(GameState.match_id, 2, 6, BazaarLayout.PEN_POS, 0.0, 4.0, false, &"run")
	hunter._process(0.5)
	_world._step_carried_gnomes([hunter, captive])
	assert_eq(captive.actor_state, &"caged")

func test_guest_crossing_snare_before_pen_stays_available_for_rescue() -> void:
	var hunter := _player(22, true)
	var captive := _player(33)
	var rescuer := _player(44)
	_world.interactables_controller = add_child_autofree(InteractablesController.new())
	_world.interactables_controller.snare_triggered.connect(_world._on_snare_triggered)
	var pen := BazaarLayout.PEN_POS
	_world.interactables_controller.plant_vine_snare(44, pen + Vector3.LEFT * 0.8, Vector3.FORWARD)
	hunter.teleport_to(pen + Vector3.LEFT * 2.03)
	hunter.set_carrying_victim(33)
	captive.set_actor_state(&"carried")
	rescuer.teleport_to(pen + Vector3.LEFT * 3.35)
	rescuer.is_interacting = true
	hunter._receive_kinematics(GameState.match_id, 1, 103, pen + Vector3.LEFT * 1.75, 0.0, 5.6, false, &"run")
	var actors := [hunter, captive, rescuer]
	_world._step_carried_gnomes(actors)
	assert_gt(hunter.stun_remaining, 0.0)
	assert_gt(hunter.position.distance_to(pen), _world.PEN_AUTO_STASH_RADIUS)
	assert_eq(captive.actor_state, &"carried")
	_world._step_bag_and_pen_rescues(1.0, actors)
	assert_eq(captive.actor_state, &"free")
	assert_eq(_world._total_captures, 0)

func test_pen_delivery_checks_the_path_to_the_tap_or_automatic_boundary() -> void:
	var hunter := _player(22, true)
	var captive := _player(33)
	_world.interactables_controller = add_child_autofree(InteractablesController.new())
	_world.interactables_controller.snare_triggered.connect(_world._on_snare_triggered)
	var pen := BazaarLayout.PEN_POS
	for manual in [true, false]:
		hunter.stun_remaining = 0.0
		hunter.teleport_to(pen + Vector3.LEFT * (3.25 if manual else 2.39))
		hunter.set_carrying_victim(33)
		captive.set_actor_state(&"carried")
		var trap := Vector3(-2.05, 0, 0) if manual else Vector3(-2.12, 0, 1.135)
		_world.interactables_controller.plant_vine_snare(44, pen + trap, Vector3.FORWARD)
		var revision: int = hunter.teleport_revision
		hunter._receive_kinematics(GameState.match_id, revision, 100, hunter.position, 0.0, 5.59, false, &"run")
		if manual:
			hunter._request_action(GameState.match_id, revision, &"interact", 0.0, 102, 0, pen + Vector3.LEFT * 3.064)
		else:
			hunter._receive_kinematics(GameState.match_id, revision, 103, pen + Vector3.LEFT * 2.111, 0.0, 5.59, false, &"run")
			hunter._receive_kinematics(GameState.match_id, revision, 106, pen + Vector3.LEFT * 1.831, 0.0, 5.59, false, &"run")
		_world._step_carried_gnomes([hunter, captive])
		assert_gt(hunter.stun_remaining, 0.0)
		assert_eq(captive.actor_state, &"carried")
		assert_eq(_world._total_captures, 0)
		assert_true(_world.interactables_controller.get_active_snares().is_empty())
	hunter.stun_remaining = 0.0
	hunter.teleport_to(pen + Vector3.LEFT * 2.03)
	_world.interactables_controller.plant_vine_snare(44, pen + Vector3.LEFT * 0.65, Vector3.FORWARD)
	hunter._receive_kinematics(GameState.match_id, hunter.teleport_revision, 109, pen + Vector3.LEFT * 1.75, 0.0, 5.59, false, &"run")
	_world._step_carried_gnomes([hunter, captive])
	assert_eq(captive.actor_state, &"caged")
	assert_eq(_world._total_captures, 1)

func test_batched_approach_trips_before_the_last_step_into_the_pen() -> void:
	_replay_carrier_path([Vector2(-2.44, 0), Vector2(-2.1605, 0), Vector2(-1.881, 0), Vector2(-1.6015, 0)], true)

func test_batched_turn_around_a_snare_does_not_cut_across_it() -> void:
	_replay_carrier_path([Vector2(-2.37, 0), Vector2(-2.101, -0.0325), Vector2(-1.832, 0)], false)

func _replay_carrier_path(route: Array[Vector2], should_trip: bool) -> void:
	var hunter := _player(22, true)
	var captive := _player(33)
	_world.interactables_controller = add_child_autofree(InteractablesController.new())
	_world.interactables_controller.snare_triggered.connect(_world._on_snare_triggered)
	var pen := BazaarLayout.PEN_POS
	hunter.teleport_to(pen + Vector3(route[0].x, 0, route[0].y))
	hunter.set_carrying_victim(33)
	captive.set_actor_state(&"carried")
	_world.interactables_controller.plant_vine_snare(44, pen + Vector3(-2.12, 0, 1.135), Vector3.FORWARD)
	var revision: int = hunter.teleport_revision
	for index in route.size():
		var point := pen + Vector3(route[index].x, 0, route[index].y)
		hunter._receive_kinematics(GameState.match_id, revision, 100 + 3 * index, point, 0.0, 5.59, false, &"run")
		# Two accepted updates arrive in the same poll, before the next host tick.
		if index == 1:
			continue
		_world._step_carried_gnomes([hunter, captive])
		_world._step_proximity_mechanics(1.0 / 60.0, [hunter, captive])
		hunter._physics_process(1.0 / 60.0)
	assert_eq(hunter.stun_remaining > 0.0, should_trip)
	assert_eq(captive.actor_state, &"carried" if should_trip else &"caged")
	assert_eq(_world._total_captures, 0 if should_trip else 1)
	assert_eq(_world.interactables_controller.get_active_snares().is_empty(), should_trip)

func test_replay_drops_old_aura_and_late_noise() -> void:
	var guest := _player(22)
	guest.trigger_aura(Color.RED, 4.0)
	guest._on_game_state_changed(GameState.State.STARTED)
	assert_eq(guest.gnome_rig.aura_remaining, 0.0)
	_world._rpc_noise_ping(GameState.match_id - 1, Vector3.ZERO, Color.RED, "ДЗЫНЬ!", 1.0, false)
	assert_true(_world._active_noise_pings.is_empty())
	_world._rpc_noise_ping(GameState.match_id, Vector3.ZERO, Color.RED, "ДЗЫНЬ!", 1.0, false)
	assert_eq(_world._active_noise_pings.size(), 1)

func test_snapshot_applies_teleport_once_and_preserves_endgame_clock() -> void:
	var actor := _player(1)
	actor.teleport_to(BazaarLayout.PEN_POS)
	GameState.set_match_phase(GameState.MatchPhase.ENDGAME)
	GameState.phase_timer = 34.0
	actor.position += Vector3.LEFT
	var snapshot: PackedByteArray = _world._build_match_snapshot()
	GameState.match_phase = GameState.MatchPhase.RITUAL
	GameState.burrow_open = false
	actor.teleport_to(Vector3.ZERO, 0)
	_world._rpc_apply_match_snapshot(snapshot, {})
	assert_eq(GameState.phase_timer, 34.0)
	assert_true(GameState.burrow_open)
	assert_eq(actor.position, BazaarLayout.PEN_POS)
	actor.position += Vector3.RIGHT
	_world._rpc_apply_match_snapshot(snapshot, {})
	assert_eq(actor.position, BazaarLayout.PEN_POS + Vector3.RIGHT)
	GameState.match_id += 1
	GameState.phase_timer = GameState.NIGHT_DURATION
	_world._rpc_apply_match_snapshot(snapshot, {})
	assert_eq(GameState.phase_timer, GameState.NIGHT_DURATION)

func test_full_lobby_snapshot_fits_one_packet_and_keeps_runes_private() -> void:
	_world.side_npcs_controller = add_child_autofree(SideNpcsController.new())
	for index in LocalBackend.MAX_MEMBERS:
		var actor := _player(346571 + index * 15973, index < 2)
		actor.teleport_to(BazaarLayout.GNOME_SPAWNS[index % BazaarLayout.GNOME_SPAWNS.size()])
		actor.apply_slow(0.33 * index, 0.65)
		if actor.is_hunter:
			GameState.hunter_peer_ids.append(actor.peer_id)
		else:
			actor.capture_count = index % 3
			actor.set_held_gadget(&"whistle")
			actor.set_mushroom_count(index % 4)
			_world._tick_skill_check_for_charger(actor, index % 4, 5.0)
	var packet: PackedByteArray = _world._build_match_snapshot()
	var public_state: Dictionary = bytes_to_var(packet.decompress_dynamic(_world.MAX_SNAPSHOT_BYTES, FileAccess.COMPRESSION_DEFLATE))
	assert_eq(public_state.players.size(), LocalBackend.MAX_MEMBERS)
	assert_false(public_state.has("checks"))
	assert_false(public_state.has("reveals"))
	var check: Dictionary = _world._active_skill_checks.values().front()
	assert_lt(var_to_bytes([packet, check]).size(), 1300)

func test_walking_samples_stay_below_owl_speed_and_capture_stops_running() -> void:
	var guest := _player(22)
	var origin := guest.position
	for sample in 5:
		var destination := origin + Vector3.RIGHT * sample * 0.19
		guest._receive_kinematics(GameState.match_id, 0, sample * 3, destination, 0.0, 3.8, false, &"run")
		for render_frame in 3:
			guest._process(1.0 / 60.0)
			assert_lt(guest.velocity.length(), 4.5)
	guest._receive_kinematics(GameState.match_id, 0, 15, origin + Vector3.RIGHT * 1.06, 0.0, 6.0, false, &"run")
	assert_gt(guest.velocity.length(), 4.5)
	guest.set_actor_state(&"carried")
	guest._process(0.1)
	assert_eq(guest._remote_current_speed, 0.0)
	assert_eq(guest._resolve_anim_action(0.0), &"carried")
	guest.set_actor_state(&"caged")
	assert_eq(guest._resolve_anim_action(0.0), &"caged")

func test_solid_deck_blocks_stone_holds_kicks_and_gadgets() -> void:
	var stone: Vector3 = BazaarLayout.SUNSTONES[2].pos
	var deck := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(6, 0.25, 6)
	collision.shape = slab
	deck.add_child(collision)
	deck.position = stone + Vector3.DOWN * 0.125
	add_child_autofree(deck)
	var guest := _player(22)
	var knight := _player(33, true)
	guest.teleport_to(stone + Vector3.DOWN * 2.0)
	knight.teleport_to(stone + Vector3.DOWN * 2.7)
	await get_tree().physics_frame
	guest.is_interacting = true
	guest.set_held_gadget(&"catalyst")
	GameState.sunstone_progress[2] = 0.5
	_world._step_sunstones_and_skill_checks(1.0, [guest])
	_world._handle_gnome_gadget(guest, {})
	assert_eq(GameState.sunstone_progress[2], 0.5)
	assert_eq(guest.held_gadget, &"catalyst")
	assert_false(_world._compute_local_prompt(guest, [guest]).contains("Камень"))
	guest.teleport_to(stone + Vector3.RIGHT * 1.7)
	_world._handle_knight_attack(knight, {})
	assert_eq(GameState.sunstone_progress[2], 0.5)
	assert_true(_world._can_reach_stone(guest, stone))

func test_sack_rescue_needs_a_clear_path_and_avoids_blocked_drop() -> void:
	var knight := _player(22, true)
	var victim := _player(33)
	var rescuer := _player(44)
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(3.0, 2.0, 0.5)
	collision.shape = slab
	wall.add_child(collision)
	wall.position = Vector3(0, 1, 1.1)
	add_child_autofree(wall)
	knight.teleport_to(Vector3.ZERO)
	knight.body_yaw = 0.0
	victim.set_actor_state(&"carried")
	knight.set_carrying_victim(33)
	rescuer.teleport_to(Vector3.BACK * 2.1)
	rescuer.is_interacting = true
	await get_tree().physics_frame
	var players := [knight, victim, rescuer]
	assert_false(_world._compute_local_prompt(rescuer, players).contains("Развязать"))
	_world._step_bag_and_pen_rescues(1.0, players)
	assert_eq(victim.actor_state, &"carried")
	rescuer.teleport_to(Vector3.FORWARD * 1.5)
	rescuer.is_interacting = true
	assert_true(_world._compute_local_prompt(rescuer, players).contains("Развязать"))
	_world._step_bag_and_pen_rescues(1.0, players)
	assert_eq(victim.actor_state, &"free")
	assert_lt(victim.position.z, 0.5)
	assert_almost_eq(victim.position.distance_to(knight.position), 1.1, 0.001)

func test_owl_announces_its_perch_and_only_reveals_the_runner_to_knights() -> void:
	var npcs := SideNpcsController.new()
	add_child_autofree(npcs)
	var pings: Array[Vector3] = []
	var viewers: Array[String] = []
	npcs.npc_announcement.connect(func(_title: String, _color: Color, pos: Vector3) -> void: pings.append(pos))
	npcs.reveal_requested.connect(func(team: String, target_id: int, _duration: float, _color: Color, _reason: String) -> void: viewers.append("%s:%d" % [team, target_id]))
	var runners: Array[Dictionary] = [{"peer_id": 22, "pos": Vector3(-7, 0, 5), "sprinting": true}]
	npcs.step_owl(0.1, runners)
	assert_eq(pings, [BazaarLayout.SIDE_NPCS.owl.pos])
	assert_eq(viewers, ["knight:22"])

func test_public_npc_state_replays_interactions_without_tracking_targets() -> void:
	var npcs := SideNpcsController.new()
	add_child_autofree(npcs)
	npcs.interact_mouse_king(22, 4.0)
	npcs.try_pickup_mushroom(BazaarLayout.MUSHROOM_SPAWNS[0])
	npcs.interact_witch(22, 2)
	npcs.distract_owl(Vector3(3.0, 0.0, 7.0))
	npcs.interact_goblin(33, true, 0, 0, true, {22: Vector3(17, 0, 10)})
	npcs.trigger_wizard_event()
	npcs.claim_wizard_ghost(22, false)
	var state := npcs.get_public_state()
	for value in state.values():
		assert_false(value is Vector3 or value is Dictionary)
	npcs.reset_npcs()
	npcs.apply_public_state(state)
	assert_true(npcs.mouse_king_freed)
	assert_eq(npcs.pen_unlock_speed_bonus, npcs.MOUSE_PEN_SPEED_BONUS)
	assert_false(npcs._mushroom_nodes[0].visible)
	assert_true(npcs._witch_mist_mesh.visible)
	assert_gt(npcs.owl_distract_timer, 0.0)
	assert_gt(npcs.goblin_snitch_cd, 0.0)
	assert_true(npcs.wizard_ghost_claimed)
	assert_eq(npcs.wizard_ghost_claimer_side, "gnomes")
	assert_false(npcs._wizard_root.visible)

func test_wriggle_cooldown_and_drop_use_the_carrier_position() -> void:
	var knight := _player(33, true)
	var guest := _player(22)
	guest.set_actor_state(&"carried")
	knight.set_carrying_victim(22)
	knight.teleport_to(Vector3(4, 0, 8))
	_world._step_carried_gnomes([knight, guest])
	assert_lt(guest.position.distance_to(knight.position), 1.5)
	var presses := ceili(1.0 / _world.WRIGGLE_STEP)
	for attempt in presses:
		guest._request_action(GameState.match_id, 0, &"wriggle", 0.0)
		guest._request_action(GameState.match_id, 0, &"wriggle", 0.0)
		if attempt < presses - 1:
			assert_eq(guest.actor_state, &"carried")
		guest._tick_timers(guest.GNOME_WRIGGLE_COOLDOWN)
	assert_eq(guest.actor_state, &"free")
	assert_eq(knight.carried_victim_id, -1)
	assert_gt(knight.stun_remaining, 0.0)
	assert_almost_eq(guest.position.distance_to(knight.position), 1.1, 0.001)
	assert_true(_world._wriggle_progress.is_empty())

func test_wriggle_jitter_preserves_a_single_press_without_shortening_cooldown() -> void:
	var knight := _player(33, true)
	var guest := _player(22)
	guest.set_actor_state(&"carried")
	knight.set_carrying_victim(22)
	var presses := ceili(1.0 / _world.WRIGGLE_STEP)
	for attempt in presses:
		if attempt > 0:
			guest._tick_timers(0.42 if attempt % 2 == 1 else 0.58)
		guest._request_action(GameState.match_id, 0, &"wriggle", 0.0)
		guest._request_action(GameState.match_id, 0, &"wriggle", 0.0)
		if attempt % 2 == 1:
			assert_almost_eq(_world._wriggle_progress[22], _world.WRIGGLE_STEP * attempt, 0.001)
			guest._tick_timers(0.04)
		if attempt < presses - 1:
			assert_almost_eq(_world._wriggle_progress[22], _world.WRIGGLE_STEP * (attempt + 1), 0.001)
	assert_eq(guest.actor_state, &"free")
	assert_eq(knight.carried_victim_id, -1)

func test_missing_rune_acknowledgement_still_times_out_and_penalizes_once() -> void:
	var guest := _player(22)
	GameState.sunstone_progress[0] = 0.5
	_world._tick_skill_check_for_charger(guest, 0, 5.0)
	var check: Dictionary = _world._active_skill_checks[22]
	check["ready_timeout"] = _world.SKILL_CHECK_READY_TIMEOUT
	_world._tick_skill_check_for_charger(guest, 0, 0.2)
	assert_eq(check.cursor, 0.0)
	_world._tick_skill_check_for_charger(guest, 0, 0.32)
	assert_false(check.has("ready_timeout"))
	_world._tick_skill_check_for_charger(guest, 0, 1.1)
	assert_false(_world._active_skill_checks.has(22))
	_world._resolve_skill_check_attempt(22)
	assert_almost_eq(GameState.sunstone_progress[0], 0.45, 0.0001)

func test_rune_uses_bounded_elapsed_ticks_and_rejects_an_old_sample() -> void:
	var guest := _player(22)
	guest.is_interacting = true
	GameState.sunstone_progress[0] = 0.5
	var window := {
		"stone_index": 0, "ready_frame": 100, "cursor": 0.61,
		"zone_start": 0.40, "zone_end": 0.56, "great_start": 0.4, "great_end": 0.448,
	}
	var pressed_frame := 100 + roundi(0.53 * Engine.physics_ticks_per_second / _world.SKILL_CHECK_SPEED)
	_world._active_skill_checks[22] = window
	_world._resolve_skill_check_attempt(22, pressed_frame)
	assert_eq(GameState.sunstone_progress[0], 0.5)
	window.cursor = 0.82
	_world._active_skill_checks[22] = window
	_world._resolve_skill_check_attempt(22, pressed_frame)
	assert_almost_eq(GameState.sunstone_progress[0], 0.45, 0.0001)
	_world._resolve_skill_check_attempt(22, pressed_frame)
	assert_almost_eq(GameState.sunstone_progress[0], 0.45, 0.0001)

func test_late_rune_sample_cannot_rewind_or_repeat_a_press() -> void:
	var actor := _player(1)
	_world._tick_skill_check_for_charger(actor, 0, 5.0)
	var packet: PackedByteArray = _world._build_match_snapshot()
	var sample: Dictionary = _world._active_skill_checks[1].duplicate()
	_world._active_skill_checks[1].cursor = 0.47
	_world._rpc_apply_match_snapshot(packet, sample)
	assert_eq(_world._active_skill_checks[1].cursor, 0.47)
	_world._last_attempted_check = sample.id
	_world._rpc_apply_match_snapshot(packet, sample)
	assert_true(_world._active_skill_checks.is_empty())

func test_returning_a_carried_relic_does_not_restore_a_deposited_one() -> void:
	var guest := _player(22)
	_world._relic_available.assign([false, true, true, true, true])
	guest.teleport_to(BazaarLayout.RELIC_SPAWNS[1])
	_world._handle_tap_interact(guest, {})
	assert_true(guest.held_relic)
	assert_false(_world._relic_available[1])
	_world._return_held_relic(guest)
	assert_false(guest.held_relic)
	assert_false(_world._relic_available[0])
	assert_true(_world._relic_available[1])

func test_completing_a_stone_cancels_the_rune_and_spares_other_relics() -> void:
	var first := _player(21)
	var second := _player(22)
	for actor in [first, second]:
		actor.is_interacting = true
		actor.set_held_relic(true)
	GameState.sunstone_progress[0] = 0.80
	_world._tick_skill_check_for_charger(first, 0, 5.0)
	assert_true(_world._active_skill_checks.has(first.peer_id))
	_world._step_sunstones_and_skill_checks(1.2, [first, second])
	assert_eq(GameState.sunstone_progress[0], 1.0)
	assert_true(_world._active_skill_checks.is_empty())
	assert_false(first.held_relic)
	assert_true(second.held_relic)

func test_bot_slots_respect_gnome_preferences_without_losing_hunter_quota() -> void:
	GameState.local_role_preference = "gnome"
	GameState.peer_roles = {22: "gnome", 33: "gnome"}
	GameState.fill_with_bots = true
	assert_true(GameState._pick_hunters([1, 22], 2).is_empty())
	GameState.fill_with_bots = false
	assert_eq(GameState._pick_hunters([1, 22, 33], 2).size(), 2)
	GameState.peer_roles[22] = "knight"
	assert_eq(GameState._pick_hunters([1, 22, 33], 1), [22])

func test_results_disconnect_preserves_last_sack_and_relic_state() -> void:
	var knight := _player(33, true)
	var captive := _player(22)
	knight.set_carrying_victim(22)
	captive.set_actor_state(&"carried")
	_world._relic_available.assign([false, false])
	captive.set_held_relic(true, 1)
	GameState.match_phase = GameState.MatchPhase.FINISHED
	_world.handle_player_disconnected(33)
	_world.handle_player_disconnected(22)
	assert_eq(captive.actor_state, &"carried")
	assert_eq(captive.teleport_revision, 0)
	assert_true(captive.held_relic)
	assert_false(_world._relic_available[1])
	assert_eq(GameState.match_phase, GameState.MatchPhase.FINISHED)

func test_sender_reports_burrow_crossing_once_at_each_offset_with_or_without_e() -> void:
	var runner := _player(22)
	var session := RecordedSession.new()
	get_tree().set_multiplayer(session, _world.player_container.get_path())
	GameState.solo_practice_mode = false
	GameState.burrow_open = true
	GameState.match_phase = GameState.MatchPhase.ENDGAME
	var step: float = runner.GNOME_SPRINT_SPEED / Engine.physics_ticks_per_second
	for offset in range(1, 4):
		for tap in [false, true]:
			var radius := GameState.BURROW_ESCAPE_RADIUS + step * (float(offset) - 0.5)
			runner.teleport_to(BazaarLayout.BURROW_POS + Vector3.LEFT * radius, 0)
			runner._sync_accumulator = 0.0
			session.messages.clear()
			for tick in offset:
				runner.position.x += step
				if tap and tick == offset - 1:
					runner.submit_action(&"interact")
				runner._sync_kinematics_if_needed(1.0 / 60.0, runner.GNOME_SPRINT_SPEED, &"run")
			assert_eq(session.messages.size(), 2 if tap else 1)
			var movement: Dictionary = session.messages.back()
			assert_eq(movement.method, &"_receive_kinematics")
			assert_eq(movement.arguments[3], runner.position)

func test_net_rescue_depends_on_press_position_in_both_arrival_orders() -> void:
	var hunter := _player(1, true)
	var rescuer := _player(22)
	var captive := _player(33)
	_record_host()
	hunter.teleport_to(Vector3(24, 0, 19))
	hunter.body_yaw = PI * 0.5
	GameState.burrow_open = true
	for newer_first in [false, true]:
		for in_range in [true, false]:
			GameState.match_phase = GameState.MatchPhase.ENDGAME
			GameState.phase_timer = 0.0
			GameState.escaped_peer_ids = []
			hunter.stun_remaining = 0.0
			hunter.set_carrying_victim(33)
			captive.set_actor_state(&"carried")
			rescuer.set_held_gadget(&"net")
			rescuer._gadget_cooldown = 0.0
			var press := Vector3(24, 0, 23.4 if in_range else 23.705)
			var latest := Vector3(24, 0, 23.705 if in_range else 23.4)
			rescuer.teleport_to(press)
			var revision: int = rescuer.teleport_revision
			if newer_first:
				rescuer._receive_kinematics(GameState.match_id, revision, 103, latest, 0.0, 6.1, false, &"run")
			rescuer._request_action(GameState.match_id, revision, &"use_gadget", 0.0, 100, rescuer.gadget_revision, press)
			if not newer_first:
				rescuer._receive_kinematics(GameState.match_id, revision, 103, latest, 0.0, 6.1, false, &"run")
			_world._step_proximity_mechanics(1.0 / 60.0, [captive])
			_world._check_phase_and_win_conditions([hunter, captive, rescuer])
			assert_eq(GameState.match_winner, "gnomes" if in_range else "knights")
			assert_eq(captive.actor_state, &"escaped" if in_range else &"carried")
			assert_eq(rescuer.held_gadget, &"")
			assert_eq(rescuer.position, latest)

func test_net_age_is_stable_when_newer_motion_arrives_in_the_same_poll() -> void:
	var hunter := _player(1, true)
	var rescuer := _player(22)
	var captive := _player(33)
	_record_host()
	hunter.teleport_to(Vector3(24, 0, 19))
	hunter.body_yaw = PI * 0.5
	var press := Vector3(24, 0, 23.4)
	var latest := press + Vector3.FORWARD * 1.22
	for newer_first in [false, true]:
		hunter.stun_remaining = 0.0
		hunter.set_carrying_victim(33)
		captive.set_actor_state(&"carried")
		rescuer.teleport_to(press)
		rescuer.set_held_gadget(&"net")
		rescuer._gadget_cooldown = 0.0
		var revision: int = rescuer.teleport_revision
		rescuer._receive_kinematics(GameState.match_id, revision, 109, press + Vector3.FORWARD * 0.915, 0.0, 6.1, false, &"run")
		rescuer._physics_process(1.0 / 60.0)
		if newer_first:
			rescuer._receive_kinematics(GameState.match_id, revision, 112, latest, 0.0, 6.1, false, &"run")
		rescuer._request_action(GameState.match_id, revision, &"use_gadget", 0.0, 100, rescuer.gadget_revision, press)
		if not newer_first:
			rescuer._receive_kinematics(GameState.match_id, revision, 112, latest, 0.0, 6.1, false, &"run")
		assert_eq(captive.actor_state, &"free")
		assert_lt(captive.position.distance_to(BazaarLayout.BURROW_POS), GameState.BURROW_ESCAPE_RADIUS)
		assert_eq(rescuer.held_gadget, &"")
		assert_eq(rescuer.position, latest)
	rescuer._physics_process(1.0 / 60.0)
	rescuer.set_held_gadget(&"net")
	rescuer._gadget_cooldown = 0.0
	rescuer._request_action(GameState.match_id, rescuer.teleport_revision, &"use_gadget", 0.0, 100, rescuer.gadget_revision, press)
	assert_eq(rescuer.held_gadget, &"net")

func test_knight_capture_uses_press_range_even_when_the_runner_crosses_last() -> void:
	var hunter := _player(22, true)
	var runner := _player(33)
	_record_host()
	var press := Vector3(21, 0, 19)
	var latest := press + Vector3.LEFT * 0.325
	for newer_first in [false, true]:
		GameState.match_phase = GameState.MatchPhase.ENDGAME
		GameState.burrow_open = true
		GameState.phase_timer = 0.0
		GameState.escaped_peer_ids = []
		hunter.set_carrying_victim(-1)
		hunter.attack_cooldown = 0.0
		hunter.teleport_to(press)
		runner.set_actor_state(&"free")
		runner.teleport_to(Vector3(23.35, 0, 19))
		var revision: int = hunter.teleport_revision
		if newer_first:
			hunter._receive_kinematics(GameState.match_id, revision, 103, latest, 0.0, 6.5, false, &"run")
		hunter._request_action(GameState.match_id, revision, &"attack", 0.0, 100, 0, press)
		if not newer_first:
			hunter._receive_kinematics(GameState.match_id, revision, 103, latest, 0.0, 6.5, false, &"run")
		runner._receive_kinematics(GameState.match_id, runner.teleport_revision, 105, Vector3(23.45, 0, 19), 0.0, 6.1, false, &"run")
		_world._step_proximity_mechanics(1.0 / 60.0, [runner])
		_world._check_phase_and_win_conditions([hunter, runner])
		assert_eq(runner.actor_state, &"carried")
		assert_eq(GameState.match_winner, "knights")
		assert_eq(hunter.position, latest)

func test_roar_uses_the_press_and_keeps_the_latest_knight_position() -> void:
	var hunter := _player(22, true)
	var runner := _player(33)
	_record_host()
	hunter.knight_archetype = GameState.KnightArchetype.CRAG_HOWLER
	runner.teleport_to(Vector3.RIGHT * 14.9)
	hunter.teleport_to(Vector3.ZERO)
	var latest := Vector3.LEFT * 0.325
	hunter._receive_kinematics(GameState.match_id, 1, 103, latest, 0.0, 6.5, false, &"run")
	hunter._request_action(GameState.match_id, 1, &"knight_power", 0.0, 100, 0, Vector3.ZERO)
	assert_gt(runner.slow_remaining, 0.0)
	assert_eq(hunter.position, latest)
	assert_eq(_world._active_noise_pings[0].pos, Vector3.ZERO)

func test_overtaken_attack_checks_the_sight_line_at_the_press() -> void:
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(0.1, 2.0, 0.08)
	collision.shape = slab
	wall.add_child(collision)
	wall.position = Vector3(1.0, 1.0, -0.075)
	add_child_autofree(wall)
	await get_tree().physics_frame
	var hunter := _player(22, true)
	var runner := _player(33)
	_record_host()
	runner.teleport_to(Vector3.RIGHT * 2.0)
	for blocked in [true, false]:
		var press := Vector3.FORWARD * (0.15 if blocked else -0.15)
		hunter.teleport_to(press)
		hunter.attack_cooldown = 0.0
		var revision: int = hunter.teleport_revision
		hunter._receive_kinematics(GameState.match_id, revision, 103, -press, 0.0, 6.5, false, &"run")
		hunter._request_action(GameState.match_id, revision, &"attack", 0.0, 100, 0, press)
		assert_eq(runner.actor_state, &"free" if blocked else &"carried")

func test_last_tick_escape_is_independent_of_render_cadence_and_e() -> void:
	var guest := _player(22)
	var goal := BazaarLayout.BURROW_POS
	var summary := {}
	GameState.burrow_open = true
	for render_delta in [0.0, 1.0 / 60.0, 1.0 / 15.0]:
		for tap in [false, true]:
			GameState.match_phase = GameState.MatchPhase.ENDGAME
			GameState.phase_timer = 0.0
			GameState.escaped_peer_ids = []
			guest.set_actor_state(&"free")
			guest.teleport_to(goal + Vector3.LEFT * 2.8)
			var revision: int = guest.teleport_revision
			guest._receive_kinematics(GameState.match_id, revision, 22, goal + Vector3.LEFT * 2.5, 0.0, 6.1, false, &"run")
			guest._process(render_delta)
			if tap:
				guest._request_action(GameState.match_id, revision, &"interact", 0.0, 22)
			_world._step_proximity_mechanics(1.0 / 60.0, [guest])
			_world._check_phase_and_win_conditions([guest])
			assert_eq(GameState.escaped_peer_ids, [22])
			assert_eq(GameState.match_winner, "gnomes")
			if summary.is_empty():
				summary = GameState.last_match_summary
			assert_eq(GameState.last_match_summary, summary)

func test_first_escape_still_wins_if_the_escaped_player_leaves() -> void:
	var captive := _player(22)
	captive.set_actor_state(&"caged")
	GameState.set_match_phase(GameState.MatchPhase.ENDGAME)
	GameState.escaped_peer_ids = [33]
	GameState.phase_timer = 0.0
	_world._check_phase_and_win_conditions([captive])
	assert_eq(GameState.match_winner, "gnomes")
	assert_eq(GameState.last_match_summary.escaped, 1)

func test_escape_cancels_the_fourth_rune_and_keeps_the_carried_relic() -> void:
	var guest := _player(22)
	guest.set_held_relic(true, 1)
	GameState.sunstone_progress = PackedFloat32Array([1.0, 1.0, 1.0, 0.33])
	var last_stone: Vector3 = BazaarLayout.SUNSTONES[3].pos
	guest.teleport_to(last_stone + Vector3.RIGHT)
	guest.is_interacting = true
	_world._active_skill_checks[22] = {"id": 13, "stone_index": 3}
	GameState.match_phase = GameState.MatchPhase.ENDGAME
	GameState.burrow_open = true
	_world._on_match_phase_changed(GameState.match_phase)
	_world._step_sunstones_and_skill_checks(1.0, [guest])
	assert_true(_world._active_skill_checks.is_empty())
	assert_false(_world._can_reach_stone(guest, last_stone))
	assert_almost_eq(GameState.sunstone_progress[3], 0.33, 0.001)
	assert_true(guest.held_relic)

func test_sparks_warn_about_noise_but_allow_a_relic_or_an_ordinary_charge() -> void:
	var guest := _player(22)
	GameState.sunstone_progress[0] = 0.69
	assert_false(_world._compute_local_prompt(guest, [guest]).contains("шумно"))
	_world._sunstone_spark_timers[0] = 4.0
	var warning: String = _world._compute_local_prompt(guest, [guest])
	assert_string_contains(warning, "[E]")
	assert_string_contains(warning, "69%")
	assert_string_contains(warning, "шумно")
	guest.set_held_relic(true, 1)
	var deposit: String = _world._compute_local_prompt(guest, [guest])
	assert_string_contains(deposit, "+40%")
	assert_string_contains(deposit, "шумно")
	guest.set_held_relic(false)
	guest.is_interacting = true
	_world._step_sunstones_and_skill_checks(0.1, [guest])
	assert_gt(GameState.sunstone_progress[0], 0.69)
	assert_eq(_world._sunstone_spark_timers[0], 0.0)
	assert_false(_world._compute_local_prompt(guest, [guest]).contains("шумно"))

func test_two_deposits_in_one_poll_stop_at_three_and_preserve_the_other_item() -> void:
	var bearer := _player(22)
	var alchemist := _player(33)
	alchemist.teleport_to(BazaarLayout.SUNSTONES[1].pos + Vector3.RIGHT)
	for catalyst_first in [false, true]:
		GameState.sunstone_progress = PackedFloat32Array([0.80, 0.80, 1.0, 1.0])
		bearer.set_held_relic(true, 1)
		alchemist.set_held_gadget(&"catalyst")
		if catalyst_first:
			_world._handle_gnome_gadget(alchemist, {})
			_world._handle_tap_interact(bearer, {})
		else:
			_world._handle_tap_interact(bearer, {})
			_world._handle_gnome_gadget(alchemist, {})
		assert_eq(GameState.match_phase, GameState.MatchPhase.RITUAL)
		assert_eq(GameState.lit_sunstone_count(), GameState.SUNSTONES_REQUIRED)
		assert_eq(bearer.held_relic, catalyst_first)
		assert_eq(alchemist.held_gadget, &"" if catalyst_first else &"catalyst")
		var unfinished := 0 if catalyst_first else 1
		var waiting := bearer if catalyst_first else alchemist
		assert_almost_eq(GameState.sunstone_progress[unfinished], 0.80, 0.001)
		assert_false(_world._compute_local_prompt(waiting, [bearer, alchemist]).contains("Камень"))

func test_third_stone_lights_on_the_host_without_another_ritual_step() -> void:
	var level := BazaarMap.new()
	add_child_autofree(level)
	_world.bazaar_map = level
	var runner := _player(22)
	runner.teleport_to(BazaarLayout.SUNSTONES[0].pos + Vector3.RIGHT * 1.8)
	for use_rune in [false, true]:
		GameState.sunstone_progress = PackedFloat32Array([0.98 if use_rune else 0.80, 1.0, 1.0, 0.0])
		level.update_sunstone_visual(0, GameState.sunstone_progress[0], true)
		if use_rune:
			runner.is_interacting = true
			_world._tick_skill_check_for_charger(runner, 0, 6.0)
			var check: Dictionary = _world._active_skill_checks[22]
			check.cursor = check.great_start
			_world._resolve_skill_check_attempt(22)
		else:
			runner.set_held_relic(true, 1)
			_world._handle_tap_interact(runner, {})
		assert_eq(GameState.lit_sunstone_count(), 3)
		assert_eq(level._sunstone_entries[0].progress, 1.0)
		assert_false(level._sunstone_entries[0].disturbed)

func test_charging_wine_stone_never_drops_the_barricade_behind_the_prompt() -> void:
	var props := InteractablesController.new()
	add_child_autofree(props)
	props.set_physics_process(false)
	_world.interactables_controller = props
	var runner := _player(22)
	runner.teleport_to(Vector3(-6.45, -3.5, 17.90))
	runner.is_interacting = true
	assert_eq(props.find_nearest_interaction(runner.global_position, false).get("id"), "cask_b")
	assert_string_contains(_world._compute_local_prompt(runner, [runner]), "Зарядить Камень")
	_world._handle_tap_interact(runner, {})
	_world._step_sunstones_and_skill_checks(0.5, [runner])
	assert_gt(GameState.sunstone_progress[3], 0.0)
	assert_eq(props._casks["cask_b"].state, "raised")
	GameState.sunstone_progress[3] = 1.0
	_world._handle_tap_interact(runner, {})
	assert_eq(props._casks["cask_b"].state, "dropped")
