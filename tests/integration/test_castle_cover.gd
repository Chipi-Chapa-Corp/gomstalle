extends GutTest

class CoverWorld extends Node3D:
	@onready var grid_map: GridMap = $GridMap
	@onready var player_container: Node = $Players
	var round_utils: WorldRoundUtils

var world: CoverWorld
var cover: Node3D
var bounds: Array[AABB]

func before_all() -> void:
	var castle: Node3D = load("res://scenes/world/scene.tscn").instantiate()
	castle.set_script(CoverWorld)
	world = castle
	world.get_node("UI").free()
	world.get_node("Background").free()
	add_child(world)
	var dressing: CastleDressing = world.get_node("CastleDressing")
	var original := dressing.get_furniture_bounds().size()
	preload("res://scenes/world/castle_cover.gd").install(world)
	bounds = dressing.get_furniture_bounds().slice(original)
	cover = world.get_node("CastleCover")
	await get_tree().physics_frame
	await get_tree().physics_frame
	world.round_utils = WorldRoundUtils.new(world)
	world.round_utils.navigation = CastleNavigation.new(world)
	world.round_utils.navigation.build()

func after_all() -> void:
	world.round_utils.free()
	world.free()

func test_each_stack_hides_a_croucher_on_reachable_floor_but_leaves_standing_players_exposed() -> void:
	var graph := world.round_utils.navigation.graph
	var points := graph.get_point_ids()
	var space := world.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	assert_gt(cover.get_child_count(), 0)
	for stack: StaticBody3D in cover.get_children():
		var usable := false
		for point in points:
			var floor_point := graph.get_point_position(point)
			var approach := stack.global_position - floor_point
			if approach.length() > 3.5:
				continue
			ray.from = floor_point + Vector3.UP * HunterSight.CROUCH_RAY
			ray.to = ray.from + approach.limit_length(1.35)
			if space.intersect_ray(ray).get("collider") != stack:
				continue
			ray.from = floor_point + Vector3.UP * HunterSight.STANDING_RAY
			ray.to = ray.from + approach
			if space.intersect_ray(ray).is_empty():
				usable = true
				break
		assert_true(usable, "Crouch behind %s" % stack.name)

func test_cover_clears_furniture_and_lobby_slots() -> void:
	var shapes := cover.find_children("*", "CollisionShape3D")
	assert_eq(bounds.size(), shapes.size())
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = 1
	for collider: CollisionShape3D in shapes:
		query.shape = collider.shape
		query.transform = collider.global_transform.translated(Vector3.UP * 0.1)
		query.exclude = [collider.get_parent().get_rid()]
		assert_true(world.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty(), str(collider.get_path()))
	var lobby := WorldPlayerListUtils.new(world)
	autofree(lobby)
	for count in preload("res://scenes/main/script.gd").PARTY_SIZES:
		lobby._slots.resize(count)
		for slot in count:
			assert_true(CastleClearance.blockers(bounds, lobby._lobby_position(slot)).is_empty())

func test_portal_never_opens_under_cover() -> void:
	var portal := WorldPortalUtils.new(world)
	autofree(portal)
	var library := world.grid_map.mesh_library
	var candidates := portal._collect_floor_candidates()
	assert_false(candidates.is_empty())
	for candidate in candidates:
		var placement := portal._get_cell_global_transform(candidate.cell) * library.get_item_mesh_transform(candidate.item_id)
		var tile := (placement * library.get_item_mesh(candidate.item_id).get_aabb()).grow(0.06)
		assert_false(bounds.any(func(obstacle: AABB) -> bool: return tile.intersects(obstacle)), "Portal at %s opens beneath cover" % candidate.position)
