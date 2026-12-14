extends Node3D

const STONE := preload("res://scenes/world/slate.gdshader")
const ASHLAR := preload("res://scenes/world/ashlar.gdshader")
const ENAMEL := preload("res://assets/castle/tracery/enamel.gdshader")
const FLICKER_RATE := 1.0 / 24.0
var _cutaways: Array[ShaderMaterial] = []
var _candles: Array[OmniLight3D] = []
var _power := PackedFloat32Array()
var _elapsed := 0.0
var _next_flicker := 0.0

func _ready() -> void:
	var scenery := get_parent().get_node("CastleDressing") as Node3D
	var moon := scenery.get_node("Moonlight") as DirectionalLight3D
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 36.0
	moon.shadow_blur = 1.65
	moon.light_color = Color("86a8cf")
	moon.light_energy = 0.48
	moon.rotation_degrees = Vector3(-48, -32, 0)
	moon.light_angular_distance = 0.0
	var environment: Environment = get_parent().get_node("WorldEnvironment").environment
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.055
	environment.glow_hdr_threshold = 1.0
	environment.tonemap_exposure = 1.14
	environment.ssao_radius = 0.85
	environment.ssao_intensity = 2.25
	environment.ssao_light_affect = 0.5
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 0.98
	environment.fog_density = 0.003
	environment.fog_light_color = Color("192538")
	var grain := _finish_slates(scenery.get_node("Floors"))
	_cutaways.append_array(preload("res://scenes/world/reading_hall.gd").install(scenery))
	preload("res://scenes/world/gatehouse.gd").install(scenery)
	preload("res://scenes/world/grounds.gd").install(scenery)
	preload("res://scenes/world/masonry.gd").install(scenery)
	preload("res://scenes/world/furnishings.gd").install(scenery)
	preload("res://scenes/world/stonework.gd").install(scenery)
	_prepare_cutaways(scenery, grain)
	for light: OmniLight3D in scenery.find_children("*", "OmniLight3D", true, false):
		if light.light_bake_mode != Light3D.BAKE_STATIC or light.name == &"RoomFill":
			continue
		light.distance_fade_enabled = true
		light.distance_fade_begin = 26
		light.distance_fade_length = 9
		light.light_bake_mode = Light3D.BAKE_DISABLED
		light.light_energy *= 0.34
		light.omni_attenuation = 0.72
		if light.light_color.r > light.light_color.b:
			light.light_color = light.light_color.lerp(Color("ff994d"), 0.5)
			_candles.append(light)
			_power.append(light.light_energy)

func _finish_slates(floors: Node3D) -> NoiseTexture2D:
	var grain := FastNoiseLite.new()
	grain.frequency = 0.025
	grain.fractal_octaves = 6
	var texture := NoiseTexture2D.new()
	texture.noise = grain
	texture.seamless = true
	var slate := ShaderMaterial.new()
	slate.shader = STONE
	slate.set_shader_parameter(&"grain", texture)
	slate.set_shader_parameter(&"palette", floors.get_child(0).mesh.surface_get_material(0).albedo_texture)
	for tile: MeshInstance3D in floors.get_children():
		tile.material_override = slate
	return texture

func _prepare_cutaways(scenery: Node3D, grain: NoiseTexture2D) -> void:
	var architecture: GridMap = scenery.get_node("Architecture")
	var palette_shaders := {}
	for mesh in architecture.get_bake_meshes():
		if not mesh is ArrayMesh:
			continue
		for surface in mesh.get_surface_count():
			var source: Material = mesh.surface_get_material(surface)
			if source is ShaderMaterial:
				if not _cutaways.has(source):
					_cutaways.append(source)
				continue
			var palette: Texture2D = source.albedo_texture
			if not palette_shaders.has(palette):
				var wall := ShaderMaterial.new()
				wall.shader = ASHLAR
				wall.set_shader_parameter(&"palette", palette)
				wall.set_shader_parameter(&"grain", grain)
				wall.set_shader_parameter(&"masonry", true)
				palette_shaders[palette] = wall
				_cutaways.append(wall)
			mesh.surface_set_material(surface, palette_shaders[palette])
	var beams := ShaderMaterial.new()
	beams.shader = ASHLAR
	beams.set_shader_parameter(&"tint", CastleDressing.TIMBER)
	_cutaways.append(beams)
	for room in scenery.get_children():
		if not room.has_meta("room_bounds"):
			continue
		for trim in room.get_children():
			if trim is MeshInstance3D and trim.position.y > 3.0:
				var wood := trim.get_active_material(0) as StandardMaterial3D
				if wood and wood.albedo_color.is_equal_approx(CastleDressing.TIMBER):
					trim.material_override = beams
	for detail: MeshInstance3D in scenery.get_node("Cloister").find_children("*", "MeshInstance3D", true, false):
		var enamel := detail.get_active_material(0) as ShaderMaterial
		if enamel and enamel.shader == ENAMEL and not _cutaways.has(enamel):
			_cutaways.append(enamel)

func _focus(camera: Camera3D) -> void:
	var player := camera.get_parent() as CharacterBody3D
	if not player:
		return
	var camera_control: CharacterCameraUtils = player.camera_utils
	var target: Vector3 = camera_control.camera_override_target if camera_control.camera_override_active else camera_control.focus_position()
	var center := target + Vector3.UP * (0.65 if camera_control.camera_override_active else 1.0)
	var sightline := center.direction_to(camera.global_position)
	var focus := Vector4(center.x, center.y, center.z, 2.75 if camera_control.camera_override_active else 3.3)
	for material in _cutaways:
		material.set_shader_parameter(&"focus", focus)
		material.set_shader_parameter(&"sightline", sightline)

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	_focus(camera)
	_elapsed += delta
	if _elapsed < _next_flicker:
		return
	_next_flicker = _elapsed + FLICKER_RATE
	for index in _candles.size():
		var candle := _candles[index]
		if candle.global_position.distance_squared_to(camera.global_position) > 1225.0:
			continue
		var phase := _elapsed * 5.2 + index * 3.26
		candle.light_energy = _power[index] * (1.0 + 0.065 * sin(phase) + 0.04 * sin(phase * 2.7))
