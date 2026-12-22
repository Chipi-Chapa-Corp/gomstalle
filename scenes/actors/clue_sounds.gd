extends Node3D

const LEATHER := preload("res://assets/sounds/bazaar/leather.wav")
const SABATONS := preload("res://assets/sounds/bazaar/sabatons.wav")
const STAVES := preload("res://assets/sounds/bazaar/staves.wav")
const CORD := preload("res://assets/sounds/bazaar/cord.wav")
const MOTHS := preload("res://assets/sounds/bazaar/moths.wav")
const WHISTLE := preload("res://assets/sounds/bazaar/whistle.wav")
const FRACTURE := preload("res://assets/sounds/bazaar/fracture.wav")
const SUNSTONE := preload("res://assets/sounds/bazaar/sunstone.wav")
const BURROW := preload("res://assets/sounds/bazaar/burrow.wav")
const ESCAPE := preload("res://assets/sounds/bazaar/escape.wav")
const DRUM := preload("res://assets/sounds/bazaar/drum.wav")
const TRINKET := preload("res://assets/sounds/bazaar/trinket.wav")
const BREW := preload("res://assets/sounds/bazaar/brew.wav")
const MOUSE := preload("res://assets/sounds/bazaar/mouse.wav")
const GLAZE := preload("res://assets/sounds/bazaar/glaze.wav")
const SNEEZE_SOUNDS := [
	preload("res://assets/sounds/bazaar/sneeze_0.wav"),
	preload("res://assets/sounds/bazaar/sneeze_1.wav"),
]
const SHATTER_SOUNDS := [
	preload("res://assets/sounds/bazaar/shatter_0.wav"),
	preload("res://assets/sounds/bazaar/shatter_1.wav"),
	preload("res://assets/sounds/bazaar/shatter_2.wav"),
]
const GATE := preload("res://assets/sounds/bazaar/gate.wav")
const HOME := preload("res://assets/sounds/bazaar/home.wav")
const IGNITE := preload("res://assets/sounds/bazaar/ignite.wav")
const DAWN := preload("res://assets/sounds/bazaar/dawn.wav")
const DEFEAT := preload("res://assets/sounds/bazaar/defeat.wav")
const CATCH := preload("res://assets/sounds/bazaar/catch.wav")
const KNOT := preload("res://assets/sounds/bazaar/knot.wav")
const MUSIC_LAYERS := {
	&"village": preload("res://assets/sounds/bazaar/village.ogg"),
	&"understory": preload("res://assets/sounds/bazaar/understory.ogg"),
	&"canopy": preload("res://assets/sounds/bazaar/canopy.ogg"),
	&"pursuit": preload("res://assets/sounds/bazaar/pursuit.ogg"),
}
const VOICE_LIMIT := 12
const KNIGHT_STRIDE := 2.05
const OBJECTIVE_RANGE := 105.0
const ATTACK_WINDOW := 0.05
const PERCUSSION := [LEATHER, SABATONS, DRUM]
const ESCAPE_DUCK_DB := 9.0

var _voices: Array[AudioStreamPlayer3D] = []
var _stinger: AudioStreamPlayer
var _music: Dictionary[StringName, AudioStreamPlayer] = {}
var _music_weights: Dictionary[StringName, float] = {}
var _positions: Dictionary[int, Vector3] = {}
var _strides: Dictionary[int, float] = {}
var _variation := RandomNumberGenerator.new()
var _burrow_delay := 0.0
var _last_second := 0


func _ready() -> void:
	for voice_index in VOICE_LIMIT:
		var voice := AudioStreamPlayer3D.new()
		voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		voice.panning_strength = 1.15
		add_child(voice)
		_voices.append(voice)
	_stinger = AudioStreamPlayer.new()
	add_child(_stinger)
	if DisplayServer.get_name() != "headless":
		for layer: StringName in MUSIC_LAYERS:
			var player := AudioStreamPlayer.new()
			player.name = "Music_%s" % layer
			var stream := MUSIC_LAYERS[layer] as AudioStreamOggVorbis
			if stream != null:
				stream.loop = true
			player.stream = MUSIC_LAYERS[layer]
			player.volume_db = -80.0
			add_child(player)
			player.play()
			_music[layer] = player
			_music_weights[layer] = 0.0
	GameState.match_phase_changed.connect(_on_phase_changed)


func reset(keep_escape: bool = false) -> void:
	for voice in _voices:
		if not keep_escape or voice.stream != ESCAPE:
			voice.stop()
	if _stinger != null and not keep_escape:
		_stinger.stop()
	_positions.clear()
	_strides.clear()
	_burrow_delay = 0.0
	_last_second = 0


func play_step(origin: Vector3, sprint: bool) -> void:
	var pitch := _variation.randf_range(0.94, 1.05)
	_play(LEATHER, origin, 16.0 if sprint else 11.0, -9.0 if sprint else -12.0, pitch * (1.1 if sprint else 1.0))


func play_knight_step(origin: Vector3, local: bool = false) -> void:
	_play(SABATONS, origin, 17.0, -16.0 if local else -10.0, _variation.randf_range(0.93, 1.04))


func play_escape() -> void:
	for voice in _voices:
		if voice.playing and voice.stream == ESCAPE:
			return
	for voice in _voices:
		if voice.playing and voice.stream in PERCUSSION:
			voice.volume_db -= ESCAPE_DUCK_DB
	_play(ESCAPE, BazaarLayout.BURROW_POS, OBJECTIVE_RANGE, -6.0)


func play_glaze(origin: Vector3) -> void:
	_play(GLAZE, origin, 22.0, -7.0, _variation.randf_range(0.95, 1.06))


func play_sneeze(origin: Vector3) -> void:
	var clip: AudioStream = SNEEZE_SOUNDS[_variation.randi() % SNEEZE_SOUNDS.size()]
	_play(clip, origin, 34.0, -5.0, _variation.randf_range(0.96, 1.05))


func play_shatter(origin: Vector3) -> void:
	var clip: AudioStream = SHATTER_SOUNDS[_variation.randi() % SHATTER_SOUNDS.size()]
	_play(clip, origin, 38.0, -4.5, _variation.randf_range(0.94, 1.06))


func play_catch(origin: Vector3) -> void:
	_play(CATCH, origin, 32.0, -5.0, _variation.randf_range(0.95, 1.05))


func play_knot(origin: Vector3) -> void:
	_play(KNOT, origin, 34.0, -5.5)


func play_match_end(gnomes_won: bool) -> void:
	if _stinger == null:
		return
	_stinger.stream = DAWN if gnomes_won else DEFEAT
	_stinger.volume_db = -7.0
	_stinger.play()


func play_ping(origin: Vector3, label: String) -> void:
	match label:
		"ХИ-ХИ!":
			_play(MOTHS, origin, 29.0, -6.0)
		"АПЧХИ!":
			play_sneeze(origin)
		"СТАТУЯ РАЗБИТА!":
			play_shatter(origin)
		"ПОЙМАН!":
			play_catch(origin)
		"СВИСТОК-ОБМАНКА!":
			_play(WHISTLE, origin, 40.0, -6.0)
		"ШАГИ!":
			play_step(origin, true)
		"ДЗЫНЬ!":
			_play(FRACTURE, origin, 43.0, -4.5)
		"КАМЕНЬ ЗАЖЖЁН!":
			_play(SUNSTONE, origin, OBJECTIVE_RANGE, -5.0)
		"УДАР ПО КАМНЮ!", "ИСКРЫ КАМНЯ!":
			_play(FRACTURE, origin, 32.0, -7.0, 0.66)
		"ЛИАНА!", "ТЕНТ!":
			_play(CORD, origin, 24.0, -6.0, 1.1 if label == "ЛИАНА!" else 0.72)
		"БОЧКИ!", "СЛОМ!", "ЛИФТ!":
			_play(STAVES, origin, 29.0, -5.5, 0.75 if label == "БОЧКИ!" else 1.0)
		"ЗАГОН ОТКРЫТ!", "ВЗЛОМ ЗАГОНА!":
			_play(STAVES, origin, 51.0, -6.0, 0.87)
			_play(TRINKET, origin, 51.0, -7.0, 0.69 if label == "ЗАГОН ОТКРЫТ!" else 0.49)
		"ОТМЫЧКА!":
			play_knot(origin)
		"РЁВ СКАЛЫ!":
			_play(DRUM, origin, 32.0, -4.0, 0.63)
		_:
			if label.begins_with("Мышиный Король"):
				_play(MOUSE, origin, 22.0, -7.0)
			elif label.begins_with("Лесная Ведьма"):
				_play(BREW, origin, 24.0, -7.0)
			elif label.contains("Короля Магов"):
				_play(SUNSTONE, origin, 64.0, -9.0, 0.67)
			elif label.begins_with("РЕЛИКВИЯ") or label == "РАНЕНИЕ!" or label.begins_with("Гоблин"):
				_play(TRINKET, origin, 28.0, -8.0, 0.78 if label == "РАНЕНИЕ!" else 1.0)


func _on_phase_changed(phase: GameState.MatchPhase) -> void:
	if phase == GameState.MatchPhase.ENDGAME:
		_burrow_delay = 0.48
		_last_second = ceili(GameState.ENDGAME_DURATION)
	elif phase == GameState.MatchPhase.FINISHED:
		reset(true)


func _physics_process(delta: float) -> void:
	_step_music(delta)
	if GameState.match_phase != GameState.MatchPhase.RITUAL and GameState.match_phase != GameState.MatchPhase.ENDGAME:
		return
	if _burrow_delay > 0.0:
		_burrow_delay -= delta
		if _burrow_delay <= 0.0:
			_play(GATE, BazaarLayout.BURROW_POS, OBJECTIVE_RANGE, -6.5)
	if GameState.match_phase == GameState.MatchPhase.ENDGAME:
		var second := ceili(GameState.phase_timer)
		if second < _last_second:
			_last_second = second
			if second == 10 or (second <= 5 and second > 0):
				_play(DRUM, BazaarLayout.BURROW_POS, OBJECTIVE_RANGE, -9.0, 1.18 if second <= 3 else 1.0)

	for actor in get_tree().get_nodes_in_group(&"players"):
		if not actor.is_hunter:
			continue
		var actor_id := actor.get_instance_id()
		var current: Vector3 = actor.global_position
		var previous: Vector3 = _positions.get(actor_id, current)
		_positions[actor_id] = current
		var travel := Vector2(current.x - previous.x, current.z - previous.z).length()
		if travel > 1.0 or (actor.is_multiplayer_authority() and not actor.is_on_floor()):
			_strides[actor_id] = 0.0
			continue
		var stride := float(_strides.get(actor_id, 0.0)) + travel
		if stride >= KNIGHT_STRIDE:
			stride -= KNIGHT_STRIDE
			if actor.is_multiplayer_authority() or _grounded(current):
				play_knight_step(current, actor.camera.current)
		_strides[actor_id] = stride


func _step_music(delta: float) -> void:
	if _music.is_empty():
		return
	var playing := not GameState.is_paused and GameState.match_phase != GameState.MatchPhase.FINISHED
	var in_match := GameState.game_state == GameState.State.STARTED and GameState.match_phase in [GameState.MatchPhase.RITUAL, GameState.MatchPhase.ENDGAME]
	var progress := clampf(float(GameState.lit_sunstone_count()) / float(maxi(1, GameState.SUNSTONES_REQUIRED)), 0.0, 1.0)
	var danger := 0.0
	if in_match:
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			var nearest := 999.0
			for actor in get_tree().get_nodes_in_group(&"players"):
				if actor.is_hunter and not actor.camera.current:
					nearest = minf(nearest, camera.global_position.distance_to(actor.global_position))
			danger = clampf(1.0 - (nearest - 4.0) / 14.0, 0.0, 1.0)
	var targets: Dictionary[StringName, float] = {
		&"village": 0.0 if not playing else (0.72 if not in_match else lerpf(0.62, 0.22, danger)),
		&"understory": 0.0 if not playing or not in_match else lerpf(0.45, 0.25, progress),
		&"canopy": 0.0 if not playing or not in_match else (0.75 if GameState.match_phase == GameState.MatchPhase.ENDGAME else progress * 0.6),
		&"pursuit": 0.0 if not playing or not in_match else danger * 0.85,
	}
	var rate := 1.0 - exp(-2.4 * delta)
	for layer: StringName in _music:
		var weight := lerpf(_music_weights[layer], targets[layer], rate)
		_music_weights[layer] = weight
		_music[layer].volume_db = -80.0 if weight < 0.005 else linear_to_db(weight) - 13.0


func _grounded(origin: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * 0.1, origin + Vector3.DOWN * 0.2, 1)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _play(stream: AudioStream, origin: Vector3, radius: float, level: float, pitch: float = 1.0) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or GameState.is_paused:
		return
	if stream != ESCAPE and GameState.match_phase not in [GameState.MatchPhase.RITUAL, GameState.MatchPhase.ENDGAME]:
		return
	var source := origin + Vector3.UP * 0.24
	var distance := camera.global_position.distance_to(source)
	if distance >= radius:
		return
	var blocked := false
	if radius < OBJECTIVE_RANGE:
		var ray := PhysicsRayQueryParameters3D.create(source, camera.global_position, 1)
		blocked = not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
		if blocked:
			radius *= 0.65
			level -= 9.0
			if distance >= radius:
				return

	var available: AudioStreamPlayer3D
	var shortest: AudioStreamPlayer3D
	for voice in _voices:
		if not voice.playing:
			available = voice
			continue
		if voice.stream == ESCAPE and stream in PERCUSSION:
			level -= ESCAPE_DUCK_DB
		if voice.get_playback_position() < ATTACK_WINDOW:
			if voice.stream == stream and voice.global_position.distance_squared_to(source) < 4.0:
				level -= 5.0
			elif radius < OBJECTIVE_RANGE:
				level -= 0.75
		if voice.max_distance < radius and (shortest == null or voice.max_distance < shortest.max_distance):
			shortest = voice
	var selected := available if available != null else shortest
	if selected == null:
		return
	selected.stream = stream
	selected.global_position = source
	selected.max_distance = radius
	selected.volume_db = level
	selected.pitch_scale = pitch
	selected.attenuation_filter_cutoff_hz = 1300.0 if blocked else 7300.0
	selected.play()
