extends WorldEnvironment

var sky_material := ShaderMaterial.new()
var sun := DirectionalLight3D.new()
var edge := DirectionalLight3D.new()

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
	environment.fog_enabled = true
	environment.fog_sky_affect = 0.07
	environment.fog_light_energy = 0.48
	environment.ssao_enabled = true
	environment.ssao_radius = 0.78
	environment.ssao_intensity = 2.4
	environment.ssao_power = 1.65
	add_child(sun)
	add_child(edge)
	sun.shadow_enabled = true
	sun.light_specular = 0.16
	edge.light_specular = 0.0
	sun.directional_shadow_max_distance = 42.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_normal_bias = 0.7
	sun.shadow_bias = 0.045
	edge.rotation_degrees = Vector3(-32, 155, 0)
	sun.rotation_degrees = Vector3(-39,-44,0)
	village()

func village() -> void:
	sky_material.set_shader_parameter(&"village", true)
	environment.tonemap_exposure = 0.56
	environment.ambient_light_energy = 0.56
	environment.ambient_light_color = Color("90adcf")
	environment.fog_light_color = Color("415066")
	environment.fog_density = 0.018
	sun.rotation_degrees = Vector3(-36,-46,0)
	sun.light_color = Color("e2d4bf")
	sun.light_energy = 0.46
	edge.light_color = Color("9bc3e3")
	edge.light_energy = 0.57

func night(daylight: float) -> void:
	sky_material.set_shader_parameter(&"village", false)
	sky_material.set_shader_parameter(&"daylight", daylight)
	environment.tonemap_exposure = lerpf(0.79, 0.73, daylight)
	environment.ambient_light_energy = lerpf(0.56, 0.65, daylight)
	environment.ambient_light_color = Color("92b6d2").lerp(Color("e5c4ba"), daylight)
	environment.fog_light_color = Color("31506a").lerp(Color("b48679"), daylight)
	environment.fog_density = lerpf(0.017, 0.013, daylight)
	sun.rotation_degrees = Vector3(-42 + daylight * 20.0, -135, 0)
	sun.light_color = Color("b5dbff").lerp(Color("ffc080"), daylight)
	sun.light_energy = lerpf(0.92, 1.53, daylight)
	edge.rotation_degrees = Vector3(-38,32,0)
	edge.light_color = Color("a6c2f1")
	edge.light_energy = 0.28
