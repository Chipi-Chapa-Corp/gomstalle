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

func _spawn_runner(start: Vector3, knight: bool) -> CharacterBody3D:
	var runner := preload("res://scenes/player/scene.tscn").instantiate() as CharacterBody3D
	runner._on_before_spawn({"peer_id": 9012 if knight else 9011, "is_bot": true, "is_hunter": knight, "position": start})
	add_child_autofree(runner)
	return runner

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
	var runner := _spawn_runner(Vector3(11.61, BazaarLayout.CELLAR_Y, 8.0), false)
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
	assert_true(_can_cross(Vector3(20.6, 0, 17.6), arch.global_position, false))
	var portal: MeshInstance3D = arch.get_node("BurrowPortalDisc")
	var approach := arch.global_position.direction_to(BazaarLayout.BURROW_DRAIN_EXIT)
	for quarter_turn in 4:
		assert_gt(portal.global_basis.y.dot(approach), 0.99)
		portal.rotation.y += PI * 0.5

func test_siege_ladder_is_walkable_until_broken() -> void:
	var knight := _spawn_runner(Vector3(29.5, 0, 8), true)
	knight.set_bot_inputs(Vector3.LEFT, PI * 0.5, false, false, false, false, false, false, false, false)
	for frame in 125:
		await get_tree().physics_frame
		if knight.position.x < 22.85:
			break
	assert_true(knight.is_on_floor())
	assert_lt(knight.position.x, 23.0)
	assert_almost_eq(knight.position.y, BazaarLayout.BATTLEMENT_Y, 0.03)
	assert_eq(props.find_nearest_interaction(knight.position, true).get("id"), "brk_siege_ladder")
	assert_eq(props.find_nearest_interaction(Vector3(22.1, 4.2, 8), true).get("id"), "brk_siege_ladder")
	assert_ne(props.find_nearest_interaction(Vector3(22.1, 0, 8), true).get("id"), "brk_siege_ladder")
	assert_true(props.damage_breakable("brk_siege_ladder", 1.6, 1.0, knight.peer_id))
	assert_true(_can_cross(Vector3(29.5, 0, 8), Vector3(25.0, 0, 8), true))

func test_spice_stalls_admit_gnomes_and_stop_knights() -> void:
	var entrance := Vector3(-24, 0, 13.5)
	var exit := Vector3(-24, 0, -0.5)
	assert_true(_can_cross(entrance, exit, false))
	assert_false(_can_cross(entrance, exit, true))

func test_wine_stair_meets_both_sides_of_the_spice_stall_shortcut() -> void:
	var runner := _spawn_runner(Vector3(-14.5, 0, 9.0), false)
	runner.set_bot_inputs(Vector3.BACK, PI, false, false, false, false, false, false, false, false)
	for frame in 120:
		await get_tree().physics_frame
		if runner.position.z >= 13.9 and runner.is_on_floor():
			break
	assert_gte(runner.position.z, 13.9)
	assert_almost_eq(runner.position.y, -0.35, 0.15)
	assert_true(props.find_nearest_interaction(runner.position, false).get("is_back_side", false))
	runner.set_bot_inputs(Vector3.FORWARD, 0.0, false, false, false, false, false, false, false, false)
	for frame in 120:
		await get_tree().physics_frame
		if runner.position.z <= 9.0:
			break
	assert_lte(runner.position.z, 9.0)
	assert_almost_eq(runner.position.y, 0.0, 0.03)
	assert_true(runner.is_on_floor())

func test_wine_curtain_swings_inside_the_stair_rail() -> void:
	var rail: CollisionShape3D = level.get_node("CellarAndPen/WestWineCurbN").get_child(0)
	var pivot: Node3D = props._curtains["curtain_3"]["back_pivot"]
	var panel: MeshInstance3D = pivot.get_child(1)
	var hem := Vector3.DOWN * panel.get_aabb().size.y * 0.5
	var sweep := AABB(panel.to_global(hem), Vector3.ZERO)
	props.brush_curtain("curtain_3", true, false)
	for frame in 90:
		props._step_curtains(1.0 / 60.0)
		sweep = sweep.expand(panel.to_global(hem))
	assert_gt(sweep.size.z, 0.4)
	assert_lt(sweep.end.z, rail.global_position.z - rail.shape.size.z * 0.5)

func test_curtain_sides_remain_independent_after_a_late_join() -> void:
	props.brush_curtain("curtain_2", true, true)
	assert_false(props.is_curtain_swaying("curtain_2", true))
	props.brush_curtain("curtain_2", true, false)
	props._step_curtains(0.35)
	var snapshot := props.get_sync_snapshot()
	props.reset_interactables()
	props.apply_sync_snapshot(snapshot)
	assert_true(props.is_curtain_swaying("curtain_2", true))
	assert_false(props.is_curtain_swaying("curtain_2", false))
	props.brush_curtain("curtain_2", false, false)
	props._step_curtains(1.2)
	assert_false(props.is_curtain_swaying("curtain_2", true))
	assert_true(props.is_curtain_swaying("curtain_2", false))

func test_cut_canvas_retracts_with_its_floor_and_restores_after_35_seconds() -> void:
	var awning: Dictionary = props._awnings["awning_west"]
	var collider: CollisionShape3D = awning["roof_shape"]
	var canvas: MeshInstance3D = awning["canvas"]
	var width: float = collider.shape.size.z
	props.slash_awning_rope("awning_west", 1)
	props._step_awnings(0.39)
	var snapshot := props.get_sync_snapshot()
	var partial_span: float = collider.shape.size.z
	var pose := canvas.global_transform
	assert_between(partial_span, 0.1, width - 0.1)
	assert_almost_eq(canvas.scale.z * width, partial_span, 0.001)
	assert_eq(canvas.position, collider.position)
	props.reset_interactables()
	props.apply_sync_snapshot(snapshot)
	assert_almost_eq(collider.shape.size.z, partial_span, 0.001)
	assert_true(canvas.global_transform.is_equal_approx(pose))
	props._step_awnings(34.6)
	assert_true(collider.disabled)
	assert_false(canvas.visible)
	props._step_awnings(0.02)
	assert_false(collider.disabled)
	assert_true(canvas.visible)
	assert_eq(collider.shape.size.z, width)

func test_returning_canvas_waits_for_a_jumping_knight() -> void:
	props.slash_awning_rope("awning_west", 1)
	props._step_awnings(34.6)
	var knight := _spawn_runner(Vector3(-12.4, 0, -0.5), true)
	for frame in 6:
		await get_tree().physics_frame
	knight.set_bot_inputs(Vector3.ZERO, 0.0, false, false, true, false, false, false, false, false)
	for frame in 24:
		await get_tree().physics_frame
	assert_gt(knight.position.y, 1.0)
	props._step_awnings(0.41)
	assert_true(props.is_awning_collapsed("awning_west"))
	for frame in 48:
		await get_tree().physics_frame
		props._step_awnings(1.0 / 60.0)
	assert_true(knight.is_on_floor())
	assert_false(props.is_awning_collapsed("awning_west"))

func test_cask_replays_without_restarting_the_fall() -> void:
	var cask: Dictionary = props._casks["cask_b"]
	var barrier: AnimatableBody3D = cask["barrel_group"]
	var collider: CollisionShape3D = cask["collider"]
	var seat: Node3D = cask["hinges"][0]
	assert_eq(seat.rotation.z, 0.0)
	props.drop_cask_barricade("cask_b", 2)
	props._step_casks(0.3)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var snapshot := props.get_sync_snapshot()
	var mid_fall := barrier.global_transform
	assert_between(mid_fall.origin.y, -2.55, -0.95)
	props.reset_interactables()
	await get_tree().physics_frame
	props.apply_sync_snapshot(snapshot)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(props.get_sync_snapshot()["casks"], snapshot["casks"])
	assert_true(collider.global_transform.is_equal_approx(mid_fall))
	assert_almost_eq(absf(seat.rotation.z), PI * 0.5, 0.001)
	props._step_casks(1.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_almost_eq(collider.global_position.y, -2.6, 0.001)
	assert_false(_can_cross(Vector3(-12, -3.5, 16.5), Vector3(-8, -3.5, 16.5), false))
	assert_true(props.damage_breakable("cask_b", 2.0, 1.0, 1))
	assert_false(barrier.visible)
	assert_true(collider.disabled)

func test_interaction_requires_clear_reach_to_the_correct_floor() -> void:
	assert_eq(props.find_nearest_interaction(Vector3(-8.3, -3.5, 16.5), false).get("id"), "cask_b")
	assert_ne(props.find_nearest_interaction(Vector3(-10, 0, 16.5), false).get("id"), "cask_b")
	assert_eq(props.find_nearest_interaction(Vector3(5.9, -3.5, 9.0), true).get("id"), "brk_pen_sluice")
	assert_ne(props.find_nearest_interaction(Vector3(7.7, 0, 9.0), true).get("id"), "brk_pen_sluice")

func test_snare_only_trips_a_knight_on_the_same_side_of_the_gate() -> void:
	props.plant_vine_snare(2, Vector3(7.35, -3.5, 9.0), Vector3.RIGHT)
	assert_false(props.check_knight_snare_trip(3, Vector3(8.35, -3.3, 9.0))["tripped"])
	assert_false(props.check_knight_snare_trip(3, Vector3(7.35, 0.0, 9.0))["tripped"])
	var hit := props.check_knight_snare_trip(3, Vector3(6.6, -3.5, 9.0), 0.8)
	assert_true(hit["tripped"])
	assert_almost_eq(hit["duration"], InteractablesController.SNARE_BASE_DURATION * 0.8, 0.001)
	assert_true(props.get_active_snares().is_empty())

func test_descending_cab_and_casks_wait_for_players_to_leave() -> void:
	var gnome := _spawn_runner(Vector3(-10, -3.5, 16.5), false)
	var knight := _spawn_runner(Vector3(-10.5, -3.5, -13), true)
	await get_tree().physics_frame
	props.crank_dumbwaiter(0, knight.peer_id, false)
	props.drop_cask_barricade("cask_b", gnome.peer_id)
	for tick in 150:
		props._step_dumbwaiter(1.0 / 60.0)
		props._step_casks(1.0 / 60.0)
	await get_tree().physics_frame
	assert_gt(props.get_dumbwaiter_position().y, BazaarLayout.CELLAR_Y + PlayerScript.KNIGHT_HEIGHT)
	var held := props.get_sync_snapshot()
	assert_lt(held["casks"]["cask_b"]["drop_anim"], 1.0)
	assert_true(held["casks"]["cask_b"]["blocked"])
	assert_true(held["dumbwaiter"]["blocked"])
	gnome.teleport_to(Vector3(-8, -3.5, 16.5))
	knight.teleport_to(Vector3(-10.5, -3.5, -11))
	await get_tree().physics_frame
	for tick in 150:
		props._step_dumbwaiter(1.0 / 60.0)
		props._step_casks(1.0 / 60.0)
	assert_eq(props.get_dumbwaiter_floor(), 0)
	assert_eq(props.get_sync_snapshot()["casks"]["cask_b"]["drop_anim"], 1.0)

func test_camera_can_pull_in_closer_than_the_gnome_when_backed_against_a_stone() -> void:
	var runner := _spawn_runner(Vector3(13.0, 0.001, -14.5), false)
	runner.camera_yaw = PI / 2.0
	runner.camera_pitch = 0.0
	var stone := level.get_node("Sunstones/Sunstone_0/MonolithCollider") as StaticBody3D
	var collision := stone.get_child(0) as CollisionShape3D
	var box := collision.shape as BoxShape3D
	var west_face := collision.global_position.x - box.size.x / 2.0
	for crouch in [false, true]:
		runner.is_crouched = crouch
		runner._update_camera(1.0 / 60.0)
		var lens: Vector3 = runner.camera.global_position
		assert_lt(lens.x + runner.camera.near, west_face, "The lens stays on the player's side")
		assert_false(runner.visual_root.visible, "The local hat must not fill the screen")
	runner.camera_yaw = 0.0
	runner._update_camera(1.0)
	assert_true(runner.visual_root.visible, "Turning away restores the avatar")
