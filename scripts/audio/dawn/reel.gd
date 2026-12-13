extends SceneTree

var mixer := preload("res://scenes/dawn/sound/sound.gd").new()

func _initialize() -> void:
	_record.call_deferred()

func _cue(cue: StringName, duration: float) -> void:
	mixer.play(cue)
	await create_timer(duration).timeout

func _record() -> void:
	root.add_child(mixer)
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus, &"First Light")
	for player: AudioStreamPlayer in mixer.get_children():
		assert(not player.playing)
		player.bus = &"First Light"
	var capture := AudioEffectRecord.new()
	AudioServer.add_bus_effect(bus, capture)
	capture.set_recording_active(true)
	await _cue(&"menu", 5.93)
	await _cue(&"click", 0.39)
	await _cue(&"night", 1.24)
	for step in 4:
		await _cue(&"step", 0.29)
	await _cue(&"jump", 0.45)
	await _cue(&"rune", 1.65)
	await _cue(&"rustle", 1.05)
	mixer.tension(0.23)
	await _cue(&"stomp", 1.2)
	await _cue(&"sniff", 1.41)
	mixer.tension(0.57)
	await _cue(&"stomp", 0.77)
	mixer.tension(1.0)
	await _cue(&"stomp", 0.7)
	await _cue(&"dash", 0.68)
	for step in 8:
		await _cue(&"step", 0.22)
	await _cue(&"grab", 0.48)
	await _cue(&"catch", 1.78)
	mixer.tension(0.43)
	await _cue(&"rescue", 1.9)
	mixer.tension(0.98)
	await _cue(&"stomp", 0.68)
	await _cue(&"stomp", 0.53)
	await _cue(&"dawn", 8.67)
	await _cue(&"night", 0.21)
	await _cue(&"defeat", 6.7)
	await _cue(&"menu", 0.65)
	capture.set_recording_active(false)
	var result := capture.get_recording().save_to_wav(OS.get_cmdline_user_args()[0])
	AudioServer.remove_bus(bus)
	quit(result)
