extends Node

const MUSIC := preload("res://assets/sounds/castle/castle_music.ogg")
const AMBIENCE := preload("res://assets/sounds/castle/castle_air.ogg")
const COUNTDOWN_SECONDS := 12
const STINGS: Dictionary[StringName, AudioStream] = {
	&"shrine": preload("res://assets/sounds/castle/shrine.wav"),
	&"portal": preload("res://assets/sounds/castle/portal.wav"),
	&"round_start": preload("res://assets/sounds/castle/round_start.wav"),
	&"round_end": preload("res://assets/sounds/castle/round_end.wav"),
}
const ACTION_SOUNDS: Dictionary[StringName, StringName] = {
	&"Attack": &"swing", &"Jump": &"jump", &"Land": &"land", &"Throw": &"throw",
	&"Roll": &"roll", &"Slide": &"slide", &"Vault": &"vault", &"Dash": &"dash",
	&"Frost": &"frost", &"Haunt": &"haunt", &"Snare": &"snare", &"Shadow": &"shadow",
}
const RUNNERS: Array[Rect2] = [
	Rect2(-25.365, -7.435, 2.13, 10.83),
	Rect2(-1.71, -10.08, 3.42, 5.78),
	Rect2(-1.71, 4.37, 3.42, 5.4),
]
const PARQUET: Array[Rect2] = [
	Rect2(-11.49, 4.12, 5.12, 6.72), Rect2(-3.52, 10.01, 7.04, 4.32),
	Rect2(7.84, 10.62, 3.68, 8.29), Rect2(-8.37, 17.01, 12.32, 2.43),
	Rect2(-18.21, 23.725, 29.5, 4.55),
]

class Takes:
	var clips: Array[AudioStream] = []

	func _init(cue: StringName, count: int, random: RandomNumberGenerator) -> void:
		var extension := "ogg" if cue == &"breath" else "wav"
		for index in count:
			var suffix := "_%d" % index if index > 0 or cue.begins_with("step_") else ""
			var clip := load("res://assets/sounds/castle/%s%s.%s" % [cue, suffix, extension]) as AudioStream
			clips.insert(random.randi_range(0, index), clip)

	func draw(random: RandomNumberGenerator) -> AudioStream:
		var take: AudioStream = clips.pop_at(random.randi_range(0, (clips.size() - 1) / 2))
		clips.append(take)
		return take

class ScorePart:
	var stream: AudioStreamOggVorbis
	var playing: bool:
		get:
			return mix.get_sync_stream_volume(index) > -INF
	var mix: AudioStreamSynchronized
	var index: int

	func _init(score: AudioStreamSynchronized, source: AudioStreamOggVorbis) -> void:
		stream = source
		mix = score
		index = mix.stream_count
		mix.stream_count += 1
		mix.set_sync_stream(index, stream)
		mix.set_sync_stream_volume(index, -INF)

	func fade(target: float, step: float) -> void:
		var gain := db_to_linear(mix.get_sync_stream_volume(index))
		mix.set_sync_stream_volume(index, linear_to_db(move_toward(gain, target, step)))

var music := AudioStreamPlayer.new()
var ambience := AudioStreamPlayer.new()
var spatial_voices: Array[AudioStreamPlayer3D] = []
var interface_voices: Array[AudioStreamPlayer] = []
var listener: CharacterBody3D
var pulse := 0.0
var _score := AudioStreamSynchronized.new()
var _round_music := AudioStreamPlayer.new()
var _nocturne := ScorePart.new(_score, preload("res://assets/sounds/castle/nocturne.ogg"))
var _pursuit := ScorePart.new(_score, preload("res://assets/sounds/castle/pursuit.ogg"))
var _heart: AudioStreamPlayer
var _breath: AudioStreamPlayer
var _tick: AudioStreamPlayer
var _room := AudioStreamPlayer.new()
var _room_name := ""
var _room_delay := 0.0
var _danger := 0.0
var _next_beat := 0.0
var _next_breath := 0.0
var _last_tick := COUNTDOWN_SECONDS + 1
var _variation := RandomNumberGenerator.new()
var _takes: Dictionary[StringName, Takes] = {}
var _shutting_down := false
var _hunter_waiting: bool:
	get:
		return false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	for cue: StringName in ACTION_SOUNDS.values() + [&"capture", &"click", &"confirm", &"siphon", &"deposit", &"door", &"impact", &"breath"]:
		_takes[cue] = Takes.new(cue, 3, _variation)
	for cue: StringName in [&"step_wood", &"step_rug", &"step_stone"]:
		_takes[cue] = Takes.new(cue, 6, _variation)
	for cue: StringName in [&"step_cloth", &"step_armor"]:
		_takes[cue] = Takes.new(cue, 4, _variation)
	music.stream = MUSIC
	ambience.stream = AMBIENCE
	music.volume_db = -40.0
	ambience.volume_db = -40.0
	add_child(music)
	add_child(ambience)
	music.play()
	ambience.play()
	_round_music.stream = _score
	add_child(_round_music)
	_heart = _layer(preload("res://assets/sounds/castle/heartbeat.ogg"))
	_breath = _layer(_takes[&"breath"].clips.front())
	_tick = _layer(preload("res://assets/sounds/castle/tick.ogg"))
	add_child(_room)
	for index in 16:
		var voice := AudioStreamPlayer3D.new()
		_configure_spatial(voice)
		add_child(voice)
		spatial_voices.append(voice)
	for index in 4:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -12.0
		add_child(voice)
		interface_voices.append(voice)
	get_tree().node_added.connect(_on_node_added)
	GameState.state_changed.connect(_on_state_changed)

func _layer(stream: AudioStream) -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.stream = stream
	voice.volume_linear = 0.0
	add_child(voice)
	return voice

func _physics_process(delta: float) -> void:
	var in_match := GameState.game_state == GameState.State.STARTED
	var in_lobby := GameState.game_state == GameState.State.LOBBY
	var menu_gain := 0.0 if in_match else (0.12 if in_lobby else 0.0)
	music.volume_linear = move_toward(music.volume_linear, menu_gain, delta * 0.23)
	ambience.volume_db = move_toward(ambience.volume_db, -17.0 if in_lobby else -40.0, delta * 6.0)
	_nocturne.fade(0.0, delta * 0.23)
	_pursuit.fade(0.0, delta * 0.23)
	var audible := _nocturne.playing or _pursuit.playing
	if _round_music.playing != audible:
		_round_music.playing = audible
	pulse = move_toward(pulse, 0.0, delta * 2.9)

func _configure_spatial(voice: AudioStreamPlayer3D) -> void:
	voice.unit_size = 4.0
	voice.max_distance = 22.0
	voice.volume_db = -8.0
	voice.max_db = -6.0

func _cue(cue: StringName) -> AudioStream:
	if STINGS.has(cue):
		return STINGS[cue]
	return _takes[cue].draw(_variation)

func play_at(cue: StringName, location: Vector3) -> void:
	if _shutting_down or _hunter_waiting:
		return
	for voice in spatial_voices:
		if not voice.playing:
			voice.global_position = location
			voice.stream = _cue(cue)
			voice.play()
			return

func play_ui(cue: StringName) -> void:
	if _shutting_down:
		return
	for voice in interface_voices:
		if not voice.playing:
			voice.stream = _cue(cue)
			voice.volume_db = -7.0 if cue == &"siphon" else -12.0
			voice.play()
			return

func can_perceive_motion(player: CharacterBody3D) -> bool:
	return not _hunter_waiting and player.model.is_visible_in_tree() \
		and not player.is_dead and not player.is_crouching and not player.is_concealed

func _surface(position: Vector3) -> StringName:
	var point := Vector2(position.x, position.z)
	if position.y < 0.35:
		for runner in RUNNERS:
			if runner.has_point(point):
				return &"step_rug"
		if ((point - Vector2(43, 6.35)) / Vector2(3.95, 4.85)).length_squared() <= 1.0:
			return &"step_rug"
		for floorboards in PARQUET:
			if floorboards.has_point(point):
				return &"step_wood"
	return &"step_stone"

func play_step(voice: AudioStreamPlayer3D, armored: bool) -> void:
	var player := voice.owner as CharacterBody3D
	if _shutting_down or not can_perceive_motion(player):
		return
	var sprint: float = player.anim_tree.get("parameters/IW/MovementState/blend_amount")
	voice.unit_size = 3.0 if armored else 2.0
	voice.max_distance = lerpf(10.0, 17.0, sprint)
	voice.max_db = lerpf(-6.0, -3.5, sprint) + _variation.randf_range(-0.9, 0.5)
	voice.volume_db = voice.max_db
	var step := AudioStreamSynchronized.new()
	step.stream_count = 2
	step.set_sync_stream(0, _takes[_surface(player.global_position)].draw(_variation))
	step.set_sync_stream(1, _takes[&"step_armor" if armored else &"step_cloth"].draw(_variation))
	step.set_sync_stream_volume(1, lerpf(-4.0, 0.0, sprint))
	voice.stream = step
	voice.pitch_scale = _variation.randf_range(0.963, 1.034) + sprint * 0.043 - (0.092 if armored else 0.0)
	voice.play()

func play_action(voice: AudioStreamPlayer3D, action: StringName) -> void:
	if _shutting_down or not ACTION_SOUNDS.has(action) or not can_perceive_motion(voice.owner):
		return
	_configure_spatial(voice)
	voice.stream = _cue(ACTION_SOUNDS[action])
	voice.pitch_scale = 1.0 if action in [&"Frost", &"Haunt", &"Snare", &"Shadow"] else _variation.randf_range(0.96, 1.04)
	voice.play()

func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button := node as BaseButton
		button.mouse_entered.connect(func():
			if not button.disabled:
				play_ui(&"click"))
		button.pressed.connect(play_ui.bind(&"confirm"))

func _on_state_changed(state: GameState.State) -> void:
	if state == GameState.State.IDLE:
		for voice in spatial_voices:
			voice.stop()
	if state != GameState.State.STARTED:
		_danger = 0.0
		pulse = 0.0
		_next_beat = 0.0
		_next_breath = 0.0
		_last_tick = COUNTDOWN_SECONDS + 1
		_room_name = ""
		for voice: AudioStreamPlayer in [_heart, _breath, _tick, _room]:
			voice.stop()
	if state == GameState.State.STARTED:
		play_ui(&"round_start")

func _stop_playback() -> void:
	_shutting_down = true
	set_physics_process(false)
	for node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		(node as AudioStreamPlayer).stop()
	for node in get_tree().root.find_children("*", "AudioStreamPlayer3D", true, false):
		(node as AudioStreamPlayer3D).stop()
	var mix_period := AudioServer.get_time_since_last_mix() + AudioServer.get_time_to_next_mix()
	OS.delay_usec(ceili(mix_period * 2000000.0))

func _exit_tree() -> void:
	if not _shutting_down:
		_stop_playback()

func shutdown() -> void:
	_stop_playback()
	await get_tree().process_frame
	await get_tree().process_frame

func quit_game() -> void:
	if _shutting_down:
		return
	await shutdown()
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
