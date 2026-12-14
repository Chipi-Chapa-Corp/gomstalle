extends SceneTree

func _initialize() -> void:
	ProjectSettings.set_setting("editor/movie_writer/video_quality", 0.97)
	_start.call_deferred()

func _start() -> void:
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.position = Vector2i.ZERO
	root.content_scale_size = Vector2i(1920, 1080)
	root.msaa_3d = Viewport.MSAA_4X
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var take := OS.get_cmdline_user_args()[0]
	root.add_child(load("res://scripts/trailer/nocturne/%s_stage.gd" % take).new())
