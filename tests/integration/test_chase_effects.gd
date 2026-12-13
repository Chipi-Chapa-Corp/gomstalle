extends GutTest

const PLAYER := preload("res://scenes/player/scene.tscn")

var hunter: CharacterBody3D
var hider: CharacterBody3D
var _original_state: GameState.State

func before_each() -> void:
	_original_state = GameState.game_state
	GameState.reset(GameState.State.STARTED)
	GameState.participant_peer_ids = [1, -2]
	GameState.remaining_seconds = GameState.HUNT_SECONDS

func after_each() -> void:
	GameState.reset(_original_state)

func _start(hunter_id: int) -> void:
	GameState.hunter_peer_id = hunter_id
	for peer_id in GameState.participant_peer_ids:
		var actor := PLAYER.instantiate() as CharacterBody3D
		actor._on_before_spawn({"peer_id": peer_id, "position": Vector3.ZERO, "is_bot": peer_id != 1})
		add_child_autofree(actor)
		actor.set_physics_process(false)
		if actor.is_hunter:
			hunter = actor
		else:
			hider = actor
	hider.position.z = 3.0
	await get_tree().physics_frame
	await get_tree().physics_frame

func test_hider_hears_pursuit_only_while_exposed_and_loses_the_pulse_on_capture() -> void:
	await _start(-2)
	assert_same(CastleAudio.listener, hider)
	assert_true(CastleAudio._pursuit.playing)
	assert_gt(CastleAudio.pulse, 0.0)
	assert_true(CastleAudio._heart.playing)
	hunter.model.rotation.y = PI
	CastleAudio._physics_process(2.0)
	assert_false(CastleAudio._pursuit.playing)
	assert_eq(CastleAudio.pulse, 0.0)
	hunter.model.rotation.y = 0.0
	hider.set_dead(true)
	CastleAudio._physics_process(1.0)
	assert_eq(CastleAudio.pulse, 0.0)
	assert_false(CastleAudio._pursuit.playing)

func test_hidden_runner_leaves_no_sound_or_tracks_for_the_hunter() -> void:
	await _start(1)
	var effects := hider.get_node("ChaseEffects") as ChaseEffects
	hider.anim_tree.set("parameters/IW/MovementState/blend_amount", 1.0)
	hider.position.z += 1.4
	await get_tree().physics_frame
	hider.play_footstep()
	hider.play_action_animation(&"Roll")
	assert_true(hider.movement_audio_player.playing)
	assert_true(hider.attack_audio_player.playing)
	assert_true(effects.get_node("Footprint").is_visible_in_tree())
	hunter.model.rotation.y = PI
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_false(hider.is_visible_in_tree())
	assert_false(effects.get_node("Footprint").is_visible_in_tree())
	hider.play_footstep()
	hider.play_action_animation(&"Jump")
	assert_false(hider.movement_audio_player.playing)
	assert_false(hider.attack_audio_player.playing)
	assert_eq(CastleAudio.pulse, 0.0)
	assert_false(CastleAudio._pursuit.playing)
	hunter.model.rotation.y = 0.0
	hider.is_crouching = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(hider.is_visible_in_tree())
	hider.play_footstep()
	assert_false(hider.movement_audio_player.playing)
	assert_false(effects.get_node("Footprint").is_visible_in_tree())

func test_hiding_grace_blocks_spatial_cues_even_before_sight_updates() -> void:
	await _start(1)
	CastleAudio.play_at(&"deposit", hider.global_position)
	GameState._apply_game_start(1, {})
	hider.play_footstep()
	CastleAudio.play_at(&"door", hider.global_position)
	assert_false(hider.movement_audio_player.playing)
	assert_false(CastleAudio.spatial_voices.any(func(voice: AudioStreamPlayer3D) -> bool: return voice.playing))

func test_remote_sweep_matches_active_attack_and_is_cancelled_by_stun() -> void:
	await _start(-2)
	var effects := hunter.get_node("ChaseEffects") as ChaseEffects
	hunter.play_action_animation(&"Attack")
	assert_false(effects.has_node("Sweep"))
	for frame in 13:
		await get_tree().physics_frame
	var sweep := effects.get_node("Sweep") as MeshInstance3D
	assert_true(sweep.is_visible_in_tree())
	assert_eq(sweep.get_instance_shader_parameter(&"outfit"), hunter.looks.outfit_index)
	hunter.is_stunned = true
	await get_tree().physics_frame
	assert_false(sweep.is_visible_in_tree())

func test_local_ambience_changes_rooms_and_clock_only_ticks_in_final_seconds() -> void:
	await _start(1)
	hunter.position = Vector3(-21, 0, -6)
	CastleAudio._physics_process(0.7)
	assert_eq(CastleAudio._room.stream, preload("res://assets/sounds/castle/pages.ogg"))
	CastleAudio._room.stop()
	hunter.position = Vector3(21, 0, -6)
	GameState.remaining_seconds = 12.1
	CastleAudio._physics_process(0.7)
	assert_eq(CastleAudio._room.stream, preload("res://assets/sounds/castle/glass.ogg"))
	assert_false(CastleAudio._tick.playing)
	GameState.remaining_seconds = 11.9
	CastleAudio._physics_process(0.1)
	assert_true(CastleAudio._tick.playing)
	CastleAudio._tick.stop()
	GameState.remaining_seconds = 12.1
	CastleAudio._physics_process(0.1)
	GameState.remaining_seconds = 11.9
	CastleAudio._physics_process(0.1)
	assert_false(CastleAudio._tick.playing)
	assert_true(CastleAudio._nocturne.stream.loop)
	assert_true(CastleAudio._pursuit.stream.loop)
	assert_true(CastleAudio.get_children().all(func(voice: Node) -> bool: return voice.bus == &"Master"))
