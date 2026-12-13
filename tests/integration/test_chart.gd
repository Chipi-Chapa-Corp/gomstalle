extends GutTest

const Chart := preload("res://scenes/world/chart.gd")
const PLAYER := preload("res://scenes/player/scene.tscn")

class ChartWorld extends Node3D:
	@onready var player_container: Node = $Players
	@onready var grid_map: GridMap = $GridMap
	@onready var shrine_utils := WorldShrineUtils.new(self)
	@onready var round_utils := WorldRoundUtils.new(self)

var world: ChartWorld
var chart: Chart
var local: CharacterBody3D
var teammate: CharacterBody3D
var hunter: CharacterBody3D
var _previous_state: GameState.State

func before_all() -> void:
	_previous_state = GameState.game_state
	var scene := preload("res://scenes/world/scene.tscn").instantiate()
	scene.set_script(ChartWorld)
	world = scene
	add_child(world)
	world.shrine_utils.register_shrines()
	for peer_id in [1, -2, -3]:
		var actor := PLAYER.instantiate()
		actor.name = str(peer_id)
		actor._on_before_spawn({"peer_id": peer_id, "position": Vector3.ZERO, "is_bot": peer_id != 1})
		world.player_container.add_child(actor)
		actor.set_physics_process(false)
	local = world.player_container.get_node("1")
	teammate = world.player_container.get_node("-2")
	hunter = world.player_container.get_node("-3")
	await get_tree().physics_frame
	await get_tree().physics_frame
	world.round_utils.navigation = CastleNavigation.new(world)
	world.round_utils.navigation.build()
	world.round_utils.initialized = true
	chart = Chart.new(world)
	world.add_child(chart)

func after_all() -> void:
	world.shrine_utils.free()
	world.round_utils.free()
	world.free()
	GameState.reset(_previous_state)

func before_each() -> void:
	GameState.reset(GameState.State.LOBBY)
	GameState.participant_peer_ids = [1, -2, -3]
	GameState._apply_game_start(hunter.peer_id, {})
	GameState.advance_round(GameState.HIDING_SECONDS)
	await get_tree().physics_frame
	await get_tree().process_frame

func after_each() -> void:
	_tab(false)

func _tab(pressed: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_TAB
	key.pressed = pressed
	get_viewport().push_input(key)
	chart._process(0.0)

func test_only_visible_while_surveying_in_play() -> void:
	_tab(true)
	assert_true(chart.visible)
	_tab(false)
	assert_false(chart.visible)
	_tab(true)
	local.camera_utils.camera_override_active = true
	chart._process(0.0)
	assert_false(chart.visible)
	local.camera_utils.camera_override_active = false
	GameState.set_local_paused(true)
	chart._process(0.0)
	assert_false(chart.visible)
	GameState.set_local_paused(false)
	GameState.portal_cinematic_active = true
	chart._process(0.0)
	assert_false(chart.visible)
	GameState.portal_cinematic_active = false
	for state in [GameState.State.RESULTS, GameState.State.LOBBY]:
		GameState.game_state = state
		_tab(true)
		assert_false(chart.visible)

func test_route_uses_live_lights_only_until_the_viewer_can_make_an_offering() -> void:
	var light := StaticBody3D.new()
	light.set_script(Chart.EmberSource)
	add_child_autofree(light)
	light.add_to_group("interactible")
	light.global_position = Vector3(3, 0, 3)
	var station: RitualStation = world.shrine_utils.shrine_nodes[0]
	station.set_active(true)
	station.is_filled = false
	_tab(true)
	assert_eq(chart._destination, light.global_position)
	light.current_amount = 0
	chart._process(0.0)
	assert_false(chart._targets.has(light.global_position))
	light.current_amount = 2
	local.inventory.items[CharacterInventory.InventoryItem.WOOD] = 3
	chart._process(0.0)
	assert_false(chart._targets.has(light.global_position))
	local.inventory.items[CharacterInventory.InventoryItem.WOOD] = 0
	chart._process(0.0)
	assert_eq(chart._sources.get(light.global_position), 2)
	GameState.hunter_peer_id = local.peer_id
	chart._process(0.0)
	assert_true(chart._sources.is_empty())

func test_only_living_teammates_are_visible_and_observable() -> void:
	_tab(true)
	assert_false(chart._teammate(hunter))
	assert_true(chart._teammate(teammate))
	GameState.captured_peer_ids.append(local.peer_id)
	local.camera_utils.watching = teammate
	chart._process(0.0)
	assert_same(chart._focus, teammate)
	local.camera_utils.watching = hunter
	chart._process(0.0)
	assert_ne(chart._focus, hunter)
	local.camera_utils.watching = null
	GameState.escaped_peer_ids.append(teammate.peer_id)
	assert_false(chart._teammate(teammate))
	GameState.escaped_peer_ids.clear()
	GameState.captured_peer_ids.clear()
	GameState.hunter_peer_id = local.peer_id
	assert_false(chart._teammate(teammate))

func test_camera_relative_route_climbs_the_stairs_and_switches_to_the_portal() -> void:
	var upstairs: RitualStation
	for station: RitualStation in world.shrine_utils.shrine_nodes:
		station.set_active(station.artwork.global_position.y > 0)
		if station.is_active:
			upstairs = station
	local.global_position = Vector3(3, 0, 75)
	_tab(true)
	var right: Vector3 = local.camera.global_basis.x
	var east := chart._project(right) - chart._project(Vector3.ZERO)
	assert_almost_eq(east.normalized(), Vector2.RIGHT, Vector2.ONE * 0.001)
	assert_eq(chart._targets.keys(), [upstairs.artwork.global_position])
	assert_gt(chart._path[-1].y, 3.9)
	var crossed_stairs := false
	for point in chart._path:
		if point.y > 1 and point.y < 3 and point.x > 8 and point.z > 79:
			crossed_stairs = true
	assert_true(crossed_stairs)
	upstairs.is_filled = true
	chart._process(0.0)
	assert_true(chart._targets.is_empty())
	assert_true(chart._path.is_empty())
	GameState.portal_active = true
	GameState.portal_position = Vector3(2, 0, 58)
	chart._process(0.0)
	assert_eq(chart._targets.keys(), [GameState.portal_position])
	assert_lt(chart._path[-1].distance_to(GameState.portal_position), 2.0)

func test_route_uses_reachable_distance_and_reacts_when_a_station_fills() -> void:
	local.global_position = Vector3(8, 0, -6)
	var nearest := INF
	for station: RitualStation in world.shrine_utils.shrine_nodes:
		station.set_active(true)
		station.is_filled = false
		nearest = minf(nearest, local.global_position.distance_to(station.artwork.global_position))
	_tab(true)
	assert_eq(chart._targets.size(), world.shrine_utils.shrine_nodes.size())
	var first := chart._destination
	assert_lt(nearest, local.global_position.distance_to(first), "The nearer ritual is behind a wall")
	for station: RitualStation in world.shrine_utils.shrine_nodes:
		if station.artwork.global_position == first:
			station.is_filled = true
	chart._process(0.0)
	assert_false(chart._targets.has(first))
	assert_ne(chart._destination, first)
