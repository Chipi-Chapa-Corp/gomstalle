extends Interactable

@export var mesh: MeshInstance3D
@export var transformer: RemoteTransform3D
@export var collision_shape: CollisionShape3D
@export var destroy_effect: GPUParticles3D

@onready var collision_shadow: CollisionShape3D = collision_shape.duplicate()
@onready var collision_layer_enabled := collision_layer
@onready var _chair = self
@onready var chair: RigidBody3D = _chair

@export var min_stun_impact: float = 6.0
@export var ally_stun_time: float = 0.2
@export var enemy_stun_time: float = 1.0

const THROW_SPEED := 18.0
const NETWORK_SYNC_INTERVAL := 0.05
const POSITION_SYNC_EPSILON_SQ := 0.0004
const ROTATION_SYNC_EPSILON := 0.005

@export var can_stun := false

var _holder_peer_id: int = 0
var _holder_node: CharacterBody3D = null
var _is_destroyed: bool = false
var _throw_token: int = 0
var _sync_accumulator: float = 0.0
var _last_synced_position: Vector3 = Vector3.ZERO
var _last_synced_quaternion: Quaternion = Quaternion.IDENTITY
var _has_pending_settle: bool = false

func _ready() -> void:
	super._ready()
	_last_synced_position = chair.position
	_last_synced_quaternion = chair.quaternion

func get_outline_target() -> MeshInstance3D:
	return mesh

func get_is_static() -> bool:
	return false

func get_hunter_can_interact() -> bool:
	return false

func get_can_stun(target: CharacterBody3D, normal: Vector3) -> bool:
	if not can_stun or _is_destroyed:
		return false
	var relative_velocity := chair.linear_velocity - target.velocity
	var impact := relative_velocity.dot(normal.normalized())
	return impact >= min_stun_impact

func on_stun() -> void:
	rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, "_request_stun_destroy")

@rpc("any_peer", "call_local", "reliable")
func _request_stun_destroy() -> void:
	if not multiplayer.is_server() or _is_destroyed or not can_stun:
		return
	_is_destroyed = true
	rpc("_apply_stun_destroy")

@rpc("authority", "call_local", "reliable")
func _apply_stun_destroy() -> void:
	_is_destroyed = true
	_detach_holder()
	get_parent().queue_free()

func on_attacked() -> void:
	rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, "_request_attack")

@rpc("any_peer", "call_local", "reliable")
func _request_attack() -> void:
	if not multiplayer.is_server() or _is_destroyed:
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = multiplayer.get_unique_id()
	var attacker := resolve_player(sender_id)
	if attacker == null or attacker.is_dead or not attacker.is_hunter:
		return
	_is_destroyed = true
	rpc("_apply_attacked")

@rpc("authority", "call_local", "reliable")
func _apply_attacked() -> void:
	_is_destroyed = true
	_detach_holder()
	destroy_effect.emitting = true
	collision_shape.disabled = true
	mesh.visible = false
	await get_tree().create_timer(destroy_effect.lifetime).timeout
	if not is_inside_tree():
		return
	get_parent().queue_free()

func release_if_held_by(peer_id: int) -> void:
	if not multiplayer.is_server() or _holder_peer_id != peer_id or _is_destroyed:
		return
	rpc("_apply_release", chair.global_transform)

@rpc("authority", "call_local", "reliable")
func _apply_release(release_transform: Transform3D) -> void:
	_detach_holder()
	chair.global_transform = release_transform
	chair.freeze = false
	chair.collision_layer = collision_layer_enabled
	chair.linear_velocity = Vector3.ZERO
	chair.angular_velocity = Vector3.ZERO
	can_stun = false
	_has_pending_settle = true

func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or _is_destroyed:
		return
	if chair.linear_velocity.length() < min_stun_impact and can_stun:
		can_stun = false
	if chair.freeze:
		return
	if multiplayer.multiplayer_peer == null or multiplayer.get_peers().is_empty():
		return
	_sync_accumulator += delta
	if _sync_accumulator < NETWORK_SYNC_INTERVAL:
		return
	_sync_accumulator = 0.0
	var current_position := chair.position
	var current_quaternion := chair.quaternion
	var position_changed := current_position.distance_squared_to(_last_synced_position) > POSITION_SYNC_EPSILON_SQ
	var rotation_changed := absf(current_quaternion.angle_to(_last_synced_quaternion)) > ROTATION_SYNC_EPSILON
	if not chair.sleeping and (position_changed or rotation_changed):
		_last_synced_position = current_position
		_last_synced_quaternion = current_quaternion
		_has_pending_settle = true
		for peer_id in NetworkManager.get_ready_world_peers():
			_receive_chair_state.rpc_id(peer_id, current_position, current_quaternion, chair.linear_velocity, chair.angular_velocity)
	elif _has_pending_settle:
		_last_synced_position = current_position
		_last_synced_quaternion = current_quaternion
		_has_pending_settle = false
		for peer_id in NetworkManager.get_ready_world_peers():
			_receive_chair_settled.rpc_id(peer_id, current_position, current_quaternion)

@rpc("authority", "call_remote", "unreliable_ordered")
func _receive_chair_state(target_position: Vector3, target_quaternion: Quaternion, target_linear_velocity: Vector3, target_angular_velocity: Vector3) -> void:
	if chair.freeze or _is_destroyed:
		return
	chair.position = chair.position.lerp(target_position, 0.5)
	chair.quaternion = chair.quaternion.slerp(target_quaternion, 0.5)
	chair.linear_velocity = target_linear_velocity
	chair.angular_velocity = target_angular_velocity

@rpc("authority", "call_remote", "reliable")
func _receive_chair_settled(target_position: Vector3, target_quaternion: Quaternion) -> void:
	if chair.freeze or _is_destroyed:
		return
	chair.position = target_position
	chair.quaternion = target_quaternion
	chair.linear_velocity = Vector3.ZERO
	chair.angular_velocity = Vector3.ZERO

func _can_interact(enable: bool, payload: Dictionary) -> bool:
	if _is_destroyed or not super._can_interact(enable, payload):
		return false
	var sender_id := int(payload["peer_id"])
	if enable:
		return _holder_peer_id == 0
	return _holder_peer_id == sender_id

func _build_authoritative_payload(enable: bool, metadata: Dictionary, sender_id: int) -> Dictionary:
	var payload := super._build_authoritative_payload(enable, metadata, sender_id)
	payload["transform"] = chair.global_transform
	if not enable:
		var throw_direction: Vector3 = payload.get("direction", Vector3.ZERO)
		payload["linear_velocity"] = throw_direction.normalized() * THROW_SPEED if throw_direction != Vector3.ZERO else Vector3.ZERO
		payload["angular_velocity"] = Vector3(randf() * 4.0, randf() * 4.0, randf() * 4.0)
	return payload

func do_interact(enable: bool, payload: Dictionary) -> void:
	var caller: CharacterBody3D = payload.get("caller")
	if caller == null:
		return
	var hand := caller.hand as RemoteTransform3D
	if hand == null:
		return
	chair.global_transform = payload.get("transform", chair.global_transform)
	if enable:
		_throw_token += 1
		can_stun = false
		_holder_peer_id = int(payload["peer_id"])
		_holder_node = caller
		caller.item = self
		caller.anim_tree.set("parameters/IW/Hold_B/blend_amount", 1.0)
		chair.freeze = true
		hand.remote_path = get_path()
		_set_collision_exclusion(caller, true)
		chair.collision_layer = 1 << 0
		return
	_detach_holder()
	chair.freeze = false
	chair.collision_layer = collision_layer_enabled
	chair.linear_velocity = payload.get("linear_velocity", Vector3.ZERO)
	chair.angular_velocity = payload.get("angular_velocity", Vector3.ZERO)
	_has_pending_settle = true
	if multiplayer.is_server():
		_throw_token += 1
		var expected_token := _throw_token
		await get_tree().create_timer(0.1).timeout
		if not is_inside_tree() or _is_destroyed or expected_token != _throw_token or chair.freeze:
			return
		can_stun = true

func _detach_holder() -> void:
	if is_instance_valid(_holder_node):
		var hand := _holder_node.hand as RemoteTransform3D
		if hand != null and hand.remote_path == get_path():
			hand.remote_path = NodePath("")
		if _holder_node.item == self:
			_holder_node.item = null
			_holder_node.anim_tree.set("parameters/IW/Hold_B/blend_amount", 0.0)
		_set_collision_exclusion(_holder_node, false)
	_holder_peer_id = 0
	_holder_node = null

func _set_collision_exclusion(target: CharacterBody3D, enable: bool) -> void:
	if target == null:
		return
	if enable:
		add_collision_exception_with(target)
		if collision_shadow.get_parent() != target:
			if collision_shadow.get_parent() != null:
				collision_shadow.get_parent().remove_child(collision_shadow)
			target.add_child(collision_shadow)
		transformer.remote_path = collision_shadow.get_path()
		return
	remove_collision_exception_with(target)
	if collision_shadow.get_parent() == target:
		target.remove_child(collision_shadow)
	transformer.remote_path = NodePath("")

func _exit_tree() -> void:
	_detach_holder()
	if is_instance_valid(collision_shadow) and collision_shadow.get_parent() == null:
		collision_shadow.queue_free()
