extends Node

const MUSIC := preload("res://assets/sounds/castle/castle_music.ogg")
const AMBIENCE := preload("res://assets/sounds/castle/castle_air.ogg")
const COUNTDOWN_SECONDS := 12
const SOUNDS: Dictionary[StringName, AudioStream] = {
	&"swing": preload("res://assets/sounds/castle/sweep.ogg"),
	&"jump": preload("res://assets/sounds/castle/jump.wav"),
	&"roll": preload("res://assets/sounds/castle/roll.wav"),
	&"throw": preload("res://assets/sounds/castle/throw.wav"),
	&"capture": preload("res://assets/sounds/castle/capture.wav"),
	&"click": preload("res://assets/sounds/castle/click.wav"),
	&"confirm": preload("res://assets/sounds/castle/confirm.wav"),
	&"fuel": preload("res://assets/sounds/castle/fuel.wav"),
	&"door": preload("res://assets/sounds/castle/door.wav"),
	&"shrine": preload("res://assets/sounds/castle/shrine.wav"),
	&"portal": preload("res://assets/sounds/castle/portal.wav"),
	&"round_start": preload("res://assets/sounds/castle/round_start.wav"),
	&"round_end": preload("res://assets/sounds/castle/round_end.wav"),
}
const WOOD_STEPS: Array[AudioStream] = [
	preload("res://assets/sounds/castle/step_wood_0.wav"),
	preload("res://assets/sounds/castle/step_wood_1.wav"),
	preload("res://assets/sounds/castle/step_wood_2.wav"),
]
const ARMOR_STEPS: Array[AudioStream] = [
	preload("res://assets/sounds/castle/step_armor_0.wav"),
	preload("res://assets/sounds/castle/step_armor_1.wav"),
	preload("res://assets/sounds/castle/step_armor_2.wav"),
]
const ACTION_SOUNDS: Dictionary[StringName, StringName] = {
	&"Attack": &"swing", &"Jump": &"jump", &"Roll": &"roll", &"Throw": &"throw",
}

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
var _shutting_down := false
var _hunter_waiting: bool:
	get:
		return GameState.game_state == GameState.State.HIDING and is_instance_valid(listener) and listener.is_hunter

func _ready() -> void:
	get_tree().auto_accept_quit = false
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
	_breath = _layer(preload("res://assets/sounds/castle/breath.ogg"))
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
	var in_castle := GameState.game_state != GameState.State.IDLE
	var hunting := GameState.game_state == GameState.State.STARTED
	var in_round := hunting or GameState.game_state == GameState.State.HIDING
	var playing: bool = in_round and is_instance_valid(listener) and not listener.is_dead \
		and not GameState.portal_cinematic_active and GameState.can_player_act(listener.peer_id)
	var danger := _exposure() if playing and hunting else 0.0
	var revealing := GameState.portal_cinematic_active
	_danger = move_toward(_danger, danger, delta * (3.0 if danger > _danger or revealing else 0.75))
	var menu_gain := 0.0 if in_round else (0.12 if in_castle else 0.2)
	music.volume_linear = move_toward(music.volume_linear, menu_gain, delta * 0.23)
	ambience.volume_db = move_toward(ambience.volume_db, -17.0 if in_castle else -24.0, delta * 6.0)
	var bed := 0.076 if playing and listener.is_crouching else 0.14
	if revealing:
		bed = 0.026
	var fade_step := delta * (0.4 if revealing else 0.23)
	_nocturne.fade(lerpf(bed, 0.061, _danger) if in_round else 0.0, fade_step)
	_pursuit.fade(0.20 * _danger, fade_step)
	var audible := _nocturne.playing or _pursuit.playing
	if _round_music.playing != audible:
		_round_music.playing = audible
	pulse = move_toward(pulse, 0.0, delta * 2.9)
	if not playing:
		return
	_update_room(delta)
	_update_breath_and_pulse(delta, danger)
	var seconds := ceili(GameState.remaining_seconds)
	if hunting and seconds > 0 and seconds < _last_tick:
		_tick.pitch_scale = 1.0 if seconds % 2 == 0 else 0.78
		_tick.volume_db = -11.0 - seconds * 0.75
		_tick.play()
		_last_tick = seconds

func _update_breath_and_pulse(delta: float, danger: float) -> void:
	_next_beat -= delta
	if danger > 0.0 and _next_beat <= 0.0 and not listener.is_hunter:
		_next_beat = lerpf(0.88, 0.46, danger)
		_heart.volume_db = lerpf(-21.0, -9.0, danger)
		_heart.play()
		pulse = danger
	_next_breath -= delta
	var fatigue: float = 1.0 - listener.stamina / listener.max_stamina
	if fatigue > 0.42 and _next_breath <= 0.0 and not listener.is_crouching:
		_next_breath = lerpf(3.2, 1.58, fatigue)
		_breath.pitch_scale = lerpf(0.87, 1.12, fatigue) + _variation.randf_range(-0.04, 0.04)
		_breath.volume_db = lerpf(-29.0, -20.0, fatigue)
		_breath.play()

func _exposure() -> float:
	if listener.is_hunter:
		return listener.movement_state_blend * 0.55
	for hunter: CharacterBody3D in get_tree().get_nodes_in_group("players"):
		if hunter.peer_id == GameState.hunter_peer_id and hunter.can_see_hider(listener):
			var distance := hunter.global_position.distance_to(listener.global_position)
			return 1.0 - 0.8 * smoothstep(1.6, HunterSight.RANGE, distance)
	return 0.0

func _update_room(delta: float) -> void:
	var current_room := CastleDressing.get_room_name(listener.global_position)
	if current_room != _room_name:
		_room_name = current_room
		_room_delay = 0.65
	if _room_delay <= 0.0:
		return
	_room_delay -= delta
	if _room_delay > 0.0 or _room.playing or _danger > 0.15:
		return
	match _room_name:
		"The Midnight Library", "The Scriptorium", "The Lost Archives":
			_room.stream = preload("res://assets/sounds/castle/pages.ogg")
		"The Apothecary", "The Alchemist's Still", "The Wine Cellar", "The Mirror Parlor":
			_room.stream = preload("res://assets/sounds/castle/glass.ogg")
		"The Armory", "The Banquet Hall", "The Old Kitchen":
			_room.stream = preload("res://assets/sounds/castle/embers.ogg")
		"The Royal Crypt", "The Candle Chapel", "The Ossuary", "The Portrait Gallery":
			_room.stream = preload("res://assets/sounds/castle/choir.ogg")
		_:
			_room.stream = preload("res://assets/sounds/castle/clock.ogg")
	_room.volume_db = -19.0
	_room.play()

func _configure_spatial(voice: AudioStreamPlayer3D) -> void:
	voice.unit_size = 4.0
	voice.max_distance = 22.0
	voice.volume_db = -8.0
	voice.max_db = 0.0

func play_at(cue: StringName, location: Vector3) -> void:
	if _shutting_down or _hunter_waiting:
		return
	for voice in spatial_voices:
		if not voice.playing:
			voice.global_position = location
			voice.stream = SOUNDS[cue]
			voice.play()
			return

func play_ui(cue: StringName) -> void:
	if _shutting_down:
		return
	for voice in interface_voices:
		if not voice.playing:
			voice.stream = SOUNDS[cue]
			voice.play()
			return

func can_perceive_motion(player: CharacterBody3D) -> bool:
	return not _hunter_waiting and player.model.is_visible_in_tree() \
		and not player.is_dead and not player.is_crouching and not player.is_concealed

func play_step(voice: AudioStreamPlayer3D, armored: bool) -> void:
	var player := voice.owner as CharacterBody3D
	if _shutting_down or not can_perceive_motion(player):
		return
	var sprint: float = player.anim_tree.get("parameters/IW/MovementState/blend_amount")
	voice.unit_size = 3.0 if armored else 2.0
	voice.max_distance = lerpf(10.0, 17.0, sprint)
	voice.max_db = lerpf(-11.0, -7.0, sprint)
	voice.volume_db = voice.max_db
	var steps := ARMOR_STEPS if armored else WOOD_STEPS
	var previous := steps.find(voice.stream)
	voice.stream = steps[(previous + _variation.randi_range(1, steps.size() - 1)) % steps.size()]
	voice.pitch_scale = _variation.randf_range(0.92, 1.02) + sprint * 0.08
	voice.play()

func play_action(voice: AudioStreamPlayer3D, action: StringName) -> void:
	if _shutting_down or not ACTION_SOUNDS.has(action) or not can_perceive_motion(voice.owner):
		return
	_configure_spatial(voice)
	voice.max_db = -6.0
	voice.stream = SOUNDS[ACTION_SOUNDS[action]]
	voice.play()

func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button := node as BaseButton
		button.mouse_entered.connect(func():
			if not button.disabled:
				play_ui(&"click"))
		button.pressed.connect(play_ui.bind(&"confirm"))

func _on_state_changed(state: GameState.State) -> void:
	if state == GameState.State.HIDING or state == GameState.State.IDLE:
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
	if state == GameState.State.HIDING or state == GameState.State.STARTED:
		play_ui(&"round_start")
	elif state == GameState.State.RESULTS:
		play_ui(&"round_end")

func shutdown() -> void:
	_shutting_down = true
	set_physics_process(false)
	for node in get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		(node as AudioStreamPlayer).stop()
	for node in get_tree().root.find_children("*", "AudioStreamPlayer3D", true, false):
		(node as AudioStreamPlayer3D).stop()
	var mix_period := AudioServer.get_time_since_last_mix() + AudioServer.get_time_to_next_mix()
	OS.delay_usec(ceili(mix_period * 2000000.0))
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
