extends SceneTree

const SIZE := 3840
const TILE := SIZE / 4
const VIEWS := {
	"front": Vector3.BACK, "right": Vector3.RIGHT, "back": Vector3.FORWARD, "left": Vector3.LEFT,
	"front-right": Vector3(1, 0, 1), "back-right": Vector3(1, 0, -1),
	"back-left": Vector3(-1, 0, -1), "front-left": Vector3(-1, 0, 1),
	"top": Vector3.UP, "bottom": Vector3.DOWN, "high": Vector3(1, 1, 2), "low": Vector3(-1, -1, 2),
}

var studio: SubViewport
var camera: Camera3D

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or not args[2].is_valid_filename() or args[2] in [".", ".."]:
		push_error("Expected MODEL_PATH HISTORY_DIRECTORY STEP_NAME")
		quit(1)
		return
	if DisplayServer.get_name() == "headless":
		push_error("Capture requires a rendering display")
		quit(1)
		return
	var history := ProjectSettings.globalize_path(args[1])
	var output := history.path_join(args[2])
	if DirAccess.dir_exists_absolute(output):
		push_error("Capture already exists at " + output)
		quit(1)
		return
	_setup_studio()
	seed(31)
	var source := load(args[0])
	var model: Node3D
	if source is PackedScene:
		model = source.instantiate() as Node3D
	elif source is GDScript and source.can_instantiate():
		model = source.new() as Node3D
	if not model:
		push_error("Expected a 3D scene or Node3D pose script at " + args[0])
		quit(1)
		return
	studio.add_child(model)
	model.process_mode = Node.PROCESS_MODE_DISABLED
	var bounds := _bounds(model)
	if bounds.size.length_squared() == 0:
		push_error("No visible geometry in " + args[0])
		quit(1)
		return
	var result := DirAccess.make_dir_recursive_absolute(history)
	if result == OK:
		result = await _capture(history, output, bounds)
	if result != OK:
		push_error("Could not capture %s (%s)" % [output, error_string(result)])
	else:
		print("Captured ", output)
	if root.has_node("CastleAudio"):
		await root.get_node("CastleAudio").shutdown()
	quit(result)

func _setup_studio() -> void:
	studio = SubViewport.new()
	studio.size = Vector2i(SIZE, SIZE)
	studio.own_world_3d = true
	studio.transparent_bg = true
	studio.msaa_3d = Viewport.MSAA_4X
	studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(studio)
	camera = Camera3D.new()
	studio.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("dbe7ff")
	camera.environment.ambient_light_energy = 0.48
	_light(Vector3(4, 6, 5), Color("ffe7cf"), 1.45, true)
	_light(Vector3(-4, 1, 3), Color("d7eaff"), 0.45, false)
	_light(Vector3(-3, 3, -4), Color("b8e3ff"), 1.25, false)

func _light(direction: Vector3, color: Color, energy: float, shadows: bool) -> void:
	var light := DirectionalLight3D.new()
	camera.add_child(light)
	light.basis = Basis.looking_at(-direction)
	light.light_color = color
	light.light_energy = energy
	light.shadow_enabled = shadows

func _bounds(model: Node3D) -> AABB:
	var bounds := AABB()
	var geometry := model.find_children("*", "GeometryInstance3D", true, false)
	if model is GeometryInstance3D:
		geometry.append(model)
	for part: GeometryInstance3D in geometry:
		if part.is_visible_in_tree() and part.layers & camera.cull_mask:
			var box := part.global_transform * part.get_aabb()
			bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	return bounds

func _capture(history: String, output: String, bounds: AABB) -> Error:
	var path := history.path_join("frame.cfg")
	var frame := ConfigFile.new()
	var first := not FileAccess.file_exists(path)
	var result := OK
	if first:
		frame.set_value("camera", "center", bounds.get_center())
		frame.set_value("camera", "size", bounds.size.length() * 1.12)
		frame.set_value("camera", "resolution", SIZE)
	else:
		result = frame.load(path)
		if result != OK:
			return result
	var center: Vector3 = frame.get_value("camera", "center")
	camera.size = frame.get_value("camera", "size")
	camera.near = camera.size * 0.01
	camera.far = camera.size * 4
	var canvas := Rect2i(0, 0, SIZE, SIZE)
	var occupied := Rect2i(SIZE / 2, SIZE / 2, 0, 0)
	var images: Dictionary[String, Image] = {}
	for label: String in VIEWS:
		var direction: Vector3 = VIEWS[label]
		var up := Vector3.FORWARD * direction.y if direction.abs() == Vector3.UP else Vector3.UP
		camera.look_at_from_position(center + direction.normalized() * camera.size * 2, center, up)
		studio.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var image := studio.get_texture().get_image()
		var used := image.get_used_rect()
		if not used.has_area():
			push_error("Empty %s view. Check the pose" % label)
			return ERR_INVALID_DATA
		occupied = occupied.merge(used)
		images[label] = image
	if first:
		var margin := mini(occupied.position.x, occupied.position.y)
		margin = mini(margin, SIZE - maxi(occupied.end.x, occupied.end.y))
		frame.set_value("camera", "margin", maxi(0, margin - SIZE / 16))
	var resolution: int = frame.get_value("camera", "resolution", 1280)
	var crop_margin := roundi(float(frame.get_value("camera", "margin")) * SIZE / resolution)
	var crop := canvas.grow(-crop_margin)
	if not crop.grow(-1).encloses(occupied):
		push_error("Model exceeds the locked frame. Capture a wider comparison series")
		return ERR_INVALID_DATA
	if first:
		result = frame.save(path)
		if result != OK:
			return result
	result = DirAccess.make_dir_absolute(output)
	if result != OK:
		return result
	var overview := Image.create_empty(TILE * 4, TILE * 3, false, Image.FORMAT_RGBA8)
	overview.fill(Color("26323c"))
	var index := 0
	for label: String in images:
		var image := images[label].get_region(crop)
		result = image.save_webp(output.path_join(label + ".webp"), true, 0.96)
		if result != OK:
			return result
		image.resize(TILE, TILE, Image.INTERPOLATE_LANCZOS)
		overview.blend_rect(image, Rect2i(0, 0, TILE, TILE), Vector2i(index % 4, index / 4) * TILE)
		index += 1
	return overview.save_png(output.path_join("overview.png"))
