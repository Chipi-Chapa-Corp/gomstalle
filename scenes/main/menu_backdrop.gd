extends Control
class_name MenuBackdrop

const BACKDROP_TEXTURE := preload("res://assets/static/menu_backdrop.jpg")
const MIST_SHADER := preload("res://theme/shaders/woodland_mist.gdshader")
const VIGNETTE_SHADER := preload("res://theme/shaders/menu_vignette.gdshader")
const BazaarMapScript := preload("res://scenes/map/bazaar_map.gd")
const GnomeRigScript := preload("res://scenes/actors/gnome_rig.gd")
const KnightRigScript := preload("res://scenes/actors/knight_rig.gd")

const CAMERA_ORIGIN := Vector3(-11.8, 3.8, 24.0)
const CAMERA_TARGET := Vector3(-1.2, 2.35, 6.8)

var _viewport_holder: SubViewportContainer
var _viewport: SubViewport
var _camera: Camera3D
var _mote_layer: Control
var _motes: Array[Dictionary] = []
var _actors: Array[Dictionary] = []
var _elapsed := 0.0
var _look_offset := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_build_layers()
	_seed_motes()

func _build_layers() -> void:
	var use_live_3d := DisplayServer.get_name() != "headless" and RenderingServer.get_rendering_device() != null
	if use_live_3d:
		_build_live_bazaar_stage()
	else:
		var art_rect := TextureRect.new()
		art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_rect.texture = BACKDROP_TEXTURE
		art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(art_rect)

	var mist_mat := ShaderMaterial.new()
	mist_mat.shader = MIST_SHADER
	mist_mat.set_shader_parameter("mist_color", Color(0.10, 0.16, 0.28, 1.0))
	mist_mat.set_shader_parameter("density", 0.18)
	mist_mat.set_shader_parameter("speed_x", 0.012)
	mist_mat.set_shader_parameter("scale_uv", 3.0)
	mist_mat.set_shader_parameter("vertical_start", 0.56)
	mist_mat.set_shader_parameter("vertical_peak", 0.96)
	var mist_rect := ColorRect.new()
	mist_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mist_rect.material = mist_mat
	mist_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(mist_rect)

	_mote_layer = Control.new()
	_mote_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mote_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mote_layer.draw.connect(_draw_motes)
	add_child(_mote_layer)

	var scrim_grad := Gradient.new()
	scrim_grad.offsets = PackedFloat32Array([0.0, 0.34, 0.62, 1.0])
	scrim_grad.colors = PackedColorArray([
		Color(0.03, 0.06, 0.13, 0.66),
		Color(0.03, 0.06, 0.13, 0.42),
		Color(0.03, 0.06, 0.13, 0.0),
		Color(0.03, 0.06, 0.13, 0.0),
	])
	var scrim_tex := GradientTexture2D.new()
	scrim_tex.gradient = scrim_grad
	scrim_tex.width = 256
	scrim_tex.height = 8
	scrim_tex.fill_from = Vector2(0.0, 0.5)
	scrim_tex.fill_to = Vector2(1.0, 0.5)
	var left_wash := TextureRect.new()
	left_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_wash.texture = scrim_tex
	left_wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left_wash.stretch_mode = TextureRect.STRETCH_SCALE
	left_wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(left_wash)

	var vignette_mat := ShaderMaterial.new()
	vignette_mat.shader = VIGNETTE_SHADER
	var vignette_rect := ColorRect.new()
	vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette_rect.material = vignette_mat
	vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(vignette_rect)

func _build_live_bazaar_stage() -> void:
	_viewport_holder = SubViewportContainer.new()
	_viewport_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport_holder.stretch = true
	_viewport_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_viewport_holder)

	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	_viewport.scaling_3d_scale = Settings.RESOLUTION[Settings.quality]
	_viewport.msaa_3d = Settings.SMOOTHING[Settings.quality]
	_viewport_holder.add_child(_viewport)

	var stage := Node3D.new()
	stage.name = "LiveBazaarBackdrop"
	_viewport.add_child(stage)

	var bazaar := BazaarMapScript.new()
	stage.add_child(bazaar)
	bazaar.update_garland_fill(0.75)

	var knight := KnightRigScript.new()
	knight.position = Vector3(-3.4, 0.0, 14.2)
	knight.rotation.y = -0.75
	stage.add_child(knight)
	knight.setup(GameState.KnightArchetype.ROYAL_KNIGHT)
	_actors.append({"node": knight, "is_knight": true, "phase": 0.0})

	var gnome_spots: Array[Dictionary] = [
		{"pos": Vector3(-7.8, 0.0, 17.6), "yaw": 0.9, "hat": 0, "frozen": false},
		{"pos": Vector3(-6.2, 0.0, 16.4), "yaw": -0.35, "hat": 2, "frozen": false},
		{"pos": Vector3(-5.0, 0.0, 18.2), "yaw": 0.3, "hat": 1, "frozen": true},
	]
	for idx in gnome_spots.size():
		var spec: Dictionary = gnome_spots[idx]
		var gnome := GnomeRigScript.new()
		gnome.position = spec["pos"]
		gnome.rotation.y = float(spec["yaw"])
		stage.add_child(gnome)
		gnome.setup(int(spec["hat"]))
		if bool(spec["frozen"]):
			gnome.set_frozen_statue(true)
		_actors.append({"node": gnome, "is_knight": false, "phase": float(idx) * 1.4, "frozen": bool(spec["frozen"])})

	_camera = Camera3D.new()
	_camera.fov = 52.0
	_camera.near = 0.1
	_camera.far = 220.0
	stage.add_child(_camera)
	_camera.look_at_from_position(CAMERA_ORIGIN, CAMERA_TARGET, Vector3.UP)
	_camera.current = true

func _seed_motes() -> void:
	var presets: Array[Dictionary] = [
		{"origin": Vector2(0.78, 0.28), "drift": Vector2(-0.025, -0.055), "radius": 2.3, "speed": 0.45, "emerald": false},
		{"origin": Vector2(0.84, 0.36), "drift": Vector2(0.02, -0.06), "radius": 1.9, "speed": 0.52, "emerald": false},
		{"origin": Vector2(0.68, 0.54), "drift": Vector2(0.018, -0.05), "radius": 1.8, "speed": 0.48, "emerald": false},
		{"origin": Vector2(0.56, 0.46), "drift": Vector2(-0.016, -0.045), "radius": 1.7, "speed": 0.56, "emerald": false},
		{"origin": Vector2(0.48, 0.66), "drift": Vector2(-0.028, -0.04), "radius": 2.1, "speed": 0.38, "emerald": true},
		{"origin": Vector2(0.62, 0.70), "drift": Vector2(0.022, -0.036), "radius": 1.8, "speed": 0.42, "emerald": true},
		{"origin": Vector2(0.32, 0.58), "drift": Vector2(0.018, -0.028), "radius": 1.6, "speed": 0.35, "emerald": false},
		{"origin": Vector2(0.90, 0.58), "drift": Vector2(-0.022, -0.05), "radius": 2.0, "speed": 0.44, "emerald": false},
	]
	for index in presets.size():
		var item := presets[index].duplicate()
		item["phase"] = float(index) * 1.19
		_motes.append(item)

func _process(delta: float) -> void:
	_elapsed += delta
	if is_instance_valid(_camera):
		var target_norm := Vector2.ZERO
		if size.x > 1.0 and size.y > 1.0:
			var mouse_pos := get_local_mouse_position()
			target_norm = Vector2(
				clampf((mouse_pos.x / size.x - 0.5) * 2.0, -1.0, 1.0),
				clampf((mouse_pos.y / size.y - 0.5) * 2.0, -1.0, 1.0)
			)
		var motion_scale := 0.25 if Settings.calm_camera else 1.0
		_look_offset = _look_offset.lerp(target_norm, minf(1.0, delta * 2.5))
		var drift := Vector3(
			sin(_elapsed * 0.24) * 0.85 * motion_scale + _look_offset.x * 0.55 * motion_scale,
			cos(_elapsed * 0.19) * 0.22 * motion_scale - _look_offset.y * 0.25 * motion_scale,
			cos(_elapsed * 0.17) * 0.45 * motion_scale
		)
		_camera.look_at_from_position(CAMERA_ORIGIN + drift, CAMERA_TARGET, Vector3.UP)
	for entry in _actors:
		var actor: Node3D = entry["node"]
		if not is_instance_valid(actor):
			continue
		if bool(entry["is_knight"]):
			actor.animate(delta, 0.0, &"idle", 0.0)
		elif not bool(entry.get("frozen", false)):
			actor.animate(delta, 0.0, &"idle", 0.0)
	if is_instance_valid(_mote_layer):
		_mote_layer.queue_redraw()

func _draw_motes() -> void:
	var layer_size := _mote_layer.size
	for mote in _motes:
		var speed: float = mote["speed"]
		var phase: float = mote["phase"]
		var cycle := fposmod(_elapsed * speed * 0.22 + phase * 0.31, 1.0)
		var origin: Vector2 = mote["origin"]
		var drift: Vector2 = mote["drift"]
		var sway := Vector2(sin(_elapsed * speed * 1.9 + phase) * 0.012, cos(_elapsed * speed * 1.4 + phase) * 0.008)
		var uv := origin + drift * cycle + sway
		var pos := Vector2(uv.x * layer_size.x, uv.y * layer_size.y)
		var fade := sin(cycle * PI) * (0.65 + 0.35 * sin(_elapsed * speed * 5.2 + phase))
		var radius: float = mote["radius"]
		var is_emerald: bool = mote["emerald"]
		var glow_tint := Color(0.32, 0.94, 0.62, fade * 0.26) if is_emerald else Color(1.0, 0.72, 0.28, fade * 0.30)
		var core_tint := Color(0.75, 1.0, 0.86, fade * 0.90) if is_emerald else Color(1.0, 0.93, 0.74, fade * 0.92)
		_mote_layer.draw_circle(pos, radius * 3.0, glow_tint)
		_mote_layer.draw_circle(pos, radius, core_tint)
