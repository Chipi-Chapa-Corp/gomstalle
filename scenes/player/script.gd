extends CharacterBody3D

@onready var forces := CharacterForces.new(self)
@onready var movement := CharacterMovement.new(self)
@onready var interactions := CharacterInteractions.new(self)
@onready var actions := CharacterActions.new(self)
@onready var looks := CharacterLooks.new(self)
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

@export var hunter_color: Color = Color(1, 0, 0, 1)
@export var hider_color: Color = Color(0, 0, 1, 1)
@export var dead_color: Color = Color(0, 0, 0, 1)
@export var interact_on_layer: int = 5
@export var interact_radius: float = 1.6
@export var max_interact_results: int = 8

var attack_time: float = 0.4
var jump_height: float = 6.0
var dash_speed: float = 8.0
var dash_duration: float = 2
var dash_height: float = 6.0

var peer_id: int
var is_hunter := false

const base_move_speed = 6.0
const run_move_speed = 8.0
const max_stamina = 50
const stamina_usage = 10
const stamina_regen = 5

var dash := 0.0
var current_move_speed = base_move_speed
var stamina = max_stamina
var is_stunned := false
var is_dead := false

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

var portal_indicator_yaw: float = 0.0

var INTERACT_MASK := 1 << (interact_on_layer - 1)

var interact_shape := SphereShape3D.new()
var interact_query_params := PhysicsShapeQueryParameters3D.new()

enum OneShotAction {
	CHEER,
	JUMP,
	ATTACK,
	INTERACT,
	ROLL,
	LAND,
}

const NETWORK_SYNC_INTERVAL := 0.05
const POSITION_SYNC_EPSILON_SQ := 0.0001
const YAW_SYNC_EPSILON := 0.005
const BLEND_SYNC_EPSILON := 0.01
const REMOTE_INTERPOLATION_SPEED := 16.0
const REMOTE_SNAP_DISTANCE_SQ := 16.0
const MAX_ATTACK_RANGE_SQ := 25.0
const MAX_STUN_DURATION := 5.0

const ONE_SHOT_PARAM_PATHS: Dictionary = {
	OneShotAction.CHEER: "parameters/IW/Cheer_OS/request",
	OneShotAction.JUMP: "parameters/IW/Jump_OS/request",
	OneShotAction.ATTACK: "parameters/IW/Attack_OS/request",
	OneShotAction.INTERACT: "parameters/IW/Interact_OS/request",
	OneShotAction.ROLL: "parameters/IW/Roll_OS/request",
	OneShotAction.LAND: "parameters/IW/Land_OS/request",
}

var item: PhysicsBody3D
var closest_item: PhysicsBody3D
var animation_velocity: Vector3 = Vector3.ZERO
var movement_state_blend: float = 0.0
var walk_blend_position: Vector2 = Vector2.ZERO

var _sync_accumulator: float = 0.0
var _last_synced_position: Vector3 = Vector3.ZERO
var _last_synced_yaw: float = 0.0
var _last_synced_walk_blend: Vector2 = Vector2.ZERO
var _last_synced_run_amount: float = 0.0
var _has_pending_settle: bool = false

var _remote_target_position: Vector3 = Vector3.ZERO
var _remote_target_yaw: float = 0.0
var _remote_target_walk_blend: Vector2 = Vector2.ZERO
var _remote_target_run_amount: float = 0.0
var _remote_current_walk_blend: Vector2 = Vector2.ZERO
var _remote_current_run_amount: float = 0.0

func _on_before_spawn(data: Dictionary) -> void:
	peer_id = data["peer_id"]
	set_multiplayer_authority(peer_id)
	position = data["position"]

func _ready() -> void:
	inventory.name = "Inventory"
	inventory.set_multiplayer_authority(MultiplayerPeer.TARGET_PEER_SERVER)
	add_child(inventory)
	assert(camera != null)
	assert(portal_indicator != null)
	assert(portal_indicator_through_walls != null)
	hud.visible = is_multiplayer_authority()
	hand.transform = Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(-90.0), deg_to_rad(-90.0))), Vector3(0.35, 0, -0.7))
	camera_utils.initialize(deg_to_rad(45.0))
	if is_multiplayer_authority():
		camera.set_as_top_level(true)
		camera.make_current()
		label.text = NetworkManager.get_peer_name(peer_id)
		label.visible = false
		set_process(false)
		_last_synced_position = position
		_last_synced_yaw = model.rotation.y
	else:
		camera.current = false
		set_physics_process(false)
		set_process_input(false)
		set_process(true)
		_remote_target_position = position
		_remote_target_yaw = model.rotation.y
	portal_indicator.top_level = true
	portal_indicator.visible = false
	portal_indicator_through_walls.visible = false

	attack_hitbox.monitoring = false

	GameState.state_changed.connect(_on_game_state_changed)

	interact_shape.radius = interact_radius
	interact_query_params.shape = interact_shape
	interact_query_params.collision_mask = INTERACT_MASK
	interact_query_params.collide_with_bodies = true
	interact_query_params.collide_with_areas = false
	interact_query_params.exclude = [self]

	looks.enable_wall_highlights(hunter_parts)
	looks.enable_wall_highlights(hider_parts)

func _process(delta: float) -> void:
	if is_multiplayer_authority():
		return
	var blend_weight := 1.0 - exp(-REMOTE_INTERPOLATION_SPEED * delta)
	if position.distance_squared_to(_remote_target_position) > REMOTE_SNAP_DISTANCE_SQ:
		position = _remote_target_position
	else:
		position = position.lerp(_remote_target_position, blend_weight)
	model.rotation.y = lerp_angle(model.rotation.y, _remote_target_yaw, blend_weight)
	_remote_current_walk_blend = _remote_current_walk_blend.lerp(_remote_target_walk_blend, blend_weight)
	_remote_current_run_amount = lerpf(_remote_current_run_amount, _remote_target_run_amount, blend_weight)
	anim_tree.set("parameters/IW/Walk/blend_position", _remote_current_walk_blend)
	var run_ratio := base_move_speed / run_move_speed if run_move_speed != 0.0 else 0.0
	anim_tree.set("parameters/IW/Run/blend_position", (_remote_current_walk_blend * run_ratio).limit_length(1.0))
	anim_tree.set("parameters/IW/MovementState/blend_amount", _remote_current_run_amount)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(item):
		item = null

	forces.handle(delta)
	var can_process_input = not is_stunned and not is_dead and not GameState.is_paused
	if can_process_input and not GameState.portal_cinematic_active:
		movement.handle(delta)
		interactions.handle(delta)
		actions.handle(delta)
	elif can_process_input and GameState.portal_cinematic_active:
		movement.handle_input_locked(delta)

	move_and_slide()
	camera_utils.update(delta)
	_sync_kinematics_if_needed(delta)

func _sync_kinematics_if_needed(delta: float) -> void:
	var multiplayer_api := multiplayer
	if multiplayer_api.multiplayer_peer == null or multiplayer_api.get_peers().is_empty():
		return
	_sync_accumulator += delta
	if _sync_accumulator < NETWORK_SYNC_INTERVAL:
		return
	_sync_accumulator = 0.0
	var current_yaw := model.rotation.y
	var position_changed := position.distance_squared_to(_last_synced_position) > POSITION_SYNC_EPSILON_SQ
	var yaw_changed := absf(angle_difference(_last_synced_yaw, current_yaw)) > YAW_SYNC_EPSILON
	var walk_changed := walk_blend_position.distance_squared_to(_last_synced_walk_blend) > BLEND_SYNC_EPSILON * BLEND_SYNC_EPSILON
	var run_changed := absf(movement_state_blend - _last_synced_run_amount) > BLEND_SYNC_EPSILON
	if position_changed or yaw_changed or walk_changed or run_changed:
		_last_synced_position = position
		_last_synced_yaw = current_yaw
		_last_synced_walk_blend = walk_blend_position
		_last_synced_run_amount = movement_state_blend
		_has_pending_settle = true
		_receive_kinematics.rpc(position, current_yaw, walk_blend_position, movement_state_blend)
	elif _has_pending_settle:
		_has_pending_settle = false
		_receive_kinematics_settled.rpc(position, current_yaw, walk_blend_position, movement_state_blend)

@rpc("authority", "call_remote", "unreliable_ordered")
func _receive_kinematics(target_position: Vector3, target_yaw: float, target_walk_blend: Vector2, target_run_amount: float) -> void:
	_remote_target_position = target_position
	_remote_target_yaw = target_yaw
	_remote_target_walk_blend = target_walk_blend
	_remote_target_run_amount = target_run_amount

@rpc("authority", "call_remote", "reliable")
func _receive_kinematics_settled(target_position: Vector3, target_yaw: float, target_walk_blend: Vector2, target_run_amount: float) -> void:
	_remote_target_position = target_position
	_remote_target_yaw = target_yaw
	_remote_target_walk_blend = target_walk_blend
	_remote_target_run_amount = target_run_amount

func trigger_one_shot(action: OneShotAction) -> void:
	_apply_one_shot(action)
	if is_multiplayer_authority() and multiplayer.multiplayer_peer != null and not multiplayer.get_peers().is_empty():
		_receive_one_shot.rpc(action)

@rpc("authority", "call_remote", "reliable")
func _receive_one_shot(action: OneShotAction) -> void:
	_apply_one_shot(action)

func _apply_one_shot(action: OneShotAction) -> void:
	if ONE_SHOT_PARAM_PATHS.has(action):
		anim_tree.set(ONE_SHOT_PARAM_PATHS[action], AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	if action == OneShotAction.ATTACK:
		attack_audio_player.play()

func set_dead(state: bool) -> void:
	forces.set_dead(state)

func request_stun(timeout: float) -> void:
	if is_dead or is_stunned:
		return
	rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, "_stun_request", timeout)

@rpc("any_peer", "call_local", "reliable")
func _stun_request(timeout: float) -> void:
	if not multiplayer.is_server() or is_dead or is_stunned:
		return
	var sender_id := _resolved_sender_id()
	if sender_id != peer_id and sender_id != MultiplayerPeer.TARGET_PEER_SERVER:
		return
	var clamped_timeout := clampf(timeout, 0.0, MAX_STUN_DURATION)
	rpc("apply_stun", clamped_timeout)

@rpc("any_peer", "call_local", "reliable")
func apply_stun(timeout: float) -> void:
	if not _is_server_call() or is_dead or is_stunned:
		return
	stun_effect.play()
	is_stunned = true
	walk_blend_position = Vector2.ZERO
	movement_state_blend = 0.0
	_remote_target_walk_blend = Vector2.ZERO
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
	rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, "_kill_request", target_peer_id)

@rpc("any_peer", "call_local", "reliable")
func _kill_request(target_peer_id: int) -> void:
	if not multiplayer.is_server() or is_dead or not is_hunter:
		return
	var sender_id := _resolved_sender_id()
	if sender_id != peer_id and sender_id != MultiplayerPeer.TARGET_PEER_SERVER:
		return
	var target := _find_player(target_peer_id)
	if target == null or target.is_hunter or target.is_dead:
		return
	if global_position.distance_squared_to(target.global_position) > MAX_ATTACK_RANGE_SQ:
		return
	for interactable in get_tree().get_nodes_in_group("interactible"):
		if interactable.has_method("release_if_held_by"):
			interactable.release_if_held_by(target_peer_id)
	target.rpc("apply_kill")

@rpc("any_peer", "call_local", "reliable")
func apply_kill() -> void:
	if not _is_server_call():
		return
	set_dead(true)

func _resolved_sender_id() -> int:
	var sender_id := multiplayer.get_remote_sender_id()
	return sender_id if sender_id != 0 else multiplayer.get_unique_id()

func _is_server_call() -> bool:
	var sender_id := multiplayer.get_remote_sender_id()
	return sender_id == 0 or sender_id == MultiplayerPeer.TARGET_PEER_SERVER

func _find_player(target_peer_id: int) -> CharacterBody3D:
	for node in get_tree().get_nodes_in_group("players"):
		if node.get("peer_id") == target_peer_id:
			return node
	return null

func _on_game_state_changed(state: GameState.State) -> void:
	if state == GameState.State.STARTED:
		_on_game_started(GameState.hunter_peer_id)

func _on_game_started(hunter_peer_id: int) -> void:
	is_hunter = peer_id == hunter_peer_id
	looks.sync_skin()

	var target_position = GameState.start_positions.get(peer_id, global_position)
	if is_multiplayer_authority():
		global_position = target_position
		_last_synced_position = position
		_has_pending_settle = true
	else:
		global_position = target_position
		_remote_target_position = position

func _on_attacked(body: Node3D) -> void:
	actions.handle_attacked_body(body)

func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_on_game_state_changed):
		GameState.state_changed.disconnect(_on_game_state_changed)
	for helper_node in [forces, movement, interactions, actions, looks, camera_utils, portal_indicator_utils]:
		if is_instance_valid(helper_node):
			helper_node.queue_free()
