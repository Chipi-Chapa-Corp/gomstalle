extends Control

signal chosen(hunter: bool, hat: int)
signal solo()
signal host()
signal join(address: String)
signal launch()
signal leave()
signal quit_game()
signal resume()
signal replay()

const Choice := preload("choice.gd")
const Kind := Choice.Kind
const Icon := Choice.Icon
const TITLE := preload("gomstalle.svg")
const WIDTH := 416
const HATS := ["Red cap", "Blue pompom", "Forest scout", "Ochre trapper", "Violet witch"]

var _hunter := false
var _hat := 0
var _menu := Control.new()
var _title := TextureRect.new()
var _shade := GradientTexture2D.new()
var _roles: Array[Choice] = []
var _portraits: Array[Choice] = []
var _objective: Label
var _troll: Choice
var _troll_hint: Label
var _back: Callable
var _address := ""

func setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 1.0
	theme = Theme.new()
	theme.default_font = bold
	_shade.gradient = Gradient.new()
	_shade.gradient.offsets = PackedFloat32Array([0.0, 0.46, 0.76, 1.0])
	_shade.gradient.colors = PackedColorArray([Color("110f22e8"), Color("191326c2"), Color("20152c58"), Color("23152c00")])
	_shade.width = 512
	_shade.height = 1
	_title.texture = TITLE
	_title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title.size = Vector2(500, 234)
	_title.mouse_filter = MOUSE_FILTER_IGNORE
	var firelight := ShaderMaterial.new()
	firelight.shader = preload("firelight.gdshader")
	_title.material = firelight
	add_child(_title)
	_menu.mouse_filter = MOUSE_FILTER_IGNORE
	_menu.size = Vector2(WIDTH, 768)
	add_child(_menu)
	resized.connect(_layout)
	_layout()
	show_home()

func _layout() -> void:
	_menu.position = Vector2(clampf(size.x * 0.18 - WIDTH * 0.5, 58, 160), (size.y - _menu.size.y) * 0.5).round()
	_title.position = _menu.position + Vector2(-42, -4)
	queue_redraw()

func _draw() -> void:
	if mouse_filter == MOUSE_FILTER_STOP:
		draw_rect(Rect2(Vector2.ZERO, size), Color("17132770"))
	draw_texture_rect(_shade, Rect2(0, 0, _menu.position.x + 660, size.y), false)

func _page(back := Callable()) -> void:
	for child in _menu.get_children():
		_menu.remove_child(child)
		child.queue_free()
	_roles.clear()
	_portraits.clear()
	_back = back
	mouse_filter = MOUSE_FILTER_STOP if back.is_valid() else MOUSE_FILTER_IGNORE
	visible = true
	queue_redraw()

func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and _back.is_valid() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back.call()

func show_home(message: String = "") -> void:
	_page()
	_roles.append(_button("Gnome", 263, func(): select(false, _hat), Kind.SECONDARY, Icon.GNOME, 0, 202))
	_roles.append(_button("Troll", 263, func(): select(true, _hat), Kind.SECONDARY, Icon.TROLL, 214, 202))
	for index in HATS.size():
		var portrait := _button(HATS[index], 356, select.bind(false, index), Kind.FACE, Icon.NONE, index * 86, 72)
		portrait.hat = index
		_portraits.append(portrait)
	_troll = _button("Troll", 342, Callable(), Kind.FACE, Icon.TROLL, 29, 94)
	_troll_hint = _label("Catch all five in 100s.\nStop to sniff for gnomes\nstill for 5s or more.", 340, 21, Choice.CREAM, 96)
	_troll_hint.position.x = 150
	_troll_hint.size.x = WIDTH - 150
	_troll_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_objective = _label("", 438, 20, Choice.CREAM, 62)
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.max_lines_visible = 2
	_objective.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_refresh()
	if message:
		_objective.text = message
		_objective.add_theme_color_override("font_color", Choice.GOLD)
	_button("Solo with bots", 521, solo.emit, Kind.PRIMARY, Icon.PLAY)
	_button("Host LAN", 614, host.emit, Kind.SECONDARY, Icon.HOST, 0, 202)
	_button("Join LAN", 614, _show_join, Kind.SECONDARY, Icon.JOIN, 214, 202)
	_button("Controls", 702, _controls.bind(false), Kind.LINK, Icon.KEYS, 20, 188)
	_button("Quit", 702, quit_game.emit, Kind.LINK, Icon.QUIT, 219, 148)

func select(hunter: bool, hat: int) -> void:
	if _hunter == hunter and _hat == hat:
		return
	_hunter = hunter
	_hat = hat
	if not _roles.is_empty():
		_refresh()
	chosen.emit(hunter, hat)

func _refresh() -> void:
	_roles[0].selected = not _hunter
	_roles[1].selected = _hunter
	for portrait in _portraits:
		portrait.selected = portrait.hat == _hat
		portrait.visible = not _hunter
	_troll.visible = _hunter
	_troll_hint.visible = _hunter
	_objective.add_theme_color_override("font_color", Choice.CREAM)
	_objective.text = tr("At dawn, you turn to stone.") if _hunter else tr("Hide until dawn. Rescue your friends.")

func _show_join(empty := false) -> void:
	_page(show_home)
	_label("Join LAN", 274, 34, Choice.GOLD)
	_label("Guests play as gnomes.", 336, 21)
	if empty:
		_label("Enter the host’s address to join.", 382, 18, Choice.GOLD)
	var address := LineEdit.new()
	address.position = Vector2(0, 435)
	address.size = Vector2(WIDTH, 64)
	address.placeholder_text = tr("Host address")
	address.text = _address
	address.alignment = HORIZONTAL_ALIGNMENT_CENTER
	address.add_theme_font_size_override("font_size", 23)
	address.add_theme_color_override("font_color", Choice.CREAM)
	address.add_theme_color_override("font_placeholder_color", Color("efe1cdc9"))
	var field := StyleBoxFlat.new()
	field.bg_color = Color("211a29de")
	field.set_border_width_all(2)
	field.border_color = Choice.GOLD
	field.set_corner_radius_all(18)
	address.add_theme_stylebox_override("normal", field)
	address.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_menu.add_child(address)
	address.grab_focus()
	address.select_all()
	address.text_submitted.connect(_join)
	_button("Join game", 521, func(): _join(address.text), Kind.PRIMARY, Icon.JOIN)
	_button("Back", 614, show_home, Kind.LINK, Icon.BACK)

func _join(address: String) -> void:
	_address = address.strip_edges()
	if _address.is_empty():
		_show_join(true)
		return
	select(false, _hat)
	_page(leave.emit)
	_label("Joining game…", 390, 27, Choice.GOLD)
	_button("Cancel", 521, leave.emit, Kind.SECONDARY, Icon.BACK)
	join.emit(_address)

func show_party(names: Array[String], hats: Array[int], hosting: bool) -> void:
	_page(leave.emit)
	_label("LAN party", 231, 32, Choice.GOLD)
	for index in names.size():
		var top := 294 + 53 * index
		var icon := Icon.NONE
		if index == 0:
			icon = Icon.HOST if not hosting else Icon.TROLL if _hunter else Icon.NONE
		var portrait := _button("", top, Callable(), Kind.FACE, icon, 2, 46)
		portrait.hat = hats[index]
		var player := _label("", top, 21, Choice.CREAM, 44)
		player.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		player.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		player.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		player.max_lines_visible = 1
		player.position.x = 62
		player.size.x = WIDTH - 62 - (82 if index == 0 else 0)
		player.text = names[index]
		if index == 0:
			var owner := _label("Host", top, 19, Choice.GOLD, 44)
			owner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if hosting:
		_button("Start game", 629, launch.emit, Kind.PRIMARY, Icon.PLAY)
	else:
		_label("Waiting for the host…", 640, 22)
	_button("Leave party", 715, leave.emit, Kind.LINK, Icon.BACK)

func show_results(gnomes_won: bool, rescued: int, seconds: float, online: bool) -> void:
	_page(leave.emit)
	if gnomes_won:
		for index in HATS.size():
			_button(HATS[index], 262, Callable(), Kind.FACE, Icon.NONE, index * 78 + 20, 64).hat = index
	else:
		_button("Troll", 243, Callable(), Kind.FACE, Icon.TROLL, 164, 88)
	_label("Gnomes win!" if gnomes_won else "Troll wins!", 340, 38, Choice.GOLD, 58)
	_label("Dawn turned the troll to stone." if gnomes_won else "All five gnomes were caught.", 403, 21)
	var saves := tr_n("%d rescue", "%d rescues", rescued) % rescued
	var duration := tr_n("%d second", "%d seconds", roundi(seconds)) % roundi(seconds)
	_label(saves + "   ·   " + duration, 449, 20, Choice.GOLD)
	if not online:
		_button("Play again", 521, replay.emit, Kind.PRIMARY, Icon.PLAY)
	_button("Back to menu", 614, leave.emit, Kind.SECONDARY, Icon.BACK)

func show_pause() -> void:
	_controls(true)

func _controls(paused: bool) -> void:
	_page(resume.emit if paused else show_home)
	var guide := preload("../guide/guide.gd").new(paused)
	_menu.add_child(guide)
	_title.hide()
	guide.tree_exiting.connect(_title.show)
	if paused:
		_button("Resume", 666, resume.emit, Kind.PRIMARY, Icon.PLAY, 610, 285, guide)
		_button("Back to menu", 676, leave.emit, Kind.LINK, Icon.BACK, 305, 285, guide)
	else:
		_button("Back", 676, show_home, Kind.SECONDARY, Icon.BACK, 610, 240, guide)

func _button(caption: String, top: int, action: Callable, kind: Choice.Kind, icon := Icon.NONE, left := 0, width := WIDTH, parent: Control = _menu) -> Choice:
	var button := Choice.new()
	button.kind = kind
	button.icon = icon
	button.caption = tr(caption)
	button.accessibility_name = button.caption
	button.position = Vector2(left, top)
	button.size = Vector2(width, width if kind == Kind.FACE else 80 if kind == Kind.PRIMARY else 56)
	if action.is_valid():
		button.pressed.connect(action)
	else:
		button.mouse_filter = MOUSE_FILTER_IGNORE
		button.focus_mode = FOCUS_NONE
	parent.add_child(button)
	return button

func _label(caption: String, top: int, font_size: int, color := Choice.CREAM, height := 44) -> Label:
	var label := Label.new()
	label.text = caption
	label.position = Vector2(0, top)
	label.size = Vector2(WIDTH, height)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("160f1ee0"))
	label.add_theme_constant_override("shadow_offset_y", 2)
	_menu.add_child(label)
	return label
