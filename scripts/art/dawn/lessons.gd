extends SceneTree

const Night := preload("res://scenes/dawn/night.gd")
const Map := preload("res://scenes/dawn/clearing.gd")
const TARGET := "res://scenes/dawn/guide/lessons.webp"
const FRAME := Vector2i(1016, 504)
const CORNER := 56.0

var _game: Node
var _night: Night
var _sheet := Image.create(FRAME.x, FRAME.y * 3, false, Image.FORMAT_RGBA8)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1920, 1080)
	_game = load("res://scenes/dawn/scene.tscn").instantiate()
	root.add_child(_game)
	await process_frame
	seed(7)
	_game._start(0, [0, 1, 2, 3, 4, 0] as Array[int])
	_night = _game.night
	for actor in _night.actors:
		actor.bot = false
		_night.control(_night.actors.find(actor), Vector2.ZERO, Vector2.DOWN, 0)
	await _statue()
	await _rescue()
	await _home()
	_sheet.save_webp(ProjectSettings.globalize_path(TARGET), true, 0.9)
	quit()

func _place(slot: int, at: Vector2, face: Vector2, flags := 0) -> void:
	var actor := _night.actors[slot]
	actor.pos = at
	actor.velocity = Vector2.ZERO
	_night.control(slot, Vector2.ZERO, face, flags)
	actor.face = face

func _statue() -> void:
	var row := Map.STATUES[0]
	_place(0, row + Vector2(0.62, 0.3), Vector2.DOWN, Night.DUCK)
	_place(Night.TROLL, row + Vector2(3.4, -0.3), Vector2(-0.6, 0.8))
	for slot in range(1, 5):
		_place(slot, Vector2(-20 + slot, 16), Vector2.DOWN)
	await _shoot(0, Map.point(row, 0.0) + Vector3(0.6, 0.75, 3.1), Map.point(row, 0.0) + Vector3(1.25, 1.1, 0.0), 52.0)

func _rescue() -> void:
	_place(0, Map.DEN + Vector2(0.75, -1.1), Vector2(-0.56, 0.83), Night.USE)
	_place(Night.TROLL, Vector2(12, 12), Vector2.DOWN)
	_night.den.append(1)
	_night.actors[1].caged = true
	_night.actors[1].pose(&"caged")
	_place(1, Map.DEN, Vector2(0.9, 0.4))
	await _shoot(1, Map.point(Map.DEN, 0.0) + Vector3(4.1, 1.05, 1.9), Map.point(Map.DEN, 0.0) + Vector3(0.0, 1.3, -0.35), 46.0)

func _home() -> void:
	_night.den.clear()
	_night.actors[1].caged = false
	_night.harvest.delivered = Night.Harvest.NEED
	_night.gates[1] = 0.8
	_game.grove._shine(1.0)
	var exit := Map.EXITS[1]
	_place(0, exit + Vector2(1.3, 0.2), Vector2(0.2, -1.0))
	_place(3, exit + Vector2(-0.5, 1.4), Vector2(0.0, -1.0))
	_place(4, exit + Vector2(-1.4, 2.2), Vector2(0.4, -1.0))
	await _shoot(2, Map.point(exit, 0.0) + Vector3(-0.9, 1.25, 6.3), Map.point(exit, 0.0) + Vector3(0.5, 1.85, 0.0), 46.0)

func _shoot(index: int, eye: Vector3, focus: Vector3, angle: float) -> void:
	for frame in 26:
		await physics_frame
	_game.set_process(false)
	_game.set_physics_process(false)
	_game.hud.hide()
	_game.grove.player_fill.hide()
	_game.grove.sleeves.hide()
	_game.grove.hands.hide()
	_game.grove.cutaway.reset()
	_game.grove._fade_player(0.0)
	_game.grove.compose(eye, focus, angle)
	for frame in 24:
		await process_frame
	var shot := root.get_texture().get_image()
	shot.convert(Image.FORMAT_RGBA8)
	var height := shot.get_width() * FRAME.y / FRAME.x
	shot = shot.get_region(Rect2i(0, (shot.get_height() - height) / 2, shot.get_width(), height))
	shot.resize(FRAME.x, FRAME.y, Image.INTERPOLATE_LANCZOS)
	_round(shot)
	_sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, FRAME), Vector2i(0, FRAME.y * index))
	_game.set_process(true)
	_game.set_physics_process(true)

func _round(shot: Image) -> void:
	var middle := Vector2(FRAME) * 0.5
	for row in FRAME.y:
		for column in FRAME.x:
			var reach := ((Vector2(column, row) + Vector2.ONE * 0.5 - middle).abs() - middle + Vector2.ONE * CORNER).max(Vector2.ZERO).length()
			if reach > CORNER - 0.5:
				var tint := shot.get_pixel(column, row)
				tint.a = clampf(CORNER + 0.5 - reach, 0.0, 1.0)
				shot.set_pixel(column, row, tint)
