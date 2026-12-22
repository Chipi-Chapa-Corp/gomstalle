extends WorldEnvironment

const Painter := preload("look/painter.gd")

const NIGHT_TONE := Color(0.1, 0.34, 0.74)
const DAWN_TONE := Color(0.5, 0.33, 0.62)

var sky_material := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var edge := DirectionalLight3D.new()
var haze := ShaderMaterial.new()
var canopy := MeshInstance3D.new()
var vapor := FogVolume.new()
var key := SpotLight3D.new()
var accent := SpotLight3D.new()
var back := SpotLight3D.new()
var painter: Painter
var _daylight := -1.0
var _keen := false

func _ready() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	sky_material.shader = preload("sky/dusk.gdshader")
	environment.sky = Sky.new()
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_128
	environment.sky.sky_material = sky_material
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	if RenderingServer.get_rendering_device():
		painter = Painter.new()
		compositor = Compositor.new()
		compositor.compositor_effects = [painter]
	environment.tonemap_white = 6.0
	environment.glow_enabled = true
	environment.glow_normalized = true
	environment.glow_intensity = 0.6
	environment.glow_bloom = 0.02
	environment.glow_hdr_threshold = 0.9
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	for level in 7:
		environment.set_glow_level(level, [0.0, 0.2, 0.6, 1.0, 1.0, 0.8, 0.4][level])
	environment.adjustment_saturation = 1.1
	environment.adjustment_contrast = 1.06
	environment.volumetric_fog_albedo = Color("bfcfe1")
	environment.volumetric_fog_anisotropy = 0.11
	environment.volumetric_fog_gi_inject = 0.0
	environment.volumetric_fog_length = 28.0
	environment.volumetric_fog_detail_spread = 1.48
	environment.volumetric_fog_sky_affect = 0.94
	environment.volumetric_fog_temporal_reprojection_enabled = false
	environment.fog_enabled = true
	environment.fog_depth_begin = 5.0
	environment.fog_depth_end = 64.0
	environment.fog_depth_curve = 0.62
	environment.ssao_radius = 0.54
	environment.ssao_intensity = 2.4
	environment.ssao_power = 1.65
	environment.ssao_detail = 0.64
	environment.ssao_light_affect = 0.16
	add_child(sun)
	add_child(edge)
	add_child(key)
	add_child(accent)
	add_child(back)
	back.light_volumetric_fog_energy = 1.5
	key.shadow_enabled = true
	key.light_specular = 0.2
	accent.light_specular = 0.3
	vapor.size = Vector3(69, 20, 60)
	vapor.position.y = 8.0
	haze.shader = preload("shafts.gdshader")
	vapor.material = haze
	add_child(vapor)
	var leaves := ShaderMaterial.new()
	leaves.shader = preload("canopy.gdshader")
	var crown := PlaneMesh.new()
	crown.size = Vector2(96, 96)
	crown.material = leaves
	canopy.mesh = crown
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(canopy)
	sun.shadow_enabled = true
	sun.light_specular = 0.16
	edge.light_specular = 0.0
	edge.light_volumetric_fog_energy = 0.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.25
	sun.directional_shadow_max_distance = 42.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_normal_bias = 0.5
	sun.shadow_bias = 0.032
	sun.shadow_blur = 1.3

func village(deck: Vector3) -> void:
	_daylight = -1.0
	canopy.hide()
	vapor.hide()
	environment.ssao_enabled = true
	_aim(key, deck + Vector3(-0.2, 2.1, 5.6), deck + Vector3(2.1, 0.5, 2.5), Color("ffb877"), 13.0, 9.0, 34.0)
	_aim(accent, deck + Vector3(5.4, 1.7, 4.6), deck + Vector3(2.4, 0.5, 2.4), Color("8fc0ff"), 5.0, 7.0, 42.0)
	_aim(back, deck + Vector3(-1.9, 4.4, -1.2), deck + Vector3(2.1, 0.4, 2.7), Color("a3c8ff"), 36.0, 10.0, 30.0)
	key.spot_angle_attenuation = 0.9
	key.light_volumetric_fog_energy = 0.1
	accent.shadow_enabled = false
	accent.light_volumetric_fog_energy = 0.0
	back.light_volumetric_fog_energy = 1.1
	sun.light_angular_distance = 0.0
	sky_material.set_shader_parameter(&"daylight", 0.0)
	environment.adjustment_enabled = true
	environment.volumetric_fog_density = 0.03
	environment.volumetric_fog_enabled = true
	environment.tonemap_exposure = 0.78
	environment.ambient_light_energy = 0.2
	environment.ambient_light_color = Color("4f7cb8")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.fog_aerial_perspective = 0.0
	environment.fog_height_density = 0.0
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_sky_affect = 0.07
	environment.fog_light_energy = 0.6
	environment.fog_light_color = Color("2f4d78")
	environment.fog_density = 0.03
	sun.rotation_degrees = Vector3(-36, -46, 0)
	sun.light_color = Color("a3c8ff")
	sun.light_energy = 0.5
	sun.light_volumetric_fog_energy = 0.9
	edge.rotation_degrees = Vector3(-32, 155, 0)
	edge.light_color = Color("86b4f2")
	edge.light_energy = 0.7

func larder(pantry: Vector3) -> void:
	_daylight = -1.0
	canopy.hide()
	vapor.hide()
	environment.ssao_enabled = true
	_aim(key, pantry + Vector3(1.4, 1.2, 4.2), pantry + Vector3(-1.4, 2.6, 0.0), Color("ffb06a"), 3.0, 8.0, 38.0)
	_aim(accent, pantry + Vector3(-3.6, 4.2, -3.6), pantry + Vector3(-1.2, 1.8, 0.2), Color("8fb8ff"), 18.0, 9.0, 28.0)
	key.spot_angle_attenuation = 1.8
	back.hide()
	accent.shadow_enabled = true
	accent.light_volumetric_fog_energy = 4.0
	key.light_volumetric_fog_energy = 1.0
	environment.volumetric_fog_density = 0.025
	sun.light_angular_distance = 0.2
	sky_material.set_shader_parameter(&"daylight", 0.0)
	environment.adjustment_enabled = false
	environment.volumetric_fog_enabled = true
	environment.tonemap_exposure = 0.78
	environment.ambient_light_energy = 0.12
	environment.ambient_light_color = Color("8a7a78")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.fog_aerial_perspective = 0.0
	environment.fog_height_density = 0.0
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_sky_affect = 0.0
	environment.fog_light_energy = 0.3
	environment.fog_light_color = Color("3a3038")
	environment.fog_density = 0.012
	sun.rotation_degrees = Vector3(-30, 158, 0)
	sun.light_color = Color("a9c4ff")
	sun.light_energy = 2.4
	sun.light_volumetric_fog_energy = 1.4
	edge.rotation_degrees = Vector3(-24, -28, 0)
	edge.light_color = Color("ffc48c")
	edge.light_energy = 0.2

func night(daylight: float, keen: bool) -> void:
	if daylight == _daylight and keen == _keen:
		return
	_daylight = daylight
	_keen = keen
	key.hide()
	accent.hide()
	back.hide()
	environment.volumetric_fog_density = 0.0
	canopy.show()
	vapor.show()
	environment.ssao_enabled = true
	environment.ssao_radius = 0.9
	environment.ssao_intensity = 1.6
	sun.light_angular_distance = 1.6
	sky_material.set_shader_parameter(&"daylight", daylight)
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.18
	environment.adjustment_saturation = 1.28
	environment.tonemap_exposure = lerpf(1.45 if keen else 1.2, 0.72, daylight)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("4a86d8").lerp(Color("c79fc0"), daylight)
	environment.ambient_light_energy = lerpf(0.55, 1.1, daylight)
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_sky_affect = 0.0
	environment.fog_aerial_perspective = 0.3
	environment.fog_light_energy = 0.62
	environment.fog_light_color = Color("2f5f8e").lerp(Color("dd9c78"), daylight)
	environment.fog_density = lerpf(0.94, 0.8, daylight)
	environment.fog_height = 0.4
	environment.fog_height_density = 0.0
	environment.volumetric_fog_enabled = true
	sun.rotation_degrees = Vector3(lerpf(-58, -38, daylight), -133, 0)
	var axis := sun.basis.z
	canopy.position = axis * (10.0 / axis.y)
	haze.set_shader_parameter(&"slope", Vector2(axis.x, axis.z) / axis.y)
	var dawn := Color("a3c8ff").lerp(Color("ffb788"), smoothstep(0.02, 0.56, daylight))
	sun.light_color = dawn.lerp(Color("ffbe83"), smoothstep(0.55, 1.0, daylight))
	sun.light_energy = lerpf(1.5, 7.0, daylight)
	sun.light_volumetric_fog_energy = lerpf(1.7, 2.0, daylight)
	edge.rotation_degrees = Vector3(-24, 47, 0).lerp(Vector3(-17, 26, 0), daylight)
	edge.light_color = Color("6fa0e0").lerp(Color("fbd0ac"), daylight)
	edge.light_energy = 0.4
	if painter:
		painter.cold = NIGHT_TONE.lerp(DAWN_TONE, daylight)
		painter.unify = lerpf(0.62, 0.42, daylight)

func _aim(lamp: SpotLight3D, origin: Vector3, focus: Vector3, tint: Color, energy: float, reach: float, angle: float) -> void:
	lamp.show()
	lamp.look_at_from_position(origin, focus)
	lamp.light_color = tint
	lamp.light_energy = energy
	lamp.spot_range = reach
	lamp.spot_angle = angle
