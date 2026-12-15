extends SceneTree

const Troll := preload("res://scenes/dawn/troll/troll.gd")
const Night := preload("res://scenes/dawn/night.gd")
const FPS := 30.0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	var setup := preload("res://modeling/crag/pose.gd").new()
	root.add_child(setup)
	var troll := setup.get_child(0) as Troll
	var lamp := troll.get_child(1) as Node3D
	troll.set_captives(3)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.64
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_energy = 0.63
	var key := DirectionalLight3D.new()
	root.add_child(key)
	key.rotation_degrees = Vector3(-34, 32, 0)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	floor_mesh.scale = Vector3(12, 1, 12)
	root.add_child(floor_mesh)
	var frame := 0
	var actions := {&"idle": 0.8, &"run": 1.0, &"grab": Night.GRAB_TIME, &"stoop": Night.BOW_TIME, &"leap": Troll.Abilities.LEAP_TIME, &"idle_end": 0.5}
	for action: StringName in actions:
		var count := roundi(actions[action] * FPS)
		var rear := action == &"stoop"
		camera.look_at_from_position(Vector3(4.5, 2.67, -8 if rear else 8), Vector3(0, 1.45, -0.75 if rear else 0.7))
		for tick in count:
			troll.animate(1.0 / FPS, 3.3 if action == &"run" else 0.0, &"idle" if action == &"idle_end" else action, float(tick) / count)
			lamp.pose(1.0 / FPS)
			await RenderingServer.frame_post_draw
			var error := root.get_texture().get_image().save_png(folder.path_join("%04d.png" % frame))
			if error != OK:
				quit(error)
				return
			frame += 1
	quit()
