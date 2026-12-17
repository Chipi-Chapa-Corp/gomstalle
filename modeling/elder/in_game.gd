extends SceneTree

const Elder := preload("res://scenes/dawn/troll/troll.gd")
const Lantern := preload("res://scenes/dawn/troll/lantern.gd")

func _initialize() -> void:
	_capture.call_deferred()

func _capture() -> void:
	seed(31)
	var output := OS.get_cmdline_user_args()[0]
	var light := preload("res://scenes/dawn/light.gd").new()
	root.add_child(light)
	var forest := preload("res://scenes/dawn/forest/forest.gd").new()
	root.add_child(forest)
	forest.setup()
	var meadow := preload("res://scenes/dawn/meadow/meadow.gd").new()
	root.add_child(meadow)
	meadow.setup()
	var pressure := preload("res://scenes/dawn/tracks/pressure.gd").new()
	pressure.clear()
	forest.set_trail(pressure.texture)
	meadow.set_trail(pressure.texture)
	var pose := preload("res://scripts/art/dawn/elder_pose.gd").new()
	root.add_child(pose)
	var elder := pose.get_child(0) as Elder
	var lamp := elder.get_child(1) as Lantern
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 43
	for view in [&"night", &"dawn", &"grab", &"stone"]:
		light.night(0.0 if view == &"night" else 0.84, false)
		var phase := 0.55 if view == &"grab" else 1.0 if view == &"stone" else 0.0
		elder.animate(0, 0, view if phase else &"idle", phase)
		lamp.pose(0.0)
		var location := Vector3(-3.2, 1.9, 9.1) if view == &"night" else Vector3(3.8, 2.4, 8.9)
		camera.look_at_from_position(location, Vector3(0, 2.49, 0.67))
		await RenderingServer.frame_post_draw
		var result := root.get_texture().get_image().save_png(output.path_join(str(view) + ".png"))
		if result != OK:
			quit(result)
			return
	quit()
