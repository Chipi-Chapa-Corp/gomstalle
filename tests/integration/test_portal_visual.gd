extends GutTest

const PortalScene := preload("res://scenes/portal/scene.tscn")

func test_hunter_can_cross_the_entire_portal_without_falling() -> void:
	var portal: PortalVisual = PortalScene.instantiate()
	add_child_autofree(portal)
	portal.set_diameter(4.2)
	await get_tree().physics_frame
	var space := portal.get_world_3d().direct_space_state
	var corner := PhysicsRayQueryParameters3D.create(Vector3(1.95, 2, 1.95), Vector3(1.95, -2, 1.95), 1)
	var center := PhysicsRayQueryParameters3D.create(Vector3(0, 2, 0), Vector3(0, -2, 0), 1)
	assert_false(space.intersect_ray(corner).is_empty(), "The stone surround must replace the removed tile corners")
	assert_false(space.intersect_ray(center).is_empty(), "The hunter must be able to stand inside the escape radius")
	var hunter := CharacterBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = CapsuleShape3D.new()
	collider.position.y = 1.0
	hunter.add_child(collider)
	hunter.position = Vector3(-1.6, 0.1, 0)
	add_child_autofree(hunter)
	for step in 60:
		await get_tree().physics_frame
		hunter.velocity.x = 3.2
		hunter.velocity.y -= 12.0 / 60.0
		hunter.move_and_slide()
	assert_gt(hunter.position.x, 1.0)
	assert_true(hunter.is_on_floor())
	assert_gt(hunter.position.y, -0.05)

func test_portal_diameter_scales_surface_frame_and_light_together() -> void:
	var portal: PortalVisual = PortalScene.instantiate()
	add_child_autofree(portal)
	portal.set_diameter(2.1)
	var half_height := portal.light.global_position.y
	var half_range := portal.light.omni_range
	assert_gt(half_height, 0.0)
	portal.set_diameter(4.2)
	var surface: MeshInstance3D = portal.get_node("PortalSurface")
	assert_almost_eq(surface.global_basis.get_scale().x, 4.2, 0.001)
	var volume := portal.gate.global_transform * portal.gate.get_aabb()
	assert_almost_eq(volume.size.x, 4.2, 0.001)
	assert_almost_eq(volume.position.y, 0.0, 0.001)
	assert_almost_eq(portal.light.global_position.y, half_height * 2.0, 0.001)
	assert_almost_eq(portal.light.omni_range, half_range * 2.0, 0.001)

func test_destination_tracks_the_eye_in_the_rotated_gate_from_either_side() -> void:
	var gate := Node3D.new()
	add_child_autofree(gate)
	gate.position = Vector3(15, 2, -7)
	gate.rotation.y = 0.63
	var camera := Camera3D.new()
	add_child_autofree(camera)
	var destination := preload("res://scenes/portal/crossing.gd").new()
	add_child_autofree(destination)
	assert_ne(destination.eye.get_world_3d(), gate.get_world_3d())
	for side in [-1, 1]:
		for offset: float in [-0.74, 0.4]:
			camera.global_position = gate.to_global(Vector3(offset * side, 0.41, side * 4.7))
			camera.look_at(gate.global_position)
			camera.fov = 43.0 + offset
			destination.follow(camera, gate)
			assert_almost_eq(destination.eye.position, Vector3(offset, 2.35, 4.7), Vector3.ONE * 0.0001)
			var sight := destination.eye.position.direction_to(Vector3.UP * 1.94)
			assert_almost_eq(-destination.eye.basis.z, sight, Vector3.ONE * 0.0001)
			assert_almost_eq(destination.eye.fov, camera.fov, 0.0001)

func test_separate_portals_do_not_share_opening_animation() -> void:
	var first: PortalVisual = PortalScene.instantiate()
	var second: PortalVisual = PortalScene.instantiate()
	add_child_autofree(first)
	add_child_autofree(second)
	first.set_process(false)
	second.set_process(false)
	first._process(2.0)
	second._process(0.2)
	assert_ne(first.surface_material, second.surface_material)
	assert_eq(first.surface_material.get_shader_parameter("opening"), 1.0)
	assert_lt(second.surface_material.get_shader_parameter("opening"), 0.1)
	second.hide()
	second._process(10.0)
	assert_almost_eq(second.age, 0.2, 0.001)
	second.show()
	assert_eq(second.age, 0.0)

func test_rift_grows_from_the_floor_facing_the_observer_and_resets_on_reveal() -> void:
	var portal: PortalVisual = PortalScene.instantiate()
	add_child_autofree(portal)
	portal.set_process(false)
	portal.set_diameter(4.2)
	var approach := Vector3(-1, 0, -1).normalized()
	portal.face_viewer(approach)
	portal.hide()
	portal.show()
	assert_eq(portal.sky.get_shader_parameter(&"opening"), 0.0)
	portal._process(0.8)
	assert_between(portal.sky.get_shader_parameter(&"opening"), 0.1, 0.9)
	portal._process(1.0)
	assert_eq(portal.sky.get_shader_parameter(&"opening"), 1.0)
	assert_almost_eq(portal.gate.global_basis.z.normalized(), approach, Vector3.ONE * 0.001)
	portal.hide()
	portal.show()
	assert_eq(portal.sky.get_shader_parameter(&"opening"), 0.0)
