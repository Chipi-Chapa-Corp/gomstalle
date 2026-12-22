class_name PerkPicker
extends PanelContainer

signal settings_updated()

const COLOR_BG := Color("111726")
const COLOR_SURFACE := Color("171f33")
const COLOR_CARD := Color("1b243b")
const COLOR_CARD_HOVER := Color("24314f")
const COLOR_CARD_SELECTED := Color("272b3a")
const COLOR_GOLD := Color("f3c465")
const COLOR_GOLD_DIM := Color("8c7140")
const COLOR_BORDER := Color("2b3754")
const COLOR_TEXT := Color("f2ecdc")
const COLOR_TEXT_MUTED := Color("9aa6bf")
const COLOR_GNOME := Color("4de094")
const COLOR_KNIGHT := Color("f4665c")

const ROLE_OPTIONS: Array[Dictionary] = [
	{"id": "auto", "label": "Авто"},
	{"id": "gnome", "label": "Гном"},
	{"id": "knight", "label": "Рыцарь"},
]

const ARCHETYPE_OPTIONS: Array[Dictionary] = [
	{"id": GameState.KnightArchetype.ROYAL_KNIGHT, "label": "Royal Knight"},
	{"id": GameState.KnightArchetype.OLD_MOSS, "label": "Old Moss"},
	{"id": GameState.KnightArchetype.CRAG_HOWLER, "label": "Crag Howler"},
	{"id": GameState.KnightArchetype.BOG_LEAPER, "label": "Bog Leaper"},
]

const HAT_OPTIONS: Array[Dictionary] = [
	{"id": 0, "name": "Алый колпак", "color": Color("d94646")},
	{"id": 1, "name": "Лесной колпак", "color": Color("38b878")},
	{"id": 2, "name": "Сапфировый колпак", "color": Color("4686e8")},
	{"id": 3, "name": "Золотой колпак", "color": Color("eab338")},
	{"id": 4, "name": "Аметистовый колпак", "color": Color("9d5ce6")},
]

const HUNTER_COUNT_OPTIONS: Array[Dictionary] = [
	{"id": 0, "label": "Авто"},
	{"id": 1, "label": "1 Охотник"},
	{"id": 2, "label": "2 Охотника"},
]

var host_controls_enabled: bool = true:
	set(value):
		host_controls_enabled = value
		if is_node_ready():
			_refresh_host_controls()

var _viewing_knight_perks: bool = false
var _gnome_draft: Array[StringName] = []
var _knight_draft: Array[StringName] = []

var _role_buttons: Dictionary = {}
var _archetype_buttons: Dictionary = {}
var _hat_buttons: Dictionary = {}
var _hunter_buttons: Dictionary = {}
var _host_section: VBoxContainer
var _guest_section: VBoxContainer
var _bots_toggle: CheckButton
var _gnome_tab_button: Button
var _knight_tab_button: Button
var _perk_grid: GridContainer
var _slot_summary_label: Label
var _perk_cards: Dictionary = {}
var _replacement_slot := -1
var _rendered_slot := -1
var _rendered_perks: Array[StringName] = []
var _rendered_knight := false

func _ready() -> void:
	_gnome_draft = GameState.local_gnome_perks.duplicate()
	_knight_draft = GameState.local_knight_perks.duplicate()
	_apply_panel_style()
	_build_layout()
	GameState.loadouts_changed.connect(_on_external_loadouts_changed)
	GameState.match_settings_changed.connect(refresh_state)
	refresh_state()

func _exit_tree() -> void:
	if GameState.loadouts_changed.is_connected(_on_external_loadouts_changed):
		GameState.loadouts_changed.disconnect(_on_external_loadouts_changed)
	if GameState.match_settings_changed.is_connected(refresh_state):
		GameState.match_settings_changed.disconnect(refresh_state)

func set_host_controls_enabled(enabled: bool) -> void:
	host_controls_enabled = enabled

func cancel_replacement() -> void:
	_replacement_slot = -1

func refresh_state() -> void:
	_refresh_choice_group(_role_buttons, GameState.local_role_preference)
	_refresh_choice_group(_archetype_buttons, GameState.local_knight_archetype)
	_refresh_hat_buttons()
	_refresh_choice_group(_hunter_buttons, GameState.desired_hunter_count)
	_bots_toggle.set_pressed_no_signal(GameState.fill_with_bots)
	_refresh_host_controls()
	_refresh_perk_tabs()
	_rebuild_perk_grid()

func _apply_panel_style() -> void:
	var panel_box := _make_box(COLOR_BG, COLOR_GOLD, 2, 12, 16, 14)
	panel_box.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	panel_box.shadow_size = 16
	add_theme_stylebox_override("panel", panel_box)

func _build_layout() -> void:
	var root_column := VBoxContainer.new()
	root_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_column.add_theme_constant_override("separation", 10)
	add_child(root_column)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	root_column.add_child(header_row)

	var title_label := Label.new()
	title_label.text = "СНАРЯЖЕНИЕ И ПЕРКИ"
	title_label.add_theme_font_size_override("font_size", 18)
	title_label.add_theme_color_override("font_color", COLOR_GOLD)
	title_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	header_row.add_child(title_label)

	_slot_summary_label = Label.new()
	_slot_summary_label.add_theme_font_size_override("font_size", 13)
	_slot_summary_label.add_theme_color_override("font_color", COLOR_TEXT_MUTED)
	_slot_summary_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_slot_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_slot_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(_slot_summary_label)

	var settings_grid := GridContainer.new()
	settings_grid.columns = 2
	settings_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_grid.add_theme_constant_override("h_separation", 12)
	settings_grid.add_theme_constant_override("v_separation", 8)
	root_column.add_child(settings_grid)

	settings_grid.add_child(_build_role_section())
	settings_grid.add_child(_build_hat_section())
	settings_grid.add_child(_build_archetype_section())
	_host_section = _build_host_section()
	settings_grid.add_child(_host_section)
	_guest_section = _make_section_box("Задача матча")
	var goal := Label.new()
	goal.text = "Гномы зажигают 3 из 4 Камней. Нора открывается на 45 секунд. Охотники стерегут выход."
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.add_theme_font_size_override("font_size", 13)
	goal.add_theme_color_override("font_color", COLOR_TEXT)
	_guest_section.add_child(goal)
	settings_grid.add_child(_guest_section)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0.0, 1.0)
	divider.color = Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.35)
	root_column.add_child(divider)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root_column.add_child(tab_row)

	_gnome_tab_button = _make_tab_button()
	_gnome_tab_button.pressed.connect(func() -> void:
		_replacement_slot = -1
		_viewing_knight_perks = false
		_refresh_perk_tabs()
		_rebuild_perk_grid()
	)
	tab_row.add_child(_gnome_tab_button)

	_knight_tab_button = _make_tab_button()
	_knight_tab_button.pressed.connect(func() -> void:
		_replacement_slot = -1
		_viewing_knight_perks = true
		_refresh_perk_tabs()
		_rebuild_perk_grid()
	)
	tab_row.add_child(_knight_tab_button)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0.0, 84.0)
	root_column.add_child(scroll)

	_perk_grid = GridContainer.new()
	_perk_grid.columns = 2
	_perk_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_perk_grid.add_theme_constant_override("h_separation", 8)
	_perk_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_perk_grid)

func _build_role_section() -> VBoxContainer:
	var section := _make_section_box("Предпочтение роли")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	section.add_child(row)
	for option in ROLE_OPTIONS:
		var role_id: String = option["id"]
		var button := _make_choice_button(option["label"])
		button.pressed.connect(func() -> void:
			GameState.local_role_preference = role_id
			_sync_local_profile()
		)
		_role_buttons[role_id] = button
		row.add_child(button)
	return section

func _build_archetype_section() -> VBoxContainer:
	var section := _make_section_box("Архетип Рыцаря")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	section.add_child(grid)
	for option in ARCHETYPE_OPTIONS:
		var archetype_id: int = option["id"]
		var button := _make_choice_button(option["label"])
		button.pressed.connect(func() -> void:
			GameState.local_knight_archetype = archetype_id
			_sync_local_profile()
		)
		_archetype_buttons[archetype_id] = button
		grid.add_child(button)
	return section

func _build_hat_section() -> VBoxContainer:
	var section := _make_section_box("Колпак Гнома")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	section.add_child(row)
	for option in HAT_OPTIONS:
		var hat_id: int = option["id"]
		var hat_color: Color = option["color"]
		var button := Button.new()
		button.custom_minimum_size = Vector2(36.0, 32.0)
		button.tooltip_text = option["name"]
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.text = str(hat_id + 1)
		button.add_theme_font_size_override("font_size", 13)
		button.add_theme_color_override("font_color", Color("0b0f19"))
		button.pressed.connect(func() -> void:
			GameState.local_gnome_hat = hat_id
			_sync_local_profile()
		)
		_hat_buttons[hat_id] = {"button": button, "color": hat_color}
		row.add_child(button)
	return section

func _build_host_section() -> VBoxContainer:
	var section := _make_section_box("Настройки хоста")
	var hunter_row := HBoxContainer.new()
	hunter_row.add_theme_constant_override("separation", 5)
	section.add_child(hunter_row)
	for option in HUNTER_COUNT_OPTIONS:
		var count_id: int = option["id"]
		var button := _make_choice_button(option["label"])
		button.add_theme_font_size_override("font_size", 12)
		if count_id == 0:
			button.tooltip_text = "До 5 участников — один охотник. От 6 — два. Боты тоже считаются."
		button.pressed.connect(func() -> void:
			GameState.desired_hunter_count = count_id
			GameState.match_settings_changed.emit()
			settings_updated.emit()
			refresh_state()
		)
		_hunter_buttons[count_id] = button
		hunter_row.add_child(button)

	_bots_toggle = CheckButton.new()
	_bots_toggle.text = "Заполнять ботами"
	_bots_toggle.tooltip_text = "Боты дополнят команду до %d участников." % WorldPlayerListUtils.MIN_BOT_MATCH_ACTORS
	_bots_toggle.focus_mode = Control.FOCUS_NONE
	_bots_toggle.add_theme_font_size_override("font_size", 13)
	_bots_toggle.add_theme_color_override("font_color", COLOR_TEXT)
	_bots_toggle.toggled.connect(func(pressed: bool) -> void:
		if GameState.fill_with_bots == pressed:
			return
		GameState.fill_with_bots = pressed
		GameState.match_settings_changed.emit()
		settings_updated.emit()
	)
	section.add_child(_bots_toggle)
	return section

func _make_section_box(caption: String) -> VBoxContainer:
	var wrapper := VBoxContainer.new()
	wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrapper.add_theme_constant_override("separation", 5)
	var caption_label := Label.new()
	caption_label.text = caption
	caption_label.add_theme_font_size_override("font_size", 12)
	caption_label.add_theme_color_override("font_color", COLOR_TEXT_MUTED)
	wrapper.add_child(caption_label)
	return wrapper

func _make_choice_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(0.0, 30.0)
	button.add_theme_font_size_override("font_size", 13)
	return button

func _make_tab_button() -> Button:
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(0.0, 36.0)
	button.add_theme_font_size_override("font_size", 14)
	return button

func _refresh_choice_group(button_map: Dictionary, selected_key: Variant) -> void:
	for key in button_map:
		var button: Button = button_map[key]
		var is_active: bool = key == selected_key
		var bg := COLOR_CARD_SELECTED if is_active else COLOR_SURFACE
		var border := COLOR_GOLD if is_active else COLOR_BORDER
		var border_width := 2 if is_active else 1
		var normal_box := _make_box(bg, border, border_width, 6, 8, 4)
		var hover_box := _make_box(COLOR_CARD_HOVER, COLOR_GOLD, border_width, 6, 8, 4)
		button.add_theme_stylebox_override("normal", normal_box)
		button.add_theme_stylebox_override("hover", hover_box)
		button.add_theme_stylebox_override("pressed", normal_box)
		button.add_theme_stylebox_override("disabled", _make_box(Color("111624"), Color("232c42"), 1, 6, 8, 4))
		button.add_theme_color_override("font_color", COLOR_GOLD if is_active else COLOR_TEXT)
		button.add_theme_color_override("font_hover_color", COLOR_GOLD if is_active else Color.WHITE)
		button.add_theme_color_override("font_disabled_color", Color("5c667d"))

func _refresh_hat_buttons() -> void:
	for hat_id in _hat_buttons:
		var entry: Dictionary = _hat_buttons[hat_id]
		var button: Button = entry["button"]
		var swatch: Color = entry["color"]
		var is_active: bool = hat_id == GameState.local_gnome_hat
		var border := COLOR_GOLD if is_active else Color(swatch.r * 0.55, swatch.g * 0.55, swatch.b * 0.55, 1.0)
		var width := 3 if is_active else 1
		var normal_box := _make_box(swatch, border, width, 16, 4, 4)
		var hover_box := _make_box(swatch.lightened(0.14), COLOR_GOLD, 2, 16, 4, 4)
		button.add_theme_stylebox_override("normal", normal_box)
		button.add_theme_stylebox_override("hover", hover_box)
		button.add_theme_stylebox_override("pressed", normal_box)
		button.text = "✦" if is_active else str(int(hat_id) + 1)

func _refresh_host_controls() -> void:
	_host_section.visible = host_controls_enabled
	_guest_section.visible = not host_controls_enabled
	for count_id in _hunter_buttons:
		var button: Button = _hunter_buttons[count_id]
		button.disabled = not host_controls_enabled
	_bots_toggle.disabled = not host_controls_enabled

func _refresh_perk_tabs() -> void:
	_gnome_tab_button.text = "🍄 Перки Гнома (%d/2)" % _gnome_draft.size()
	_knight_tab_button.text = "⚔️ Перки Рыцаря (%d/2)" % _knight_draft.size()
	_style_tab_button(_gnome_tab_button, not _viewing_knight_perks, COLOR_GNOME)
	_style_tab_button(_knight_tab_button, _viewing_knight_perks, COLOR_KNIGHT)
	_refresh_slot_summary()

func _style_tab_button(button: Button, is_active: bool, accent: Color) -> void:
	var bg := COLOR_CARD_SELECTED if is_active else COLOR_SURFACE
	var border := COLOR_GOLD if is_active else COLOR_BORDER
	var normal_box := _make_box(bg, border, 2 if is_active else 1, 8, 10, 6)
	var hover_box := _make_box(COLOR_CARD_HOVER, accent, 2, 8, 10, 6)
	button.add_theme_stylebox_override("normal", normal_box)
	button.add_theme_stylebox_override("hover", hover_box)
	button.add_theme_stylebox_override("pressed", normal_box)
	button.add_theme_color_override("font_color", COLOR_GOLD if is_active else COLOR_TEXT_MUTED)
	button.add_theme_color_override("font_hover_color", COLOR_TEXT)

func _refresh_slot_summary() -> void:
	var active_list: Array[StringName] = _knight_draft if _viewing_knight_perks else _gnome_draft
	var names: PackedStringArray = PackedStringArray()
	for perk_id in active_list:
		var perk_data := PerkCatalog.find_perk(perk_id)
		if not perk_data.is_empty():
			names.append(String(perk_data["name"]))
	_slot_summary_label.text = "Активно: %s" % (" + ".join(names) if not names.is_empty() else "—")
	if _replacement_slot >= 0:
		_slot_summary_label.text = "Выберите замену для слота %d" % (_replacement_slot + 1)
	_slot_summary_label.tooltip_text = _slot_summary_label.text

func _rebuild_perk_grid() -> void:
	var active_list: Array[StringName] = _knight_draft if _viewing_knight_perks else _gnome_draft
	if _rendered_knight == _viewing_knight_perks and _rendered_perks == active_list and _rendered_slot == _replacement_slot and not _perk_cards.is_empty():
		return
	_rendered_perks = active_list.duplicate()
	_rendered_knight = _viewing_knight_perks
	_rendered_slot = _replacement_slot
	for child in _perk_grid.get_children():
		_perk_grid.remove_child(child)
		child.queue_free()
	_perk_cards.clear()

	var perk_list := PerkCatalog.list_for_role(_viewing_knight_perks)

	for entry in perk_list:
		var perk_id: StringName = entry["id"]
		var slot_index := active_list.find(perk_id)
		var card := _build_perk_card(entry, slot_index)
		_perk_cards[perk_id] = card
		_perk_grid.add_child(card)

func _build_perk_card(entry: Dictionary, slot_index: int) -> Button:
	var perk_id: StringName = entry["id"]
	var accent: Color = entry["accent"]
	var is_selected := slot_index != -1

	var card := Button.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0.0, 78.0)
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.tooltip_text = "%s [%s]\n%s" % [entry["name"], entry["category"], entry["short"]]

	var bg := COLOR_CARD_SELECTED if is_selected else COLOR_CARD
	var replacing := is_selected and slot_index == _replacement_slot
	var border := Color("57dcf2") if replacing else (COLOR_GOLD if is_selected else COLOR_BORDER)
	var border_width := 2 if is_selected else 1
	var normal_box := _make_box(bg, border, border_width, 8, 10, 8)
	var hover_box := _make_box(COLOR_CARD_HOVER, COLOR_GOLD if is_selected else accent, 2, 8, 10, 8)
	card.add_theme_stylebox_override("normal", normal_box)
	card.add_theme_stylebox_override("hover", hover_box)
	card.add_theme_stylebox_override("pressed", normal_box)

	var content := VBoxContainer.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 10.0
	content.offset_right = -10.0
	content.offset_top = 6.0
	content.offset_bottom = -6.0
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 3)
	card.add_child(content)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 6)
	content.add_child(top_row)

	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", _make_box(Color(accent.r, accent.g, accent.b, 0.18), accent, 1, 4, 5, 1))
	top_row.add_child(badge)

	var badge_label := Label.new()
	badge_label.text = String(entry["category"])
	badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_label.add_theme_font_size_override("font_size", 11)
	badge_label.add_theme_color_override("font_color", accent)
	badge.add_child(badge_label)

	var name_label := Label.new()
	name_label.text = String(entry["name"])
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", COLOR_GOLD if is_selected else COLOR_TEXT)
	top_row.add_child(name_label)

	if is_selected:
		var slot_label := Label.new()
		slot_label.text = "ЗАМЕНА" if replacing else "СЛОТ %d" % (slot_index + 1)
		slot_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_label.add_theme_font_size_override("font_size", 11)
		slot_label.add_theme_color_override("font_color", border)
		top_row.add_child(slot_label)

	var desc_label := Label.new()
	desc_label.text = String(entry["short"])
	desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_label.custom_minimum_size.y = 36.0
	desc_label.max_lines_visible = 2
	desc_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	desc_label.add_theme_font_size_override("font_size", 12)
	desc_label.add_theme_color_override("font_color", COLOR_TEXT_MUTED)
	content.add_child(desc_label)

	card.pressed.connect(func() -> void:
		_on_perk_clicked(perk_id)
	)
	return card

func _on_perk_clicked(perk_id: StringName) -> void:
	var active_list: Array[StringName] = _knight_draft if _viewing_knight_perks else _gnome_draft
	var existing_index := active_list.find(perk_id)
	if existing_index != -1:
		_replacement_slot = -1 if existing_index == _replacement_slot else existing_index
		_refresh_slot_summary()
		_rebuild_perk_grid()
		return

	if active_list.size() < PerkCatalog.MAX_PERKS_PER_LOADOUT:
		active_list.append(perk_id)
	else:
		var slot := _replacement_slot if _replacement_slot >= 0 else PerkCatalog.MAX_PERKS_PER_LOADOUT - 1
		active_list[slot] = perk_id
	_replacement_slot = -1
	GameState.set_local_perks(_viewing_knight_perks, active_list)
	settings_updated.emit()

func _sync_local_profile() -> void:
	GameState.set_local_perks(_viewing_knight_perks, _knight_draft if _viewing_knight_perks else _gnome_draft)
	settings_updated.emit()
	refresh_state()

func _on_external_loadouts_changed() -> void:
	_gnome_draft = GameState.local_gnome_perks.duplicate()
	_knight_draft = GameState.local_knight_perks.duplicate()
	refresh_state()

func _make_box(bg_color: Color, border_color: Color, border_width: int, radius: int, pad_horizontal: int, pad_vertical: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg_color
	box.border_color = border_color
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = float(pad_horizontal)
	box.content_margin_right = float(pad_horizontal)
	box.content_margin_top = float(pad_vertical)
	box.content_margin_bottom = float(pad_vertical)
	return box
