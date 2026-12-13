extends Node
class_name CharacterMovement

enum Traversal { NONE, ROLL, SLIDE, DASH, VAULT }

const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.14
const AIR_SLIDE_STAMINA := 12.0
const SLIDE_STAMINA := 7.0
const VAULT_STAMINA := 5.0
const TRAVERSAL_SOUND: Array[StringName] = [&"", &"Roll", &"Slide", &"Dash", &"Vault"]
const GROUND_ACCELERATION := 42.0
const AIR_ACCELERATION := 18.0
const CREEP_SPEED := 1.65
const CROUCH_HEIGHT := 1.36

var character: CharacterBody3D
var traversal := Traversal.NONE
var progress := 0.0
var handhold: Vector3
var is_air_sliding: bool:
	get:
		return traversal == Traversal.DASH
var is_compact := false
var _air_slide_used := false
var _direction := Vector3.ZERO
var _duration := 0.0
var _sprinting := false
var _vault := preload("res://scenes/player/vault_path.gd").new()
var _coyote_time := 0.0
var _jump_buffer_time := 0.0
var _support := 0
var _grounded_before_move := false
var _stamina_recovery_delay := 0.0
var _sprint_exhausted := false
var _crouch_collider := CollisionShape3D.new()

func _init(node: CharacterBody3D) -> void:
	character = node

func _ready() -> void:
	set_multiplayer_authority(character.get_multiplayer_authority())
	set_physics_process(false)
	var capsule := character.regular_collider.shape.duplicate() as CapsuleShape3D
	capsule.height = CROUCH_HEIGHT
	_crouch_collider.name = "Crouch Collider"
	_crouch_collider.shape = capsule
	_crouch_collider.position.y = CROUCH_HEIGHT * 0.5
	_crouch_collider.disabled = true
	character.add_child(_crouch_collider)
	character.get_node("MultiplayerSynchronizer").delta_synchronized.connect(_receive_stance)

func _receive_stance() -> void:
	update_stride()
	is_compact = character.regular_collider.disabled
	_set_crouching(is_compact and character.dash_collider.disabled)

func reset() -> void:
	_set_traversal(Traversal.NONE, 0.0, Vector3.ZERO)
	_air_slide_used = false
	_sprinting = false
	_coyote_time = 0.0
	_jump_buffer_time = 0.0
	_support = 0
	_stamina_recovery_delay = 0.0
	character.dash = 0.0
	_sprint_exhausted = false
	_set_compact(false)

func request_jump() -> void:
	_jump_buffer_time = JUMP_BUFFER_TIME

func can_use_ability() -> bool:
	return not character.is_hunter and not character.is_dead and not character.is_stunned \
		and traversal == Traversal.NONE and character.ability_cooldown_timer.is_stopped() \
		and character.stamina >= AIR_SLIDE_STAMINA and (character.is_on_floor() or not _air_slide_used and not is_compact)

func use_ability() -> bool:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	return dodge(_world_direction(input))

func start_air_slide() -> bool:
	return not character.is_on_floor() and dodge(Vector3.ZERO)

func dodge(direction: Vector3) -> bool:
	if not can_use_ability():
		return false
	direction.y = 0.0
	if direction.is_zero_approx():
		direction = character.velocity.slide(Vector3.UP)
	if direction.is_zero_approx():
		direction = character.model.global_basis.z
	if character.is_on_floor():
		_start(Traversal.ROLL, direction, 0.44, AIR_SLIDE_STAMINA)
	else:
		_air_slide_used = true
		character.velocity.y = clampf(character.velocity.y, -1.5, 1.5)
		_start(Traversal.DASH, direction, character.dash_duration, AIR_SLIDE_STAMINA)
	character.ability_cooldown_timer.start()
	return true

func _start(kind: Traversal, direction: Vector3, duration: float, cost: float) -> void:
	_direction = direction.normalized()
	_stamina_recovery_delay = 0.8
	character.stamina -= cost
	if kind != Traversal.VAULT:
		_set_compact(true)
	_set_traversal.rpc(kind, duration, _vault.handhold if kind == Traversal.VAULT else Vector3.ZERO)

func _stop() -> void:
	character.dash = 0.0
	_set_traversal.rpc(Traversal.NONE, 0.0, Vector3.ZERO)

@rpc("authority", "call_local", "reliable")
func _set_traversal(kind: Traversal, duration: float, contact: Vector3) -> void:
	traversal = kind
	_duration = duration
	handhold = contact
	progress = 0.0
	set_physics_process(not is_multiplayer_authority() and kind != Traversal.NONE)
	if kind != Traversal.NONE:
		CastleAudio.play_action(character.attack_audio_player, TRAVERSAL_SOUND[kind])

func _physics_process(delta: float) -> void:
	_advance(delta, character.hunter_power.speed_scale)

func _advance(delta: float, speed_scale: float) -> void:
	var pace := speed_scale if traversal == Traversal.VAULT else 1.0
	progress = minf(1.0, progress + delta * pace / _duration)

func _world_direction(input: Vector2) -> Vector3:
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, character.camera_utils.camera_yaw_offset).limit_length(1.0)

func handle(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	_apply_movement(delta, direction, Input.is_action_pressed("run"), Input.is_action_pressed("crouch"))

func handle_input_locked(delta: float) -> void:
	_jump_buffer_time = 0.0
	if traversal != Traversal.NONE:
		if traversal == Traversal.VAULT:
			character.velocity.y = minf(0.0, character.velocity.y)
		_stop()
	character.velocity.x = 0.0
	character.velocity.z = 0.0
	_apply_movement(delta, Vector2.ZERO, false, false, true)

func _apply_movement(delta: float, movement_input: Vector2, run_requested: bool, crouch_requested := false, locked := false) -> void:
	_ensure_animation_state()
	_grounded_before_move = character.is_on_floor()
	var movement_direction := _world_direction(movement_input)
	var horizontal_velocity := character.velocity.slide(Vector3.UP)
	var speed_scale: float = character.hunter_power.speed_scale
	var wants_crouch: bool = crouch_requested and not character.is_hunter and _grounded_before_move and _jump_buffer_time <= 0.0
	if traversal == Traversal.SLIDE and progress >= 0.12 and _jump_buffer_time > 0.0 and _can_fit(character.regular_collider):
		_stop()
		_set_compact(false)
	if traversal == Traversal.NONE:
		if wants_crouch and _sprinting and horizontal_velocity.length() > character.base_move_speed * speed_scale and character.stamina >= SLIDE_STAMINA:
			_start(Traversal.SLIDE, horizontal_velocity, 0.66, SLIDE_STAMINA)
		elif wants_crouch and not character.is_crouching and (not is_compact or _can_fit(_crouch_collider)):
			_set_compact(true, true)
		elif is_compact and not wants_crouch and _can_fit(character.regular_collider):
			_set_compact(false)
	_coyote_time = COYOTE_TIME if _grounded_before_move else maxf(_coyote_time - delta, 0.0)
	var is_moving := movement_direction.length_squared() > 0.01
	if _jump_buffer_time > 0.0 and _coyote_time > 0.0 and traversal == Traversal.NONE and not is_compact:
		if _grounded_before_move and is_moving and not character.is_hunter and character.stamina >= VAULT_STAMINA \
				and _vault.plan(character, movement_direction.normalized()):
			_start(Traversal.VAULT, movement_direction, _vault.duration, VAULT_STAMINA)
		else:
			character.velocity.y = character.jump_height
			character.rpc("play_action_animation", &"Jump")
		_jump_buffer_time = 0.0
		_coyote_time = 0.0
	_jump_buffer_time = maxf(_jump_buffer_time - delta, 0.0)
	if character.stamina >= AIR_SLIDE_STAMINA:
		_sprint_exhausted = false
	_sprinting = run_requested and is_moving and character.stamina > 0.0 and not is_compact and not _sprint_exhausted and traversal == Traversal.NONE
	character.current_move_speed = character.run_move_speed if _sprinting else character.base_move_speed
	if is_compact:
		character.current_move_speed = CREEP_SPEED
	var rush: Vector3 = Vector3.ZERO if locked else character.hunter_power.rush_velocity
	if traversal != Traversal.NONE:
		horizontal_velocity = _traverse(delta, movement_direction, speed_scale)
	elif rush != Vector3.ZERO:
		horizontal_velocity = rush
	else:
		var grounded := _grounded_before_move and character.velocity.y <= 0.0
		var acceleration := GROUND_ACCELERATION if grounded else AIR_ACCELERATION
		var target_velocity: Vector3 = movement_direction * character.current_move_speed * speed_scale
		if not grounded and is_moving and speed_scale == 1.0 and horizontal_velocity.dot(movement_direction) > target_velocity.length():
			acceleration *= 0.25
		horizontal_velocity = horizontal_velocity.move_toward(target_velocity, acceleration * delta)
	var prone: bool = is_compact and traversal == Traversal.NONE and not character.is_crouching
	character.anim_tree.set("parameters/IW/Compact_B/blend_amount", 1.0 if prone else 0.0)
	character.velocity.x = horizontal_velocity.x
	character.velocity.z = horizontal_velocity.z
	_stamina_recovery_delay = maxf(_stamina_recovery_delay - delta, 0.0)
	if _sprinting and _grounded_before_move:
		character.stamina = maxf(character.stamina - character.stamina_usage * delta, 0.0)
		_stamina_recovery_delay = 0.6
		_sprint_exhausted = character.stamina == 0.0
	elif traversal == Traversal.NONE and _stamina_recovery_delay == 0.0:
		character.stamina = minf(character.stamina + character.stamina_regen * delta, character.max_stamina)
	character.stamina_bar.visible = character.stamina < character.max_stamina
	character.stamina_bar.value = character.stamina / character.max_stamina * 100.0
	_update_animation(delta, horizontal_velocity, _sprinting or rush != Vector3.ZERO)

func _traverse(delta: float, input: Vector3, speed_scale: float) -> Vector3:
	_advance(delta, speed_scale)
	if traversal == Traversal.SLIDE:
		_direction = (_direction + input.slide(_direction) * delta * 2.2).normalized()
	character.model.rotation.y = atan2(_direction.x, _direction.z)
	match traversal:
		Traversal.ROLL:
			character.dash = lerpf(14.0, character.base_move_speed, smoothstep(0.12, 1.0, progress))
		Traversal.SLIDE:
			character.dash = lerpf(11.0, 3.2, progress * progress)
		Traversal.DASH:
			character.dash = lerpf(character.dash_speed, character.run_move_speed, progress)
		Traversal.VAULT:
			var velocity := (_vault.sample(progress) - character.global_position) / delta
			character.velocity.y = velocity.y
			return velocity
	return _direction * character.dash * speed_scale

func finish_physics(_delta: float) -> void:
	var grounded := character.is_on_floor()
	if traversal != Traversal.NONE:
		var blocked := character.is_on_wall() and character.get_wall_normal().dot(_direction) < -0.5
		if traversal == Traversal.VAULT and (blocked or character.is_on_ceiling()):
			character.velocity = Vector3.ZERO
			_stop()
		elif progress >= 1.0 or blocked or (grounded and is_air_sliding) or (not grounded and traversal == Traversal.SLIDE):
			_stop()
	if grounded and not _grounded_before_move:
		_air_slide_used = false
		character.rpc("play_action_animation", &"Land")
		_support = 0
	character.anim_tree.set("parameters/IW/Falling_B/blend_amount", 0.0 if grounded else 1.0)
	var horizontal_speed := Vector2(character.velocity.x, character.velocity.z).length()
	if grounded and _grounded_before_move and not is_compact and horizontal_speed > 0.5:
		if planted_step():
			character.rpc("play_footstep")
	else:
		_support = 0

func planted_step() -> bool:
	var next: int = character.pose.supporting_foot()
	if next == 0 or next == _support:
		return false
	var took_step := _support != 0
	_support = next
	return took_step

func update_stride() -> void:
	var running: float = character.anim_tree.get("parameters/IW/MovementState/blend_amount")
	character.anim_tree.set("parameters/IW/Stride/scale", lerpf(1.24, 1.67, running))

func _update_animation(delta: float, horizontal_velocity: Vector3, is_running: bool) -> void:
	var blend_weight := 1.0 - exp(-12.0 * delta)
	character.animation_velocity = character.animation_velocity.lerp(horizontal_velocity, blend_weight)
	var local_velocity: Vector3 = character.model.global_basis.inverse() * character.animation_velocity
	var local_plane_velocity := Vector2(local_velocity.x, -local_velocity.z)
	character.anim_tree.set("parameters/IW/Walk/blend_position", (local_plane_velocity / character.base_move_speed).limit_length(1.0))
	character.anim_tree.set("parameters/IW/Run/blend_position", (local_plane_velocity / character.run_move_speed).limit_length(1.0))
	character.movement_state_blend = lerpf(character.movement_state_blend, 1.0 if is_running else 0.0, blend_weight)
	character.anim_tree.set("parameters/IW/MovementState/blend_amount", character.movement_state_blend)
	update_stride()

func _ensure_animation_state() -> void:
	if character.playback.get_current_node().is_empty():
		character.playback.start("IW")
		character.anim_tree.advance(0.0)

func _can_fit(collider: CollisionShape3D) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collider.shape
	query.transform = collider.global_transform
	query.transform.origin.y += 0.03
	query.collision_mask = character.collision_mask
	query.exclude = [character.get_rid()]
	return character.space.intersect_shape(query, 1).is_empty()

func _set_compact(enabled: bool, crouching := false) -> void:
	is_compact = enabled
	character.regular_collider.set_deferred("disabled", enabled)
	character.dash_collider.set_deferred("disabled", not enabled or crouching)
	_set_crouching(crouching)

func _set_crouching(enabled: bool) -> void:
	if character.is_crouching != enabled:
		character.is_crouching = enabled
		_crouch_collider.set_deferred("disabled", not enabled)
