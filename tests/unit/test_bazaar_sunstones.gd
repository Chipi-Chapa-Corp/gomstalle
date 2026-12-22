extends GutTest

var _map: BazaarMap

func before_each() -> void:
	_map = autofree(BazaarMap.new())
	_map._init_materials()
	_map._build_sunstones()

func test_each_monolith_keeps_its_collider_and_drives_all_four_faces() -> void:
	for index in BazaarLayout.SUNSTONES.size():
		var holder: Node3D = _map.get_node("Sunstones/Sunstone_%d" % index)
		var body: StaticBody3D = holder.get_node("MonolithCollider")
		var box: BoxShape3D = body.get_child(0).shape
		assert_eq(holder.position, BazaarLayout.SUNSTONES[index].pos)
		assert_eq(body.position, Vector3(0.0, 1.4, 0.0))
		assert_eq(box.size, Vector3(1.5, 2.8, 1.5))
		var dials := holder.find_children("Dial*", "MeshInstance3D", true, false)
		assert_eq(dials.size(), 4)
		for dial: MeshInstance3D in dials:
			assert_same(dial.material_override, _map._sunstone_entries[index].dial_mat)

func test_knight_sparks_do_not_light_an_incomplete_stone() -> void:
	var stone := _map._sunstone_entries[0]
	var beacon: ShaderMaterial = stone.beam.material_override
	var dial: ShaderMaterial = stone.dial_mat
	_map.update_sunstone_visual(0, 0.46, false)
	var normal_color: Color = stone.rune_mat.emission
	var beam_scale: Vector3 = stone.beam.scale
	_map.update_sunstone_visual(0, 0.46, true)
	assert_false(stone.halo.visible)
	assert_true(beacon.get_shader_parameter(&"disturbed"))
	assert_true(dial.get_shader_parameter(&"disturbed"))
	assert_almost_eq(dial.get_shader_parameter(&"charge"), 0.46, 0.00001)
	assert_eq(stone.beam.scale, beam_scale)
	assert_ne(stone.rune_mat.emission, normal_color)
	_map.update_sunstone_visual(0, 0.46, false)
	assert_eq(stone.rune_mat.emission, normal_color)
	assert_false(beacon.get_shader_parameter(&"disturbed"))
	assert_false(dial.get_shader_parameter(&"disturbed"))
	assert_almost_eq(dial.get_shader_parameter(&"charge"), 0.46, 0.00001)
	_map.update_sunstone_visual(0, 0.0, true)
	assert_true(dial.get_shader_parameter(&"disturbed"))
	assert_false(stone.halo.visible)
	assert_false(stone.beam.visible)

func test_full_charge_takes_precedence_over_lingering_sparks() -> void:
	var stone := _map._sunstone_entries[1]
	_map.update_sunstone_visual(1, 1.0, false)
	var lit_color: Color = stone.rune_mat.emission
	_map.update_sunstone_visual(1, 1.0, true)
	assert_true(stone.halo.visible)
	assert_true(stone.beam.visible)
	assert_false(stone.beam_mat.get_shader_parameter(&"disturbed"))
	assert_false(stone.dial_mat.get_shader_parameter(&"disturbed"))
	assert_eq(stone.rune_mat.emission, lit_color)
	_map.update_sunstone_visual(1, 0.0, false)
	assert_false(stone.halo.visible)
	assert_false(stone.beam.visible)

func test_all_four_dials_show_their_own_charge_and_trap_state() -> void:
	var charges := PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
	for index in charges.size():
		_map.update_sunstone_visual(index, charges[index], index == 1)
	for index in charges.size():
		var stone := _map._sunstone_entries[index]
		var material: ShaderMaterial = stone.dial_mat
		assert_eq(material.get_shader_parameter(&"charge"), charges[index])
		assert_eq(material.get_shader_parameter(&"disturbed"), index == 1)
		assert_eq(stone.halo.visible, charges[index] == 1.0)

func test_dial_reverses_on_a_kick_and_clears_on_reset() -> void:
	var material: ShaderMaterial = _map._sunstone_entries[2].dial_mat
	_map.update_sunstone_visual(2, 0.74, false)
	_map.update_sunstone_visual(2, 0.62, true)
	assert_almost_eq(material.get_shader_parameter(&"charge"), 0.62, 0.00001)
	assert_true(material.get_shader_parameter(&"disturbed"))
	_map.update_sunstone_visual(2, 0.0, false)
	assert_eq(material.get_shader_parameter(&"charge"), 0.0)
	assert_false(material.get_shader_parameter(&"disturbed"))
