extends GutTest

var _saved := {}
var _original_fill: bool
var _original_quota: int

func before_each() -> void:
	for field: String in ["local_gnome_perks", "local_knight_perks", "peer_roles", "peer_perks", "peer_archetypes", "peer_hats"]:
		_saved[field] = GameState.get(field).duplicate(true)
	_original_fill = GameState.fill_with_bots
	_original_quota = GameState.desired_hunter_count
	GameState.fill_with_bots = true
	GameState.desired_hunter_count = 0

func after_each() -> void:
	for field in _saved:
		GameState.set(field, _saved[field])
	GameState.fill_with_bots = _original_fill
	GameState.desired_hunter_count = _original_quota

func _roster(count: int) -> Array:
	var result := []
	for index in count:
		result.append({"peer_id": index + 1, "name": "Очень длинное имя участника матча в Базаре %d" % index})
	return result

func test_lobby_summary_follows_bots_and_hunter_quota() -> void:
	var hud := MatchHud.new()
	add_child_autofree(hud)
	hud.show_lobby_panel(true, _roster(3), Callable(), Callable())
	var picker := hud._lobby_perk_picker
	assert_string_contains(hud._lobby_status_label.text, "Охотники: 2  ·  Гномы: 4")
	assert_string_contains(hud._lobby_status_label.text, "Игроки: 3  ·  Боты: 3")
	picker._bots_toggle.button_pressed = false
	assert_string_contains(hud._lobby_status_label.text, "Охотники: 1  ·  Гномы: 2")
	picker._hunter_buttons[2].pressed.emit()
	assert_string_contains(hud._lobby_status_label.text, "Охотники: 2  ·  Гномы: 1")
	hud.show_lobby_panel(true, _roster(2), Callable(), Callable())
	assert_string_contains(hud._lobby_status_label.text, "Охотники: 1  ·  Гномы: 1")
	hud.show_lobby_panel(true, _roster(1), Callable(), Callable())
	assert_true(hud._lobby_start_button.disabled)
	assert_string_contains(hud._lobby_status_label.text, "второго игрока")
	picker._bots_toggle.button_pressed = true
	assert_false(hud._lobby_start_button.disabled)
	await wait_process_frames(2)

func test_guests_see_the_host_summary_without_changing_local_preferences() -> void:
	var hud := MatchHud.new()
	add_child_autofree(hud)
	hud.show_lobby_panel(false, _roster(4), Callable(), Callable())
	hud._set_lobby_balance(4, 4, 1)
	hud.show_lobby_panel(false, _roster(4), Callable(), Callable())
	assert_string_contains(hud._lobby_status_label.text, "Охотники: 1  ·  Гномы: 3")
	assert_string_contains(hud._lobby_status_label.text, "Ожидание хоста")
	assert_false(hud._lobby_start_button.visible)
	assert_false(hud._lobby_perk_picker._host_section.visible)
	assert_true(hud._lobby_perk_picker._guest_section.visible)
	assert_true(GameState.fill_with_bots)
	assert_eq(GameState.desired_hunter_count, 0)
	await wait_process_frames(2)

func test_lobby_actions_fit_small_windows_with_a_full_roster() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(960, 540)
	add_child_autofree(viewport)
	var hud := MatchHud.new()
	viewport.add_child(hud)
	hud.show_lobby_panel(true, _roster(10), Callable(), Callable())
	await wait_process_frames(6)
	var bounds := Rect2(Vector2.ZERO, Vector2(viewport.size))
	var picker := hud._lobby_perk_picker
	for control: Control in [hud._lobby_quit_button, hud._lobby_start_button, picker, picker._bots_toggle, picker._hunter_buttons[2], picker._knight_tab_button]:
		assert_true(bounds.encloses(control.get_global_rect()), str(control.get_global_rect()))
	assert_string_contains(hud._lobby_status_label.text, "Охотники: 2  ·  Гномы: 8")
	assert_eq(hud._lobby_peers_box.get_child_count(), 10)

func test_perk_replacement_preserves_the_visible_loadout_until_committed() -> void:
	GameState.local_gnome_perks = PerkCatalog.default_loadout(false)
	var picker := PerkPicker.new()
	add_child_autofree(picker)
	var original := GameState.local_gnome_perks.duplicate()
	var first := StringName(original[0])
	var alternative := PerkCatalog.GNOME_DRY_BOOTS
	assert_false(original.has(alternative))
	picker._perk_cards[first].pressed.emit()
	assert_eq(picker._gnome_draft, original)
	assert_eq(GameState.local_gnome_perks, original)
	assert_string_contains(picker._slot_summary_label.text, "слота 1")
	picker._perk_cards[first].pressed.emit()
	assert_eq(picker._replacement_slot, -1)
	picker._perk_cards[first].pressed.emit()
	picker._perk_cards[alternative].pressed.emit()
	assert_eq(GameState.local_gnome_perks[0], alternative)
	assert_eq(GameState.local_gnome_perks[1], original[1])
	assert_eq(GameState.local_gnome_perks, picker._gnome_draft)
	assert_eq(picker._replacement_slot, -1)
	await wait_process_frames(2)
