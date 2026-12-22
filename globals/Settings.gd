extends Node

enum Quality { SMOOTH, BALANCED, BEAUTIFUL }

const SAVE_PATH := "user://settings.cfg"
const RESOLUTION: Array[float] = [0.6, 0.8, 1.0]
const SMOOTHING: Array[Viewport.MSAA] = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
const DETAIL: Array[float] = [3.0, 2.2, 1.0]
const SHADOWS: Array[RenderingServer.ShadowQuality] = [RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM]
const CREASES: Array[RenderingServer.EnvironmentSSAOQuality] = [RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM]

var player_name := "Wanderer"
var master_volume := 0.75
var fullscreen := false
var preferred_role := 0
var outfit_index := 0
var quality := Quality.BALANCED
var look_speed := 1.0
var calm_camera := false
var large_interface := false

func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		player_name = config.get_value("player", "name", player_name)
		outfit_index = config.get_value("player", "outfit", outfit_index)
		master_volume = config.get_value("audio", "volume", master_volume)
		fullscreen = config.get_value("display", "fullscreen", fullscreen)
		quality = config.get_value("display", "quality", quality)
		large_interface = config.get_value("display", "large_interface", large_interface)
		look_speed = config.get_value("camera", "look_speed", look_speed)
		calm_camera = config.get_value("camera", "calm", calm_camera)
	apply()

func apply() -> void:
	AudioServer.set_bus_volume_linear(0, master_volume)
	var window := get_window()
	window.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if quality < Quality.BEAUTIFUL else Viewport.SCALING_3D_MODE_BILINEAR
	window.scaling_3d_scale = RESOLUTION[quality]
	window.msaa_3d = SMOOTHING[quality]
	window.mesh_lod_threshold = DETAIL[quality]
	RenderingServer.directional_soft_shadow_filter_set_quality(SHADOWS[quality])
	RenderingServer.positional_soft_shadow_filter_set_quality(SHADOWS[quality])
	RenderingServer.environment_set_ssao_quality(CREASES[quality], true, 0.5, 2, 50.0, 300.0)
	window.content_scale_factor = 1.15 if large_interface else 1.0
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func save() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "name", player_name)
	config.set_value("player", "outfit", outfit_index)
	config.set_value("audio", "volume", master_volume)
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("display", "quality", quality)
	config.set_value("display", "large_interface", large_interface)
	config.set_value("camera", "look_speed", look_speed)
	config.set_value("camera", "calm", calm_camera)
	config.save(SAVE_PATH)
