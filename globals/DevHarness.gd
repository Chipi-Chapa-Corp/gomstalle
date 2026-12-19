extends Node

const CAPTURE_FPS := 12.0
const LABEL_FONT_SIZE := 18
const MARKET_STONE := 1
const CHARGE_TARGET := 0.1

var _capture_enabled := false
var _e2e_enabled := false
var _label := ""
var _capture_dir := ""
var _result_path := ""
var _ready_path := ""
var _ready_written := false
var _joined_path := ""
var _lobby_frames := 0
var _frame_index := 0
var _capture_fps := CAPTURE_FPS
var _capture_accumulator := 0.0
var _scenario_started := false
var _scenario_done := false
var _stop_path := ""
var _charge_started := false
var _observed_hold := false
var _charge_released := false
var _last_progress := 0.0
var _steady_seconds := 0.0

func _ready() -> void:
	var args := OS.get_cmdline_args()
	_capture_enabled = args.has("--capture")
	_e2e_enabled = args.has("--dev") and args.has("--e2e")
	if not _capture_enabled and not _e2e_enabled:
		return

	var label_index := args.find("--label")
	if label_index != -1 and label_index + 1 < args.size():
		_label = args[label_index + 1]
	_capture_dir = OS.get_environment("GOMSTALLE_CAPTURE_DIR")
	_result_path = OS.get_environment("GOMSTALLE_E2E_RESULT")
	_ready_path = OS.get_environment("GOMSTALLE_E2E_READY")
	_stop_path = OS.get_environment("GOMSTALLE_E2E_STOP")
	_joined_path = OS.get_environment("GOMSTALLE_E2E_JOINED")
	if _e2e_enabled:
		GameState.state_changed.connect(_trace_state)
		multiplayer.server_disconnected.connect(_report_disconnect)

	if _capture_enabled and not _capture_dir.is_empty():
		var rate := OS.get_environment("GOMSTALLE_E2E_FPS")
		if _e2e_enabled and rate.is_valid_float() and float(rate) > 0.0:
			_capture_fps = float(rate)
		DirAccess.make_dir_recursive_absolute(_capture_dir)
		_add_label_overlay()

func _process(delta: float) -> void:
	if not _capture_enabled and not _e2e_enabled:
		return
	if _e2e_enabled and not _stop_path.is_empty() and FileAccess.file_exists(_stop_path):
		get_tree().quit()
		return
	if _e2e_enabled and not _scenario_done:
		_exercise_market_stone(delta)
	if _e2e_enabled and GameState.game_state != GameState.State.STARTED:
		return
	if _capture_enabled and not _capture_dir.is_empty():
		_capture_accumulator += delta
		if _capture_accumulator >= 1.0 / _capture_fps:
			_capture_accumulator = 0.0
			_capture_frame()

func _trace_state(state: int) -> void:
	print(_label, " entered ", GameState.State.keys()[state], " at ", Time.get_ticks_msec(), " ms")

func _report_disconnect() -> void:
	if _scenario_done and not _stop_path.is_empty() and FileAccess.file_exists(_stop_path):
		return
	push_error("%s lost its host before test completion" % _label)

func _mark_ready(state: String) -> void:
	if _ready_written or _ready_path.is_empty():
		return
	var ready_file := FileAccess.open(_ready_path, FileAccess.WRITE)
	if ready_file != null:
		ready_file.store_string(state)
		ready_file.close()
		_ready_written = true

func _capture_frame() -> void:
	var image := get_viewport().get_texture().get_image()
	if image == null:
		return
	image.save_png(_capture_dir.path_join("frame_%06d.png" % _frame_index))
	_frame_index += 1

func _add_label_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 128
	var panel := ColorRect.new()
	panel.color = Color(0, 0, 0, 0.55)
	panel.position = Vector2(16, get_viewport().get_visible_rect().size.y - 52)
	panel.size = Vector2(96, 36)
	var label := Label.new()
	label.text = _label
	label.position = panel.position + Vector2(10, 5)
	label.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	layer.add_child(panel)
	layer.add_child(label)
	add_child(layer)

func _exercise_market_stone(delta: float) -> void:
	var world := get_tree().current_scene
	if world == null or world.scene_file_path != GameState.world_scene:
		return
	var players := world.get("player_container") as Node
	if players == null:
		return
	var hosting := NetworkManager.is_host()
	if GameState.game_state == GameState.State.LOBBY:
		_lobby_frames += 1
		if _lobby_frames < 3:
			return
		if hosting:
			_mark_ready("hosting")
	if players.get_child_count() != 2:
		return
	if not _scenario_started and not _joined_path.is_empty():
		if not hosting:
			if not FileAccess.file_exists(_joined_path):
				var joined := FileAccess.open(_joined_path, FileAccess.WRITE)
				if joined != null:
					joined.store_string("in lobby")
					joined.close()
			_scenario_started = true
		elif not FileAccess.file_exists(_joined_path):
			return
	if hosting and not _scenario_started:
		_scenario_started = true
		GameState.local_role_preference = "knight"
		GameState.desired_hunter_count = 1
		GameState.fill_with_bots = false
		world.call("_on_start_pressed")
		return
	if GameState.game_state != GameState.State.STARTED or GameState.match_phase != GameState.MatchPhase.RITUAL:
		return
	var local_actor: Node3D
	var guest: Node3D
	for actor in players.get_children():
		if actor.is_bot or actor.is_hunter != (actor.peer_id == MultiplayerPeer.TARGET_PEER_SERVER):
			return
		if not actor.is_hunter:
			guest = actor
		if actor.peer_id == multiplayer.get_unique_id():
			local_actor = actor
	if local_actor == null or guest == null or local_actor.is_hunter != hosting:
		return
	if not _charge_started:
		_charge_started = true
		var stone: Vector3 = BazaarLayout.SUNSTONES[MARKET_STONE]["pos"]
		var offset := Vector3(3.0, 0.1, 4.5) if hosting else Vector3(0.0, 0.1, 1.8)
		local_actor.camera_yaw = atan2(offset.x, offset.z)
		local_actor.teleport_to(stone + offset)
		print("Sunstone setup: ", _label, " at ", local_actor.global_position)
		if not hosting:
			_mark_ready("charging")
			_hold_interaction(true)
		return

	var progress := GameState.sunstone_progress[MARKET_STONE]
	if guest.is_interacting and progress > 0.0:
		_observed_hold = true
	if not _observed_hold or progress < CHARGE_TARGET:
		return
	if not hosting and not _charge_released:
		print("Guest released Sunstone at ", progress)
		_charge_released = true
		_hold_interaction(false)
	if guest.is_interacting or not is_equal_approx(progress, _last_progress):
		_last_progress = progress
		_steady_seconds = 0.0
		return
	_steady_seconds += delta
	if _steady_seconds < 0.75 or progress >= 1.0:
		return
	_scenario_done = true
	if _result_path.is_empty():
		return
	var summary := {
		"label": _label,
		"player_count": players.get_child_count(),
		"observed_hold": _observed_hold,
		"observed_release": not guest.is_interacting,
		"round": GameState.match_id,
		"game_started": true,
		"role": "knight" if local_actor.is_hunter else "gnome",
		"stone": MARKET_STONE,
		"progress": progress,
	}
	var file := FileAccess.open(_result_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(summary))
		file.close()

func _hold_interaction(pressed: bool) -> void:
	var interaction := InputEventKey.new()
	interaction.physical_keycode = KEY_E
	interaction.keycode = KEY_E
	interaction.pressed = pressed
	Input.parse_input_event(interaction)
