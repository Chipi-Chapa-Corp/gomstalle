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
	assert_string_contains(hud._phase_label.text, "ПРОБУДИ 3 ИЗ 4")
	hud.update_top_bar(GameState.MatchPhase.ENDGAME, 0.4, 3)
	assert_eq(hud._timer_label.text, "00:01")
	hud.update_top_bar(GameState.MatchPhase.ENDGAME, 0.0, 3)
	assert_eq(hud._timer_label.text, "00:00")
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

func test_active_rune_replaces_the_prompt_then_restores_it() -> void:
	var hud := MatchHud.new()
	add_child_autofree(hud)
	hud.set_prompt("Ударить Камень")
	assert_true(hud._prompt_panel.visible)
	hud.set_skill_check(true, 0.4, 0.4, 0.7, 0.4, 0.45)
	hud.set_prompt("Удерживайте [E]")
	assert_true(hud._skill_panel.visible)
	assert_false(hud._prompt_panel.visible)
	hud.set_skill_check(false, 0.0, 0.4, 0.7, 0.4, 0.45)
	assert_true(hud._prompt_panel.visible)
	assert_eq(hud._prompt_label.text, "Удерживайте [E]")
	await wait_process_frames(2)

func test_first_rune_frame_reserves_the_centered_panel_before_layout() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960, 540)
	add_child_autofree(viewport)
	var hud := MatchHud.new()
	viewport.add_child(hud)
	var camera := Camera3D.new()
	viewport.add_child(camera)
	hud.set_hud_visible(true)
	hud.set_prompt("Удерживайте [E] — Зарядить Камень (45%)")
	await wait_process_frames(3)
	var target := camera.project_position(Vector2(722, 401), 5.0)
	var markers: Array[Dictionary] = [{"pos": target, "label": "Камень 3", "color": Color.CYAN, "clamp": true}]
	hud.set_skill_check(true, 0.48, 0.52, 0.70, 0.52, 0.56)
	hud.update_markers(camera, Vector3.ZERO, markers)
	await wait_process_frames(3)
	var marker: PanelContainer = hud._marker_pool[0]["panel"]
	assert_true(marker.visible)
	assert_true(hud._skill_panel.is_visible_in_tree())
	assert_false(marker.get_global_rect().intersects(hud._skill_panel.get_global_rect().grow(4.0)))

func test_marker_range_uses_the_player_and_target_even_when_the_view_moves() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960, 540)
	add_child_autofree(viewport)
	var hud := MatchHud.new()
	viewport.add_child(hud)
	var camera := Camera3D.new()
	viewport.add_child(camera)
	hud.set_hud_visible(true)
	await wait_process_frames(2)
	var markers: Array[Dictionary] = [
		{"pos": Vector3(0, -1, -6), "height": 2.2, "label": "Камень 3", "color": Color.CYAN, "clamp": true}
	]
	for camera_offset in [0.0, 3.2]:
		camera.position.z = camera_offset
		hud.update_markers(camera, Vector3(0, -1, -4), markers)
		assert_eq(hud._marker_pool[0]["label"].text, "Камень 3 · 2 м")
	hud.update_markers(camera, Vector3(0, 2, -2), markers)
	assert_eq(hud._marker_pool[0]["label"].text, "Камень 3 · 5 м")
	markers[0]["floor_hint"] = true
	hud.update_markers(camera, Vector3(0, 2, -2), markers)
	assert_string_contains(hud._marker_pool[0]["label"].text, "ниже")
	hud.update_markers(camera, Vector3(0, -4, -2), markers)
	assert_string_contains(hud._marker_pool[0]["label"].text, "выше")
	hud.update_markers(camera, Vector3(0, -1, -2), markers)
	assert_eq(hud._marker_pool[0]["label"].text, "Камень 3 · 4 м")
