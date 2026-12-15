extends SceneTree

const Troll := preload("res://scenes/dawn/troll/troll.gd")
const Lamp := preload("res://scenes/dawn/troll/lantern.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(31)
	var output := OS.get_cmdline_user_args()[0]
	var light := preload("res://scenes/dawn/light.gd").new()
	root.add_child(light)
	var forest := preload("res://scenes/dawn/forest/forest.gd").new()
	var meadow := preload("res://scenes/dawn/meadow/meadow.gd").new()
	var pressure := preload("res://scenes/dawn/tracks/pressure.gd").new()
	pressure.clear()
	for terrain in [forest, meadow]:
		root.add_child(terrain)
		terrain.setup()
		terrain.set_trail(pressure.texture)
	var pose := preload("res://modeling/crag/pose.gd").new()
	root.add_child(pose)
	var troll := pose.get_child(0) as Troll
	var lamp := troll.get_child(1) as Lamp
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 43
	for view: StringName in [&"night", &"dawn", &"roar", &"grab", &"loaded", &"stoop", &"stone"]:
		light.night(0.0 if view == &"night" else 0.84, false)
		troll.set_captives(3 if view in [&"loaded", &"stoop"] else 0)
		troll.animate(0.8 if view == &"loaded" else 0.0, 0, view, 1.0 if view == &"stone" else 0.55)
		lamp.pose(0.0)
		var eye := Vector3(4.2, 2.45, 9.65)
		if view == &"night":
			eye.x *= -1
		if view in [&"loaded", &"stoop"]:
			eye.z *= -1
		camera.look_at_from_position(eye, Vector3(0, 2.55, 0.45))
		await RenderingServer.frame_post_draw
		var error := root.get_texture().get_image().save_png(output.path_join(str(view) + ".png"))
		if error != OK:
			quit(error)
			return
	quit()
