extends GutTest

const PLAYER := preload("res://scenes/player/scene.tscn")

var original_state: GameState.State
var local: CharacterBody3D
var camera: CharacterCameraUtils

func before_each() -> void:
	original_state = GameState.game_state
	GameState.reset(GameState.State.LOBBY)
	local = _spawn(1)
	camera = local.camera_utils
	GameState.game_state = GameState.State.STARTED

func after_each() -> void:
	GameState.reset(original_state)

func _spawn(id: int) -> CharacterBody3D:
	var player := PLAYER.instantiate() as CharacterBody3D
	player._on_before_spawn({"peer_id": id, "position": Vector3(id * 3, 0, id)})
	add_child_autofree(player)
	player.set_physics_process(false)
	GameState.participant_peer_ids.append(id)
	return player

func _key(code: Key, pressed := true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	camera._input(event)

func test_survey_releases_when_focus_is_lost_and_respects_cinematics() -> void:
	_key(KEY_TAB)
	assert_true(camera.surveying)
	assert_gt(camera._get_camera_target_position().distance_to(local.position), camera.camera_offset.length())
	camera.set_camera_override(Vector3.ZERO, Vector3.ZERO, 54.0, 0.1)
	assert_false(camera.surveying)
	camera.clear_camera_override()
	assert_true(camera.surveying)
	camera.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_false(camera.surveying)
	_key(KEY_TAB)
	_key(KEY_TAB, false)
	assert_false(camera.surveying)

func test_escaped_viewer_follows_living_allies_and_listener_tracks_the_view() -> void:
	_spawn(2).is_hunter = true
	var ally := _spawn(3)
	var other := _spawn(4)
	_key(KEY_RIGHT)
	assert_null(camera.watching)
	GameState.escaped_peer_ids.append(1)
	camera.update(0.1)
	assert_eq(camera.watching, ally)
	_key(KEY_LEFT)
	camera.update(0.1)
	assert_eq(camera.watching, other)
	assert_almost_eq(local.audio_listener.global_position, other.global_position + Vector3.UP * 1.1, Vector3.ONE * 0.001)
	GameState.captured_peer_ids.append(4)
	camera.update(0.1)
	assert_eq(camera.watching, ally)
	GameState.escaped_peer_ids.append(3)
	camera.update(0.1)
	assert_null(camera.watching)

func test_captured_viewer_retargets_on_disconnect_and_recovers_on_revival() -> void:
	var ally := _spawn(2)
	var other := _spawn(3)
	local.set_dead(true)
	camera.update(0.1)
	assert_eq(camera.watching, ally)
	ally.free()
	camera.update(0.1)
	assert_eq(camera.watching, other)
	local.set_dead(false)
	camera.update(0.1)
	assert_null(camera.watching)

func test_portal_cut_stays_on_the_gate_and_returns_directly_to_the_watched_ally() -> void:
	var ally := _spawn(3)
	local.set_dead(true)
	camera.update(0.1)
	var gate := Vector3(46, 1.48, 42)
	camera.set_camera_override(gate, Vector3(-1, 0, -1), 30.0, 0.12)
	for step in 61:
		camera.compose_portal(float(step) / 60.0)
		camera.update(1.0 / 60.0)
		var offset: Vector3 = local.camera.global_position - gate
		assert_between(offset.length(), 9.9, 12.2)
		assert_gt(local.camera.global_basis.z.dot(offset.normalized()), 0.99)
		assert_eq(local.camera.fov, 30.0)
	camera.clear_camera_override()
	camera.snap_to_character()
	assert_eq(camera.watching, ally)
	assert_almost_eq(local.camera.global_position, ally.global_position + camera.camera_offset, Vector3.ONE * 0.001)
	assert_eq(local.camera.fov, camera.base_camera_fov)
