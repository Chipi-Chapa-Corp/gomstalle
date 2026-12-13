extends SceneTree

const Night := preload("res://scenes/dawn/night.gd")
const MAP := preload("res://scenes/dawn/clearing.gd")
const HATS: Array[int] = [0, 1, 2, 3, 4, 0]
const CAMERAS := ["shoulder", "gnome", "troll"]

func _initialize() -> void:
	_record.call_deferred()

func _record() -> void:
	var folder := OS.get_environment("SHOTS")
	var random := RandomNumberGenerator.new()
	random.seed = 71319011 if OS.get_cmdline_user_args().is_empty() else int(OS.get_cmdline_user_args()[0])
	var game = load("res://scenes/dawn/scene.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.front.hide()
	var manifest := FileAccess.open(folder.path_join("views.csv"), FileAccess.WRITE)
	manifest.store_csv_line(["id", "view", "x", "z", "yaw", "seconds", "camera", "fov"])
	for index in 9:
		var row := index / 3
		var column := index % 3
		var view := (column + row) % 3
		var troll := view == 2
		var slot := Night.TROLL if troll else 0
		game.zoom = 0.0 if view == 1 else 1.0
		game._start(slot, HATS)
		game.hud.hide()
		var night: Night = game.night
		var actor := night.actors[slot]
		while true:
			var point := Vector2(column + random.randf(), row + random.randf())
			actor.pos = (point / 1.5 - Vector2.ONE) * MAP.LIMIT
			var head := MAP.point(actor.pos, 0.62)
			var walkable := night.paths.slide(actor.pos, Vector2.ZERO, troll).is_equal_approx(actor.pos)
			if walkable and (troll or not (game.grove.boom.touches(head, 0.19) or game.grove.boom.buried(head))):
				break
		game.yaw = random.randf_range(-PI, PI)
		actor.face = Vector2.UP.rotated(-game.yaw)
		night.seconds = random.randf_range(3.0, 14.0) if column == 2 else random.randf_range(21.0, 98.0)
		game.grove.begin(night, HATS, slot)
		game._present(0.0)
		for frame in 12:
			game._present(1.0 / 60.0)
			await RenderingServer.frame_post_draw
		var lens: Camera3D = game.grove.lens
		var label := "%02d" % (index + 1)
		manifest.store_csv_line([label, CAMERAS[view], str(actor.pos.x), str(actor.pos.y), str(game.yaw), str(night.seconds), str(lens.transform), str(lens.fov)])
		var result := root.get_texture().get_image().save_png(folder.path_join(label + ".png"))
		if result != OK:
			quit(result)
			return
	manifest.close()
	root.get_node("CastleAudio").quit_game()
