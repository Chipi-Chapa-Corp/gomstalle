extends Control

const Portrait := preload("portrait.gd")
const ACTIONS := preload("actions.svg")
const TRIM := preload("trim.svg")
const INK := Color("1b1524")
const IVORY := Color("f4dfc1")
const BORDER := Color("e6bd77")
const SUN := Color("ffbf5d")
const LIVE := Color("9ec779")
const ALERT := Color("ff7257")
const SKY := Color("86c7d7")
const TICKS := [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]

enum Icon { HIDE, SPRINT, DASH, GRAB, SNIFF, LEAF, WRIGGLE, RUNE, DAWN }

var reach_point := Vector2.INF
var _hunter: bool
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
var _font := FontVariation.new()
var _halo := _plate(14, 0, Color.TRANSPARENT)
var _highlight: Color
var _key := _plate(7, 2, Color("c89c69"))
var _notice := _plate(14, 2, BORDER)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.86
	_halo.shadow_offset = Vector2.ZERO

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
	_highlight = Color("ffd25d").lerp(ALERT, pulse)
	_halo.shadow_color = Color("ffa3329e").lerp(ALERT, pulse)
	_halo.shadow_size = roundi(11 + pulse * 11)
	queue_redraw()

func _plate(radius: int, width: int, border: Color) -> StyleBoxFlat:
	var plate := StyleBoxFlat.new()
	plate.set_corner_radius_all(radius)
	plate.set_border_width_all(width)
	plate.border_color = border
	plate.bg_color = Color("20171def")
	plate.shadow_size = 6
	plate.shadow_offset = Vector2(0, 3)
	plate.shadow_color = Color("0d0a1566")
	return plate

func _draw() -> void:
	var aiming := _hunter and Rect2(Vector2.ZERO, size).grow(-17).has_point(reach_point)
	if aiming:
		_draw_aim(reach_point)
	for index in _hats.size():
		_draw_face(index, Vector2(67 + 84 * index, 65))
	_draw_clock(Vector2(size.x - 156, 53))
	var action := size - Vector2(74, 83)
	var ability := Icon.DASH
	if _hunter:
		_draw_action(action - Vector2(105, 0), Icon.GRAB, tr("LMB"), _grab_progress, aiming and _can_grab)
		ability = Icon.SNIFF
	elif _captive[0]:
		ability = Icon.WRIGGLE
	else:
		_draw_action(action - Vector2(210, 0), Icon.HIDE, tr("Ctrl"), 1.0, _concealed)
		_draw_action(action - Vector2(105, 0), Icon.SPRINT, tr("Shift"), _stamina)
	_draw_action(action, ability, "F", 1.0 - _cooldown)
	if _stones > 0:
		_draw_runes(Vector2(63, size.y - 65), ability == Icon.DASH)
	if not _message.is_empty():
		var width := _font.get_string_size(_message, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 56
		var center := Vector2(size.x * 0.5, size.y - (177 if width > size.x - 700 else 75))
		draw_style_box(_notice, Rect2(center - Vector2(width * 0.5, 28), Vector2(width, 56)))
		_label(center - Vector2(0, 4 if _progress > 0 else 0), _message, 23)
		if _progress > 0.0:
			_meter(center + Vector2(23 - width * 0.5, 16), width - 46, 6, _progress, SUN)

func _draw_face(index: int, center: Vector2) -> void:
	var player := index == 0 and not _hunter
	var diameter := 82 if player else 74
	var frame := Rect2(center - Vector2.ONE * diameter * 0.5, Vector2.ONE * diameter)
	if player:
		draw_style_box(_halo, frame.grow(-3))
	draw_texture_rect_region(TRIM, frame, Rect2(960, 0, 192, 192), _highlight if player else Color("968473"))
	var caught := _captive[index]
	Portrait.draw(self, center + Vector2(0, 7), diameter - 7, _hats[index], _time + index * 2.67, caught)
	var mark := center + Vector2(29, 27)
	draw_circle(mark, 11, INK, true, -1, true)
	draw_circle(mark, 9, BORDER, true, -1, true)
	draw_circle(mark, 7, ALERT if caught else LIVE, true, -1, true)
	if caught:
		for slope in [-1, 1]:
			var cross := Vector2(4, 4 * slope)
			draw_line(mark - cross, mark + cross, INK, 3, true)

func _draw_clock(center: Vector2) -> void:
	draw_texture_rect_region(TRIM, Rect2(center - Vector2(130, 31), Vector2(260, 64)), Rect2(0, 0, 768, 192))
	var sunrise := center + Vector2(-86, 11)
	var height := lerpf(39, 47, _dawn)
	var visible_sun := Rect2(sunrise - Vector2(32, height), Vector2(64, height))
	draw_texture_rect_region(ACTIONS, visible_sun, Rect2(Icon.DAWN * 128, 0, 128, height * 2))
	for side in [-1, 1]:
		_stroke(sunrise + Vector2(side * 19, -1), sunrise + Vector2(side * 25, -1), 4, SUN)
	_label(center + Vector2(-14, 0), tr("DAWN"), 22)
	_label(center + Vector2(67, 0), "%02d:%02d" % [floori(_seconds / 60.0), _seconds % 60], 27, SUN if _seconds <= 10 else IVORY)

func _draw_aim(center: Vector2) -> void:
	var close := smoothstep(0.0, 0.37, _grab_progress)
	var release := smoothstep(0.37, 0.61, _grab_progress) - smoothstep(0.61, 1.0, _grab_progress)
	var gap := 6.0 if _can_grab else lerpf(10.0, 3.5, close) + 3.0 * release
	var tint := SUN if _can_grab else Color(IVORY, 0.52 + 0.36 * _grab_progress)
	for direction: Vector2 in TICKS:
		var tip := center + direction * gap
		var heel := tip + direction * 5.0
		var tick: PackedVector2Array
		if _can_grab:
			var wing := direction.orthogonal() * 3.3
			tick = PackedVector2Array([heel + wing, tip, heel - wing])
		else:
			tick = PackedVector2Array([tip, heel])
		draw_polyline(tick, INK, 4.0, true)
		draw_polyline(tick, tint, 2.0, true)

func _draw_action(center: Vector2, icon: Icon, key: String, amount := 1.0, active := false) -> void:
	draw_texture_rect_region(TRIM, Rect2(center - Vector2(46, 46), Vector2(92, 92)), Rect2(768, 0, 192, 192))
	var accent := (SUN if icon == Icon.GRAB else LIVE) if active else SKY
	draw_circle(center, 42, accent if amount == 1.0 else Color("9b714666"), false, 3, true)
	if amount > 0.0 and amount < 1.0:
		draw_arc(center, 42, -PI * 0.5, TAU * amount - PI * 0.5, 60, accent, 3, true)
	var shade := accent if active else IVORY
	var ready := amount > 0 if icon == Icon.SPRINT else amount == 1.0
	_icon(center - Vector2(0, 4), icon, 44, Color(shade, 1.0 if ready else 0.5))
	var key_width := 36 if key.length() == 1 else 61
	draw_style_box(_key, Rect2(center.x - key_width * 0.5, center.y + 26, key_width, 29))
	_label(center + Vector2(0, 40), key, 17)

func _draw_runes(center: Vector2, show_stamina: bool) -> void:
	draw_texture_rect_region(TRIM, Rect2(center - Vector2(0, 31), Vector2(215, 65)), Rect2(0, 0, 768, 192))
	_icon(center, Icon.RUNE, 79, Color.WHITE)
	var baseline := -8 if show_stamina else 0
	_label(center + Vector2(91, baseline), tr("RUNES"), 21)
	_label(center + Vector2(162, baseline), "%d/%d" % [_lit, _stones], 24, SUN if _lit == _stones else IVORY)
	if show_stamina:
		var tone := LIVE if _stamina > 0.2 else ALERT
		_icon(center + Vector2(61, 13), Icon.LEAF, 20, tone)
		_meter(center + Vector2(82, 13), 96, 8, _stamina, tone)

func _meter(start: Vector2, width: float, height: float, amount: float, color: Color) -> void:
	if amount < 1:
		_stroke(start, start + Vector2(width, 0), height, Color("514450"))
	if amount > 0:
		_stroke(start, start + Vector2(width * amount, 0), height, color)

func _stroke(start: Vector2, end: Vector2, width: float, color: Color) -> void:
	draw_line(start, end, color, width, true)
	draw_circle(start, width * 0.5, color, true, -1, true)
	draw_circle(end, width * 0.5, color, true, -1, true)

func _icon(center: Vector2, icon: Icon, width: float, tint: Color) -> void:
	var dimensions := Vector2.ONE * width
	draw_texture_rect_region(ACTIONS, Rect2(center - dimensions * 0.5, dimensions), Rect2(icon * 128, 0, 128, 128), tint)

func _label(center: Vector2, content: String, font_size: int, color := IVORY) -> void:
	var baseline := (_font.get_ascent(font_size) - _font.get_descent(font_size)) * 0.5
	var width := _font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(_font, (center + Vector2(-0.5 * width, baseline)).round(), content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
