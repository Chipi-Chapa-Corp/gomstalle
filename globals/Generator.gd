extends Node

const PILE := preload("res://scenes/pile/scene.tscn")
const CLEARANCE := AABB(Vector3(-0.49, 0, -0.49), Vector3(0.98, 2.6, 0.98))

var _generated_world_instance_id := 0
var _spawn_list: Array[Dictionary] = []
var _furniture_bounds: Array[AABB] = []
var _protected_positions: Array[Vector3] = []
var _navigation: CastleNavigation

func reset() -> void:
	_generated_world_instance_id = 0
	_spawn_list.clear()
	_navigation = null

func generate_for_world(world: Node3D) -> void:
	if not multiplayer.is_server() or _generated_world_instance_id == world.get_instance_id():
		return
	_generated_world_instance_id = world.get_instance_id()
	_furniture_bounds = world.get_node("CastleDressing").get_furniture_bounds()
	_navigation = world.round_utils.navigation
	_protected_positions = [GameState.player_spawn_center]
	for shrine: Node3D in world.shrine_utils.shrine_nodes:
		_protected_positions.append(shrine.global_position)
	_spawn_list = _build_spawn_list(randi())
	_apply_spawn_list(_spawn_list)
	var reserve := Timer.new()
	reserve.wait_time = 8.0
	reserve.timeout.connect(_check_supply.bind(world))
	world.add_child(reserve)
	reserve.start()

func _check_supply(world: Node3D) -> void:
	if GameState.game_state not in [GameState.State.HIDING, GameState.State.STARTED] or GameState.portal_active:
		return
	var unpaid := 0
	for shrine: RitualStation in world.shrine_utils.shrine_nodes:
		if shrine.is_active and shrine.current_amount == 0:
			unpaid += 1
	var holdings: Array[int] = []
	for player in world.player_container.get_children():
		if not player.is_hunter and not player.is_dead and GameState.can_player_act(player.peer_id):
			holdings.append(player.inventory.items[CharacterInventory.InventoryItem.WOOD])
	if unpaid == 0 or holdings.is_empty():
		return
	var spent: Array[Interactable] = []
	var singles := 0
	var pairs := 0
	for pile in world.get_node("Generated").get_children():
		var receiver := pile.get_node("Receiver")
		match receiver.current_amount:
			0: spent.append(receiver)
			1: singles += 1
			2: pairs += 1
	if not spent.is_empty() and not _can_fund(holdings, unpaid, singles, pairs):
		var source: Interactable = spent.pick_random()
		source.rekindle.rpc()

func _can_fund(holdings: Array[int], unpaid: int, singles: int, pairs: int, index := 0) -> bool:
	if unpaid == 0:
		return true
	if index == holdings.size():
		return false
	for offerings in range(unpaid, -1, -1):
		var missing := maxi(0, offerings * RitualStation.required_amount_per_use - holdings[index])
		for twins in mini(pairs, ceili(missing * 0.5)) + 1:
			var loose := maxi(0, missing - twins * 2)
			if loose <= singles and _can_fund(holdings, unpaid - offerings, singles - loose, pairs - twins, index + 1):
				return true
	return false

func synchronize_peer(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_spawn_list.rpc_id(peer_id, _spawn_list)

func _build_spawn_list(spawn_seed: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = spawn_seed
	var layout: Array[Dictionary] = []
	var used: Array[Vector3] = []
	var rich_room := 0
	for room in CastleDressing.ROOM_BOUNDS.size():
		if room % 3 == 0:
			rich_room = room + rng.randi_range(0, 2)
		var sites := _lamp_sites(CastleDressing.ROOM_BOUNDS[room])
		while not sites.is_empty():
			var index := rng.randi_range(0, sites.size() - 1)
			var site: Transform3D = sites.pop_at(index)
			var position := site.origin
			if not _is_position_free(position, used, 4.5):
				continue
			var obstacle := AABB(position + CLEARANCE.position, CLEARANCE.size)
			if not _has_placement_clearance(obstacle) or not _navigation.can_reach_floor(position):
				continue
			if not _navigation.try_reserve_obstacle(obstacle, position, CastleBotController.INTERACTION_DISTANCE):
				continue
			var enriched := room == rich_room
			if GameState.target_player_count == 4:
				enriched = not enriched
			layout.append({"site": site, "room": room, "amount": 2 if enriched else 1})
			used.append(position)
			break
	return layout

func _lamp_sites(room: Rect2) -> Array[Transform3D]:
	var sites: Array[Transform3D] = []
	var interior := room.grow(-1.1)
	for prop in _furniture_bounds:
		var center := prop.get_center()
		if not room.has_point(Vector2(center.x, center.z)) or prop.size.y < 0.65:
			continue
		var floor_height := snappedf(prop.position.y, 4.0)
		if absf(floor_height - prop.position.y) > 0.4:
			continue
		center.y = floor_height
		for side in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var position: Vector3 = center + side * (prop.size * 0.5 + Vector3.ONE * 0.94)
			if interior.has_point(Vector2(position.x, position.z)):
				sites.append(Transform3D(Basis(Vector3.UP, atan2(side.x, side.z)), position))
	return sites

func _is_position_free(position: Vector3, used_positions: Array[Vector3], min_distance: float) -> bool:
	if position.distance_to(GameState.player_spawn_center) < GameState.player_spawn_radius + 1.5:
		return false
	for protected in _protected_positions:
		if position.distance_to(protected) < 3.5:
			return false
	for furniture in _furniture_bounds:
		if furniture.grow(0.8).has_point(position):
			return false
	for used_position in used_positions:
		if position.distance_to(used_position) < min_distance:
			return false
	return true

func _has_placement_clearance(obstacle: AABB) -> bool:
	for door in _navigation.doors:
		if obstacle.grow(2.2).has_point(door.body.global_position):
			return false
	var shape := BoxShape3D.new()
	shape.size = obstacle.size + Vector3(0.7, 0, 0.7)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, obstacle.get_center() + Vector3.UP * 0.1)
	query.collision_mask = 1
	query.exclude = _navigation.excluded_bodies
	return _navigation.world.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

@rpc("authority", "call_local", "reliable")
func _apply_spawn_list(spawn_list: Array[Dictionary]) -> void:
	var generated := Node3D.new()
	generated.name = "Generated"
	get_tree().current_scene.add_child(generated)
	for entry in spawn_list:
		var pile: Node3D = PILE.instantiate()
		pile.name = "Wood_%02d" % entry.room
		pile.transform = generated.global_transform.affine_inverse() * entry.site
		pile.room = entry.room
		pile.get_node("Receiver").current_amount = entry.amount
		generated.add_child(pile)
