extends SceneTree

const Night := preload("res://scenes/dawn/night.gd")
const Clearing := preload("res://scenes/dawn/clearing.gd")
const HATS: Array[int] = [0, 1, 2, 3, 4, 0]
const STEP := 1.0 / 60.0
const VIEWS := [
	{"camera": "shoulder", "at": Vector2(-7.9, 4.66), "yaw": -1.22, "look": 0.0, "seconds": 64.0, "troll": Vector2(-6.5, -1.5), "turn": 0.9, "flags": 0, "walk": false, "hold": 2.0, "wake": 0.0, "penned": false},
	{"camera": "shoulder", "at": Vector2(1.87, 7.85), "yaw": -1.75, "look": 0.0, "seconds": 88.0, "troll": Vector2(-24.0, 6.0), "turn": PI + 0.6, "flags": Night.RUN, "walk": true, "hold": 0.58, "wake": 0.0, "penned": false},
	{"camera": "troll", "at": Vector2(-2.5, 5.5), "yaw": 0.75, "look": -0.42, "seconds": 52.0, "troll": Vector2(-2.5, 5.5), "turn": 0.0, "flags": 0, "walk": false, "hold": 0.5, "wake": 0.0, "penned": false},
	{"camera": "gnome", "at": Vector2(5.0, -12.5), "yaw": 0.0, "look": 0.22, "seconds": 76.0, "troll": Vector2(-24.0, 6.0), "turn": 0.0, "flags": 0, "walk": false, "hold": 0.5, "wake": 0.0, "penned": false},
	{"camera": "shoulder", "at": Vector2(-7.61, 0.9), "yaw": 0.75, "look": 0.0, "seconds": 40.0, "troll": Vector2(-24.0, 6.0), "turn": 0.0, "flags": Night.USE, "walk": false, "hold": 1.2, "wake": 0.0, "penned": true},
	{"camera": "shoulder", "at": Vector2(0.25, -7.85), "yaw": -0.35, "look": 0.0, "seconds": 70.0, "troll": Vector2(-24.0, 6.0), "turn": 0.0, "flags": Night.USE, "walk": false, "hold": 1.4, "wake": 0.4, "penned": false},
	{"camera": "shoulder", "at": Vector2(-9.5, 19.75), "yaw": PI - 0.3, "look": 0.25, "seconds": 58.0, "troll": Vector2(-24.0, 6.0), "turn": 2.9, "flags": Night.DUCK, "walk": false, "hold": 2.0, "wake": 0.0, "penned": false},
	{"camera": "shoulder", "at": Vector2(6.2, 12.6), "yaw": 2.6, "look": 0.0, "seconds": 46.0, "troll": Vector2(9.6, 6.8), "turn": PI, "flags": Night.DUCK, "walk": false, "hold": 1.2, "wake": 0.0, "penned": false},
	{"camera": "shoulder", "at": Vector2(9.0, 1.5), "yaw": -1.2, "look": 0.0, "seconds": 6.0, "troll": Vector2(-24.0, 6.0), "turn": 0.9, "flags": Night.JUMP, "walk": true, "hold": 0.35, "wake": 0.0, "penned": false},
]

func _initialize() -> void:
	_record.call_deferred()

func _record() -> void:
	var folder := OS.get_environment("SHOTS")
	var game = load("res://scenes/dawn/scene.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.front.hide()
	var manifest := FileAccess.open(folder.path_join("views.csv"), FileAccess.WRITE)
	manifest.store_csv_line(["id", "view", "x", "z", "yaw", "seconds", "action", "camera", "fov"])
	for index in VIEWS.size():
		var view: Dictionary = VIEWS[index]
		var troll: bool = view.camera == "troll"
		var slot := Night.TROLL if troll else 0
		game.zoom = 0.0 if view.camera == "gnome" else 1.0
		game._start(slot, HATS)
		game.hud.hide()
		game.spray.clear()
		var night: Night = game.night
		var actor := night.actors[slot]
		for friend in Night.TROLL:
			night.actors[friend].pos = Clearing.THICKETS[friend * 4 + 1]
			night.control(friend, Vector2.ZERO, Vector2.ZERO, Night.DUCK)
		if view.penned:
			var prisoner := night.actors[1]
			prisoner.caged = true
			prisoner.pos = night.den_seat(0)
			prisoner.pose(&"caged")
			night.den.append(1)
		night.actors[Night.TROLL].pos = view.troll
		night.actors[Night.TROLL].face = night.actors[Night.TROLL].pos.direction_to(view.at)
		actor.pos = view.at
		game.yaw = view.yaw
		actor.face = Vector2.UP.rotated(-game.yaw - view.turn)
		night.control(slot, actor.face if view.walk else Vector2.ZERO, Vector2.ZERO, view.flags)
		night.wake.fill(view.wake)
		night.seconds = view.seconds + view.hold
		game.grove.begin(night, HATS, slot)
		if troll:
			game.grove.pitch = view.look
		else:
			game.grove.tilt = view.look
		game._present(0.0)
		var ticks := roundi(view.hold / STEP)
		for tick in ticks:
			night.step(STEP)
			game._present(STEP)
			if tick >= ticks - 12:
				await RenderingServer.frame_post_draw
		var lens: Camera3D = game.grove.lens
		var label := "%02d" % (index + 1)
		manifest.store_csv_line([label, view.camera, str(actor.pos.x), str(actor.pos.y), str(game.yaw), str(night.seconds), actor.action, str(lens.transform), str(lens.fov)])
		var result := root.get_texture().get_image().save_png(folder.path_join(label + ".png"))
		if result != OK:
			quit(result)
			return
	manifest.close()
	root.get_node("CastleAudio").quit_game()
