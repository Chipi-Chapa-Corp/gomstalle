extends Node
class_name CharacterCameraUtils

const PORTAL_FOCUS := Vector3.UP * 1.48

var character: CharacterBody3D

func _init(node: CharacterBody3D) -> void:
	character = node

var camera_offset: Vector3
var base_camera_offset: Vector3
var base_camera_basis: Basis
var base_camera_fov: float = 0.0
var camera_yaw_offset: float = 0.0
var camera_velocity: Vector3 = Vector3.ZERO
var camera_override_active: bool = false
var camera_override_target: Vector3 = Vector3.ZERO
var camera_override_direction: Vector3 = Vector3.ZERO
var camera_override_fov: float = 0.0
var camera_override_damping_time_constant: float = 0.0
var camera_temporary_damping_time_constant: float = 0.0
var camera_temporary_damping_duration_remaining: float = 0.0
var watching: CharacterBody3D
var _composing_portal := false
var _survey := false
var surveying: bool:
	get:
		return _survey and not camera_override_active and not GameState.is_paused and (GameState.game_state == GameState.State.STARTED or GameState.game_state == GameState.State.HIDING and not character.is_hunter)

func initialize(rotation_angle: float) -> void:
	set_process_input(character.is_local_player())
	camera_yaw_offset = rotation_angle
	camera_offset = character.camera.global_transform.origin - character.global_transform.origin
	camera_offset = camera_offset.rotated(Vector3.UP, camera_yaw_offset)
	character.camera.rotation.y = camera_yaw_offset
	base_camera_offset = camera_offset
	base_camera_basis = character.camera.global_transform.basis
	base_camera_fov = character.camera.fov
	camera_override_fov = base_camera_fov

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_survey = false

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or event.echo:
		return
	if event.keycode == KEY_TAB:
		_survey = event.pressed and not GameState.is_paused
		if surveying:
			get_viewport().set_input_as_handled()
	if not event.pressed or GameState.is_paused or not _is_spectator():
		return
	if event.keycode == KEY_LEFT or event.keycode == KEY_RIGHT:
		_cycle_spectator(1 if event.keycode == KEY_RIGHT else -1)

func _is_spectator() -> bool:
	return GameState.game_state == GameState.State.STARTED and (character.is_dead or GameState.escaped_peer_ids.has(character.peer_id))

func _cycle_spectator(direction: int) -> void:
	var survivors: Array[Node] = []
	for actor in get_tree().get_nodes_in_group("players"):
		if actor != character and not actor.is_hunter and not actor.is_dead and GameState.can_player_act(actor.peer_id):
			survivors.append(actor)
	if survivors.is_empty():
		watching = null
		return
	var index := survivors.find(watching) if is_instance_valid(watching) else -1
	watching = survivors[posmod(index + direction, survivors.size()) if index >= 0 else 0]
	camera_velocity = Vector3.ZERO
	if not camera_override_active:
		character.camera.global_position = _get_camera_target_position()

func update(delta: float) -> void:
	if not _is_spectator():
		watching = null
	elif not GameState.portal_cinematic_active and (not is_instance_valid(watching) or not GameState.can_player_act(watching.peer_id)):
		_cycle_spectator(1)
	_advance_temporary_camera_damping_time_constant(delta)
	if not _composing_portal:
		var target_camera_position = _get_camera_target_position()
		var damping_time_constant = _get_active_camera_damping_time_constant()
		var camera_step = SmoothDamp.smooth_damp_vector3_step(character.camera.global_transform.origin, target_camera_position, camera_velocity, damping_time_constant, delta)
		character.camera.global_transform.origin = camera_step.value
		camera_velocity = camera_step.velocity
		_update_camera_orientation(camera_step.blend_factor)
		_update_camera_fov(camera_step.blend_factor)
	character.audio_listener.global_basis = character.camera.global_basis
	character.audio_listener.global_position = focus_position() + Vector3.UP * 1.1
	character.portal_indicator_utils.update_portal_indicator(delta)

func snap_to_character() -> void:
	character.camera.global_position = _get_camera_target_position()
	character.camera.global_basis = base_camera_basis
	character.camera.fov = base_camera_fov
	camera_velocity = Vector3.ZERO

static func _portal_shot(direction: Vector3, progress: float) -> Transform3D:
	var reveal := smoothstep(0.0, 1.0, progress)
	var pitch := lerpf(0.74, 0.035, smoothstep(0.0, 0.88, progress))
	var heading := direction.rotated(Vector3.UP, lerpf(-0.26, 0.12, progress))
	var arm := (heading * cos(pitch) + Vector3.UP * sin(pitch)) * lerpf(12.1, 10.2, progress)
	return Transform3D(Basis.looking_at(-arm), arm - Vector3.UP * (1.0 - reveal) * 0.92)

static func portal_camera_path() -> PackedVector3Array:
	var points := PackedVector3Array()
	for step in 9:
		points.append(PORTAL_FOCUS + _portal_shot(Vector3.BACK, float(step) / 8.0).origin)
	return points

func compose_portal(progress: float) -> void:
	_composing_portal = true
	character.camera.global_transform = _portal_shot(camera_override_direction, progress).translated(camera_override_target)
	character.camera.fov = camera_override_fov

func set_camera_override(target: Vector3, direction: Vector3, fov: float, damping_time_constant: float) -> void:
	camera_override_active = true
	camera_override_target = target
	var flattened_direction = Vector3(direction.x, 0.0, direction.z)
	if flattened_direction.length() == 0.0:
		camera_override_direction = Vector3.ZERO
	else:
		camera_override_direction = flattened_direction.normalized()
	camera_override_fov = maxf(fov, 1.0)
	camera_override_damping_time_constant = maxf(damping_time_constant, 0.0)
	camera_velocity = Vector3.ZERO

func clear_camera_override() -> void:
	_composing_portal = false
	camera_override_active = false
	camera_override_target = Vector3.ZERO
	camera_override_direction = Vector3.ZERO
	camera_override_fov = base_camera_fov
	camera_override_damping_time_constant = 0.0
	camera_velocity = Vector3.ZERO

func set_temporary_camera_damping_time_constant(damping_time_constant: float, duration: float) -> void:
	camera_temporary_damping_time_constant = maxf(damping_time_constant, 0.0)
	camera_temporary_damping_duration_remaining = maxf(duration, 0.0)

# HELPERS

func _get_camera_target_position() -> Vector3:
	if camera_override_active:
		return camera_override_target + _get_camera_override_offset()
	return focus_position() + camera_offset * (1.85 if surveying else 1.0)

func focus_position() -> Vector3:
	return watching.global_position if is_instance_valid(watching) else character.global_position

func _get_camera_override_offset() -> Vector3:
	var base_horizontal = Vector2(base_camera_offset.x, base_camera_offset.z)
	if base_horizontal.length() == 0.0:
		return base_camera_offset
	var horizontal_distance = base_horizontal.length()
	var direction = Vector2(camera_override_direction.x, camera_override_direction.z)
	if direction.length() == 0.0:
		direction = base_horizontal.normalized()
	else:
		direction = direction.normalized()
	return Vector3(direction.x * horizontal_distance, base_camera_offset.y, direction.y * horizontal_distance)

func _get_active_camera_damping_time_constant() -> float:
	if camera_override_active and camera_override_damping_time_constant > 0.0:
		return camera_override_damping_time_constant
	if camera_temporary_damping_duration_remaining > 0.0 and camera_temporary_damping_time_constant > 0.0:
		return camera_temporary_damping_time_constant
	return character.camera_damping_time_constant

func _advance_temporary_camera_damping_time_constant(delta: float) -> void:
	if camera_temporary_damping_duration_remaining <= 0.0:
		return
	camera_temporary_damping_duration_remaining = maxf(camera_temporary_damping_duration_remaining - delta, 0.0)

func _update_camera_orientation(smoothing_factor: float) -> void:
	var target_basis = base_camera_basis
	if camera_override_active:
		target_basis = character.camera.global_transform.looking_at(camera_override_target, Vector3.UP).basis
	character.camera.global_transform.basis = character.camera.global_transform.basis.slerp(target_basis, smoothing_factor)

func _update_camera_fov(smoothing_factor: float) -> void:
	var target_fov = base_camera_fov
	if camera_override_active:
		target_fov = camera_override_fov
	character.camera.fov = lerpf(character.camera.fov, target_fov, smoothing_factor)
