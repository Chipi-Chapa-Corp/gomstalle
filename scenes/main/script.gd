extends Control

const UI := preload("res://theme/castle/castle_theme.gd")
const Guide := preload("res://theme/castle/guide.gd")
const PARTY_SIZES: Array[int] = [4, 5, 6]
const DEFAULT_PARTY_SIZE := 6
const HUNTER := 1

var _backdrop: CastleMenuBackdrop
var _title_screen: Control
var _main: VBoxContainer
var _modal: CenterContainer
var _modal_panel: PanelContainer
var _modal_content: VBoxContainer
var _status: Label
var _role_buttons: Array[Button] = []
var _party_size_buttons: Array[Button] = []
var _outfits: HBoxContainer
var _outfit_name: Label
var _role_tip: Label
var _room_list: VBoxContainer
var _loading: Control
var _busy := false
var _world_requested := false
var _previous_focus: Control

const LOBBY_FETCH_INTERVAL := 3.0

func _ready() -> void:
	theme = UI.create()
	_backdrop = CastleMenuBackdrop.new()
	add_child(_backdrop)
	_build_menu()
	_status.text = NetworkManager.last_error
	_status.visible = not _status.text.is_empty()
	NetworkManager.lobby_match_list_updated.connect(_set_rooms)
	_handle_autostart.call_deferred()

func _build_menu() -> void:
	var shade := ColorRect.new()
	var shade_material := ShaderMaterial.new()
	shade_material.shader = preload("res://theme/castle/shade.gdshader")
	shade.material = shade_material
	UI.full_rect(shade)
	add_child(shade)
	_title_screen = Control.new()
	UI.full_rect(_title_screen)
	add_child(_title_screen)
	var center := CenterContainer.new()
	center.anchor_right = 0.49
	center.anchor_bottom = 0.9
	_title_screen.add_child(center)
	_main = UI.column(center, 26)
	_main.add_child(UI.image(UI.CREST, Vector2(565, 220)))
	var entries := UI.column(_main, 6)
	var solo := UI.button(tr("Play solo"), _host.bind(true, false), &"Play")
	solo.custom_minimum_size = Vector2(480, 94)
	solo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	entries.add_child(solo)
	for entry in [[tr("Multiplayer"), _show_multiplayer], [tr("Midnight Library"), _open_midnight]]:
		var button := UI.button(entry[0], entry[1], &"Entry")
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.custom_minimum_size.x = 350
		entries.add_child(button)
	if not PARTY_SIZES.has(GameState.target_player_count):
		GameState.target_player_count = DEFAULT_PARTY_SIZE
	_status = UI.paragraph("", 18, UI.DANGER)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main.add_child(_status)
	var links := UI.row(_title_screen, 38)
	links.anchor_right = 0.49
	links.anchor_top = 1
	links.anchor_bottom = 1
	links.offset_top = -105
	links.offset_bottom = -60
	links.alignment = BoxContainer.ALIGNMENT_CENTER
	for entry in [[tr("How to play"), _show_help, UI.Icon.BOOK], [tr("Settings"), _show_settings, UI.Icon.GEAR], [tr("Quit"), CastleAudio.quit_game, UI.Icon.QUIT]]:
		var button := UI.button(entry[0], entry[1], &"Quiet", entry[2])
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		links.add_child(button)
	_build_wardrobe()
	_modal = CenterContainer.new()
	UI.full_rect(_modal)
	_modal.hide()
	add_child(_modal)
	_modal_panel = PanelContainer.new()
	_modal.add_child(_modal_panel)
	_modal_content = UI.column(_modal_panel, 16)
	solo.grab_focus()

func _build_wardrobe() -> void:
	var wardrobe := UI.column(_title_screen, 3)
	wardrobe.anchor_left = 0.7
	wardrobe.anchor_right = 0.7
	wardrobe.offset_left = -282
	wardrobe.offset_right = 282
	wardrobe.anchor_top = 1
	wardrobe.anchor_bottom = 1
	wardrobe.offset_top = -195
	wardrobe.offset_bottom = -3
	var cycle := UI.row(wardrobe, 24)
	cycle.alignment = BoxContainer.ALIGNMENT_CENTER
	var previous := UI.button("", _cycle_outfit.bind(-1), &"Quiet", UI.Icon.BACK)
	var next := UI.button("", _cycle_outfit.bind(1), &"Quiet", UI.Icon.NEXT)
	for arrow in [previous, next]:
		arrow.custom_minimum_size = Vector2(54, 54)
		arrow.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		arrow.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		arrow.add_theme_constant_override("icon_max_width", 32)
	cycle.add_child(previous)
	_outfit_name = UI.label("", 43, UI.PAPER, true)
	_outfit_name.custom_minimum_size.x = 300
	_outfit_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cycle.add_child(_outfit_name)
	cycle.add_child(next)
	_outfits = UI.row(wardrobe, 4)
	_outfits.alignment = BoxContainer.ALIGNMENT_CENTER
	var selection := StyleBoxTexture.new()
	selection.texture = preload("res://theme/castle/selected.svg")
	for index in CharacterLooks.outfit_names(false).size():
		var portrait := UI.button("", _select_outfit.bind(index), &"Quiet")
		portrait.custom_minimum_size = Vector2(56, 56)
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		portrait.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		portrait.toggle_mode = true
		portrait.add_theme_color_override("icon_normal_color", Color("aba7a0"))
		portrait.add_theme_color_override("icon_pressed_color", Color.WHITE)
		portrait.add_theme_color_override("icon_hover_pressed_color", Color.WHITE)
		portrait.add_theme_stylebox_override("pressed", selection)
		portrait.add_theme_stylebox_override("hover_pressed", selection)
		_outfits.add_child(portrait)
	var roles := UI.row(wardrobe, 0)
	roles.alignment = BoxContainer.ALIGNMENT_CENTER
	for role in [tr("Hider"), tr("Hunter")]:
		var index := _role_buttons.size()
		var button := UI.button(role, _select_role.bind(index), &"Quiet", UI.Icon.HUNTER if index == HUNTER else UI.Icon.HIDER)
		button.toggle_mode = true
		button.add_theme_font_size_override("font_size", 29)
		button.add_theme_constant_override("icon_max_width", 24)
		button.add_theme_constant_override("h_separation", 6)
		button.custom_minimum_size = Vector2(180, 48)
		var accent := Color("ff9283") if index == HUNTER else UI.MINT
		button.add_theme_color_override("font_color", accent.darkened(0.13))
		button.add_theme_color_override("icon_normal_color", accent)
		for state: String in ["normal", "pressed", "hover", "hover_pressed"]:
			var selected: bool = state in ["pressed", "hover_pressed"]
			var segment := StyleBoxTexture.new()
			segment.texture = preload("res://theme/castle/roles.svg")
			segment.region_rect = Rect2(index * 360, 96 if selected else 0, 360, 96)
			segment.content_margin_left = 34
			segment.content_margin_right = 27
			if state in [&"hover", &"hover_pressed"]:
				segment.modulate_color = Color(1.35, 1.35, 1.35)
			button.add_theme_stylebox_override(state, segment)
			if selected:
				button.add_theme_color_override("font_" + state + "_color", UI.PAPER)
				button.add_theme_color_override("icon_" + state + "_color", accent.lightened(0.35))
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.mouse_entered.connect(_describe_role.bind(index))
		button.mouse_exited.connect(_describe_role.bind(-1))
		button.focus_entered.connect(_describe_role.bind(index))
		button.focus_exited.connect(_describe_role.bind(-1))
		roles.add_child(button)
		_role_buttons.append(button)
	_role_tip = UI.label("", 17, UI.PAPER)
	_role_tip.custom_minimum_size.y = 30
	_role_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wardrobe.add_child(_role_tip)
	_select_role(Settings.preferred_role)

func _describe_role(role: int) -> void:
	if role < 0 and Settings.preferred_role == HUNTER:
		_role_tip.text = tr("F  ·  %s") % tr(HunterPower.HINTS[Settings.outfit_index])
	elif role < 0:
		_role_tip.text = ""
	else:
		_role_tip.text = tr("Catch the hiders before anyone escapes.") if role == HUNTER else tr("Complete three rituals and escape the castle.")

func _cycle_outfit(direction: int) -> void:
	_select_outfit(posmod(Settings.outfit_index + direction, _outfits.get_child_count()))

func _select_role(role: int) -> void:
	Settings.preferred_role = role
	for index in _role_buttons.size():
		_role_buttons[index].set_pressed_no_signal(index == role)
	var hunter := role == HUNTER
	var names := CharacterLooks.outfit_names(hunter)
	for slot in names.size():
		var portrait := _outfits.get_child(slot) as Button
		portrait.icon = UI.portrait(hunter, slot)
		portrait.accessibility_name = tr(names[slot])
	_select_outfit(clampi(Settings.outfit_index, 0, names.size() - 1))

func _select_outfit(index: int) -> void:
	if Settings.outfit_index != index:
		Settings.outfit_index = index
		Settings.save()
	for slot in _outfits.get_child_count():
		var portrait := _outfits.get_child(slot) as Button
		portrait.set_pressed_no_signal(slot == index)
		portrait.add_theme_constant_override("icon_max_width", 42 if slot == index else 36)
	var hunter := Settings.preferred_role == HUNTER
	_outfit_name.text = tr(CharacterLooks.outfit_names(hunter)[index])
	_describe_role(-1)
	_backdrop.preview_outfit(hunter, index)

func _build_party_size() -> void:
	var row := UI.row(_modal_content, 8)
	row.add_child(UI.image(UI.icon(UI.Icon.PARTY), Vector2(22, 22), UI.GOLD))
	var title := UI.label(tr("Players including bots"), 18, UI.MUTED)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	for count in PARTY_SIZES:
		var button := UI.button(str(count), _select_party_size.bind(count))
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(54, 42)
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		row.add_child(button)
		_party_size_buttons.append(button)
	_select_party_size(GameState.target_player_count)

func _select_party_size(player_count: int) -> void:
	if not PARTY_SIZES.has(player_count):
		return
	GameState.target_player_count = player_count
	for index in _party_size_buttons.size():
		_party_size_buttons[index].set_pressed_no_signal(PARTY_SIZES[index] == player_count)

func _open_midnight() -> void:
	get_tree().change_scene_to_file("res://scenes/midnight/scene.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if _modal.visible and event.is_action_pressed("menu"):
		_close_modal()
		get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if _title_screen.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_LEFT, KEY_RIGHT]:
		_cycle_outfit(1 if event.keycode == KEY_RIGHT else -1)
		get_viewport().set_input_as_handled()

func _open_modal(title: String, width: int = 550) -> void:
	_previous_focus = get_viewport().gui_get_focus_owner()
	_party_size_buttons.clear()
	UI.clear(_modal_content)
	_title_screen.hide()
	_modal_panel.custom_minimum_size.x = width
	_modal.show()
	var heading := UI.row(_modal_content)
	var heading_text := UI.label(title, 40, UI.GOLD, true)
	heading_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(heading_text)
	var back := UI.button(tr("Back"), _close_modal, &"Quiet", UI.Icon.BACK)
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	heading.add_child(back)
	back.grab_focus()

func _close_modal() -> void:
	_modal.hide()
	_title_screen.show()
	if is_instance_valid(_previous_focus):
		_previous_focus.grab_focus()

func _show_help() -> void:
	_open_modal(tr("How to play"), 845)
	_modal_content.add_child(Guide.new())

func _show_settings() -> void:
	_open_modal(tr("Settings"))
	_modal_content.add_child(UI.label(tr("Player name"), 18, UI.MUTED))
	var name_input := LineEdit.new()
	name_input.text = Settings.player_name
	name_input.max_length = NetworkManager.NAME_LENGTH
	_modal_content.add_child(name_input)
	_build_party_size()
	var row := UI.row(_modal_content)
	row.add_child(UI.label(tr("Master volume"), 18, UI.MUTED))
	var percent := UI.label("", 18, UI.MINT)
	row.add_child(percent)
	var volume := HSlider.new()
	volume.max_value = 100
	volume.custom_minimum_size.y = 32
	volume.value_changed.connect(func(value: float): percent.text = "%d%%" % value)
	volume.value = roundf(Settings.master_volume * 100.0)
	percent.text = "%d%%" % volume.value
	_modal_content.add_child(volume)
	var fullscreen := CheckButton.new()
	fullscreen.text = tr("Fullscreen")
	fullscreen.button_pressed = Settings.fullscreen
	_modal_content.add_child(fullscreen)
	var save := func():
		var new_name := name_input.text.strip_edges()
		Settings.player_name = new_name if not new_name.is_empty() else tr("Wanderer")
		Settings.master_volume = volume.value / 100.0
		Settings.fullscreen = fullscreen.button_pressed
		Settings.apply()
		Settings.save()
		_close_modal()
	_modal_content.add_child(UI.button(tr("Save settings"), save, &"Primary"))

func _show_multiplayer() -> void:
	_open_modal(tr("Multiplayer"), 650)
	_modal_content.add_child(UI.label(tr("Host a game"), 29, UI.PAPER, true))
	_modal_content.add_child(UI.paragraph(tr("Friends replace bots as they join your lobby.")))
	_build_party_size()
	var hosts := UI.row(_modal_content)
	hosts.add_child(UI.button(tr("Host on LAN"), _host.bind(false, false)))
	hosts.add_child(UI.button(tr("Host on Steam"), _host.bind(false, true)))
	_modal_content.add_child(UI.label(tr("Join a game"), 29, UI.PAPER, true))
	_modal_content.add_child(UI.paragraph(tr("Your role is assigned when the round starts.")))
	var lan := UI.row(_modal_content)
	var address := LineEdit.new()
	address.placeholder_text = tr("Host IP address")
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	address.text_submitted.connect(_join_address)
	lan.add_child(address)
	var join := UI.button(tr("Join LAN"), func(): _join_address(address.text))
	join.size_flags_horizontal = Control.SIZE_SHRINK_END
	join.disabled = true
	address.text_changed.connect(func(value: String): join.disabled = value.strip_edges().is_empty())
	lan.add_child(join)
	_modal_content.add_child(UI.button(tr("Find Steam lobbies"), _find_steam_rooms))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 180
	scroll.hide()
	_modal_content.add_child(scroll)
	_room_list = UI.column(scroll)
	_room_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _find_steam_rooms() -> void:
	if not NetworkManager.use_steam_backend():
		_show_steam_error()
		return
	UI.clear(_room_list)
	_room_list.get_parent().show()
	_room_list.add_child(UI.label(tr("Searching…"), 18, UI.MUTED))
	NetworkManager.refresh_lobby_list()

func _set_rooms(rooms: Array) -> void:
	if not is_instance_valid(_room_list) or not _room_list.is_visible_in_tree():
		return
	UI.clear(_room_list)
	if rooms.is_empty():
		_room_list.add_child(UI.label(tr("No open Steam lobbies."), 18, UI.MUTED))
	for room: Dictionary in rooms:
		var button := UI.button("%s  ·  %d/%d" % [room.name, room.num_members, room.max_members], _join_room.bind(int(room.id)))
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.clip_text = true
		_room_list.add_child(button)

func _host(solo: bool, steam: bool) -> void:
	if _busy:
		return
	if steam:
		if not NetworkManager.use_steam_backend():
			_show_steam_error()
			return
	else:
		NetworkManager.use_local_backend()
	GameState.solo_session = solo
	_set_busy()
	GameState.create_and_join_lobby(_connection_result)

func _join_address(address: String) -> void:
	var host := address.strip_edges()
	if host.is_empty() or _busy:
		return
	NetworkManager.use_local_backend(host)
	_join_room(LocalBackend.DEVELOPMENT_LOBBY_ID)

func _join_room(lobby_id: int) -> void:
	GameState.solo_session = false
	_set_busy()
	GameState.join_lobby(lobby_id, _connection_result)

func _set_busy() -> void:
	_busy = true
	_modal.hide()
	_title_screen.hide()
	_loading = CenterContainer.new()
	UI.full_rect(_loading)
	add_child(_loading)
	var panel := PanelContainer.new()
	_loading.add_child(panel)
	var row := UI.row(panel, 16)
	row.add_child(UI.image(UI.icon(UI.Icon.LANTERN), Vector2(32, 32), UI.MINT))
	row.add_child(UI.label(tr("Entering the castle…"), 30, UI.PAPER, true))

func _connection_result(success: bool) -> void:
	if not success:
		_loading.queue_free()
		_show_error(NetworkManager.last_error if not NetworkManager.last_error.is_empty() else tr("Could not start the game. Please try again."))
		return
	await get_tree().process_frame
	await get_tree().process_frame
	_world_requested = true
	ResourceLoader.load_threaded_request(GameState.world_scene)
	while ResourceLoader.load_threaded_get_status(GameState.world_scene) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	if ResourceLoader.load_threaded_get_status(GameState.world_scene) == ResourceLoader.THREAD_LOAD_LOADED:
		var loaded_world := ResourceLoader.load_threaded_get(GameState.world_scene) as PackedScene
		GameState.enter_lobby(loaded_world)
	else:
		_loading.queue_free()
		NetworkManager.leave_lobby()
		_show_error(tr("The castle could not load. Restart the game and try again."))

func _show_steam_error() -> void:
	_show_error(tr("Steam is unavailable. Sign in to Steam or choose solo play or LAN."))

func _show_error(message: String) -> void:
	_busy = false
	_close_modal()
	_status.text = message
	_status.show()

func _handle_autostart() -> void:
	var arguments := GameState.launch_arguments
	GameState.launch_arguments = PackedStringArray()
	var connect_index := arguments.find("+connect_lobby")
	if connect_index != -1 and connect_index + 1 < arguments.size():
		if arguments.has("--dev"):
			NetworkManager.use_local_backend()
		elif not NetworkManager.use_steam_backend():
			_show_steam_error()
			return
		_join_room(int(arguments[connect_index + 1]))
	elif arguments.has("--solo"):
		_host(true, false)
	elif arguments.has("--host"):
		_host(false, arguments.has("--steam"))

func _exit_tree() -> void:
	if _world_requested and ResourceLoader.load_threaded_get_status(GameState.world_scene) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		ResourceLoader.load_threaded_get(GameState.world_scene)
