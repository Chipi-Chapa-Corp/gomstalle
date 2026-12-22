extends Control

signal chosen(hunter: bool, hat: int)
signal solo()
signal bazaar()
signal host()
signal join(address: String)
signal launch()
signal leave()
signal quit_game()
signal resume()
signal replay()

const DawnTheme := preload("res://theme/dawn/dawn_theme.gd")
const Choice := preload("choice.gd")
const Keys := preload("../hud/keys.gd")
const Night := preload("../night.gd")
const Kind := Choice.Kind
const Icon := Choice.Icon
const TITLE := preload("gomstalle.svg")
const WIDTH := 416
const CARD_WIDTH := 480
const HEIGHTS := {Kind.PRIMARY: 80, Kind.SECONDARY: 56, Kind.LINK: 52, Kind.SEGMENT: 60, Kind.CHIP: 42}
const HATS := ["Red cap", "Blue pompom", "Forest scout", "Ochre trapper", "Violet witch"]
const TROLLS := ["Old Moss", "Crag Howler", "Bog Leaper"]
const TROLL_HINTS := ["Stand still to sniff out\ngnomes who stopped moving.", "Roar to shake every hidden\ngnome out of the leaves.", "Leap far ahead and stun\ngnomes where you land."]

var _hunter := false
var _hat := 0
var _kind := 0
var _menu := Control.new()
var _title := TextureRect.new()
var _shade := GradientTexture2D.new()
var _roles: Array[Choice] = []
var _portraits: Array[Choice] = []
var _kinds: Array[Choice] = []
var _objective: Label
var _name: Label
var _thumb: Panel
var _slide: Tween
var _troll: Choice
var _troll_hint: Label
var _card: Rect2
var _back: Callable
var _address := ""

func setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = DawnTheme.shared
	_shade.gradient = Gradient.new()
	_shade.gradient.offsets = PackedFloat32Array([0.0, 0.46, 0.76, 1.0])
	_shade.gradient.colors = PackedColorArray([Color("0a1526ec"), Color("0a1526c4"), Color("0d1c3058"), Color("0d1c3000")])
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
	_menu.size = Vector2(WIDTH, 820)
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
		draw_rect(Rect2(Vector2.ZERO, size), Color("0a152680"))
	draw_texture_rect(_shade, Rect2(0, 0, _menu.position.x + 660, size.y), false)
	if _card.has_area():
		draw_style_box(get_theme_stylebox("panel", &"Card"), Rect2(_menu.position + _card.position, _card.size))

func _page(back := Callable(), card_top := 0, card_bottom := 0) -> void:
	for child in _menu.get_children():
		_menu.remove_child(child)
		child.queue_free()
	_roles.clear()
	_portraits.clear()
	_kinds.clear()
	_card = Rect2((WIDTH - CARD_WIDTH) * 0.5, card_top, CARD_WIDTH, card_bottom - card_top)
	_back = back
	mouse_filter = MOUSE_FILTER_STOP if back.is_valid() else MOUSE_FILTER_IGNORE
	visible = true
	offer_focus.call_deferred()
	queue_redraw()

func offer_focus() -> void:
	if not Keys.pad or not is_visible_in_tree():
		return
	var best: Choice
	for button: Choice in _menu.find_children("*", "Button", true, false):
		if button.focus_mode != FOCUS_NONE and button.visible and (not best or button.kind == Kind.PRIMARY):
			best = button
	best.grab_focus()

func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and _back.is_valid() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back.call()

func show_home(message: String = "") -> void:
	_page()
	var track := Panel.new()
	track.theme_type_variation = &"Track"
	track.position = Vector2(0, 248)
	track.size = Vector2(WIDTH, 68)
	track.mouse_filter = MOUSE_FILTER_IGNORE
	_menu.add_child(track)
	_thumb = Panel.new()
	_thumb.position = Vector2(4, 252)
	_thumb.size = Vector2(204, 60)
	_thumb.mouse_filter = MOUSE_FILTER_IGNORE
	_menu.add_child(_thumb)
	_roles.append(_button("Gnome", 252, func(): select(false, _hat), Kind.SEGMENT, Icon.GNOME, 4, 204))
	_roles.append(_button("Troll", 252, func(): select(true, _kind), Kind.SEGMENT, Icon.TROLL, 208, 204))
	for index in HATS.size():
		var portrait := _button(HATS[index], 332, select.bind(false, index), Kind.FACE, Icon.NONE, index * 85, 76)
		portrait.hat = index
		_portraits.append(portrait)
	_name = _label("", 418, &"Name", 26)
	_troll = _button("Troll", 328, Callable(), Kind.FACE, Icon.TROLL, 8, 90)
	_troll_hint = _label("", 328, &"Strong", 90)
	for index in TROLLS.size():
		_kinds.append(_button(TROLLS[index], 426, select.bind(true, index), Kind.CHIP, Icon.NONE, index * 141, 134))
	_troll_hint.position.x = 112
	_troll_hint.size.x = WIDTH - 112
	_troll_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_objective = _label("", 442, &"", 60)
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.max_lines_visible = 2
	_objective.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_refresh()
	_thumb.position.x = 208 if _hunter else 4
	if message:
		_objective.text = message
		_objective.theme_type_variation = &"Accent"
	_button("Solo with bots", 528, solo.emit, Kind.PRIMARY, Icon.PLAY)
	_button("Host LAN", 624, host.emit, Kind.SECONDARY, Icon.HOST, 0, 202)
	_button("Join LAN", 624, _show_join, Kind.SECONDARY, Icon.JOIN, 214, 202)
	_button("Bazaar", 690, bazaar.emit, Kind.SECONDARY, Icon.PLAY)
	_button("Controls", 756, _controls.bind(false), Kind.LINK, Icon.KEYS, -8, 152)
	_button("Settings", 756, _settings.bind(show_home), Kind.LINK, Icon.GEAR, 148, 148)
	_button("Quit", 756, quit_game.emit, Kind.LINK, Icon.QUIT, 304, 112)

func select(hunter: bool, hat: int) -> void:
	if _hunter == hunter and hat == (_kind if hunter else _hat):
		return
	_hunter = hunter
	if hunter:
		_kind = hat
	else:
		_hat = hat
	if not _roles.is_empty():
		_refresh()
		if _slide:
			_slide.kill()
		_slide = _thumb.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_slide.tween_property(_thumb, "position:x", 208.0 if hunter else 4.0, 0.22)
	chosen.emit(hunter, hat)

func _refresh() -> void:
	_roles[0].selected = not _hunter
	_roles[1].selected = _hunter
	for portrait in _portraits:
		portrait.selected = portrait.hat == _hat
		portrait.visible = not _hunter
	_troll.visible = _hunter
	_troll_hint.visible = _hunter
	_troll_hint.text = tr(TROLL_HINTS[_kind])
	for index in _kinds.size():
		_kinds[index].visible = _hunter
		_kinds[index].selected = index == _kind
	_thumb.theme_type_variation = &"ThumbTroll" if _hunter else &"ThumbGnome"
	_name.visible = not _hunter
	_name.text = HATS[_hat]
	_objective.theme_type_variation = &""
	_objective.position.y = 468 if _hunter else 450
	_objective.text = tr("Catch the gnomes. Keep the lamp dark.") if _hunter else tr("Light the lamp. Get home before dawn.")

func _show_join(empty := false) -> void:
	_page(show_home, 244, 680)
	_label("Join LAN", 266, &"Heading", 52)
	_label("Guests play as gnomes.", 326)
	if empty:
		_label("Enter the host’s address to join.", 372, &"Accent")
	var address := LineEdit.new()
	address.position = Vector2(0, 426)
	address.size = Vector2(WIDTH, 64)
	address.placeholder_text = tr("Host address")
	address.text = _address
	_menu.add_child(address)
	address.grab_focus()
	address.select_all()
	address.text_submitted.connect(_join)
	_button("Join game", 510, func(): _join(address.text), Kind.PRIMARY, Icon.JOIN)
	_button("Back", 608, show_home, Kind.LINK, Icon.BACK, 88, 240)

func _join(address: String) -> void:
	_address = address.strip_edges()
	if _address.is_empty():
		_show_join(true)
		return
	select(false, _hat)
	_page(leave.emit, 314, 534)
	_label("Joining game…", 350, &"Heading", 56)
	_button("Cancel", 440, leave.emit, Kind.SECONDARY, Icon.BACK, 88, 240)
	join.emit(_address)

func show_party(names: Array[String], hats: Array[int], hosting: bool) -> void:
	_page(leave.emit, 232, 774)
	_label("LAN party", 248, &"Heading", 52)
	for index in names.size():
		var top := 312 + 55 * index
		var icon := Icon.NONE
		if index == 0:
			icon = Icon.HOST if not hosting else Icon.TROLL if _hunter else Icon.NONE
		var portrait := _button("", top, Callable(), Kind.FACE, icon, 2, 46)
		portrait.hat = hats[index]
		var player := _label("", top, &"Strong")
		player.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		player.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		player.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		player.max_lines_visible = 1
		player.position.x = 62
		player.size.x = WIDTH - 62 - (82 if index == 0 else 0)
		player.text = names[index]
		if index == 0:
			var owner := _label("Host", top, &"Accent")
			owner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if hosting:
		_button("Start game", 612, launch.emit, Kind.PRIMARY, Icon.PLAY)
	else:
		_label("Waiting for the host…", 628, &"Accent")
	_button("Leave party", 708, leave.emit, Kind.LINK, Icon.BACK, 88, 240)

func show_results(night: Night, online: bool) -> void:
	var gnomes_won := night.outcome == 1
	_page(leave.emit, 244, 612 if online else 698)
	if gnomes_won:
		for index in HATS.size():
			_button(HATS[index], 272, Callable(), Kind.FACE, Icon.NONE, index * 78 + 20, 64).hat = index
	else:
		_button("Troll", 260, Callable(), Kind.FACE, Icon.TROLL, 164, 88)
	_label("Gnomes win!" if gnomes_won else "Troll wins!", 352, &"Hero" if gnomes_won else &"HeroHunter", 66)
	_label("Dawn turned the troll to stone." if gnomes_won else "The lamp went out." if not night.harvest.full() else "Too few gnomes got home.", 420, &"", 36)
	var seeds := tr("%d/%d seeds") % [night.harvest.delivered, Night.Harvest.NEED]
	var home := tr("%d/%d home") % [night.home_count(), Night.TROLL]
	var saves := tr_n("%d rescue", "%d rescues", night.rescued) % night.rescued
	_label("   ·   ".join([seeds, home, saves]), 456, &"Accent", 36)
	if not online:
		_button("Play again", 510, replay.emit, Kind.PRIMARY, Icon.PLAY)
	_button("Back to menu", 510 if online else 612, leave.emit, Kind.SECONDARY, Icon.BACK, 48, 320)

func show_pause() -> void:
	_controls(true)

func _controls(paused: bool) -> void:
	_page(resume.emit if paused else show_home)
	var guide := preload("../guide/guide.gd").new(paused)
	_menu.add_child(guide)
	_title.hide()
	guide.tree_exiting.connect(_title.show)
	if paused:
		_button("Resume", 666, resume.emit, Kind.PRIMARY, Icon.PLAY, 700, 285, guide)
		_button("Settings", 680, _settings.bind(show_pause), Kind.LINK, Icon.GEAR, 460, 200, guide)
		_button("Back to menu", 680, leave.emit, Kind.LINK, Icon.BACK, 200, 240, guide)
	else:
		_button("Back", 676, show_home, Kind.SECONDARY, Icon.BACK, 610, 240, guide)

func _settings(back: Callable) -> void:
	_page(back, 232, 766)
	_label("Settings", 246, &"Heading", 52)
	var options := preload("options.gd").new()
	options.position = Vector2(0, 318)
	_menu.add_child(options)
	_button("Back", 690, back, Kind.SECONDARY, Icon.BACK, 88, 240)

func _button(caption: String, top: int, action: Callable, kind: Choice.Kind, icon := Icon.NONE, left := 0, width := WIDTH, parent: Control = _menu) -> Choice:
	var button := Choice.new()
	button.kind = kind
	button.glyph = icon
	button.caption = tr(caption)
	button.accessibility_name = button.caption
	button.position = Vector2(left, top)
	button.size = Vector2(width, width if kind == Kind.FACE else HEIGHTS[kind])
	if action.is_valid():
		button.pressed.connect(action)
	else:
		button.mouse_filter = MOUSE_FILTER_IGNORE
		button.focus_mode = FOCUS_NONE
	parent.add_child(button)
	return button

func _label(caption: String, top: int, style := &"", height := 44) -> Label:
	var label := Label.new()
	label.theme_type_variation = style
	label.text = caption
	label.position = Vector2(0, top)
	label.size = Vector2(WIDTH, height)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	_menu.add_child(label)
	return label
