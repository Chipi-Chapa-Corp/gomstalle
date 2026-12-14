extends CharacterBody3D

@onready var forces := CharacterForces.new(self)
@onready var movement := CharacterMovement.new(self)
@onready var hunter_power := HunterPower.new(self)
@onready var interactions := CharacterInteractions.new(self)
@onready var actions := CharacterActions.new(self)
@onready var looks := CharacterLooks.new(self)
@onready var sight := HunterSight.new(self)
@onready var pose := CharacterPose.new(self)
@onready var camera_utils := CharacterCameraUtils.new(self)
@onready var portal_indicator_utils := CharacterPortalIndicatorUtils.new(self)

@onready var inventory := CharacterInventory.new(self)

@export var hud: Control
@export var inventory_wood_label: Label
@export var wall_through_material_override: Material
@export var hider_parts: Node3D
@export var hunter_parts: Node3D
@export var hand: RemoteTransform3D
@export var camera: Camera3D
@export var anim_tree: AnimationTree
@export var model: Node3D
@export var label: Label3D
@export var stamina_bar: TextureProgressBar
@export var cooldown_timer: Timer
@export var attack_cooldown_timer: Timer
@export var ability_cooldown_timer: Timer
@export var jump_landing_timer: Timer
@export var attack_hitbox: Area3D
@export var stun_effect: Sprite3D
@export var regular_collider: CollisionShape3D
@export var dash_collider: CollisionShape3D
@export var movement_audio_player: AudioStreamPlayer3D
@export var attack_audio_player: AudioStreamPlayer3D
@export var surface_ray: RayCast3D

@export var camera_damping_time_constant: float = 0.15

@export var portal_indicator: Node3D
@export var portal_indicator_through_walls: MeshInstance3D
@export var portal_indicator_distance: float = 1.1
@export var portal_indicator_height_offset: float = 0.03
@export var portal_indicator_turn_speed: float = 10.0
@export var portal_indicator_player_occlusion_radius: float = 0.5

@onready var playback = anim_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback

@onready var space := get_world_3d().direct_space_state
@onready var player_name

@export var hunter_color: Color = Color("e2a08b")
@export var hider_color: Color = Color("c8deca")
@export var dead_color: Color = Color(0, 0, 0, 1)
@export var interact_on_layer: int = 5
@export var interact_radius: float = 1.6
@export var max_interact_results: int = 8

var attack_time: float = 0.24
var jump_height: float = 6.6
var dash_speed: float = 13.0
var dash_duration: float = 0.65

var audio_listener: AudioListener3D

var is_bot := false
var bot_controller: CastleBotController

var peer_id: int
var is_hunter := false

const base_move_speed = 6.0
const run_move_speed = 8.0
const max_stamina = 50
const stamina_usage = 10
const stamina_regen = 5

const NETWORK_SYNC_INTERVAL := 0.05
const POSITION_SYNC_EPSILON_SQ := 0.0001
const YAW_SYNC_EPSILON := 0.005
const BLEND_SYNC_EPSILON := 0.01
const REMOTE_INTERPOLATION_SPEED := 16.0
const REMOTE_SNAP_DISTANCE_SQ := 16.0
const MAX_STUN_DURATION := 5.0

var dash := 0.0
var current_move_speed = base_move_speed
var stamina: float = max_stamina
var is_stunned := false
var is_dead := false
var is_crouching := false
var is_concealed := false
var task_focus: Node3D
var _attack_started_msec := -10000

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

var portal_indicator_yaw: float = 0.0

var INTERACT_MASK := 1 << (interact_on_layer - 1)

var interact_shape := SphereShape3D.new()
var interact_query_params := PhysicsShapeQueryParameters3D.new()

var item: PhysicsBody3D
var closest_item: PhysicsBody3D
var animation_velocity: Vector3 = Vector3.ZERO
var movement_state_blend: float = 0.0

var _sync_accumulator: float = 0.0
var _last_synced_position: Vector3 = Vector3.ZERO
var _last_synced_yaw: float = 0.0
var _last_synced_plane_blend: Vector2 = Vector2.ZERO
var _last_synced_run_amount: float = 0.0
var _has_pending_settle: bool = false

var _remote_target_position: Vector3 = Vector3.ZERO
var _remote_target_yaw: float = 0.0
var _remote_target_plane_blend: Vector2 = Vector2.ZERO
var _remote_target_run_amount: float = 0.0
var _remote_current_plane_blend: Vector2 = Vector2.ZERO
var _remote_current_run_amount: float = 0.0

func _on_before_spawn(data: Dictionary) -> void:
	peer_id = data["peer_id"]
	is_bot = data.get("is_bot", false)
	set_multiplayer_authority(1 if is_bot else peer_id)
	position = data["position"]

func _ready() -> void:
	for helper in [forces, movement, interactions, actions, looks, camera_utils, portal_indicator_utils, inventory, sight, hunter_power]:
		helper.name = helper.get_script().get_global_name()
		add_child(helper)
	model.get_node("Skeleton3D").add_child(pose)
	assert(camera != null)
	assert(portal_indicator != null)
	assert(portal_indicator_through_walls != null)
	hud.visible = is_local_player()
	if is_bot:
		bot_controller = CastleBotController.new(self)
	hand.transform = Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(-90.0), deg_to_rad(-90.0))), Vector3(0.35, 0, -0.7))
	camera_utils.initialize(deg_to_rad(45.0))
	label.text = NetworkManager.get_player_name(peer_id)
	NetworkManager.peer_list_changed.connect(_on_peer_names_changed)
	if is_local_player():
		camera.set_as_top_level(true)
		camera.make_current()
		audio_listener = AudioListener3D.new()
		add_child(audio_listener)
		audio_listener.position = Vector3.UP * 1.1
		audio_listener.make_current()
		camera_utils.snap_to_character()
		label.visible = false
		set_process(false)
		_last_synced_position = position
		_last_synced_yaw = model.rotation.y
	else:
		camera.current = false
		set_physics_process(is_bot and multiplayer.is_server())
		set_process_input(false)
		_remote_target_position = position
		_remote_target_yaw = model.rotation.y
	portal_indicator.top_level = true
	portal_indicator.visible = false
	portal_indicator_through_walls.visible = false

	attack_hitbox.monitoring = false

	GameState.state_changed.connect(_on_game_state_changed)
	GameState.round_changed.connect(_on_round_changed)

	interact_shape.radius = interact_radius
	interact_query_params.shape = interact_shape
	interact_query_params.collision_mask = INTERACT_MASK
	interact_query_params.collide_with_bodies = true
	interact_query_params.collide_with_areas = false
	interact_query_params.exclude = [self]

	if is_local_player():
		looks.enable_wall_highlights(hunter_parts)
		looks.enable_wall_highlights(hider_parts)
	if GameState.game_state in [GameState.State.HIDING, GameState.State.STARTED]:
		_on_game_started(GameState.hunter_peer_id)
	add_child(ChaseEffects.new())

func _on_peer_names_changed(_peers: Array[Dictionary]) -> void:
	label.text = NetworkManager.get_player_name(peer_id)

func _physics_process(delta: float) -> void:
	if GameState.escaped_peer_ids.has(peer_id):
		velocity = Vector3.ZERO
		if is_local_player():
			camera_utils.update(delta)
		return
	if not is_instance_valid(item):
		item = null
		anim_tree.set("parameters/IW/Hold_B/blend_amount", 0.0)

	forces.handle(delta)
	var can_process_input = not is_stunned and not is_dead and not GameState.is_paused and GameState.can_player_act(peer_id)
	if can_process_input and not GameState.portal_cinematic_active:
		if bot_controller:
			bot_controller.handle(delta)
		else:
			actions.handle(delta)
			movement.handle(delta)
			interactions.handle(delta)
		pose.face_focus(delta)
	else:
		actions.cancel_attack()
		movement.handle_input_locked(delta)

	move_and_slide()
	movement.finish_physics(delta)
	if is_local_player():
		camera_utils.update(delta)
	_sync_kinematics_if_needed(delta)

func _process(delta: float) -> void:
	if is_multiplayer_authority():
		return
	var blend_weight := 1.0 - exp(-REMOTE_INTERPOLATION_SPEED * delta)
	if position.distance_squared_to(_remote_target_position) > REMOTE_SNAP_DISTANCE_SQ:
		position = _remote_target_position
	else:
		position = position.lerp(_remote_target_position, blend_weight)
	model.rotation.y = lerp_angle(model.rotation.y, _remote_target_yaw, blend_weight)
	_remote_current_plane_blend = _remote_current_plane_blend.lerp(_remote_target_plane_blend, blend_weight)
	_remote_current_run_amount = lerpf(_remote_current_run_amount, _remote_target_run_amount, blend_weight)
	anim_tree.set("parameters/IW/Walk/blend_position", (_remote_current_plane_blend * run_move_speed / base_move_speed).limit_length(1.0))
	anim_tree.set("parameters/IW/Run/blend_position", _remote_current_plane_blend)
	anim_tree.set("parameters/IW/MovementState/blend_amount", _remote_current_run_amount)
	movement.update_stride()

func _sync_kinematics_if_needed(delta: float) -> void:
	if multiplayer.get_peers().is_empty():
		return
	_sync_accumulator += delta
	if _sync_accumulator < NETWORK_SYNC_INTERVAL:
		return
	_sync_accumulator = 0.0
	var current_yaw := model.rotation.y
	var plane_blend: Vector2 = anim_tree.get("parameters/IW/Run/blend_position")
	var position_changed := position.distance_squared_to(_last_synced_position) > POSITION_SYNC_EPSILON_SQ
	var yaw_changed := absf(angle_difference(_last_synced_yaw, current_yaw)) > YAW_SYNC_EPSILON
	var plane_changed := plane_blend.distance_squared_to(_last_synced_plane_blend) > BLEND_SYNC_EPSILON * BLEND_SYNC_EPSILON
	var run_changed := absf(movement_state_blend - _last_synced_run_amount) > BLEND_SYNC_EPSILON
	if position_changed or yaw_changed or plane_changed or run_changed:
		_last_synced_position = position
		_last_synced_yaw = current_yaw
		_last_synced_plane_blend = plane_blend
		_last_synced_run_amount = movement_state_blend
		_has_pending_settle = true
		_receive_kinematics.rpc(position, current_yaw, plane_blend, movement_state_blend)
	elif _has_pending_settle:
		_has_pending_settle = false
		_receive_kinematics_settled.rpc(position, current_yaw, plane_blend, movement_state_blend)

@rpc("authority", "call_remote", "unreliable_ordered")
func _receive_kinematics(target_position: Vector3, target_yaw: float, target_plane_blend: Vector2, target_run_amount: float) -> void:
	_remote_target_position = target_position
	_remote_target_yaw = target_yaw
	_remote_target_plane_blend = target_plane_blend
	_remote_target_run_amount = target_run_amount

@rpc("authority", "call_remote", "reliable")
func _receive_kinematics_settled(target_position: Vector3, target_yaw: float, target_plane_blend: Vector2, target_run_amount: float) -> void:
	_remote_target_position = target_position
	_remote_target_yaw = target_yaw
	_remote_target_plane_blend = target_plane_blend
	_remote_target_run_amount = target_run_amount

func is_local_player() -> bool:
	return is_multiplayer_authority() and not is_bot

func _on_round_changed() -> void:
	model.visible = not GameState.escaped_peer_ids.has(peer_id)
	if GameState.captured_peer_ids.has(peer_id) and not is_dead:
		set_dead(true)

func set_dead(state: bool) -> void:
	forces.set_dead(state)

@rpc("authority", "call_local", "reliable")
func play_action_animation(action: StringName) -> void:
	if action == &"Attack":
		var now_msec := GameState.simulation_msec
		if now_msec - _attack_started_msec < attack_cooldown_timer.wait_time * 1000.0:
			return
		_attack_started_msec = now_msec
	CastleAudio.play_action(attack_audio_player, action)
	anim_tree.set("parameters/IW/%s_OS/request" % action, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

@rpc("authority", "call_local", "unreliable")
func play_footstep() -> void:
	CastleAudio.play_step(movement_audio_player, is_hunter)

func can_see_hider(target: CharacterBody3D) -> bool:
	return is_hunter and not is_stunned and not is_dead and not target.is_hunter and not target.is_dead \
		and GameState.game_state == GameState.State.STARTED and GameState.can_player_act(target.peer_id) \
		and sight.exposed(target)

func can_reach_attack(target: Node3D) -> bool:
	var offset := target.global_position - global_position
	if offset.length() > 2.8 or model.global_basis.z.dot(offset) < -0.2:
		return false
	if target is CharacterBody3D and not can_see_hider(target):
		return false
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, target.global_position + Vector3.UP, 1)
	ray.exclude = [get_rid()]
	if target is CollisionObject3D:
		ray.exclude.append(target.get_rid())
	return space.intersect_ray(ray).is_empty()

func request_stun(timeout: float) -> void:
	if is_dead or is_stunned:
		return
	rpc_id(1, "_stun_request", timeout)

@rpc("any_peer", "call_local", "reliable")
func _stun_request(timeout: float) -> void:
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id != 0 and sender_id != get_multiplayer_authority():
		return
	if not multiplayer.is_server() or is_dead or is_stunned:
		return
	rpc("apply_stun", clampf(timeout, 0.0, MAX_STUN_DURATION))

@rpc("any_peer", "call_local", "reliable")
func apply_stun(timeout: float) -> void:
	if not _is_server_call() or is_dead or is_stunned:
		return
	stun_effect.play()
	is_stunned = true
	actions.cancel_attack()
	for action in [&"Attack", &"Jump", &"Roll", &"Throw", &"Cheer"]:
		anim_tree.set("parameters/IW/%s_OS/request" % action, AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
	movement_state_blend = 0.0
	_remote_target_plane_blend = Vector2.ZERO
	_remote_target_run_amount = 0.0
	anim_tree.set("parameters/IW/Walk/blend_position", Vector2.ZERO)
	anim_tree.set("parameters/IW/Run/blend_position", Vector2.ZERO)
	anim_tree.set("parameters/IW/MovementState/blend_amount", 0.0)
	anim_tree.set("parameters/IW/Stun_OS/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	await get_tree().create_timer(timeout).timeout
	if not is_inside_tree():
		return
	is_stunned = false

func request_kill(target_peer_id: int) -> void:
	rpc_id(1, "_kill_request", target_peer_id)

@rpc("any_peer", "call_local", "reliable")
func _kill_request(target_peer_id: int) -> void:
	var sender_id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or is_dead or is_stunned or not is_hunter:
		return
	if sender_id != 0 and sender_id != get_multiplayer_authority():
		return
	var attack_elapsed := (GameState.simulation_msec - _attack_started_msec) / 1000.0
	if attack_elapsed < CharacterActions.ATTACK_STARTUP or attack_elapsed > CharacterActions.ATTACK_STARTUP + attack_time + 0.2:
		return
	if GameState.game_state != GameState.State.STARTED or not GameState.can_player_act(peer_id):
		return
	var target := _find_player(target_peer_id)
	if target == null or target.is_hunter or target.is_dead or not GameState.can_player_act(target_peer_id) or not can_reach_attack(target):
		return
	target.rpc("apply_kill")
	GameState.record_capture(target_peer_id)

@rpc("any_peer", "call_local", "reliable")
func apply_kill() -> void:
	if not _is_server_call():
		return
	CastleAudio.play_at(&"capture", global_position)
	set_dead(true)

func _is_server_call() -> bool:
	var sender_id := multiplayer.get_remote_sender_id()
	return sender_id == 0 or sender_id == MultiplayerPeer.TARGET_PEER_SERVER

func _find_player(target_peer_id: int) -> CharacterBody3D:
	for node in get_tree().get_nodes_in_group("players"):
		if node.get("peer_id") == target_peer_id:
			return node
	return null

func _on_game_state_changed(state: GameState.State) -> void:
	if state == GameState.State.HIDING:
		_on_game_started(GameState.hunter_peer_id)

func _on_game_started(hunter_peer_id: int) -> void:
	is_hunter = peer_id == hunter_peer_id
	if is_dead:
		set_dead(false)
	is_stunned = false
	is_concealed = false
	task_focus = null
	visible = true
	model.visible = true
	stamina = max_stamina
	velocity = Vector3.ZERO
	ability_cooldown_timer.stop()
	attack_cooldown_timer.stop()
	movement.reset()
	hunter_power.reset()
	playback.start("IW")
	looks.sync_skin()

	global_position = GameState.start_positions.get(peer_id, global_position)
	if is_multiplayer_authority():
		_last_synced_position = position
		_has_pending_settle = true
		if is_local_player():
			camera_utils.snap_to_character()
	else:
		_remote_target_position = position

func _on_attacked(body: Node3D) -> void:
	actions.handle_attacked_body(body)

func _exit_tree() -> void:
	GameState.state_changed.disconnect(_on_game_state_changed)
	GameState.round_changed.disconnect(_on_round_changed)
