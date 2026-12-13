extends Node
class_name CharacterActions

var character: CharacterBody3D

var is_jumping := false
var is_using_ability := false

const ROTATION_SPEED = 8.0

func _init(node: CharacterBody3D) -> void:
	character = node

func handle(delta: float) -> void:
	handle_attack()
	handle_jump()
	handle_emote()
	handle_rotation(delta)
	handle_ability()

func handle_ability() -> void:
	if character.is_hunter or character.ability_cooldown_timer.time_left > 0.0 or is_using_ability:
		return
	if Input.is_action_just_pressed("skill_1"):
		is_using_ability = true
		character.ability_cooldown_timer.start()
		character.dash = character.dash_speed
		character.trigger_one_shot(character.OneShotAction.ROLL)
		await character.get_tree().create_timer(0.1).timeout
		if not is_instance_valid(character) or not character.is_inside_tree():
			return
		character.regular_collider.disabled = true
		character.dash_collider.disabled = false
		character.velocity.y = character.dash_height
		await character.get_tree().create_timer(1.4).timeout
		if not is_instance_valid(character) or not character.is_inside_tree():
			return
		character.regular_collider.disabled = false
		character.dash_collider.disabled = true
		is_using_ability = false

func handle_jump() -> void:
	if not Input.is_action_just_pressed("jump") or is_jumping:
		return
	is_jumping = true
	character.trigger_one_shot(character.OneShotAction.JUMP)
	await character.get_tree().create_timer(0.2).timeout
	if not is_instance_valid(character) or not character.is_inside_tree():
		return
	character.velocity.y = character.jump_height
	await character.get_tree().create_timer(1.3).timeout
	if not is_instance_valid(character) or not character.is_inside_tree():
		return
	is_jumping = false

func handle_attack() -> void:
	if not character.is_hunter or not Input.is_action_just_pressed("attack"):
		return
	if character.attack_cooldown_timer.time_left <= 0.0:
		character.attack_cooldown_timer.start()
		character.attack_hitbox.monitoring = true
		character.trigger_one_shot(character.OneShotAction.ATTACK)
		await character.get_tree().create_timer(character.attack_time).timeout
		if not is_instance_valid(character) or not character.is_inside_tree():
			return
		character.attack_hitbox.monitoring = false

func handle_emote() -> void:
	if Input.is_action_just_pressed("emote"):
		character.trigger_one_shot(character.OneShotAction.CHEER)

func handle_rotation(delta: float) -> void:
	if Input.is_action_pressed("aim"):
		var hit := _mouse_ground_hit()
		if hit != Vector3.INF:
			var to := hit - character.model.global_transform.origin as Vector3
			to.y = 0.0
			if to.length() > 0.001:
				var target_yaw := atan2(-to.x, -to.z) + PI
				character.model.rotation.y = lerp_angle(character.model.rotation.y, target_yaw, ROTATION_SPEED * delta)
	else:
		var horizontal_velocity_vector := Vector3(character.velocity.x, 0.0, character.velocity.z)
		if horizontal_velocity_vector.length() > 0.1:
			var target_yaw := atan2(-horizontal_velocity_vector.x, -horizontal_velocity_vector.z) + PI
			character.model.rotation.y = lerp_angle(character.model.rotation.y, target_yaw, ROTATION_SPEED * delta)

func _mouse_ground_hit() -> Vector3:
	var mouse_position := character.get_viewport().get_mouse_position()
	var ray_origin: Vector3 = character.camera.project_ray_origin(mouse_position)
	var ray_destination: Vector3 = character.camera.project_ray_normal(mouse_position)
	var ground := Plane(Vector3.UP, character.global_transform.origin.y)
	var hit = ground.intersects_ray(ray_origin, ray_destination)
	return hit if hit != null else Vector3.INF

func handle_attacked_body(body: Node3D) -> void:
	if not character.is_multiplayer_authority() or character.is_dead or not character.is_hunter:
		return
	if body is CharacterBody3D and not body.is_hunter:
		character.request_kill(body.peer_id)
	elif body.is_in_group("attackable"):
		body.on_attacked()
