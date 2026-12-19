extends GutTest

var _map: BazaarMap

func before_each() -> void:
	_map = autofree(BazaarMap.new())
	_map._init_materials()
	_map._build_sunstones()

func test_knight_sparks_do_not_light_an_incomplete_stone() -> void:
	var stone := _map._sunstone_entries[0]
	_map.update_sunstone_visual(0, 0.46, false)
	var normal_color: Color = stone.rune_mat.emission
	var beam_scale: Vector3 = stone.beam.scale
	_map.update_sunstone_visual(0, 0.46, true)
	assert_false(stone.halo.visible)
	assert_eq(stone.beam.scale, beam_scale)
	assert_ne(stone.rune_mat.emission, normal_color)
	_map.update_sunstone_visual(0, 0.46, false)
	assert_eq(stone.rune_mat.emission, normal_color)
	_map.update_sunstone_visual(0, 0.0, true)
	assert_false(stone.halo.visible)
	assert_false(stone.beam.visible)

func test_full_charge_takes_precedence_over_lingering_sparks() -> void:
	var stone := _map._sunstone_entries[1]
	_map.update_sunstone_visual(1, 1.0, false)
	var lit_color: Color = stone.rune_mat.emission
	_map.update_sunstone_visual(1, 1.0, true)
	assert_true(stone.halo.visible)
	assert_true(stone.beam.visible)
	assert_eq(stone.rune_mat.emission, lit_color)
	_map.update_sunstone_visual(1, 0.0, false)
	assert_false(stone.halo.visible)
	assert_false(stone.beam.visible)
