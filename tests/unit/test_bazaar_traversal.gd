extends GutTest

const PlayerScript := preload("res://scenes/player/script.gd")

var level: BazaarMap
var props: InteractablesController

func before_all() -> void:
	level = BazaarMap.new()
	add_child(level)
	props = InteractablesController.new()
	add_child(props)
	props.set_physics_process(false)
	await get_tree().physics_frame

func before_each() -> void:
	props.reset_interactables()

func after_all() -> void:
	props.free()
	level.free()

func _can_cross(start: Vector3, finish: Vector3, knight: bool) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.radius = PlayerScript.KNIGHT_RADIUS if knight else PlayerScript.GNOME_RADIUS
	capsule.height = PlayerScript.KNIGHT_HEIGHT if knight else PlayerScript.GNOME_STAND_HEIGHT
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1
	query.transform.origin = start + Vector3.UP * (capsule.height * 0.5 + 0.03)
	var space := level.get_world_3d().direct_space_state
	if not space.intersect_shape(query, 1).is_empty():
		return false
	query.motion = finish - start
	return is_equal_approx(space.cast_motion(query)[0], 1.0)

func test_spawn_capsules_stand_clear_and_can_take_a_first_step() -> void:
	for knight: bool in [true, false]:
		var positions := BazaarLayout.KNIGHT_SPAWNS if knight else BazaarLayout.GNOME_SPAWNS
		for point: Vector3 in positions:
			var exits := 0
			for direction: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				if _can_cross(point, point + direction * 0.4, knight):
					exits += 1
			assert_gte(exits, 2, "Spawn %s must have two clear exits" % point)

func test_rescue_and_north_stair_leave_both_lanes_clear() -> void:
	var release := BazaarLayout.PEN_POS + Vector3.FORWARD * 2.6
	for knight: bool in [false, true]:
		assert_true(_can_cross(BazaarLayout.PEN_POS, release, knight))
		assert_true(_can_cross(Vector3(1.5, 0, 3.0), Vector3(1.5, 0, 1.0), knight))

func test_pen_pillar_masonry_stays_inside_the_camera_blockers() -> void:
	for index in 4:
		var pillar: Node3D = level.get_node("CellarAndPen/PenPillarStone_%d" % index)
		var blocker: CollisionShape3D = level.get_node("CellarAndPen/PenPillar_%d" % index).get_child(0)
		var half_size: Vector3 = blocker.shape.size * 0.5
		var meshes := pillar.find_children("*", "MeshInstance3D", true, false)
		assert_false(meshes.is_empty())
		for mesh: MeshInstance3D in meshes:
			var bounds := blocker.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
			assert_gte(bounds.position.x, -half_size.x)
			assert_gte(bounds.position.z, -half_size.z)
			assert_lte(bounds.end.x, half_size.x)
			assert_lte(bounds.end.z, half_size.z)

func test_buttress_reaches_gallery_without_a_beam_across_the_steps() -> void:
	for knight: bool in [false, true]:
		assert_true(_can_cross(Vector3(9, 3.5, -5.8), Vector3(9, 4.3, -7.8), knight))

func test_sprinting_below_the_east_sluice_cannot_leave_the_cellar_floor() -> void:
	var runner := preload("res://scenes/player/scene.tscn").instantiate() as CharacterBody3D
	runner._on_before_spawn({"peer_id": 9011, "is_bot": true, "is_hunter": false, "position": Vector3(11.61, BazaarLayout.CELLAR_Y, 8.0)})
	add_child_autofree(runner)
	runner.set_bot_inputs(Vector3(0.79, 0, 0.61), -2.22, true, false, false, false, false, false, false, false)
	for frame in 52:
		await get_tree().physics_frame
	assert_true(runner.is_on_floor())
	assert_almost_eq(runner.position.y, BazaarLayout.CELLAR_Y, 0.03)
	assert_lt(runner.position.x, 12.2)
	assert_gt(runner.position.z, 10.0)

func test_drain_reaches_the_visible_burrow() -> void:
	var arch: Node3D = level.get_node("EastBattlementsAndBurrow/EscapeBurrow")
	assert_eq(arch.global_position, BazaarLayout.BURROW_POS)
	assert_true(_can_cross(BazaarLayout.BURROW_DRAIN_EXIT, arch.global_position, false))

func test_spice_stalls_admit_gnomes_and_stop_knights() -> void:
	var entrance := Vector3(-24, 0, 13.5)
	var exit := Vector3(-24, 0, -0.5)
	assert_true(_can_cross(entrance, exit, false))
	assert_false(_can_cross(entrance, exit, true))
