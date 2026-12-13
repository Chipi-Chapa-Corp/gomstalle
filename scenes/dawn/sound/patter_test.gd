extends SceneTree

var mixer := preload("sound.gd").new()
var capture := AudioEffectCapture.new()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var castle := root.get_node("CastleAudio")
	castle.set_physics_process(false)
	castle.music.stop()
	castle.ambience.stop()
	var buses := AudioServer.bus_count
	root.add_child(mixer)
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(0, capture)
	OS.delay_msec(100)
	var left := _listen(Vector2.LEFT, Vector2.UP)
	var right := _listen(Vector2.LEFT, Vector2.DOWN, true)
	var front := _listen(Vector2.LEFT, Vector2.LEFT)
	var far := _listen(Vector2.LEFT * 7.0, Vector2.LEFT)
	var outside := _listen(Vector2.LEFT * 9.01, Vector2.LEFT, true)
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	mixer.free()
	var stereo := left.x > left.y * 3 and right.y > right.x * 3 and is_equal_approx(front.x, front.y)
	var falloff := front.x > far.x * 2 and far.x > 0.0 and outside.is_zero_approx()
	print("Left ", left, ", turned ", right, ", front ", front, ", far ", far, ", outside ", outside)
	quit(int(not stereo or not falloff or AudioServer.bus_count != buses))

func _listen(offset: Vector2, facing: Vector2, sprint := false) -> Vector2:
	capture.clear_buffer()
	mixer.patter(offset, facing, sprint)
	OS.delay_msec(550)
	var energy := Vector2.ZERO
	for frame in capture.get_buffer(capture.get_frames_available()):
		energy += frame * frame
	return Vector2(sqrt(energy.x), sqrt(energy.y))
