extends Node

const PLAYER := preload("res://scenes/player/scene.tscn")
var _start: int

func _actor(peer: int, location: Vector3) -> CharacterBody3D:
	var actor := PLAYER.instantiate() as CharacterBody3D
	actor._on_before_spawn({"peer_id": peer, "position": location, "is_bot": peer != 1})
	add_child(actor)
	actor.set_physics_process(false)
	return actor

func _mark(cue: String) -> void:
	print("REEL %.3f %s" % [(Time.get_ticks_msec() - _start) / 1000.0, cue])

func _ready() -> void:
	GameState.reset(GameState.State.STARTED)
	GameState.participant_peer_ids = [1, -2]
	GameState.hunter_peer_id = -2
	GameState.remaining_seconds = GameState.HUNT_SECONDS
	var runner := _actor(1, Vector3(3, 0, 7))
	var hunter := _actor(-2, Vector3(37, 0, 51))
	runner.audio_listener.global_basis = Basis.IDENTITY
	if OS.get_cmdline_user_args().has("--effects-only"):
		CastleAudio.set_physics_process(false)
		CastleAudio.music.stop()
		CastleAudio.ambience.stop()
	await get_tree().create_timer(CastleAudio.STINGS[&"round_start"].get_length() + 0.25).timeout
	var recording := AudioEffectRecord.new()
	var slot := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, recording)
	recording.set_recording_active(true)
	_start = Time.get_ticks_msec()
	CastleAudio._variation.seed = 1924
	for location: Vector3 in [Vector3(3, 0, 7), Vector3(-21, 0, -6), Vector3(-24.3, 0, -2)]:
		runner.position = location
		await get_tree().create_timer(0.18).timeout
		for stride in 6:
			runner.play_footstep()
			var step := runner.movement_audio_player.stream as AudioStreamSynchronized
			_mark(step.get_sync_stream(0).resource_path.get_file() + " " + step.get_sync_stream(1).resource_path.get_file())
			await get_tree().create_timer(0.41).timeout
	_mark("door")
	CastleAudio.play_at(&"door", runner.position + Vector3(-1.6, 0, -1.7))
	await get_tree().create_timer(0.97).timeout
	runner.position = Vector3(-19, 0, -3)
	for action: StringName in [&"Jump", &"Dash", &"Land", &"Slide", &"Roll", &"Vault", &"Land"]:
		_mark(action)
		CastleAudio.play_action(runner.attack_audio_player, action)
		if action == &"Land":
			runner.play_footstep()
		await get_tree().create_timer(0.52 if action in [&"Jump", &"Dash"] else 0.81).timeout
	for ember in 3:
		CastleAudio.play_ui(&"siphon")
		_mark("siphon")
		await get_tree().create_timer(0.9).timeout
	_mark("deposit")
	CastleAudio.play_at(&"deposit", runner.position + Vector3(1.1, 0, -1.5))
	await get_tree().create_timer(1.68).timeout
	hunter.anim_tree.set("parameters/IW/MovementState/blend_amount", 1.0)
	hunter.model.rotation.y = PI
	for stride in 10:
		hunter.position = runner.position + Vector3(-5.4 + stride * 1.2, 0, -2.0)
		hunter.play_footstep()
		var step := hunter.movement_audio_player.stream as AudioStreamSynchronized
		_mark(step.get_sync_stream(0).resource_path.get_file() + " " + step.get_sync_stream(1).resource_path.get_file())
		await get_tree().create_timer(0.31).timeout
	for action: StringName in [&"Frost", &"Haunt", &"Snare", &"Shadow", &"Attack"]:
		hunter.position = runner.position + Vector3(-2.2 if action in [&"Frost", &"Snare"] else 1.7, 0, -2)
		_mark(action)
		CastleAudio.play_action(hunter.attack_audio_player, action)
		await get_tree().create_timer(0.24 if action == &"Attack" else 1.72).timeout
	_mark("impact")
	CastleAudio.play_at(&"impact", runner.position)
	await get_tree().create_timer(0.73).timeout
	_mark("capture")
	CastleAudio.play_at(&"capture", runner.position)
	await get_tree().create_timer(1.95).timeout
	_mark("end")
	recording.set_recording_active(false)
	var result := recording.get_recording().save_to_wav(OS.get_cmdline_user_args()[0])
	AudioServer.remove_bus_effect(0, slot)
	await CastleAudio.shutdown()
	get_tree().quit(result)
