extends GutTest

const SunRelic := preload("res://scenes/actors/sun_relic.gd")

func test_shared_relic_preserves_world_and_grip_clearance() -> void:
	var model := SunRelic.mesh()
	assert_same(model, SunRelic.mesh())
	var box := model.get_aabb()
	assert_almost_eq(box.position.y, -0.36, 0.0001)
	assert_almost_eq(box.end.y, 0.36, 0.0001)
	assert_gt(box.size.x, 0.38)
	assert_gt(box.size.z, 0.38)
	assert_lte(box.size.x, 0.42)
	assert_lte(box.size.z, 0.42)
	var grip_bottom := 0.198 + box.position.y * SunRelic.HELD_SCALE
	assert_between(grip_bottom, 0.087, 0.095)

func test_relic_has_a_dark_setting_and_luminous_outward_facets() -> void:
	var model := SunRelic.mesh()
	assert_eq(model.get_surface_count(), 2)
	var jewel := model.surface_get_material(0) as StandardMaterial3D
	var bezel := model.surface_get_material(1) as StandardMaterial3D
	assert_eq(jewel.emission_operator, BaseMaterial3D.EMISSION_OP_MULTIPLY)
	assert_gt(jewel.emission_energy_multiplier, bezel.emission_energy_multiplier)
	var faces := model.get_faces()
	assert_lt(faces.size(), 900)
	var invalid := 0
	for index in range(0, faces.size(), 3):
		var normal := (faces[index + 2] - faces[index]).cross(faces[index + 1] - faces[index])
		if normal.length_squared() < 0.000000001:
			invalid += 1
		if index < SunRelic.SIDES * 9:
			var center := (faces[index] + faces[index + 1] + faces[index + 2]) / 3.0
			if normal.dot(Vector3(center.x, 0, center.z)) <= 0.0:
				invalid += 1
	assert_eq(invalid, 0)
