extends Control

const DawnTheme := preload("res://theme/dawn/dawn_theme.gd")
const Portrait := preload("portrait.gd")
const ACTIONS := preload("actions.svg")
const TICKS := [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]

enum Icon { HIDE, SPRINT, DASH, GRAB, SNIFF, LEAF, WRIGGLE, RUNE, DAWN, ROAR, LEAP }

const REDRAWS := 20.0
const POWERS: Array[Icon] = [Icon.SNIFF, Icon.ROAR, Icon.LEAP]

var reach_point := Vector2.INF
var _hunter: bool
var kind := 0
var _can_grab: bool
var _grab_progress := 1.0
var _hats: Array[int]
var _captive: Array[bool]
var _lit: int
var _stones: int
var _seconds: int
var _dawn: float
var _stamina: float
var _cooldown: float
var _concealed: bool
var _message: String
var _progress: float
var _time: float
var _display: Font
var _strong: Font
var _halo := StyleBoxFlat.new()
var _reticle := Control.new()
var _drawn := -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = DawnTheme.shared
	_display = get_theme_font("font", &"Heading")
	_strong = get_theme_font("font", &"Strong")
	_halo.set_corner_radius_all(9)
	_halo.draw_center = false
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reticle.draw.connect(_draw_aim)
	add_child(_reticle)

func setup(hunter: bool, hats: Array[int]) -> void:
	_hunter = hunter
	reach_point = Vector2.INF
	aim(false, 1.0)
	_hats = hats
	_captive = []
	_captive.resize(hats.size())

func aim(can_grab: bool, grab_progress: float) -> void:
	_can_grab = can_grab
	_grab_progress = grab_progress

func runes(count: int, total: int) -> void:
	_lit = count
	_stones = total

func refresh(seconds: float, night_length: float, captive: Array[bool], stamina: float, cooldown: float, concealed: bool, danger: float, message: String, progress: float) -> void:
	_seconds = ceili(seconds)
	_dawn = 1.0 - seconds / night_length
	_captive = captive
	_stamina = stamina
	_cooldown = cooldown
	_concealed = concealed
	_message = message
	_progress = progress
	_time = Time.get_ticks_msec() * 0.001
	var pulse := danger * (0.8 + 0.2 * sin(_time * 9))
	_halo.shadow_color = Color(DawnTheme.GOLD, 0.62).lerp(DawnTheme.RED, pulse)
	_halo.shadow_size = roundi(11 + pulse * 11)
	_reticle.queue_redraw()
	var beat := floori(_time * REDRAWS)
	if beat != _drawn:
		_drawn = beat
		queue_redraw()

func _aiming() -> bool:
	return _hunter and Rect2(Vector2.ZERO, size).grow(-17).has_point(reach_point)

func _draw() -> void:
	for index in _hats.size():
		_draw_face(index, Vector2(67 + 84 * index, 65))
	_draw_clock(Vector2(size.x - 156, 53))
	var action := size - Vector2(74, 83)
	var ability := Icon.DASH
	if _hunter:
		_draw_action(action - Vector2(105, 0), Icon.GRAB, tr("LMB"), _grab_progress, _can_grab and _aiming())
		ability = POWERS[kind]
	elif _captive[0]:
		ability = Icon.WRIGGLE
	else:
		_draw_action(action - Vector2(210, 0), Icon.HIDE, tr("Ctrl"), 1.0, _concealed)
		_draw_action(action - Vector2(105, 0), Icon.SPRINT, tr("Shift"), _stamina)
	_draw_action(action, ability, "F", 1.0 - _cooldown)
	if _stones > 0:
		_draw_runes(Vector2(63, size.y - 65), ability == Icon.DASH)
	if not _message.is_empty():
		var width := _strong.get_string_size(_message, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 64
		var center := Vector2(size.x * 0.5, size.y - (177 if width > size.x - 700 else 75))
		_plate(Rect2(center - Vector2(width * 0.5, 28), Vector2(width, 56)))
		_label(center - Vector2(0, 4 if _progress > 0 else 0), _message, _strong, 26)
		if _progress > 0.0:
			_meter(center + Vector2(27 - width * 0.5, 16), width - 54, 6, _progress, DawnTheme.GOLD)

func _plate(bounds: Rect2) -> void:
	draw_style_box(get_theme_stylebox("panel", &"PlateHunter" if _hunter else &"Plate"), bounds)

func _draw_face(index: int, center: Vector2) -> void:
	var player := index == 0 and not _hunter
	var diameter := 82 if player else 74
	var frame := Rect2(center - Vector2.ONE * diameter * 0.5, Vector2.ONE * diameter)
	if player:
		draw_style_box(_halo, frame.grow(-2))
	draw_style_box(get_theme_stylebox("normal", &"TileChosen" if player else &"Button"), frame.grow(-3))
	var caught := _captive[index]
	Portrait.draw(self, center + Vector2(0, 5), diameter - 11, _hats[index], _time + index * 2.67, caught)
	var mark := center + Vector2(29, 27)
	draw_circle(mark, 11, DawnTheme.INK, true, -1, true)
	draw_circle(mark, 9, DawnTheme.BRASS, true, -1, true)
	draw_circle(mark, 7, DawnTheme.RED if caught else DawnTheme.LEAF, true, -1, true)
	if caught:
		for slope in [-1, 1]:
			var cross := Vector2(4, 4 * slope)
			draw_line(mark - cross, mark + cross, DawnTheme.INK, 3, true)

func _draw_clock(center: Vector2) -> void:
	_plate(Rect2(center - Vector2(128, 29), Vector2(256, 58)))
	var sunrise := center + Vector2(-86, 11)
	var height := lerpf(39, 47, _dawn)
	var visible_sun := Rect2(sunrise - Vector2(32, height), Vector2(64, height))
	draw_texture_rect_region(ACTIONS, visible_sun, Rect2(Icon.DAWN * 128, 0, 128, height * 2))
	for side in [-1, 1]:
		_stroke(sunrise + Vector2(side * 19, -1), sunrise + Vector2(side * 25, -1), 4, DawnTheme.GOLD)
	_label(center + Vector2(-13, 0), tr("Dawn"), _display, 28, DawnTheme.MUTED)
	_label(center + Vector2(73, 0), "%02d:%02d" % [floori(_seconds / 60.0), _seconds % 60], _strong, 30, DawnTheme.RED if _seconds <= 10 else DawnTheme.CREAM)

func _draw_aim() -> void:
	if not _aiming():
		return
	var close := smoothstep(0.0, 0.37, _grab_progress)
	var release := smoothstep(0.37, 0.61, _grab_progress) - smoothstep(0.61, 1.0, _grab_progress)
	var gap := 6.0 if _can_grab else lerpf(10.0, 3.5, close) + 3.0 * release
	var tint := DawnTheme.GOLD if _can_grab else Color(DawnTheme.CREAM, 0.52 + 0.36 * _grab_progress)
	for direction: Vector2 in TICKS:
		var tip := reach_point + direction * gap
		var heel := tip + direction * 5.0
		var tick: PackedVector2Array
		if _can_grab:
			var wing := direction.orthogonal() * 3.3
			tick = PackedVector2Array([heel + wing, tip, heel - wing])
		else:
			tick = PackedVector2Array([tip, heel])
		_reticle.draw_polyline(tick, DawnTheme.INK, 4.0, true)
		_reticle.draw_polyline(tick, tint, 2.0, true)

func _draw_action(center: Vector2, icon: Icon, key: String, amount := 1.0, active := false) -> void:
	draw_circle(center + Vector2(0, 3), 47, Color(DawnTheme.INK, 0.5), true, -1, true)
	draw_circle(center, 46, Color(DawnTheme.INK, 0.94), true, -1, true)
	draw_circle(center, 46, DawnTheme.RED if _hunter else DawnTheme.BRASS, false, 2, true)
	var accent := (DawnTheme.GOLD if icon == Icon.GRAB else DawnTheme.LEAF) if active else DawnTheme.MOON
	draw_circle(center, 40, accent if amount == 1.0 else Color(DawnTheme.BRASS, 0.35), false, 3, true)
	if amount > 0.0 and amount < 1.0:
		draw_arc(center, 40, -PI * 0.5, TAU * amount - PI * 0.5, 60, accent, 3, true)
	var shade := accent if active else DawnTheme.CREAM
	var ready := amount > 0 if icon == Icon.SPRINT else amount == 1.0
	_icon(center - Vector2(0, 4), icon, 44, Color(shade, 1.0 if ready else 0.5))
	var key_width := maxf(34, _strong.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 22)
	draw_style_box(get_theme_stylebox("panel", &"Key"), Rect2(center.x - key_width * 0.5, center.y + 27, key_width, 28))
	_label(center + Vector2(0, 41), key, _strong, 18, DawnTheme.GOLD)

func _draw_runes(center: Vector2, show_stamina: bool) -> void:
	_plate(Rect2(center - Vector2(2, 31), Vector2(212, 62)))
	_icon(center, Icon.RUNE, 79, Color.WHITE)
	var baseline := -9 if show_stamina else 0
	_label(center + Vector2(94, baseline), tr("Stones"), _display, 25, DawnTheme.MUTED)
	_label(center + Vector2(166, baseline), "%d/%d" % [_lit, _stones], _strong, 25, DawnTheme.GOLD if _lit == _stones else DawnTheme.CREAM)
	if show_stamina:
		var tone := DawnTheme.LEAF if _stamina > 0.2 else DawnTheme.RED
		_icon(center + Vector2(61, 14), Icon.LEAF, 20, tone)
		_meter(center + Vector2(82, 14), 100, 8, _stamina, tone)

func _meter(start: Vector2, width: float, height: float, amount: float, color: Color) -> void:
	if amount < 1:
		_stroke(start, start + Vector2(width, 0), height, DawnTheme.DUSK)
	if amount > 0:
		_stroke(start, start + Vector2(width * amount, 0), height, color)

func _stroke(start: Vector2, end: Vector2, width: float, color: Color) -> void:
	draw_line(start, end, color, width, true)
	draw_circle(start, width * 0.5, color, true, -1, true)
	draw_circle(end, width * 0.5, color, true, -1, true)

func _icon(center: Vector2, icon: Icon, width: float, tint: Color) -> void:
	var dimensions := Vector2.ONE * width
	draw_texture_rect_region(ACTIONS, Rect2(center - dimensions * 0.5, dimensions), Rect2(icon * 128, 0, 128, 128), tint)

func _label(center: Vector2, content: String, font: Font, font_size: int, color := DawnTheme.CREAM) -> void:
	var baseline := (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	var width := font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var origin := (center + Vector2(-0.5 * width, baseline)).round()
	draw_string(font, origin + Vector2(0, 2), content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(DawnTheme.INK, 0.8))
	draw_string(font, origin, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
