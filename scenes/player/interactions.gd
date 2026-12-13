extends Node
class_name CharacterInteractions

const Pile := preload("res://scenes/pile/script.gd")

var character: CharacterBody3D
var _focus_until := 0

func _init(node: CharacterBody3D) -> void:
	character = node

func _ready() -> void:
	set_physics_process(false)

func focus_task(station: RitualStation, skill: bool) -> void:
	character.task_focus = station
	var duration := 950 if skill else 1400
	if station.kind == RitualArtwork.Kind.ORRERY and not station.is_filled:
		duration = RitualStation.PERIOD_MSEC
	elif station.kind == RitualArtwork.Kind.GRIMOIRE:
		duration = 1900
	_focus_until = GameState.simulation_msec + duration
	set_physics_process(true)

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(character.task_focus) or not character.task_focus is RitualStation:
		set_physics_process(false)
		return
	var station := character.task_focus as RitualStation
	if GameState.simulation_msec >= _focus_until or character.is_dead or character.is_stunned or character.item != null \
			or not station.is_inside_tree() or station.artwork.participant != character or character.velocity.y > 0.1 \
			or Vector2(character.velocity.x, character.velocity.z).length_squared() > 0.2 \
			or character.global_position.distance_squared_to(station.artwork.global_position) > (character.interact_radius + 0.75) ** 2:
		character.task_focus = null
		set_physics_process(false)

func handle(_delta: float) -> void:
	_update_target()
	if character.item == null and character.closest_item is Pile:
		character.closest_item.siphon(character, Input.is_action_pressed("interact"))
		return
	if character.item == null and character.closest_item is RitualStation and character.closest_item.current_amount > 0:
		if character.is_on_floor():
			var station := character.closest_item as RitualStation
			var direction := -1
			if station.kind == RitualArtwork.Kind.CAULDRON:
				direction = station.artwork.trace_arrow(get_viewport().get_mouse_position())
			for arrow in RitualStation.ARROWS.size():
				if Input.is_action_just_pressed(RitualStation.ARROWS[arrow]):
					direction = arrow
					break
			if direction >= 0:
				station.interact(true, {"arrow": direction, "step": station.step})
		return
	if character.cooldown_timer.time_left > 0.0 or not Input.is_action_just_pressed("interact"):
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
		character.closest_item.interact(true, {})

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
