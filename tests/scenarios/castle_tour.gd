extends Node

const STOPS := {
	"gate": Vector3(0, 0, -4),
	"library": Vector3(-25, 0, -4),
	"laboratory": Vector3(27, 0, -6),
	"banquet": Vector3(29, 0, 25),
	"chapel": Vector3(1, 0, 38),
	"gallery": Vector3(-15, 0, 26),
	"crypt": Vector3(-22, 0, 55),
	"orrery": Vector3(5, 4, 79)
}

var directory := OS.get_environment("GOMSTALLE_TOUR_DIR")

func _ready() -> void:
	assert(not directory.is_empty())
	DirAccess.make_dir_recursive_absolute(directory)
	call_deferred("_start")

func _start() -> void:
	var tree := get_tree()
	tree.current_scene = null
	tree.root.size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(tree.root.get_viewport_rid(), true)
	Settings.preferred_role = 0
	GameState.target_player_count = 6
	GameState.create_and_join_lobby(_on_join)

func _on_join(success: bool) -> void:
	assert(success)
	GameState.enter_lobby()
	await get_tree().scene_changed
	var world := get_tree().current_scene
	while not world.round_utils.initialized:
		await get_tree().process_frame
	seed(762)
	world.round_utils.start_selected_round()
	var player: CharacterBody3D = world.player_container.get_node("1")
	for actor in world.player_container.get_children():
		actor.set_physics_process(false)
	world.round_utils.set_physics_process(false)
	GameState.advance_round(GameState.HIDING_SECONDS)
	for shrine in world.shrine_utils.shrine_nodes:
		print("TOUR shrine ", shrine.global_position)
	var report: Dictionary = {}
	for room in STOPS:
		var focus: Vector3 = STOPS[room]
		var offsets := [Vector3.ZERO, Vector3(-4, 0, -2), Vector3(1, 0, -4), Vector3(4, 0, -1), Vector3(-3, 0, 4), Vector3(5, 0, 2)]
		for actor in world.player_container.get_children():
			actor.global_position = focus + offsets[actor.get_index()]
			actor.model.rotation.y = 0.6 - 0.48 * actor.get_index()
		player.camera_utils.snap_to_character()
		report[room] = await _sample(room)
	var file := FileAccess.open(directory.path_join("metrics.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	GameState.quit(multiplayer)
	await get_tree().scene_changed
	await CastleAudio.shutdown()
	get_tree().quit()

func _sample(room: String) -> Dictionary:
	var viewport := get_viewport().get_viewport_rid()
	for settling_frame in 30:
		await get_tree().process_frame
	var frames := PackedFloat64Array()
	var gpu := PackedFloat64Array()
	var cpu := PackedFloat64Array()
	for sample in 90:
		var start := Time.get_ticks_usec()
		await get_tree().process_frame
		frames.append((Time.get_ticks_usec() - start) / 1000.0)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
	frames.sort()
	gpu.sort()
	cpu.sort()
	var result := {
		"frame_ms": frames[45], "p95_ms": frames[85], "gpu_ms": gpu[45], "render_cpu_ms": cpu[45],
		"calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"triangles": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	}
	await RenderingServer.frame_post_draw
	var capture := get_viewport().get_texture().get_image()
	var error := capture.save_png(directory.path_join(room + ".png"))
	assert(error == OK)
	print("TOUR ", room, " ", JSON.stringify(result))
	return result
