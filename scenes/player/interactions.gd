extends Node
class_name CharacterInteractions

var character: CharacterBody3D
var _focus_until := 0

func _init(node: CharacterBody3D) -> void:
	character = node

func _ready() -> void:
	set_physics_process(false)

func focus_task(station: RitualStation, skill: bool) -> void:
	character.task_focus = station
	var duration := 530 if skill else 880
	if station.kind == RitualArtwork.Kind.ORRERY and not station.is_filled:
		duration = RitualStation.PERIOD_MSEC
	elif station.kind == RitualArtwork.Kind.GRIMOIRE:
		duration = 970
	_focus_until = GameState.simulation_msec + duration
	set_physics_process(true)

func _physics_process(_delta: float) -> void:
	var station := character.task_focus as RitualStation
	if GameState.simulation_msec >= _focus_until or character.is_dead or character.is_stunned or character.item != null \
			or not is_instance_valid(station) or not station.is_inside_tree() or station.artwork.participant != character \
			or character.global_position.distance_squared_to(station.artwork.global_position) > (character.interact_radius + 0.75) ** 2:
		character.task_focus = null
		set_physics_process(false)

func handle(_delta: float) -> void:
	_update_target()
	if character.cooldown_timer.time_left > 0.0:
		return
	var ritual: bool = character.item == null and character.closest_item is RitualStation \
		and character.is_on_floor() and character.closest_item.skill_requested()
	if not ritual and not Input.is_action_just_pressed("interact"):
		return
	if character.is_hunter and Input.is_action_just_pressed("attack"):
		return
	if character.item != null:
		character.cooldown_timer.start()
		character.item.interact(false, {})
		character.rpc("play_action_animation", &"Throw")
	elif character.closest_item != null:
		character.cooldown_timer.start()
		if not character.closest_item is RitualStation:
			character.rpc("play_action_animation", &"Interact")
		character.closest_item.interact(true, {"ritual": true} if ritual else {})

func _update_target() -> void:
	if character.item != null:
		return
	var next_closest_item: Interactable
	character.interact_query_params.transform = Transform3D(Basis.IDENTITY, character.global_position + Vector3.UP * 0.6)
	var hits: Array[Dictionary] = character.space.intersect_shape(character.interact_query_params, character.max_interact_results)
	var best_distance := INF
	for hit in hits:
		var collider := hit["collider"] as Interactable
		if collider == null or not collider.is_in_group("interactible"):
			continue
		if not collider.can_player_interact(character, true):
			continue
		var distance := character.global_position.distance_squared_to(collider.global_position)
		if distance < best_distance:
			best_distance = distance
			next_closest_item = collider
	if next_closest_item != null and next_closest_item == character.closest_item:
		return
	if is_instance_valid(character.closest_item):
		character.closest_item.notice(false)
	character.closest_item = next_closest_item
	if character.closest_item != null:
		character.closest_item.notice(true)
