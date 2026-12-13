extends SubViewportContainer

const Pose := preload("res://theme/castle/gathering_pose.gd")
const Dust := preload("res://scenes/world/fire_dust.gd")
const CAMERA := Vector3(0, 2.06, 7.6)
const PITCH := -0.105
const SPACING := 1.22
const MIN_HEIGHT := 3.48
const WAX := Color("ff9f4b")
const MOON := Color("75beff")

var _scene := SubViewport.new()
var _camera := Camera3D.new()
var _miniature: Node3D
var _seats: Array[Node3D] = []
var _poses: Array[Pose] = []
var _fire: Array[OmniLight3D] = []
var _time := 0.0

func _ready() -> void:
	stretch = true
	CastleTheme.full_rect(self)
	_scene.own_world_3d = true
	_scene.msaa_3d = Viewport.MSAA_2X
	add_child(_scene)
	get_viewport().disable_3d = true
	var hall := load("res://assets/castle/gathering.scn").instantiate() as Node3D
	_scene.add_child(hall)
	_miniature = hall.get_node("Miniature")
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("101733")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("637fbd")
	air.ambient_light_energy = 0.091
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_exposure = 0.94
	air.glow_enabled = true
	air.glow_intensity = 0.67
	air.glow_bloom = 0.0
	air.ssao_enabled = true
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_DEPTH
	air.fog_depth_begin = 7.7
	air.fog_depth_end = 12.2
	air.fog_light_color = Color("354674")
	air.fog_density = 0.28
	_camera.environment = air
	var lens := CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 7.85
	lens.dof_blur_far_transition = 4.57
	lens.dof_blur_near_enabled = true
	lens.dof_blur_near_distance = 5.4
	lens.dof_blur_near_transition = 0.88
	lens.dof_blur_amount = 0.023
	_camera.attributes = lens
	_camera.position = CAMERA
	_camera.rotation.x = PITCH
	_scene.add_child(_camera)
	var motes := Dust.new(Vector3(3.53, 1.69, 1.61), 151, Color(1.0, 0.69, 0.28, 0.56))
	motes.position = Vector3(0, 1.05, 0)
	_scene.add_child(motes)
	var sparks := Dust.new(Vector3(0.27, 0.06, 0.27), 26, Color(0.13, 0.83, 1.0, 0.88))
	sparks.position = Vector3(0, 0.74, 1.48)
	sparks.lifetime = 2.3
	_scene.add_child(sparks)
	_light(Vector3(-1.6, 3.47, 2.43), Color("ffcb93"), 2.72, 5.7).shadow_enabled = true
	_light(Vector3(0, 3.17, -1.32), MOON, 5.5, 5.7).light_cull_mask = 1
	_light(Vector3(0, 1.33, 1.4), Color("59ddff"), 0.36, 1.83)
	for side in [-1, 1]:
		_light(Vector3(2.64 * side, 2.52, -0.16), MOON, 2.96, 3.66).light_cull_mask = 1
		_fire.append(_light(Vector3(1.23 * side, 1.09, 1.84), WAX, 0.36, 2.63))
		_light(Vector3(2.03 * side, 2.52, -2.34), WAX, 0.41, 2.06)
		_light(Vector3(3.91 * side, 2.46, -1.23), WAX, 0.48, 2.86)
	var model := load("res://assets/models/Skeleton_Minion.glb") as PackedScene
	for slot in GameState.target_player_count:
		var seat := model.instantiate() as Node3D
		var offset := slot - (GameState.target_player_count - 1) * 0.5
		var depth := 0.255 * offset * offset
		var lift := 0.14 if slot % 2 == 0 else 0.29
		seat.position = Vector3(SPACING * offset * (1.0 - depth / CAMERA.z), lift, depth)
		seat.rotation.y = -offset * 0.243
		seat.hide()
		_scene.add_child(seat)
		var animation := seat.get_node("AnimationPlayer") as AnimationPlayer
		animation.get_animation(&"Idle").loop_mode = Animation.LOOP_LINEAR
		animation.play(&"Idle")
		animation.seek(slot * 0.27)
		var pose := Pose.new(slot, seat.rotation.y)
		seat.get_node("Rig/Skeleton3D").add_child(pose)
		_seats.append(seat)
		_poses.append(pose)
	resized.connect(_compose)
	_compose()

func _compose() -> void:
	var height := maxf(MIN_HEIGHT, SPACING * (_seats.size() + 0.26) / size.aspect())
	_camera.fov = rad_to_deg(2.0 * atan(0.5 * height / CAMERA.z))

static func seat_width(extent: Vector2) -> float:
	return minf(extent.x / (GameState.target_player_count + 0.26), extent.y * SPACING / MIN_HEIGHT)

func clear_seat(slot: int) -> void:
	_seats[slot].hide()
	_poses[slot].peer_id = 0

func dress(slot: int, outfit: int, peer_id: int) -> void:
	var actor := _seats[slot]
	var pose := _poses[slot]
	if pose.peer_id == peer_id and pose.outfit_index == outfit:
		return
	if pose.peer_id != peer_id:
		pose.welcome(peer_id)
	pose.outfit_index = outfit
	CharacterLooks.dress_preview(actor, false, outfit)
	actor.show()

func _light(point: Vector3, hue: Color, strength: float, radius: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = point
	lamp.light_color = hue
	lamp.light_energy = strength
	lamp.omni_range = radius
	_scene.add_child(lamp)
	return lamp

func _process(delta: float) -> void:
	_time += delta
	_miniature.rotation.y = 0.34 * _time
	_camera.position.x = 0.16 * sin(_time * 0.38)
	_camera.rotation.y = atan2(_camera.position.x, CAMERA.z)
	for index in _fire.size():
		var flicker := _time * 6.1 + index * 5.32
		_fire[index].light_energy = 0.36 + 0.041 * sin(flicker) + 0.023 * sin(flicker * 2.11)
	var mouse := get_local_mouse_position()
	var width := seat_width(size)
	var hover := floori((mouse.x - size.x * 0.5) / width + _seats.size() * 0.5)
	for index in _poses.size():
		_poses[index].attention = hover == index and mouse.y > size.y * 0.23 and mouse.y < size.y * 0.8

func _exit_tree() -> void:
	get_viewport().disable_3d = false
