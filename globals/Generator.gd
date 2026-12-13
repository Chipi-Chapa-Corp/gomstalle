extends Node

class SceneSpawnConfig:
	var scene: PackedScene
	var amount: int
	var density: float
	var container_path: NodePath
	var configure_method: Callable

	func _init(scene_value: PackedScene, amount_value: int, density_value: float, container_path_value: NodePath, configure_method_value: Callable) -> void:
		scene = scene_value
		amount = amount_value
		density = density_value
		container_path = container_path_value
		configure_method = configure_method_value

var SPAWN_CONFIGS: Array[SceneSpawnConfig] = [
	SceneSpawnConfig.new(preload("res://scenes/pile/scene.tscn"), 40, 4.5, NodePath("Generated"), _configure_wood_pile),
]

var _configs := SPAWN_CONFIGS
var _generated_world_instance_id: int = 0
var _applied_world_instance_id: int = 0
var _spawn_seed: int = 0
var _has_generated: bool = false
var _pile_amount_overrides: Dictionary = {}

func reset() -> void:
	_generated_world_instance_id = 0
	_applied_world_instance_id = 0
	_spawn_seed = 0
	_has_generated = false
	_pile_amount_overrides.clear()

func generate_for_world(world: Node3D) -> void:
	if not multiplayer.is_server():
		return
	var world_instance_id := world.get_instance_id()
	if _generated_world_instance_id == world_instance_id:
		return
	_generated_world_instance_id = world_instance_id
	_pile_amount_overrides.clear()
	_spawn_seed = maxi(1, int(Time.get_ticks_usec()))
	_has_generated = true
	_apply_seed.rpc(_spawn_seed, _pile_amount_overrides)

func sync_to_peer(peer_id: int) -> void:
	if not multiplayer.is_server() or not _has_generated:
		return
	_apply_seed.rpc_id(peer_id, _spawn_seed, _pile_amount_overrides)

func record_pile_amount(pile_index: int, remaining_amount: int) -> void:
	if not multiplayer.is_server() or pile_index < 0:
		return
	_pile_amount_overrides[pile_index] = remaining_amount

func _collect_floor_cells(grid_map: GridMap) -> Array[Vector3i]:
	var floor_cells: Array[Vector3i] = Utils.get_wall_adjacent_floor_cells(grid_map)
	if floor_cells.is_empty():
		floor_cells = Utils.get_floor_cells(grid_map)
	assert(not floor_cells.is_empty())
	return floor_cells

func _build_spawn_list(grid_map: GridMap, floor_cells: Array[Vector3i], spawn_seed: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = spawn_seed
	var spawn_list: Array[Dictionary] = []
	var used_positions: Array[Vector3] = []
	for config_index in _configs.size():
		var config := _configs[config_index]
		var max_attempts := config.amount * 25
		var spawned_for_config := 0
		var attempts := 0
		while spawned_for_config < config.amount and attempts < max_attempts:
			attempts += 1
			var cell: Vector3i = floor_cells[rng.randi_range(0, floor_cells.size() - 1)]
			var position := _cell_position(grid_map, cell)
			if not _is_position_free(position, used_positions, config.density):
				continue
			var instance_seed := int(rng.randi())
			spawn_list.append({"config_index": config_index, "cell": cell, "instance_seed": instance_seed})
			used_positions.append(position)
			spawned_for_config += 1
	return spawn_list

func _cell_position(grid_map: GridMap, cell: Vector3i) -> Vector3:
	return grid_map.to_global(grid_map.map_to_local(cell))

func _is_position_free(position: Vector3, used_positions: Array[Vector3], min_distance: float) -> bool:
	var position_2d := Vector2(position.x, position.z)
	for used_position in used_positions:
		if position_2d.distance_to(Vector2(used_position.x, used_position.z)) < min_distance:
			return false
	return true

func _get_or_create_container(world: Node3D, container_path: NodePath) -> Node3D:
	if container_path == NodePath("Generated"):
		var existing = world.get_node_or_null("Generated")
		if existing != null:
			assert(existing is Node3D)
			return existing as Node3D
		var generated_container := Node3D.new()
		generated_container.name = "Generated"
		world.add_child(generated_container)
		return generated_container
	var container = world.get_node(container_path)
	assert(container is Node3D)
	return container as Node3D

@rpc("authority", "call_local", "reliable")
func _apply_seed(spawn_seed: int, amount_overrides: Dictionary) -> void:
	var world = get_tree().current_scene
	if world == null or not world is Node3D or world.get("grid_map") == null:
		return
	var world_instance_id := world.get_instance_id()
	if _applied_world_instance_id == world_instance_id:
		return
	_applied_world_instance_id = world_instance_id
	var grid_map: GridMap = world.grid_map
	var floor_cells := _collect_floor_cells(grid_map)
	var spawn_list := _build_spawn_list(grid_map, floor_cells, spawn_seed)
	for entry_index in spawn_list.size():
		if amount_overrides.has(entry_index) and int(amount_overrides[entry_index]) <= 0:
			continue
		var entry := spawn_list[entry_index]
		var config_index: int = entry["config_index"]
		var config := _configs[config_index]
		var target_container := _get_or_create_container(world as Node3D, config.container_path)
		var instance = config.scene.instantiate()
		assert(instance is Node3D)
		var instance_node: Node3D = instance
		instance_node.name = "Generated_%d_%d" % [config_index, entry_index]
		target_container.add_child(instance_node)
		var cell: Vector3i = entry["cell"]
		var position := _cell_position(grid_map, cell)
		instance_node.global_position = position
		if config.configure_method != null:
			config.configure_method.call(instance_node, position, int(entry["instance_seed"]))
		var receiver := instance_node.get_node_or_null("Receiver")
		if receiver != null and receiver.has_method("configure_generated"):
			var override_amount := int(amount_overrides[entry_index]) if amount_overrides.has(entry_index) else -1
			receiver.configure_generated(entry_index, override_amount)

func _configure_wood_pile(instance: Node3D, _position: Vector3, instance_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = instance_seed
	instance.rotation.y = rng.randf_range(0.0, TAU)
