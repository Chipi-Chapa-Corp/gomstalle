extends GutTest

var _phase: GameState.MatchPhase
var _timer: float
var _paused: bool
var _burrow_open: bool
var _camera: Camera3D
var _effects: ClueEffects


func before_each() -> void:
	_phase = GameState.match_phase
	_timer = GameState.phase_timer
	_paused = GameState.is_paused
	_burrow_open = GameState.burrow_open
	GameState.match_phase = GameState.MatchPhase.RITUAL
	GameState.is_paused = false
	_camera = Camera3D.new()
	add_child_autofree(_camera)
	_camera.make_current()
	_camera.position = Vector3.UP * 1.7
	_effects = ClueEffects.new()
	add_child_autofree(_effects)


func after_each() -> void:
	_effects.clear_all()
	GameState.match_phase = _phase
	GameState.phase_timer = _timer
	GameState.is_paused = _paused
	GameState.burrow_open = _burrow_open


func test_local_and_replicated_pings_share_one_effect() -> void:
	var position_on_street := Vector3(3.0, 0.0, -2.0)
	_effects.spawn_noise_ping(position_on_street, Color.GREEN, "ЛИАНА!", 3.5)
	_effects.spawn_noise_ping(position_on_street, Color.ORANGE, "ЛИАНА!", 4.2)
	assert_eq(_effects.active_noise_pings.size(), 1)
	assert_eq(_playing().size(), 1)
	_effects.spawn_noise_ping(position_on_street + Vector3.RIGHT, Color.ORANGE, "ЛИАНА!")
	assert_eq(_effects.active_noise_pings.size(), 2)
	_effects._process(0.3)
	_effects.spawn_noise_ping(position_on_street, Color.GREEN, "ЛИАНА!")
	assert_eq(_effects.active_noise_pings.size(), 3)


func test_giggle_ping_carries_the_flock_and_host_burst_does_not_double_it() -> void:
	var hiding_place := Vector3(-3.0, 0.0, -4.0)
	_effects.spawn_noise_ping(hiding_place, Color.GOLD, "ХИ-ХИ!")
	assert_eq(_effects.active_moth_bursts.size(), 1)
	_effects.spawn_moth_burst(hiding_place)
	assert_eq(_effects.active_moth_bursts.size(), 1)
	_effects._process(ClueEffects.MOTH_LIFETIME)
	assert_true(_effects.active_moth_bursts.is_empty())


func test_fake_steps_repeat_at_the_decoy_without_permanent_tracks() -> void:
	var decoy := Vector3.RIGHT * 6.0
	_effects.spawn_noise_ping(decoy, Color.CYAN, "ШАГИ!")
	_effects._process(ClueEffects.DECOY_INTERVAL)
	assert_eq(_playing().size(), 2)
	for voice in _playing():
		assert_almost_eq(voice.global_position.x, decoy.x, 0.001)
		assert_eq(voice.stream, _effects.sounds.LEATHER)
	assert_true(_effects.footprint_pool.is_empty())
	_effects.clear_all()
	_effects._process(1.0)
	assert_true(_playing().is_empty())


func test_distance_and_match_state_limit_playback() -> void:
	var distant := Vector3.LEFT * 41.0
	_effects.spawn_footprint(distant, 0.0, 7.0, true)
	assert_true(_playing().is_empty())
	_effects.spawn_noise_ping(distant, Color.GOLD, "КАМЕНЬ ЗАЖЖЁН!")
	assert_eq(_playing().size(), 1)
	GameState.set_match_phase(GameState.MatchPhase.FINISHED)
	assert_true(_playing().is_empty())
	_effects.spawn_noise_ping(Vector3.FORWARD, Color.RED, "ДЗЫНЬ!")
	assert_true(_playing().is_empty())


func test_sprint_countdown_triggers_once_per_remaining_second() -> void:
	GameState.set_match_phase(GameState.MatchPhase.ENDGAME)
	_effects.sounds._physics_process(0.6)
	assert_eq(_playing().size(), 1)
	GameState.phase_timer = 4.95
	_effects.sounds._physics_process(0.02)
	_effects.sounds._physics_process(0.02)
	assert_eq(_playing().size(), 2)
	GameState.phase_timer = 3.99
	_effects.sounds._physics_process(0.02)
	assert_eq(_playing().size(), 3)
	_effects.clear_all()
	_effects.sounds._physics_process(0.6)
	assert_true(_playing().is_empty())


func test_clean_and_extended_prints_fade_on_their_own_clocks() -> void:
	_effects.spawn_footprint(Vector3.FORWARD, 0.0, 3.0)
	_effects.spawn_footprint(Vector3.FORWARD * 2.0, 0.0, 10.0, true)
	var short_step: MeshInstance3D = _effects.footprint_pool[0]["root"]
	var long_step: MeshInstance3D = _effects.footprint_pool[1]["root"]
	assert_true(short_step.position.x * long_step.position.x < 0.0)
	assert_gt(long_step.basis.z.length(), short_step.basis.z.length())
	_effects._process(2.5)
	var old_tint: Color = short_step.material_override.albedo_color
	var fresh_tint: Color = long_step.material_override.albedo_color
	assert_lt(old_tint.a, fresh_tint.a)
	_effects._process(0.5)
	assert_false(short_step.visible)
	assert_true(long_step.visible)
	_effects._process(7.0)
	assert_false(long_step.visible)


func test_repeated_flood_and_replay_reuse_every_pool() -> void:
	var populated_count := 0
	for cycle in 2:
		for step_index in ClueEffects.MAX_FOOTPRINTS + 2:
			_effects.spawn_footprint(Vector3.FORWARD * step_index, 0.0)
		for ping_index in ClueEffects.MAX_PINGS + 2:
			_effects.spawn_noise_ping(Vector3.RIGHT * ping_index, Color.GOLD, "ХИ-ХИ!")
		assert_eq(_effects.footprint_pool.size(), ClueEffects.MAX_FOOTPRINTS)
		assert_eq(_effects.active_moth_bursts.size(), ClueEffects.MAX_BURSTS)
		assert_eq(_effects.active_noise_pings.size(), ClueEffects.MAX_PINGS)
		var ping := _effects.active_noise_pings.back() as Dictionary
		assert_false(ping["label"].no_depth_test)
		assert_false(ping["rings"][0].material_override.no_depth_test)
		if cycle == 0:
			populated_count = _effects.get_child_count()
		else:
			assert_eq(_effects.get_child_count(), populated_count)
		_effects.clear_all()
		assert_true(_playing().is_empty())
		assert_true(_effects.active_moth_bursts.is_empty())
		assert_true(_effects.active_noise_pings.is_empty())


func _playing() -> Array[AudioStreamPlayer3D]:
	var playing: Array[AudioStreamPlayer3D] = []
	for voice in _effects.sounds._voices:
		if voice.playing:
			playing.append(voice)
	return playing
