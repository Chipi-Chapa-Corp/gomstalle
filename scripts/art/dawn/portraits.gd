extends SceneTree

const Gnome := preload("res://scenes/dawn/gnomes/gnome.gd")
const Elder := preload("res://scenes/dawn/troll/troll.gd")
const CELL := 256
const CAST := 5
const CORNER := 34
const FACES := "res://scenes/dawn/hud/faces.png"
const ELDER := "res://scenes/dawn/front/elder.png"
const STEP := 1.0 / 60.0

var studio := SubViewport.new()
var lens := Camera3D.new()


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	studio.size = Vector2i.ONE * CELL * 2
	studio.own_world_3d = true
	studio.transparent_bg = true
	studio.msaa_3d = Viewport.MSAA_8X
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(studio)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("8fa9d8")
	air.environment.ambient_light_energy = 0.45
	air.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	studio.add_child(air)
	_lamp(Vector3(-28, -38, 0), Color("ffe0b8"), 1.65)
	_lamp(Vector3(-20, 62, 0), Color("a8c4ff"), 0.6)
	_lamp(Vector3(-35, 165, 0), Color("9fc2ff"), 1.9)
	studio.add_child(lens)
	lens.near = 0.03
	var sheet := Image.create_empty(CELL * CAST, CELL * 2, false, Image.FORMAT_RGBA8)
	for kind in CAST:
		var gnome := Gnome.new()
		studio.add_child(gnome)
		gnome.setup(kind)
		gnome.rotation.y = 0.16
		lens.fov = 13.6
		lens.look_at_from_position(Vector3(0, 0.8, 2.55), Vector3(0, 0.705, 0))
		for tick in 120:
			gnome.animate(STEP, 0.0, &"idle", 0.0)
		for shut in 2:
			gnome.gaze = Vector4(0, 0.1, 1 - shut, 0)
			sheet.blit_rect(await _shot(), Rect2i(0, 0, CELL, CELL), Vector2i(kind, shut) * CELL)
		gnome.queue_free()
	sheet.save_png(FACES)
	var troll := Elder.new()
	studio.add_child(troll)
	troll.setup()
	for tick in 90:
		troll.animate(STEP, 0.0, &"idle", 0.0)
	lens.fov = 22.0
	lens.look_at_from_position(troll._head.global_position + Vector3(1.1, 0.5, 8.4), troll._head.global_position + Vector3(0, 0.45, 0))
	(await _shot()).save_png(ELDER)
	print("portraits verified")
	OS.kill(OS.get_process_id())


func _lamp(angles: Vector3, tint: Color, energy: float) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = angles
	lamp.light_color = tint
	lamp.light_energy = energy
	lamp.shadow_enabled = angles.y < 0.0
	studio.add_child(lamp)


func _shot() -> Image:
	for turn in 6:
		await RenderingServer.frame_post_draw
	var image := studio.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.fix_alpha_edges()
	image.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS)
	for row in CORNER:
		for column in CORNER:
			var beyond := Vector2(CORNER - column, row).length() - CORNER
			for x: int in [column, CELL - 1 - column]:
				var spot := Vector2i(x, CELL - CORNER + row)
				var pixel := image.get_pixelv(spot)
				pixel.a *= clampf(-beyond, 0.0, 1.0)
				image.set_pixelv(spot, pixel)
	return image
