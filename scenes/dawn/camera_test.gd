extends SceneTree

const Night := preload("night.gd")
const STEP := 1.0 / 60.0
const HATS: Array[int] = [0, 1, 2, 3, 4, 0]
var game: Node
var failures := PackedStringArray()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	game = load("res://scenes/dawn/scene.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game._start(0, HATS)
	var lens: Camera3D = game.grove.lens
	_expect(lens.get_cull_mask_value(18), "Gnome missing in shoulder view")
	for step in 5:
		_mouse(MOUSE_BUTTON_WHEEL_UP)
	var transition := false
	for tick in 60:
		game._present(STEP)
		var kit: MeshInstance3D = game.grove.snare.kits[0]
		if game.grove._fading:
			transition = true
			var fade: Vector4 = kit.get_instance_shader_parameter(&"zoom_fade")
			_expect(fade.w > 0.0, "Equipment left floating during zoom")
	_expect(transition and game.zoom == 0.0 and not lens.get_cull_mask_value(18), "Wheel did not reach eye level")
	var hero: Night.Actor = game.night.actors[0]
	var rest := lens.transform
	game._present(STEP)
	_expect(rest.is_equal_approx(lens.transform), "Unexpected shake at rest")
	hero.action = &"run"
	hero.velocity = Vector2.UP * Night.RUN_SPEED
	var top := -INF
	var bottom := INF
	for tick in 60:
		game._present(STEP)
		top = maxf(top, lens.position.y)
		bottom = minf(bottom, lens.position.y)
	_expect(top - bottom > 0.02 and top - bottom < 0.04, "Unnatural running stride")
	_mouse(MOUSE_BUTTON_WHEEL_DOWN)
	game._present(0.0)
	_expect(lens.get_cull_mask_value(18), "Gnome missing after zooming out")
	for step in 16:
		_mouse(MOUSE_BUTTON_WHEEL_DOWN)
	var far: float = game.zoom
	_expect(is_equal_approx(far, 2.4), "Wheel distance limit")
	var toggle := InputEventKey.new()
	toggle.physical_keycode = KEY_V
	toggle.pressed = true
	game._unhandled_input(toggle)
	_expect(game.zoom == 0.0, "V did not enter first person")
	game._unhandled_input(toggle)
	_expect(game.zoom == far, "V lost previous zoom")
	Input.action_press("move_forward")
	_mouse(MOUSE_BUTTON_RIGHT)
	var turn := InputEventMouseMotion.new()
	turn.screen_relative = Vector2(400, 0)
	game._unhandled_input(turn)
	game._present(0.0)
	game._input_frame()
	_expect(game.yaw == 0 and absf(game._orbit) > 0.9 and hero.move.normalized().is_equal_approx(Vector2.UP), "Orbit changed running direction")
	_mouse(MOUSE_BUTTON_RIGHT, false)
	Input.action_release("move_forward")
	game._start(Night.TROLL, HATS)
	_mouse(MOUSE_BUTTON_WHEEL_UP)
	game._unhandled_input(toggle)
	game._present(0.0)
	_expect(game.zoom == far and absf(lens.position.y - 3.14) < 0.05, "Gnome zoom changed troll camera")
	for failure in failures:
		push_error(failure)
	print("Camera failures ", failures.size(), ", vertical stride ", top - bottom)
	await root.get_node("CastleAudio").shutdown()
	quit(int(not failures.is_empty()))

func _mouse(button: MouseButton, pressed := true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	game._unhandled_input(event)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
