extends GutTest

class CoverWorld extends Node3D:
	@onready var grid_map: GridMap = $GridMap
	@onready var player_container: Node = $Players
	var round_utils: WorldRoundUtils

var world: CoverWorld
var cover: Node3D
var bounds: Array[AABB]
var furniture: Array[AABB]

func before_all() -> void:
	var castle: Node3D = load("res://scenes/world/scene.tscn").instantiate()
	castle.set_script(CoverWorld)
	world = castle
	world.get_node("UI").free()
	add_child(world)
	var dressing: CastleDressing = world.get_node("CastleDressing")
	furniture = dressing.get_furniture_bounds().duplicate()
	preload("res://scenes/world/castle_cover.gd").install(world)
	bounds = dressing.get_furniture_bounds().slice(furniture.size())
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
	assert_gt(cover.get_child_count(), 0)
	for stack: StaticBody3D in cover.get_children():
		assert_true(_has_hiding_place(stack), "Crouch behind %s" % stack.name)

func _has_hiding_place(stack: StaticBody3D) -> bool:
	var navigation := world.round_utils.navigation
	var graph := navigation.graph
	var space := world.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	var points := navigation._points_in(AABB(stack.global_position, Vector3.ZERO).grow(3.5))
	for hiding_point in points:
		var hider := graph.get_point_position(hiding_point)
		for hunting_point in points:
			var hunter := graph.get_point_position(hunting_point)
			if (hider - stack.global_position).dot(hunter - stack.global_position) >= 0:
				continue
			ray.from = hider + Vector3.UP * HunterSight.CROUCH_RAY
			ray.to = ray.from + (hunter - hider).limit_length(1.35)
			if space.intersect_ray(ray).get("collider") != stack:
				continue
			ray.from = hider + Vector3.UP * HunterSight.STANDING_RAY
			ray.to = hunter + Vector3.UP * HunterSight.STANDING_RAY
			if space.intersect_ray(ray).is_empty():
				return true
	return false

func test_cover_clears_furniture_and_lobby_slots() -> void:
	var shapes := cover.find_children("*", "CollisionShape3D")
	assert_eq(bounds.size(), shapes.size())
	for footprint in bounds:
		assert_false(furniture.any(func(obstacle: AABB) -> bool: return footprint.intersects(obstacle)), "Furniture overlaps %s" % footprint)
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = 1
	for collider: CollisionShape3D in shapes:
		assert_true(collider.shape is BoxShape3D or collider.shape is CylinderShape3D)
		var top := (collider.global_transform * collider.shape.get_debug_mesh().get_aabb()).end.y
		assert_between(top, HunterSight.CROUCH_RAY + 0.05, HunterSight.STANDING_RAY, str(collider.get_path()))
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
	assert_false(candidates.any(func(candidate: WorldPortalUtils.PortalCandidate) -> bool:
		return candidate.position == Vector3(-34, 0, -6)), "The library gallery crosses the rising arch")
	for candidate in candidates:
		var placement := portal._get_cell_global_transform(candidate.cell) * library.get_item_mesh_transform(candidate.item_id)
		var tile := (placement * library.get_item_mesh(candidate.item_id).get_aabb()).grow(0.06)
		assert_false(bounds.any(func(obstacle: AABB) -> bool: return tile.intersects(obstacle)), "Portal at %s opens beneath cover" % candidate.position)
