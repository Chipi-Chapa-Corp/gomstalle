extends SceneTree

const Night := preload("res://scenes/dawn/night.gd")
const SETTLE := 24

var _output := "user://shots"
var _slot := 0
var _seconds := 0.0
var _fill := -1.0
var _gate := 0.0
var _victory := 0.0
var _menu := ""
var _troll := PackedFloat64Array()
var _cameras: Array[PackedFloat32Array] = []

func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=")
		match pair[0]:
			"output":
				_output = pair[1]
			"slot":
				_slot = int(pair[1])
			"after":
				_seconds = float(pair[1])
			"troll":
				_troll = pair[1].split_floats(",")
			"fill":
				_fill = float(pair[1])
			"victory":
				_victory = float(pair[1])
			"quality":
				root.get_node("Settings").quality = int(pair[1])
				root.get_node("Settings").apply()
			"gate":
				_gate = float(pair[1])
			"menu":
				_menu = pair[1]
			"camera":
				_cameras.append(PackedFloat32Array(Array(pair[1].split(",")).map(func(part: String) -> float: return float(part))))
	_run.call_deferred()

func _run() -> void:
	var began := Time.get_ticks_msec()
	var game: Node = load("res://scenes/dawn/scene.tscn").instantiate()
	root.add_child(game)
	await process_frame
	print("ready ", Time.get_ticks_msec() - began, " ms")
	seed(7)
	if _menu:
		for page in _menu.split(","):
			match page:
				"home":
					game.front.show_home()
				"troll":
					game.front.show_home()
					game.front.select(true, 0)
				"settings":
					game.front._settings(game.front.show_home)
				"controls":
					game.front._controls(false)
				"results":
					var night := Night.new(1)
					night.outcome = 1
					night.rescued = 3
					night.harvest.delivered = Night.Harvest.NEED
					for slot in 4:
						night.actors[slot].home = true
					game.front.show_results(night, false)
			await _settle()
			_save(page)
		quit()
		return
	game._start(_slot, [0, 1, 2, 3, 4, 0] as Array[int])
	for frame in int(_seconds * Engine.physics_ticks_per_second):
		await physics_frame
	if _fill >= 0.0:
		game.night.harvest.delivered = roundi(_fill * Night.Harvest.NEED)
		game.grove._shine(_fill)
		game.night.gates.fill(_gate)
	if _troll:
		var giant: Night.Actor = game.night.actors[Night.TROLL]
		giant.bot = false
		giant.pos = Vector2(_troll[0], _troll[1])
		giant.face = Vector2.from_angle(_troll[2])
		game.night.control(Night.TROLL, Vector2.ZERO, giant.face, 0)
	if _victory:
		for slot in Night.TROLL:
			game.night.actors[slot].home = true
		game.night.seconds = 0.01
		for frame in int(_victory * Engine.physics_ticks_per_second):
			await physics_frame
	else:
		await _settle()
	_save("play")
	print("play ", await _measure())
	game.set_process(false)
	game.set_physics_process(false)
	game.hud.hide()
	game.grove.player_fill.hide()
	game.grove.sleeves.hide()
	game.grove.hands.hide()
	for index in _cameras.size():
		var view := _cameras[index]
		game.grove.compose(Vector3(view[0], view[1], view[2]), Vector3(view[3], view[4], view[5]), view[6])
		await _settle()
		_save("camera_%d" % index)
		print("camera_%d " % index, await _measure())
	quit()

func _settle() -> void:
	for frame in SETTLE:
		await process_frame

func _measure() -> String:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var gpu := 0.0
	var began := Time.get_ticks_usec()
	for frame in 40:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
	return "frame %.1f ms, gpu %.1f ms, draws %d, primitives %d" % [(Time.get_ticks_usec() - began) / 40000.0, gpu / 40.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)]

func _save(label: String) -> void:
	DirAccess.make_dir_recursive_absolute(_output)
	root.get_texture().get_image().save_png(_output.path_join(label + ".png"))
