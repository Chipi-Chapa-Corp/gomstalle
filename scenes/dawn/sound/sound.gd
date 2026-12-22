extends Node

const PATTER_RANGE := 9.0
const SCORE_LEVEL: Dictionary[StringName, float] = {
	&"menu": 0.35,
	&"night": 0.31,
	&"dawn": 0.33,
	&"defeat": 0.33,
}

var _music: Dictionary[StringName, AudioStreamPlayer] = {}
var _effects: Dictionary[StringName, AudioStreamPlayer] = {}
var _patter: Dictionary[AudioStreamPlayer, AudioEffectPanner] = {}
var _night := AudioStreamSynchronized.new()
var _canopy: AudioStreamPlayer
var _cord: AudioStreamPlayer
var _untying := false
var _section: StringName
var _danger := 0.0
var _target := 0.0

func _ready() -> void:
	set_process(false)
	_night.stream_count = 2
	_night.set_sync_stream(0, _loop(preload("res://scenes/dawn/sound/understory.ogg")))
	_night.set_sync_stream(1, _loop(preload("res://scenes/dawn/sound/pursuit.ogg")))
	_night.set_sync_stream_volume(1, -INF)
	_music[&"menu"] = _player(_loop(preload("res://scenes/dawn/sound/village.ogg")))
	_music[&"night"] = _player(_night)
	_music[&"dawn"] = _player(preload("res://scenes/dawn/sound/dawn.wav"))
	_music[&"defeat"] = _player(preload("res://scenes/dawn/sound/defeat.wav"))
	_canopy = _player(_loop(preload("res://scenes/dawn/sound/canopy.ogg")))
	_cord = _player(preload("res://scenes/dawn/sound/knot.wav"), -7.0)
	_effects[&"grab"] = _player(preload("res://scenes/dawn/sound/grab.wav"), -6.0)
	_effects[&"catch"] = _player(preload("res://scenes/dawn/sound/catch.wav"), -6.0)
	_effects[&"rescue"] = _player(preload("res://scenes/dawn/sound/rescue.wav"), -6.0)
	_effects[&"roar"] = _player(preload("res://scenes/dawn/troll/roar.wav"), -3.0)
	_effects[&"quake"] = _player(preload("res://scenes/dawn/troll/quake.wav"), -2.0)
	_effects[&"glaze"] = _player(preload("res://scenes/dawn/sound/glaze.wav"), -4.0)
	_effects[&"ignite"] = _player(preload("res://scenes/dawn/sound/ignite.wav"), -1.0)
	_effects[&"home"] = _player(preload("res://scenes/dawn/sound/home.wav"), -4.0)
	_effects[&"gate"] = _player(preload("res://scenes/dawn/sound/gate.wav"), -2.0)
	_variations(&"pluck", 3, -5.0)
	_variations(&"pour", 4, -5.0)
	_variations(&"shatter", 3, -3.0)
	_variations(&"sneeze", 2, -3.0)
	_variations(&"step", 4, -5.0)
	_variations(&"stomp", 4, -8.0)
	_variations(&"rustle", 3, -5.0)
	_variations(&"sniff", 3, -5.0)
	_variations(&"click", 3, -3.0, true)
	_variations(&"jump", 3, -5.0, true)
	_variations(&"dash", 3, -6.0, true)
	for index in 2:
		var voice := _player(_effects[&"step"].stream)
		var panner := AudioEffectPanner.new()
		panner.resource_name = "Patter %d" % voice.get_instance_id()
		var bus := AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus, panner.resource_name)
		AudioServer.add_bus_effect(bus, panner)
		voice.bus = panner.resource_name
		_patter[voice] = panner

func _exit_tree() -> void:
	for player in get_children():
		player.stop()
	var period := AudioServer.get_time_since_last_mix() + AudioServer.get_time_to_next_mix()
	OS.delay_usec(ceili(period * 2000000.0))
	for panner: AudioEffectPanner in _patter.values():
		AudioServer.remove_bus(AudioServer.get_bus_index(panner.resource_name))

func _loop(stream: AudioStreamOggVorbis) -> AudioStreamOggVorbis:
	stream.loop = true
	return stream

func _player(stream: AudioStream, volume_db := -INF) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	add_child(player)
	return player

func _variations(cue: StringName, count: int, gain: float, castle := false) -> void:
	var bank := AudioStreamRandomizer.new()
	bank.playback_mode = AudioStreamRandomizer.PLAYBACK_SEQUENTIAL if cue == &"pour" else AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	bank.random_pitch = 1.0 if cue == &"pour" else 1.047
	bank.random_volume_offset_db = 0.8
	var directory := "assets/sounds/castle" if castle else "scenes/dawn/sound"
	for index in count:
		var suffix := "" if castle and index == 0 else "_%d" % index
		bank.add_stream(index, load("res://%s/%s%s.wav" % [directory, cue, suffix]))
	_effects[cue] = _player(bank, gain)
	_effects[cue].max_polyphony = 3

func play(cue: StringName) -> void:
	if _effects.has(cue):
		_effects[cue].play()
		return
	if cue == _section:
		return
	knot(0.0)
	_section = cue
	_target = 0.0
	if cue == &"night":
		_danger = 0.0
	if not _canopy.playing:
		_canopy.play()
		set_process(true)
	_music[cue].play()

func tension(amount: float) -> void:
	_target = amount

func knot(progress: float) -> void:
	var pulling := progress > 0.05 and progress < 1.0
	if pulling == _untying:
		return
	_untying = pulling
	if pulling:
		_cord.play((progress - 0.05) * _cord.stream.get_length())
	else:
		_cord.stop()

func patter(offset: Vector2, facing: Vector2, sprint: bool) -> void:
	var distance := offset.length()
	if distance >= PATTER_RANGE:
		return
	var direction := offset.normalized()
	var forward := facing.normalized()
	var pan := 0.65 * forward.cross(direction)
	var gain := (0.95 if sprint else 0.68) * (1.0 - distance / PATTER_RANGE)
	gain *= 1.0 + 0.35 * minf(0.0, forward.dot(direction))
	gain /= sqrt(1.0 + pan * pan)
	var voice: AudioStreamPlayer
	for player in _patter:
		if not player.playing or player.get_playback_position() >= 0.2:
			voice = player
			break
		if player.volume_linear * 2.0 < gain and (not voice or player.volume_linear < voice.volume_linear):
			voice = player
	if voice:
		_patter[voice].pan = pan
		voice.volume_linear = gain
		voice.pitch_scale = 1.12 if sprint else 1.0
		voice.play()

func _process(delta: float) -> void:
	for cue in _music:
		var layer := _music[cue]
		if layer.playing:
			var gain := SCORE_LEVEL[cue] if _section == cue else 0.0
			layer.volume_linear = move_toward(layer.volume_linear, gain, delta * 0.84)
			if layer.volume_linear == 0.0:
				layer.stop()
	var forest := _section == &"night"
	_canopy.volume_linear = move_toward(_canopy.volume_linear, 0.27 if forest else 0.16, delta * 0.45)
	if forest:
		_danger = move_toward(_danger, _target, delta * (1.7 if _target > _danger else 0.61))
		_night.set_sync_stream_volume(0, linear_to_db(0.94 - 0.48 * _danger))
		_night.set_sync_stream_volume(1, linear_to_db(smoothstep(0.04, 0.94, _danger)))
		_effects[&"stomp"].volume_db = lerpf(-13.0, -6.0, _danger)
