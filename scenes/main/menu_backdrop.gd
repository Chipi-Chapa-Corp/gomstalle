extends Control
class_name MenuBackdrop

const BACKDROP_TEXTURE := preload("res://assets/static/menu_backdrop.jpg")
const MIST_SHADER := preload("res://theme/shaders/woodland_mist.gdshader")
const MOONBEAMS_SHADER := preload("res://theme/shaders/moonbeams.gdshader")
const CANDLE_BLOOM_SHADER := preload("res://theme/shaders/candle_bloom.gdshader")
const VIGNETTE_SHADER := preload("res://theme/shaders/menu_vignette.gdshader")

const OVERSCAN := 1.055

var _stage: Control
var _art_rect: TextureRect
var _bloom_nodes: Array[Dictionary] = []
var _motes: Array[Dictionary] = []
var _mote_layer: Control
var _elapsed: float = 0.0
var _parallax_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_build_layers()
	_seed_motes()
	resized.connect(_sync_stage_layout)
	_sync_stage_layout()

func _build_layers() -> void:
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)

	_art_rect = TextureRect.new()
	_art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_rect.texture = BACKDROP_TEXTURE
	_art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_art_rect)

	var beams_mat := ShaderMaterial.new()
	beams_mat.shader = MOONBEAMS_SHADER
	beams_mat.set_shader_parameter("intensity", 0.12)
	var beams_rect := ColorRect.new()
	beams_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beams_rect.material = beams_mat
	beams_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(beams_rect)

	var bloom_specs: Array[Dictionary] = [
		{"uv": Vector2(0.818, 0.285), "radius": 0.16, "color": Color(1.0, 0.68, 0.26, 1.0), "intensity": 0.62, "speed": 2.9},
		{"uv": Vector2(0.856, 0.485), "radius": 0.105, "color": Color(1.0, 0.66, 0.24, 1.0), "intensity": 0.34, "speed": 2.1},
		{"uv": Vector2(0.796, 0.505), "radius": 0.075, "color": Color(1.0, 0.64, 0.22, 1.0), "intensity": 0.26, "speed": 2.4},
		{"uv": Vector2(0.672, 0.648), "radius": 0.068, "color": Color(1.0, 0.64, 0.2, 1.0), "intensity": 0.32, "speed": 3.5},
		{"uv": Vector2(0.870, 0.642), "radius": 0.068, "color": Color(1.0, 0.64, 0.2, 1.0), "intensity": 0.3, "speed": 3.2},
		{"uv": Vector2(0.555, 0.548), "radius": 0.055, "color": Color(1.0, 0.58, 0.18, 1.0), "intensity": 0.28, "speed": 4.1},
		{"uv": Vector2(0.630, 0.552), "radius": 0.055, "color": Color(1.0, 0.58, 0.18, 1.0), "intensity": 0.26, "speed": 3.8},
		{"uv": Vector2(0.452, 0.705), "radius": 0.13, "color": Color(0.28, 0.92, 0.58, 1.0), "intensity": 0.42, "speed": 1.4},
		{"uv": Vector2(0.600, 0.145), "radius": 0.14, "color": Color(0.62, 0.78, 1.0, 1.0), "intensity": 0.24, "speed": 0.7},
	]
	for index in bloom_specs.size():
		var spec := bloom_specs[index]
		var mat := ShaderMaterial.new()
		mat.shader = CANDLE_BLOOM_SHADER
		mat.set_shader_parameter("glow_color", spec["color"])
		mat.set_shader_parameter("intensity", spec["intensity"])
		mat.set_shader_parameter("flicker_speed", spec["speed"])
		mat.set_shader_parameter("phase_offset", float(index) * 1.37)
		var bloom_rect := ColorRect.new()
		bloom_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bloom_rect.material = mat
		_stage.add_child(bloom_rect)
		_bloom_nodes.append({"node": bloom_rect, "uv": spec["uv"], "radius": spec["radius"]})

	_add_mist_layer(Color(0.11, 0.17, 0.29, 1.0), 0.26, 0.015, 2.8, 0.46, 0.92)
	_add_mist_layer(Color(0.16, 0.23, 0.36, 1.0), 0.18, -0.011, 4.1, 0.62, 0.98)

	_mote_layer = Control.new()
	_mote_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mote_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mote_layer.draw.connect(_draw_motes)
	_stage.add_child(_mote_layer)

	var vignette_mat := ShaderMaterial.new()
	vignette_mat.shader = VIGNETTE_SHADER
	var vignette_rect := ColorRect.new()
	vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette_rect.material = vignette_mat
	vignette_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(vignette_rect)

func _add_mist_layer(color_val: Color, density: float, speed_x: float, scale_uv: float, v_start: float, v_peak: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = MIST_SHADER
	mat.set_shader_parameter("mist_color", color_val)
	mat.set_shader_parameter("density", density)
	mat.set_shader_parameter("speed_x", speed_x)
	mat.set_shader_parameter("scale_uv", scale_uv)
	mat.set_shader_parameter("vertical_start", v_start)
	mat.set_shader_parameter("vertical_peak", v_peak)
	var mist_rect := ColorRect.new()
	mist_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mist_rect.material = mat
	mist_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(mist_rect)

func _seed_motes() -> void:
	var presets: Array[Dictionary] = [
		{"origin": Vector2(0.815, 0.31), "drift": Vector2(-0.025, -0.055), "radius": 2.4, "speed": 0.45, "emerald": false},
		{"origin": Vector2(0.835, 0.34), "drift": Vector2(0.02, -0.06), "radius": 1.9, "speed": 0.55, "emerald": false},
		{"origin": Vector2(0.79, 0.29), "drift": Vector2(-0.03, -0.048), "radius": 2.1, "speed": 0.4, "emerald": false},
		{"origin": Vector2(0.85, 0.44), "drift": Vector2(-0.018, -0.052), "radius": 1.7, "speed": 0.5, "emerald": false},
		{"origin": Vector2(0.68, 0.62), "drift": Vector2(0.02, -0.05), "radius": 1.8, "speed": 0.48, "emerald": false},
		{"origin": Vector2(0.76, 0.58), "drift": Vector2(-0.015, -0.045), "radius": 1.6, "speed": 0.52, "emerald": false},
		{"origin": Vector2(0.88, 0.60), "drift": Vector2(-0.02, -0.055), "radius": 2.0, "speed": 0.42, "emerald": false},
		{"origin": Vector2(0.56, 0.52), "drift": Vector2(0.015, -0.045), "radius": 1.7, "speed": 0.58, "emerald": false},
		{"origin": Vector2(0.45, 0.69), "drift": Vector2(-0.035, -0.04), "radius": 2.2, "speed": 0.36, "emerald": true},
		{"origin": Vector2(0.42, 0.72), "drift": Vector2(-0.04, -0.032), "radius": 1.9, "speed": 0.42, "emerald": true},
		{"origin": Vector2(0.49, 0.71), "drift": Vector2(0.025, -0.038), "radius": 2.0, "speed": 0.38, "emerald": true},
		{"origin": Vector2(0.36, 0.66), "drift": Vector2(-0.028, -0.028), "radius": 1.7, "speed": 0.34, "emerald": true},
		{"origin": Vector2(0.24, 0.74), "drift": Vector2(0.022, -0.03), "radius": 1.8, "speed": 0.32, "emerald": true},
		{"origin": Vector2(0.18, 0.62), "drift": Vector2(0.02, -0.026), "radius": 1.6, "speed": 0.3, "emerald": true},
		{"origin": Vector2(0.31, 0.54), "drift": Vector2(0.018, -0.024), "radius": 1.5, "speed": 0.35, "emerald": false},
		{"origin": Vector2(0.62, 0.42), "drift": Vector2(-0.016, -0.032), "radius": 1.6, "speed": 0.4, "emerald": false},
	]
	for index in presets.size():
		var item := presets[index].duplicate()
		item["phase"] = float(index) * 1.19
		_motes.append(item)

func _sync_stage_layout() -> void:
	if _stage == null or size.x < 1.0 or size.y < 1.0:
		return
	var stage_size := size * OVERSCAN
	_stage.size = stage_size
	var base_origin := (size - stage_size) * 0.5
	_stage.position = base_origin + _parallax_offset
	for entry in _bloom_nodes:
		var bloom_rect: ColorRect = entry["node"]
		var uv_pos: Vector2 = entry["uv"]
		var radius_px: float = float(entry["radius"]) * stage_size.x
		bloom_rect.size = Vector2(radius_px * 2.0, radius_px * 2.0)
		bloom_rect.position = Vector2(uv_pos.x * stage_size.x - radius_px, uv_pos.y * stage_size.y - radius_px)

func _process(delta: float) -> void:
	_elapsed += delta
	var stage_size := size * OVERSCAN
	var max_shift := (stage_size - size) * 0.42
	var target_norm := Vector2.ZERO
	if size.x > 1.0 and size.y > 1.0:
		var mouse_pos := get_local_mouse_position()
		target_norm = Vector2(
			clampf((mouse_pos.x / size.x - 0.5) * 2.0, -1.0, 1.0),
			clampf((mouse_pos.y / size.y - 0.5) * 2.0, -1.0, 1.0)
		)
	var breath := Vector2(sin(_elapsed * 0.34) * 5.0, cos(_elapsed * 0.27) * 3.0)
	var desired := Vector2(-target_norm.x * max_shift.x * 0.65, -target_norm.y * max_shift.y * 0.65) + breath
	_parallax_offset = _parallax_offset.lerp(desired, minf(1.0, delta * 3.0))
	var base_origin := (size - stage_size) * 0.5
	_stage.position = base_origin + _parallax_offset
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
		var glow_tint := Color(0.32, 0.94, 0.62, fade * 0.28) if is_emerald else Color(1.0, 0.72, 0.28, fade * 0.32)
		var core_tint := Color(0.75, 1.0, 0.86, fade * 0.92) if is_emerald else Color(1.0, 0.93, 0.74, fade * 0.95)
		_mote_layer.draw_circle(pos, radius * 3.2, glow_tint)
		_mote_layer.draw_circle(pos, radius, core_tint)
