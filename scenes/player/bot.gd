extends RefCounted
class_name CastleBotController

const INTERACTION_DISTANCE: float = 1.8
const PILE := preload("res://scenes/pile/script.gd")
const SCAN_TIME := 1.6
const DECISION_INTERVAL := 0.3

var character: CharacterBody3D
var _destination := Vector3.ZERO
var _path := PackedVector3Array()
var _path_index: int = 0
var _decision_time: float = 0.0
var _path_time: float = 0.0
var _stuck_time: float = 0.0
var _last_position := Vector3.ZERO
var _memory_time: float = 0.0
var _target_peer_id: int = 0
var _target: CharacterBody3D
var _last_velocity := Vector3.ZERO
var _sweep_time := 0.0
var _checkpoint := Vector3.INF
var _last_shrines := 0
var _interaction: Interactable
var _echo_bell: EchoBell
var _fleeing: bool = false
var _creeping := false
var _dodge := Vector3.ZERO
var _dodge_time := 0.0
var _door_time := 0.0
var _random := RandomNumberGenerator.new()

func _init(player: CharacterBody3D) -> void:
	character = player
	_last_position = character.position
	_random.seed = absi(character.peer_id) * 7919
	_decision_time = _random.randf_range(0.0, DECISION_INTERVAL)
	_path_time = _decision_time

func handle(delta: float) -> void:
	character.actions.advance_attack(delta)
	if GameState.game_state not in [GameState.State.HIDING, GameState.State.STARTED]:
		character.movement._apply_movement(delta, Vector2.ZERO, false)
		return
	var world: Node3D = character.get_tree().current_scene
	var navigation: CastleNavigation = world.round_utils.navigation
	_decision_time -= delta
	_path_time -= delta
	_door_time -= delta
	_dodge_time -= delta
	_memory_time = maxf(0.0, _memory_time - delta)
	if _decision_time <= 0.0:
		_decision_time = DECISION_INTERVAL * 0.5 if character.is_hunter else DECISION_INTERVAL
		var previous := _destination
		_choose_destination(world, navigation)
		if previous != _destination:
			_path_time = 0.0
	if character.is_hunter and _sweep_time > 0.0:
		_sweep_time -= delta
		character.model.rotation.y += TAU * delta / SCAN_TIME
		character.movement._apply_movement(delta, Vector2.ZERO, false)
		return
	if _path_time <= 0.0:
		_path_time = INF
		if _target_peer_id != 0 and character.global_position.distance_to(_destination) < 6.0 \
			and navigation.segment_clear(character.global_position, _destination):
			_path = PackedVector3Array([_destination])
		else:
			_path = navigation.find_path(character.global_position, _destination)
		_path_index = 0
	while _path_index < _path.size() and _horizontal_distance(character.global_position, _path[_path_index]) < 0.45:
		_path_index += 1
	var direction := Vector3.ZERO
	if _path_index < _path.size() or is_instance_valid(_interaction) and not _fleeing:
		var waypoint := _path[_path_index] if _path_index < _path.size() else _destination
		direction = waypoint - character.global_position
		direction.y = 0.0
		direction = direction.normalized()
	if not _fleeing and is_instance_valid(_interaction) \
		and _horizontal_distance(character.global_position, _interaction.global_position) <= INTERACTION_DISTANCE \
		and _interaction.can_player_interact(character, true):
		_face(_interaction.global_position - character.global_position, delta)
		if _interaction is PILE:
			_interaction.siphon(character, true)
		elif character.cooldown_timer.is_stopped():
			character.cooldown_timer.start()
			_interaction.interact_for_player(character, true)
			_decision_time = 0.0
		direction = Vector3.ZERO
	if _door_time <= 0.0:
		_door_time = 0.15
		_open_nearby_door(direction, navigation)
	if _dodge_time > 0.0:
		direction = _dodge
	if direction != Vector3.ZERO:
		_face(direction, delta)
		_check_progress(direction, delta)
	else:
		_stuck_time = 0.0
	if _target_peer_id != 0 and is_instance_valid(_target) \
		and character.attack_cooldown_timer.is_stopped() and character.can_reach_attack(_target):
		character.actions.start_attack()
	if _fleeing and character.stamina >= CharacterMovement.AIR_SLIDE_STAMINA \
		and character.ability_cooldown_timer.is_stopped() and character.velocity.dot(direction) > 5.0:
		if character.is_on_floor():
			character.movement.request_jump()
		else:
			character.movement.start_air_slide()
	var local_direction := direction.rotated(Vector3.UP, -character.camera_utils.camera_yaw_offset)
	var sprint: bool = _fleeing or GameState.portal_active or character.stamina > 32.0 \
		or character.is_hunter and _memory_time > 0.0 or GameState.game_state == GameState.State.HIDING
	character.movement._apply_movement(delta, Vector2(local_direction.x, local_direction.z), sprint, _creeping)

func _choose_destination(world: Node3D, navigation: CastleNavigation) -> void:
	if character.is_hunter:
		_choose_hunter_destination(world, navigation)
		return
	_creeping = false
	var finishing := GameState.portal_active and character.global_position.distance_to(GameState.portal_position) < 7.0 \
		and navigation.segment_clear(character.global_position, GameState.portal_position)
	if finishing:
		_interaction = null
		_fleeing = false
		_destination = GameState.portal_position
		if character.movement.can_use_ability():
			character.movement.dodge(_destination - character.global_position)
		return
	var hunter := world.player_container.get_node(str(GameState.hunter_peer_id)) as CharacterBody3D
	if GameState.game_state == GameState.State.STARTED and not hunter.is_stunned:
		var offset := character.global_position - hunter.global_position
		var distance := offset.length()
		if distance < 15.0 and _can_see(hunter):
			var approaching := hunter.velocity.dot(offset.normalized()) > 1.0
			var facing: bool = hunter.model.global_basis.z.dot(offset.normalized()) > 0.6
			if distance < 3.5 or distance < 9.0 and approaching and facing:
				if not _fleeing or _memory_time < 0.6 or _path_index >= _path.size():
					_destination = _flee_destination(hunter.global_position, navigation)
					_memory_time = 1.6
				_fleeing = true
				return
			_creeping = not _fleeing and distance < 12.0 and not facing
	if _fleeing and _memory_time > 0.0 and _path_index < _path.size():
		return
	_fleeing = false
	if GameState.portal_active:
		_interaction = null
		_destination = GameState.portal_position
		return
	if not is_instance_valid(_interaction) or not _available(_interaction):
		_interaction = _choose_task(world, navigation)
	if is_instance_valid(_interaction):
		_destination = _interaction.global_position

func _available(target: Interactable) -> bool:
	if target is RitualStation:
		return target.is_active and not target.is_filled and (target.current_amount > 0 or \
			character.inventory.has_item(CharacterInventory.InventoryItem.WOOD, RitualStation.required_amount_per_use))
	return target is PILE and target.current_amount > 0 and (target.participant == null or target.participant == character)

func _choose_task(world: Node3D, navigation: CastleNavigation) -> Interactable:
	var claimed: Dictionary[Interactable, int] = {}
	for teammate in world.player_container.get_children():
		if teammate == character or not teammate.is_bot or teammate.is_hunter or not GameState.can_player_act(teammate.peer_id):
			continue
		if is_instance_valid(teammate.bot_controller._interaction):
			var assignment: Interactable = teammate.bot_controller._interaction
			claimed[assignment] = claimed.get(assignment, 0) + 1
	var best_distance := INF
	var best: Interactable
	var ready: bool = character.inventory.has_item(CharacterInventory.InventoryItem.WOOD, RitualStation.required_amount_per_use)
	var candidates: Array[Node] = world.shrine_utils.shrine_nodes if ready else world.get_tree().get_nodes_in_group("interactible")
	for candidate in candidates:
		if not _available(candidate):
			continue
		var penalty := float(claimed.get(candidate, 0)) * (150.0 if candidate is RitualStation else 45.0)
		if candidate is PILE:
			penalty += 9.0 if candidate.current_amount == 2 else 16.0
		if character.global_position.distance_to(candidate.global_position) + penalty >= best_distance:
			continue
		var route := navigation.find_path(character.global_position, candidate.global_position)
		var distance := penalty
		for index in range(1, route.size()):
			distance += route[index - 1].distance_to(route[index])
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best

func _choose_hunter_destination(world: Node3D, navigation: CastleNavigation) -> void:
	var closest: CharacterBody3D
	var nearest_distance := INF
	for player in world.player_container.get_children():
		if not character.can_see_hider(player):
			continue
		var distance := character.global_position.distance_to(player.global_position)
		if player.peer_id == _target_peer_id:
			distance -= 2.0
		if distance < nearest_distance:
			nearest_distance = distance
			closest = player
	_target = closest
	if closest != null:
		_target_peer_id = closest.peer_id
		_echo_bell = null
		_sweep_time = 0.0
		_destination = closest.global_position
		_last_velocity = closest.velocity
		_memory_time = 2.4
		var range_to_target := character.global_position.distance_to(closest.global_position)
		if range_to_target > 3.2 and range_to_target < 8.0:
			character.hunter_power.request_cast()
		return
	if _target_peer_id != 0:
		if GameState.can_player_act(_target_peer_id):
			_destination += _last_velocity.limit_length(6.0) * 0.55
		else:
			_memory_time = 0.0
			_sweep_time = SCAN_TIME
		_target_peer_id = 0
	if _memory_time > 0.0:
		if _path_index < _path.size() and _horizontal_distance(character.global_position, _destination) > 1.0:
			return
		_memory_time = 0.0
		_sweep_time = SCAN_TIME
	_echo_bell = _nearest_echo_bell(world)
	if _echo_bell != null:
		_sweep_time = 0.0
		_destination = _echo_bell.global_position
		return
	if _sweep_time > 0.0:
		return
	if _last_shrines != GameState.shrines_completed or _path_index >= _path.size() or _destination != _checkpoint:
		if _checkpoint == Vector3.INF or _destination == _checkpoint and _path_index >= _path.size():
			_sweep_time = SCAN_TIME
		_last_shrines = GameState.shrines_completed
		_checkpoint = _patrol_destination(world, navigation)
		_destination = _checkpoint

func _nearest_echo_bell(world: Node3D) -> EchoBell:
	var nearest_bell: EchoBell
	var nearest_distance := INF
	for candidate in world.get_tree().get_nodes_in_group("echo_bells"):
		var bell := candidate as EchoBell
		if bell == null or not bell.is_ringing:
			continue
		var distance := character.global_position.distance_squared_to(bell.global_position)
		if distance > EchoBell.CHIME_HEARING_RADIUS * EchoBell.CHIME_HEARING_RADIUS:
			continue
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_bell = bell
	return nearest_bell

func _patrol_destination(world: Node3D, navigation: CastleNavigation) -> Vector3:
	if GameState.portal_active:
		if _checkpoint != GameState.portal_position:
			return GameState.portal_position
		var approach := navigation.find_path(GameState.portal_position, GameState.player_spawn_center)
		return approach[mini(7, approach.size() - 1)]
	var best := Vector3.INF
	var best_score := INF
	for shrine in world.shrine_utils.shrine_nodes:
		if not shrine.is_active or shrine.is_filled or shrine.global_position == _checkpoint:
			continue
		var score := character.global_position.distance_to(shrine.global_position) + _random.randf_range(0.0, 12.0)
		if score < best_score:
			best = shrine.global_position
			best_score = score
	if best != Vector3.INF:
		return best
	var angle := _random.randf_range(0.0, TAU)
	var nearby := character.global_position + Vector3(cos(angle), 0.0, sin(angle)) * 9.0
	return navigation.graph.get_point_position(navigation.graph.get_closest_point(nearby))

func _flee_destination(hunter_position: Vector3, navigation: CastleNavigation) -> Vector3:
	var best_position := character.global_position
	var best_score := -INF
	var origin := navigation.graph.get_closest_point(character.global_position)
	var away := character.global_position - hunter_position
	away.y = 0.0
	for angle in [0.0, 0.8, -0.8, 1.6, -1.6]:
		var candidate := character.global_position + away.normalized().rotated(Vector3.UP, angle) * 11.0
		var path := navigation.graph.get_point_path(origin, navigation.graph.get_closest_point(candidate))
		var destination := path[mini(9, path.size() - 1)]
		var clearance := _horizontal_distance(path[mini(3, path.size() - 1)], hunter_position)
		var score := _horizontal_distance(destination, hunter_position) + clearance
		if not navigation.segment_clear(hunter_position, destination):
			score += 3.0
		if score > best_score:
			best_score = score
			best_position = destination
	return best_position

func _open_nearby_door(direction: Vector3, navigation: CastleNavigation) -> void:
	if direction == Vector3.ZERO:
		return
	for interaction in navigation.doors:
		if not is_zero_approx(interaction.open_target_degrees):
			continue
		var offset: Vector3 = interaction.global_position - character.global_position
		offset.y = 0.0
		if offset.length() < 2.2 and offset.normalized().dot(direction) > 0.25:
			interaction.interact_for_player(character, true)

func _check_progress(direction: Vector3, delta: float) -> void:
	if _horizontal_distance(character.global_position, _last_position) >= 0.8:
		_last_position = character.global_position
		_stuck_time = 0.0
		return
	_stuck_time += delta
	if _stuck_time < 0.75:
		return
	_stuck_time = 0.0
	for index in character.get_slide_collision_count():
		var contact := character.get_slide_collision(index)
		var obstacle := contact.get_collider()
		if obstacle is RigidBody3D:
			character.movement.request_jump()
			return
		if obstacle is AnimatableBody3D:
			var edge: Vector3 = obstacle.global_position + obstacle.global_basis.x * 2.7
			var offset: Vector3 = obstacle.global_basis.z * signf(obstacle.global_basis.z.dot(contact.get_normal()))
			var route := PackedVector3Array([edge + offset, edge - offset])
			route.append_array(_path.slice(_path_index))
			_path = route
			_path_index = 0
			return
	_dodge_time = 0.35
	_path_time = _dodge_time
	_dodge = -direction
	var side := -1.0 if _random.randf() < 0.5 else 1.0
	for angle in [90.0, -90.0, 120.0, -120.0]:
		var candidate := direction.rotated(Vector3.UP, deg_to_rad(angle * side))
		if not character.test_move(character.global_transform, candidate * 1.5):
			_dodge = candidate
			return
	character.movement.request_jump()

func _can_see(target: CharacterBody3D) -> bool:
	var origin := character.global_position + Vector3.UP
	var destination := target.global_position + Vector3.UP
	var query := PhysicsRayQueryParameters3D.create(origin, destination, 1, [character.get_rid(), target.get_rid()])
	return character.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _face(direction: Vector3, delta: float) -> void:
	direction.y = 0.0
	if direction.length_squared() > 0.01:
		var target_yaw := atan2(direction.x, direction.z)
		character.model.rotation.y = lerp_angle(character.model.rotation.y, target_yaw, minf(1.0, delta * 12.0))

func _horizontal_distance(origin: Vector3, destination: Vector3) -> float:
	return Vector2(origin.x - destination.x, origin.z - destination.z).length()
