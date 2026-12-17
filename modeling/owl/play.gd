extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(31)
	var folder := OS.get_cmdline_user_args()[0]
	var game = load("res://scenes/dawn/scene.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	var hats: Array[int] = [0, 1, 2, 3, 4, 0]
	game._start(game.TROLL, hats)
	game.hud.hide()
	var owl: Node3D = game.grove.owl
	var camera: Camera3D = game.grove.lens
	for shot in ["approach", "watch", "east", "west", "dawn"]:
		var offset: Vector2 = {
			"approach": Vector2(0, 3.6), "watch": Vector2(0.13, 1.18),
			"east": Vector2(1.3, -1.35), "west": Vector2(-1.3, -1.35), "dawn": Vector2(-0.45, 1.45)
		}[shot]
		game.night.seconds = 5.0 if shot == "dawn" else 60.0
		game.night.actors[game.TROLL].pos = Vector2(owl.position.x, owl.position.z) + offset
		game.yaw = atan2(offset.x, offset.y)
		for frame in 64:
			game._present(1.0 / 60.0)
		await RenderingServer.frame_post_draw
		print(shot, " ", camera.position, " ", owl._head.rotation)
		var result := root.get_texture().get_image().save_png(folder.path_join(shot + ".png"))
		if result != OK:
			quit(result)
			return
	root.get_node("CastleAudio").quit_game()
