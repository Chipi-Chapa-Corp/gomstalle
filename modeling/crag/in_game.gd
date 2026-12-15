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
	var troll := Troll.new()
	root.add_child(troll)
	troll.setup()
	var cord := preload("res://scenes/dawn/troll/drawcord.gd").new()
	troll.add_child(cord)
	cord.setup(troll)
	var lamp := Lamp.new()
	troll.add_child(lamp)
	lamp.setup(troll, troll._sides[0].hand)
	troll.dress(Troll.Abilities.CRAG)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 43
	for view: StringName in OS.get_cmdline_user_args().slice(1):
		light.night(0.0 if view == &"night" else 0.84, false)
		troll.set_captives(3 if view in [&"loaded", &"stoop"] else 0)
		troll.animate(0.8 if view == &"loaded" else 0.0, 0, view, 1.0 if view == &"stone" else 0.55)
		lamp.pose(0.0)
		cord.pose(0.0, troll._captives, 0.0, false)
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
