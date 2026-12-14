extends GutTest

const PLAYER := preload("res://scenes/player/scene.tscn")
const LIGHT := preload("res://scenes/pile/scene.tscn")
const EMBER := CharacterInventory.InventoryItem.WOOD
const Pile := preload("res://scenes/pile/script.gd")

class Arena extends Node3D:
	var player_container := Node.new()
	var shrine_utils := WorldShrineUtils.new(self)

var arena: Arena
var player: CharacterBody3D
var teammate: CharacterBody3D
var source: Pile
var original_state: GameState.State

func before_each() -> void:
	original_state = GameState.game_state
	GameState.reset(GameState.State.HIDING)
	GameState.participant_peer_ids = [1, -2]
	arena = Arena.new()
	arena.add_child(arena.player_container)
	arena.add_child(arena.shrine_utils)
	add_child_autofree(arena)
	var lamp := LIGHT.instantiate()
	source = lamp.get_node("Receiver")
	source.current_amount = 2
	arena.add_child(lamp)
	player = _actor(1, 1.65)
	teammate = _actor(-2, -1.65)
	await get_tree().physics_frame
	await get_tree().physics_frame

func after_each() -> void:
	Input.action_release("interact")
	GameState.reset(original_state)

func _actor(peer_id: int, depth: float) -> CharacterBody3D:
	var actor := PLAYER.instantiate()
	actor._on_before_spawn({"peer_id": peer_id, "position": Vector3(0, 0, depth), "is_bot": peer_id < 0})
	arena.player_container.add_child(actor)
	actor.set_physics_process(false)
	return actor

func test_hold_releases_the_spirits_and_leaves_a_spent_lamp() -> void:
	Input.action_press("interact")
	for step in 5:
		player.interactions.handle(0.1)
		GameState._physics_process(0.1)
	assert_same(player.closest_item, source)
	assert_same(player.task_focus, source)
	assert_between(source.progress, 0.5, 0.6)
	Input.action_release("interact")
	player.interactions.handle(0.1)
	assert_null(source.participant)
	assert_null(player.task_focus)
	assert_eq(source.progress, 0.0)
	assert_eq(player.inventory.items[EMBER], 0)
	Input.action_press("interact")
	for step in 12:
		GameState._physics_process(0.1)
		player.interactions.handle(0.1)
	assert_eq(player.inventory.items[EMBER], 2)
	assert_null(player.task_focus)
	assert_null(player.closest_item)
	assert_eq(source.current_amount, 0)
	assert_eq(source.collision_layer, 0)
	assert_true(source.get_parent().get_node("Vessel").is_visible_in_tree())
	assert_false(source.can_player_interact(teammate, true))
	assert_false(source.get_parent().is_queued_for_deletion())

func test_bot_holds_the_same_exclusive_channel_and_clients_cannot_choose_the_award() -> void:
	teammate.is_hunter = true
	source.siphon(teammate, true)
	assert_null(source.participant)
	teammate.is_hunter = false
	for step in 5:
		source.siphon(teammate, true)
		source.interact(true, {"peer_id": -2, "amount": 99, "progress": 1.0})
		source.interact(false, {})
		GameState._physics_process(0.2)
	assert_same(source.participant, teammate)
	assert_eq(teammate.inventory.items[EMBER], 0)
	source.siphon(teammate, true)
	source.interact(true, {})
	assert_eq(teammate.inventory.items[EMBER], 2)
	assert_eq(player.inventory.items[EMBER], 0)
	assert_null(teammate.task_focus)
	assert_eq(source.current_amount, 0)

func test_host_rechecks_actor_and_sight_during_extraction() -> void:
	source.interact(true, {})
	player.position.z = 5.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_null(source.participant)
	player.position.z = 1.65
	source.interact(true, {})
	player.is_stunned = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_null(player.task_focus)
	player.is_stunned = false
	source.interact(true, {})
	assert_same(source.participant, player)
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	wall.add_child(collision)
	wall.position = Vector3(0, 0.7, 0.89)
	arena.add_child(wall)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_null(source.participant)
	assert_false(source.can_player_interact(player, true))
	assert_eq(player.inventory.items[EMBER], 0)
	assert_eq(source.current_amount, 2)

func test_dropped_channel_does_not_consume_or_lock_the_site() -> void:
	source.interact(true, {})
	GameState._physics_process(1.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_null(source.participant)
	assert_null(player.task_focus)
	source.siphon(teammate, true)
	assert_same(source.participant, teammate)
	GameState.captured_peer_ids.append(teammate.peer_id)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_null(source.participant)
	assert_eq(source.current_amount, 2)

func test_pairs_cannot_be_split_and_one_hider_can_fund_multiple_rituals() -> void:
	assert_false(Generator._can_fund([2, 2], 2, 0, 1))
	assert_true(Generator._can_fund([2, 2], 2, 2, 0))
	assert_true(Generator._can_fund([0, 0], 2, 0, 3))
	assert_false(Generator._can_fund([1, 1, 1], 1, 0, 0))
	assert_true(Generator._can_fund([4, 2], 3, 1, 1))

func test_only_a_shortage_after_capture_or_departure_rekindles_one_lamp() -> void:
	var lights := Node3D.new()
	lights.name = "Generated"
	arena.add_child(lights)
	source.get_parent().reparent(lights)
	var second := LIGHT.instantiate()
	second.position.x = 5.0
	lights.add_child(second)
	var other := second.get_node("Receiver")
	var station := preload("res://scenes/shrine/scene.tscn").instantiate()
	station.position.x = -5.0
	arena.add_child(station)
	var shrine: RitualStation = station.get_node("Receiver")
	arena.shrine_utils.shrine_nodes.append(shrine)
	for step in 6:
		source.siphon(teammate, true)
		GameState._physics_process(0.2)
	Generator._check_supply(arena)
	assert_eq(source.current_amount, 0, "One collectible ember finishes the teammate's pair")
	GameState.captured_peer_ids.append(teammate.peer_id)
	Generator._check_supply(arena)
	assert_eq(source.current_amount, 2)
	assert_true(source.can_player_interact(player, true))
	GameState.captured_peer_ids.clear()
	for step in 6:
		source.siphon(teammate, true)
		GameState._physics_process(0.2)
	teammate.position = Vector3(5, 0, -1.65)
	for step in 6:
		other.siphon(teammate, true)
		GameState._physics_process(0.2)
	assert_eq(teammate.inventory.items[EMBER], 5)
	Generator._check_supply(arena)
	assert_eq(source.current_amount + other.current_amount, 0)
	teammate.free()
	shrine.current_amount = 3
	Generator._check_supply(arena)
	assert_eq(source.current_amount + other.current_amount, 0, "Primed rituals are already paid for")
	shrine.current_amount = 0
	Generator._check_supply(arena)
	assert_ne(source.current_amount > 0, other.current_amount > 0, "One lamp rekindles per check")
