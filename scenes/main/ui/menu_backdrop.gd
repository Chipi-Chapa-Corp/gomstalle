class_name CastleMenuBackdrop
extends Node3D

const HERO := Vector3(0.0, 0.16, 3.0)
const CAMERA := Vector3(1.4, 1.62, 9.18)
const PREVIEW := Vector2(0.69, 0.738)
const MOON := Color("79ceff")
const WAX := Color("ffac56")

var _actor: Node3D
var _camera: Camera3D
var _key: OmniLight3D
var _rim: OmniLight3D
var _candles: OmniLight3D
var _animation: AnimationPlayer
var _pose: WardrobePose
var _elapsed := 0.0
var _turn := 0.0
var _framing_yaw := 0.0

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var library := load("res://assets/castle/frontispiece/noctuary.scn").instantiate() as Node3D
	library.position.z = HERO.z
	library.rotation.y = deg_to_rad(24.64)
	add_child(library)
	var carpet := MeshInstance3D.new()
	var runner := PlaneMesh.new()
	runner.size = Vector2(4.0, 19.8)
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://scenes/main/ui/star_carpet.gdshader")
	runner.material = fabric
	carpet.mesh = runner
	carpet.position.y = 0.15
	add_child(carpet)
	var motes := preload("res://scenes/world/fire_dust.gd").new(Vector3(1.2, 1.7, 0.7), 16, Color(1.0, 0.72, 0.29, 0.22))
	motes.position = Vector3(0.0, 1.7, 0.3)
	add_child(motes)
	var atmosphere := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("162542")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("8099c7")
	environment.ambient_light_energy = 0.19
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.04
	environment.glow_enabled = true
	environment.glow_intensity = 0.76
	environment.glow_bloom = 0.01
	environment.ssao_enabled = true
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color("374c80")
	environment.fog_depth_begin = 7.0
	environment.fog_depth_end = 17.0
	environment.fog_density = 0.44
	atmosphere.environment = environment
	add_child(atmosphere)
	var window := SpotLight3D.new()
	add_child(window)
	window.position = library.to_global(Vector3(3.43, 3.17, -4.49))
	window.look_at(library.to_global(Vector3(-0.67, 0.14, -1.35)))
	window.spot_range = 9
	window.spot_angle = 32
	window.light_color = MOON
	window.light_energy = 4.3
	_key = _light(HERO + Vector3(-1.85, 2.6, 1.55), Color("ffcd9e"), 2.6, 4.5)
	_key.shadow_enabled = true
	_rim = _light(HERO + Vector3(1.3, 2.3, -1.3), MOON, 4.0, 3.5)
	_rim.light_cull_mask = 1
	_candles = _light(library.to_global(Vector3(-1.33, 1.41, -0.593)), WAX, 0.72, 2.41)
	_light(library.to_global(Vector3(2.024, 1.99, -0.964)), WAX, 0.53, 2.23)
	_light(library.to_global(Vector3(-1.265, 2.906, -1.835)), WAX, 0.47, 2.13)
	_light(library.to_global(Vector3(0.188, 1.443, -5.74)), WAX, 0.68, 2.25)
	_light(library.to_global(Vector3(3.21, 3.04, -3.45)), MOON, 1.8, 4.5)
	_camera = Camera3D.new()
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 6.8
	lens.dof_blur_far_transition = 5.7
	lens.dof_blur_amount = 0.022
	_camera.attributes = lens
	_camera.position = CAMERA
	add_child(_camera)
	_camera.make_current()
	get_viewport().size_changed.connect(_compose)
	_actor = load("res://assets/models/Skeleton_Minion.glb").instantiate()
	_actor.position = HERO
	add_child(_actor)
	_animation = _actor.get_node("AnimationPlayer")
	_animation.get_animation(&"Idle").loop_mode = Animation.LOOP_LINEAR
	_animation.play(&"Idle")
	_pose = WardrobePose.new()
	_actor.get_node("Rig/Skeleton3D").add_child(_pose)
	_compose()

func _compose() -> void:
	var size := get_viewport().get_visible_rect().size
	var tangent := tan(deg_to_rad(18.0 if _pose.hunter else 17.0)) * maxf(1.0, 1.6 / size.aspect())
	_camera.fov = rad_to_deg(2.0 * atan(tangent))
	var ray := _camera.project_local_ray_normal(size * PREVIEW)
	var direction := CAMERA.direction_to(HERO)
	_framing_yaw = asin(ray.x / direction.slide(Vector3.UP).length())
	_camera.rotation.x = atan2(-ray.y, -ray.z) + asin(direction.y / ray.slide(Vector3.RIGHT).length())
	_camera.rotation.y = atan2(-direction.x, -direction.z) + _framing_yaw

func preview_outfit(hunter: bool, outfit_index: int) -> void:
	if not _actor:
		return
	CharacterLooks.dress_preview(_actor, hunter, outfit_index)
	_pose.hunter = hunter
	_pose.outfit_index = outfit_index
	_compose()
	_rim.light_color = Color("ff6139") if hunter else MOON
	_actor.rotation.y = -0.75
	_turn = 1.0

func _process(delta: float) -> void:
	_elapsed += delta
	_turn = move_toward(_turn, 0.0, delta * 2.4)
	var viewport := get_viewport()
	var cursor := viewport.get_mouse_position().x / viewport.get_visible_rect().size.x
	var yaw := -0.12 + (cursor - 0.6) * 0.8 - 0.6 * _turn * _turn
	_actor.rotation.y = lerp_angle(_actor.rotation.y, yaw, 1.0 - exp(-6.0 * delta))
	_camera.position.x = CAMERA.x + sin(_elapsed * 0.24) * 0.13
	_camera.rotation.y = atan2(_camera.position.x - HERO.x, _camera.position.z - HERO.z) + _framing_yaw
	var flicker := 0.07 * sin(6.0 * _elapsed) + 0.045 * sin(14.2 * _elapsed)
	_key.light_energy = 2.6 + flicker
	_candles.light_energy = 0.72 + flicker

func _light(location: Vector3, color: Color, power: float, radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = location
	light.light_color = color
	light.light_energy = power
	light.omni_range = radius
	add_child(light)
	return light
