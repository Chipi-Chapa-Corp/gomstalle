extends Control

const DawnTheme := preload("res://theme/dawn/dawn_theme.gd")
const Portrait := preload("portrait.gd")
const Keys := preload("keys.gd")
const Night := preload("../night.gd")
const ACTIONS := preload("actions.svg")
const TICKS := [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]

enum Icon { HIDE, SPRINT, DASH, GRAB, SNIFF, LEAF, WRIGGLE, SEED, DAWN, ROAR, LEAP, DOOR, CAGE, MOON, FREEZE }
enum Fate { FREE, CAUGHT, HOME }

const REDRAWS := 30.0
const POWERS: Array[Icon] = [Icon.SNIFF, Icon.ROAR, Icon.LEAP]

var reach_point := Vector2.INF
var _hunter: bool
var kind := 0
var _can_grab: bool
var _grab_progress := 1.0
var _hats: Array[int]
var beacons := preload("beacons.gd").new()
var _fates: Array[Fate]
var _delivered: int
var _load: int
var _caged := false
var _gain := 0.0
var _finale: bool
var _open: bool
var _seconds: int
var _stamina: float
var _cooldown: float
var _concealed: bool
var _message: String
var _progress: float
var _nervous: bool
var _time: float
var _display: Font
var _strong: Font
var _halo := StyleBoxFlat.new()
var _reticle := Control.new()
var _drawn := -1

func _ready() -> void:
	add_to_group(&"keys")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = DawnTheme.shared
	_display = get_theme_font("font", &"Heading")
	_strong = get_theme_font("font", &"Strong")
	_halo.set_corner_radius_all(40)
	_halo.draw_center = false
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reticle.draw.connect(_draw_aim)
	add_child(beacons)
	add_child(_reticle)

func setup(hunter: bool, hats: Array[int]) -> void:
	_hunter = hunter
	reach_point = Vector2.INF
	aim(false, 1.0)
	_hats = hats
	_fates = []
	_fates.resize(hats.size())
	_delivered = 0
	_gain = 0.0

func aim(can_grab: bool, grab_progress: float) -> void:
	_can_grab = can_grab
	_grab_progress = grab_progress

func tally(night: Night, slot: int, order: Array[int]) -> void:
	if night.harvest.delivered > _delivered:
		_gain = 1.0
	_delivered = night.harvest.delivered
	_finale = night.harvest.full()
	_open = night.gates.has(1.0)
	_seconds = ceili(night.seconds)
	_load = night.actors[slot].load
	_caged = night.actors[slot].caged
	for index in order.size():
		var actor := night.actors[order[index]]
		_fates[index] = Fate.HOME if actor.home else Fate.CAUGHT if actor.captive or actor.caged else Fate.FREE

func refresh(delta: float, stamina: float, cooldown: float, concealed: bool, danger: float, message: String, progress: float, nervous: bool) -> void:
	_gain = move_toward(_gain, 0.0, delta * 1.6)
	_stamina = stamina
	_cooldown = cooldown
	_concealed = concealed
	_message = message
	_progress = progress
	_nervous = nervous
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
		_draw_face(index, Vector2(60 + 74 * index, 58))
	_draw_goal(Vector2(size.x * 0.5, 50))
	var action := size - Vector2(74, 83)
	var ability := Icon.DASH
	if _hunter:
		_draw_action(action - Vector2(105, 0), Icon.GRAB, Keys.label(&"attack"), _grab_progress, _can_grab and _aiming())
		ability = POWERS[kind]
	elif _fates[0] == Fate.CAUGHT:
		ability = Icon.WRIGGLE
	elif _fates[0] != Fate.HOME:
		_draw_load(action - Vector2(292, 0))
		_draw_action(action - Vector2(210, 0), Icon.FREEZE, Keys.label(&"crouch"), 1.0, _concealed)
		_draw_action(action - Vector2(105, 0), Icon.SPRINT, Keys.label(&"run"), _stamina)
	if _hunter or _fates[0] != Fate.HOME and not _caged:
		_draw_action(action, ability, Keys.label(&"skill_1"), 1.0 - _cooldown)
	if not _message.is_empty():
		var width := _strong.get_string_size(_message, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 64
		var center := Vector2(size.x * 0.5, size.y - (177 if width > size.x - 700 else 75))
		_plate(Rect2(center - Vector2(width * 0.5, 28), Vector2(width, 56)))
		_label(center - Vector2(0, 4 if _progress > 0 else 0), _message, _strong, 26)
		if _progress > 0.0:
			_meter(center + Vector2(27 - width * 0.5, 16), width - 54, 6, _progress, DawnTheme.GOLD if _progress > 0.35 or not _nervous else DawnTheme.RED)

func _plate(bounds: Rect2) -> void:
	draw_style_box(get_theme_stylebox("panel", &"PlateHunter" if _hunter else &"Plate"), bounds)

func _draw_face(index: int, center: Vector2) -> void:
	var player := index == 0 and not _hunter
	var diameter := 74 if player else 64
	if player:
		draw_style_box(_halo, Rect2(center - Vector2.ONE * diameter * 0.5, Vector2.ONE * diameter).grow(-2))
	draw_circle(center, diameter * 0.5, Color(DawnTheme.INK, 0.72), true, -1, true)
	draw_circle(center, diameter * 0.5 - 1.5, DawnTheme.GOLD if player else Color(DawnTheme.EDGE, 0.6), false, 3 if player else 2, true)
	var caught := _fates[index] == Fate.CAUGHT
	Portrait.draw(self, center, diameter - 10, _hats[index], _time + index * 2.67, caught)
	var mark := center + Vector2(25, 24)
	draw_circle(mark, 11, DawnTheme.INK, true, -1, true)
	draw_circle(mark, 7, DawnTheme.RED if caught else DawnTheme.GOLD if _fates[index] == Fate.HOME else DawnTheme.LEAF, true, -1, true)
	if _fates[index] == Fate.HOME:
		_icon(mark, Icon.DOOR, 13, DawnTheme.INK)
	if caught:
		for slope in [-1, 1]:
			var cross := Vector2(4, 4 * slope)
			draw_line(mark - cross, mark + cross, DawnTheme.INK, 3, true)

func _draw_goal(center: Vector2) -> void:
	var clock := "%d:%02d" % [floori(_seconds / 60.0), _seconds % 60]
	var urgent := _seconds <= (10 if _finale else 30)
	_plate(Rect2(center - Vector2(236, 31), Vector2(472, 62)))
	if _finale:
		var home := _fates.count(Fate.HOME)
		_icon(center - Vector2(200, 0), Icon.DAWN, 46, Color.WHITE)
		_label(center - Vector2(134, 0), clock, _strong, 34, DawnTheme.RED if urgent else DawnTheme.GOLD)
		_label(center + Vector2(10, 0), tr("Stop them") if _hunter else tr("Get home") if _open else tr("Open a door"), _display, 30)
		for index in Night.HOME_NEED:
			_icon(center + Vector2(122 + 36 * index, 0), Icon.DOOR, 34, DawnTheme.LEAF if index < home else Color(DawnTheme.MUTED, 0.35))
		return
	var need := Night.Harvest.NEED
	_icon(center - Vector2(204, 0), Icon.SEED, 38 + 12 * _gain, Color.WHITE)
	var start := center.x - 172
	var pitch := 246.0 / need
	for index in need:
		var lit := index < _delivered
		var fresh := _gain if index == _delivered - 1 else 0.0
		var spot := Vector2(start + (index + 0.5) * pitch, center.y)
		draw_circle(spot, 6.5 + 5.0 * fresh, DawnTheme.GOLD.lerp(Color.WHITE, fresh) if lit else Color(DawnTheme.DUSK, 0.9), true, -1, true)
	_icon(center + Vector2(112, 0), Icon.MOON, 26, DawnTheme.RED if urgent else DawnTheme.MOON)
	_label(center + Vector2(172, 0), clock, _strong, 30, DawnTheme.RED if urgent else DawnTheme.CREAM)

func _draw_load(center: Vector2) -> void:
	for index in Night.Harvest.CARRY:
		_icon(center + Vector2(0, 34 - 34 * index), Icon.SEED, 30, Color.WHITE if index < _load else Color(DawnTheme.INK, 0.55))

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
	draw_circle(center, 44, Color(DawnTheme.INK, 0.72), true, -1, true)
	var accent := (DawnTheme.GOLD if icon == Icon.GRAB else DawnTheme.LEAF) if active else DawnTheme.MOON
	draw_circle(center, 41, Color(accent, 1.0 if active else 0.0) if amount == 1.0 else Color(DawnTheme.EDGE, 0.35), false, 4, true)
	if amount > 0.0 and amount < 1.0:
		draw_arc(center, 41, -PI * 0.5, TAU * amount - PI * 0.5, 60, accent, 4, true)
	var shade := accent if active else DawnTheme.CREAM
	var ready := amount > 0 if icon == Icon.SPRINT else amount == 1.0
	_icon(center - Vector2(0, 4), icon, 44, Color(shade, 1.0 if ready else 0.5))
	var key_width := maxf(28, _strong.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 18)
	draw_style_box(get_theme_stylebox("panel", &"Key"), Rect2(center.x - key_width * 0.5, center.y + 28, key_width, 24))
	_label(center + Vector2(0, 40), key, _strong, 16, DawnTheme.BARK, false)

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

func _label(center: Vector2, content: String, font: Font, font_size: int, color := DawnTheme.CREAM, shaded := true) -> void:
	var baseline := (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	var width := font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var origin := (center + Vector2(-0.5 * width, baseline)).round()
	if shaded:
		draw_string(font, origin + Vector2(0, 2), content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(DawnTheme.INK, 0.5))
	draw_string(font, origin, content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
