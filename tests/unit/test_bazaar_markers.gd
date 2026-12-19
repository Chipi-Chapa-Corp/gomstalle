extends GutTest

func test_crowded_edge_avoids_toasts_and_prior_markers() -> void:
	var safe := Rect2(14, 98, 932, 340)
	var reserved: Array[Rect2] = [Rect2(620, 98, 340, 140)]
	var natural := Rect2(938, 120, 132, 24)
	for marker_index in 6:
		var placed := MatchHud.marker_slot(natural, safe, reserved)
		assert_true(placed.has_area(), "Marker %d needs its own row" % marker_index)
		assert_true(safe.encloses(placed))
		assert_eq(placed.end.x, safe.end.x)
		for obstacle in reserved:
			assert_false(placed.intersects(obstacle))
		reserved.append(placed.grow(4))

func test_marker_stays_near_target_and_hides_only_when_out_of_room() -> void:
	var safe := Rect2(14, 98, 1252, 520)
	var marker := Rect2(564, 320, 152, 24)
	var overlay := Rect2(490, 303, 300, 112)
	assert_eq(MatchHud.marker_slot(marker, safe, []), marker)
	assert_eq(MatchHud.marker_slot(marker, safe, [overlay]).end.y, overlay.position.y)
	assert_false(MatchHud.marker_slot(marker, safe, [safe]).has_area())
	assert_false(MatchHud.marker_slot(marker, Rect2(0, 0, 80, 60), []).has_area())

func test_objectives_follow_the_assigned_role_after_a_switch() -> void:
	var hud := MatchHud.new()
	add_child_autofree(hud)
	hud.set_player_loadout(true, [])
	hud.update_top_bar(GameState.MatchPhase.RITUAL, 215, 0)
	assert_string_contains(hud._phase_label.text, "ЗАЩИТИ")
	hud.update_top_bar(GameState.MatchPhase.ENDGAME, 42, 3)
	assert_string_contains(hud._phase_label.text, "ПЕРЕКРОЙ")
	hud.set_player_loadout(false, [])
	hud.update_top_bar(GameState.MatchPhase.ENDGAME, 41, 3)
	assert_string_contains(hud._phase_label.text, "БЕГИ")
	hud.update_top_bar(GameState.MatchPhase.RITUAL, 230, 0)
	assert_string_contains(hud._phase_label.text, "ПРОБУДИ")
	await wait_process_frames(2)

func test_repeated_toast_refreshes_without_occupying_another_row() -> void:
	var hud := MatchHud.new()
	add_child_autofree(hud)
	hud.push_toast("СОВА!")
	hud._process(3.9)
	hud.push_toast("СОВА!")
	hud._process(0.5)
	assert_eq(hud._toast_entries.size(), 1)
	assert_eq(hud._toast_entries.front()["node"].modulate.a, 1.0)
	hud._process(4.0)
	assert_true(hud._toast_entries.is_empty())
	await wait_process_frames(2)
