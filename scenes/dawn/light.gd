extends WorldEnvironment

var sky_material := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var edge := DirectionalLight3D.new()
var rim := DirectionalLight3D.new()
var haze := ShaderMaterial.new()
var canopy := MeshInstance3D.new()
var _daylight := -1.0

func _ready() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	sky_material.shader = preload("sky/dusk.gdshader")
	environment.sky = Sky.new()
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_128
	environment.sky.sky_material = sky_material
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.glow_enabled = false
	environment.adjustment_saturation = 0.9
	environment.volumetric_fog_albedo = Color("bfcfe1")
	environment.volumetric_fog_anisotropy = 0.11
	environment.volumetric_fog_density = 0.003
	environment.volumetric_fog_gi_inject = 0.0
	environment.volumetric_fog_length = 28.0
	environment.volumetric_fog_detail_spread = 1.48
	environment.volumetric_fog_sky_affect = 0.94
	environment.volumetric_fog_temporal_reprojection_enabled = false
	environment.fog_enabled = true
	environment.fog_depth_begin = 2.4
	environment.fog_depth_end = 29.0
	environment.fog_depth_curve = 1.25
	environment.ssao_enabled = true
	environment.ssao_radius = 0.54
	environment.ssao_intensity = 2.4
	environment.ssao_power = 1.65
	environment.ssao_detail = 0.64
	environment.ssao_light_affect = 0.16
	add_child(sun)
	add_child(edge)
	add_child(rim)
	var vapor := FogVolume.new()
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
	rim.light_cull_mask = 1 << 17
	rim.rotation_degrees = Vector3(-32, 63, 0)
	rim.light_color = Color("ffce91")
	rim.light_energy = 0.86
	rim.light_volumetric_fog_energy = 0.0
	rim.light_specular = 0.0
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
	sun.shadow_blur = 1.28
	village()

func village() -> void:
	_daylight = -1.0
	rim.hide()
	canopy.hide()
	sun.light_angular_distance = 0.0
	sky_material.set_shader_parameter(&"village", true)
	environment.adjustment_enabled = false
	environment.volumetric_fog_enabled = false
	environment.tonemap_exposure = 0.56
	environment.ambient_light_energy = 0.56
	environment.ambient_light_color = Color("90adcf")
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_sky_affect = 0.07
	environment.fog_light_energy = 0.48
	environment.fog_light_color = Color("415066")
	environment.fog_density = 0.018
	sun.rotation_degrees = Vector3(-36, -46, 0)
	sun.light_color = Color("e2d4bf")
	sun.light_energy = 0.46
	edge.rotation_degrees = Vector3(-32, 155, 0)
	edge.light_color = Color("9bc3e3")
	edge.light_energy = 0.57

func night(daylight: float) -> void:
	if daylight == _daylight:
		return
	_daylight = daylight
	rim.show()
	canopy.show()
	sun.light_angular_distance = 0.39
	sky_material.set_shader_parameter(&"village", false)
	sky_material.set_shader_parameter(&"daylight", daylight)
	environment.adjustment_enabled = true
	environment.tonemap_exposure = lerpf(0.77, 0.71, daylight)
	environment.ambient_light_energy = lerpf(0.55, 0.68, daylight)
	environment.ambient_light_color = Color("92b3e8").lerp(Color("adc0e0"), daylight)
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_sky_affect = 0.22
	environment.fog_light_energy = 0.41
	environment.fog_light_color = Color("5271a1").lerp(Color("df948b"), daylight)
	environment.fog_density = lerpf(0.81, 0.63, daylight)
	environment.volumetric_fog_enabled = true
	sun.rotation_degrees = Vector3(lerpf(-62, -38, daylight), -133, 0)
	var axis := sun.basis.z
	canopy.position = axis * (10.0 / axis.y)
	haze.set_shader_parameter(&"slope", Vector2(axis.x, axis.z) / axis.y)
	var dawn := Color("99baff").lerp(Color("ffb788"), smoothstep(0.02, 0.56, daylight))
	sun.light_color = dawn.lerp(Color("ffbe83"), smoothstep(0.55, 1.0, daylight))
	sun.light_energy = lerpf(6.6, 10.1, daylight)
	sun.light_volumetric_fog_energy = lerpf(1.38, 1.65, daylight)
	edge.rotation_degrees = Vector3(-17, 26, 0)
	edge.light_color = Color("fbd0ac")
	edge.light_energy = 0.39
