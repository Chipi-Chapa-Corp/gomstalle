extends SceneTree

const Night := preload("night.gd")
const Map := preload("clearing.gd")
const Shelter := preload("shelter/shelter.gd")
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
	var fill: DirectionalLight3D = game.grove.player_fill
	_expect(fill.visible and fill.light_cull_mask == (game.grove.villagers[0].visage.layers & ~Shelter.CASTER_LAYER), "Shoulder light must be confined to the player")
	_expect((fill.light_cull_mask & game.grove.villagers[1].visage.layers) == 0, "Shoulder light reveals other gnomes")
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
	_expect(not fill.visible, "Shoulder light left on in first person")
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
	_expect(fill.visible, "Shoulder light missing after zooming out")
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
	_expect(not fill.visible, "Shoulder light left on for troll")
	_backed_against_scenery()
	for failure in failures:
		push_error(failure)
	print("Camera failures ", failures.size(), ", vertical stride ", top - bottom)
	await root.get_node("CastleAudio").shutdown()
	quit(int(not failures.is_empty()))

func _backed_against_scenery() -> void:
	game._start(0, HATS)
	var night: Night = game.night
	var hero := night.actors[0]
	var boom = game.grove.boom
	var lens: Camera3D = game.grove.lens
	var shortened := 0
	var clipped := 0
	var jumps := 0
	var longest := 0.0
	var beyond := -INF
	var sites: Array[Vector2] = [Map.ROOTS[0], Map.LOGS[0], Map.CAPS[0], Map.PLAZA, Map.BURROW, Map.MILL]
	var stands: Array[PackedVector2Array] = []
	for site in sites:
		for side in 8:
			var start := site + Vector2.from_angle(side * TAU / 8) * 4.0
			for step in 80:
				start = night.paths.slide(start, start.direction_to(site) * 0.05, false, true)
			stands.append(PackedVector2Array([start, site]))
	var cliffs := stands.size()
	for heading: float in [0.1, 1.45, 4.6]:
		var outward := Vector2.from_angle(heading)
		var spot := outward * 10.0
		while Map.rim(spot) < -0.3:
			spot += outward * 0.02
		stands.append(PackedVector2Array([spot, spot + outward * 3.0]))
	for index in stands.size():
		hero.pos = stands[index][0]
		var site := stands[index][1]
		var head := Map.point(hero.pos, 0.62)
		if boom.touches(head, 0.19) or boom.buried(head):
			continue
		for zoom: float in [1.0, 2.4]:
			game.zoom = zoom
			game.yaw = atan2(site.x - hero.pos.x, site.y - hero.pos.y) - 0.6
			game.grove.begin(night, HATS, 0)
			game._present(0.0)
			var eye := lens.position
			for tick in 45:
				game.yaw += 1.6 * STEP
				game._present(STEP)
				if boom.touches(lens.position, 0.06) or boom.buried(lens.position):
					clipped += 1
					push_warning("Camera in scenery at %s, stand %s" % [lens.position, stands[index]])
				var moved := eye.distance_to(lens.position)
				jumps += int(moved > 0.4)
				longest = maxf(longest, moved)
				eye = lens.position
				if index >= cliffs:
					beyond = maxf(beyond, Map.rim(Vector2(eye.x, eye.z)))
			shortened += int(boom.length < zoom * 1.5)
	_expect(clipped <= 1, "Camera entered scenery in %d frames" % clipped)
	_expect(shortened > 10, "Scenery never shortened the arm, nothing was tested")
	_expect(beyond < 1.4, "Camera went %.2f m past the rim, through the cliff" % beyond)
	_expect(jumps <= 40 and longest < 2.5, "Camera popped %d times, up to %.2f m" % [jumps, longest])
	print("Scenery sweeps shortened ", shortened, ", past the rim ", beyond, ", clipped frames ", clipped, ", jumps ", jumps, ", longest ", longest)

func _mouse(button: MouseButton, pressed := true) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	game._unhandled_input(event)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
