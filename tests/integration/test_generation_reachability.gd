extends GutTest

class GenerationWorld extends Node3D:
	var grid_map: GridMap

func test_generation_preserves_connected_floors_and_all_shrine_approaches() -> void:
	var world := GenerationWorld.new()
	var source: Node3D = load("res://scenes/world/scene.tscn").instantiate()
	source.set_script(null)
	world.grid_map = source.get_node("GridMap")
	world.grid_map.owner = null
	source.remove_child(world.grid_map)
	world.add_child(world.grid_map)
	var shrines := source.get_node("Shrines")
	shrines.owner = null
	source.remove_child(shrines)
	world.add_child(shrines)
	source.free()
	var dressing := CastleDressing.new()
	dressing.name = "CastleDressing"
	dressing.baked_scene = load("res://assets/lighting/castle.scn")
	world.add_child(dressing)
	add_child_autofree(world)
	preload("res://scenes/world/castle_cover.gd").install(world)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var navigation := CastleNavigation.new(world)
	navigation.build()
	var generator := preload("res://globals/Generator.gd").new()
	add_child_autofree(generator)
	generator._navigation = navigation
	generator._furniture_bounds = dressing.get_furniture_bounds()
	generator._protected_positions = [GameState.player_spawn_center]
	for shrine: Node3D in shrines.get_children():
		generator._protected_positions.append(shrine.global_position + Vector3.UP)
	for sealed_floor in [Vector3(6, 0, 90), Vector3(10, 0, 86)]:
		assert_false(navigation.can_reach_floor(sealed_floor), "The enclosed ground floor below the terrace must never hold embers")
		assert_true(navigation.can_reach_floor(sealed_floor + Vector3.UP * 4), "Its reachable upper floor must remain available")
	var before_stair_block := navigation.graph.get_point_count()
	assert_false(navigation.try_reserve_obstacle(AABB(Vector3(8.5, 0, 79), Vector3(3, 5, 6)), Vector3(10, 0, 81), 1.8), "An obstacle severing the only staircase must be rejected")
	assert_eq(navigation.graph.get_point_count(), before_stair_block, "Rejected occupancy must restore navigation")
	assert_eq(navigation._reachable_points().size(), before_stair_block)
	var layouts: Dictionary[int, bool] = {}
	var original_count := GameState.target_player_count
	for seed_value in [94721, 641, 0, 17081, 85520]:
		GameState.target_player_count = 4 + layouts.size() % 3
		if not layouts.is_empty():
			navigation = CastleNavigation.new(world)
			navigation.build()
			generator._navigation = navigation
		var entries: Array[Dictionary] = generator._build_spawn_list(seed_value)
		layouts[hash(entries)] = true
		_check_layout(entries, generator, navigation, shrines)
	GameState.target_player_count = original_count
	assert_eq(layouts.size(), 5)

func _check_layout(entries: Array[Dictionary], generator: Node, navigation: CastleNavigation, shrines: Node) -> void:
	assert_eq(entries.size(), CastleDressing.ROOM_NAMES.size(), "Every room should have one reachable source")
	assert_eq(navigation._reachable_points().size(), navigation.graph.get_point_count(), "Accepted piles must leave every remaining floor connected")
	for shrine: Node3D in shrines.get_children():
		var receiver: RitualStation = shrine.get_node("Receiver")
		var path := navigation.find_path(GameState.player_spawn_center, receiver.global_position)
		var offset := path[-1] - receiver.global_position
		assert_lte(Vector2(offset.x, offset.z).length(), CastleBotController.INTERACTION_DISTANCE, "Approach %s after placing the fuel" % shrine.name)
		assert_lt(absf(offset.y), 2.0, "Approach %s from the correct floor" % shrine.name)
	var supply := 0
	for entry in entries:
		supply += entry.amount
		var position: Vector3 = entry.site.origin
		assert_eq(CastleDressing.get_room_name(position), CastleDressing.ROOM_NAMES[entry.room])
		var anchor: Vector3 = position - entry.site.basis.z
		assert_true(generator._furniture_bounds.any(func(prop: AABB): return prop.grow(0.4).has_point(anchor)), "Each light belongs beside a furnishing")
		assert_true(generator._has_placement_clearance(AABB(position + generator.CLEARANCE.position, generator.CLEARANCE.size)))
		var approach := navigation.graph.get_point_position(navigation.graph.get_closest_point(position))
		assert_lt(approach.distance_to(position), CastleBotController.INTERACTION_DISTANCE, "Every pile must have a reachable interaction position")
		assert_true(navigation.segment_clear(approach, position), "The approach must be on the visible side of the furniture")
		for protected in generator._protected_positions:
			assert_gte(position.distance_to(protected), 3.5, "Embers must preserve shrine and spawn interaction space")
	assert_eq(supply, 30 if GameState.target_player_count == 4 else 24)
