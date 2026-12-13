extends Control

const Choice := preload("../front/choice.gd")
const NIGHT := preload("night.webp")
const FRAME := preload("binding.svg")
const GOLD := Color("fbce84")
const PAPER := Color("fff3dc")
const LEFT := 224
const MIDDLE := 600
const RIGHT := 976

var _paused: bool
var _display := FontVariation.new()
var _body := FontVariation.new()
var _key := StyleBoxFlat.new()

func _init(paused: bool) -> void:
	_paused = paused
	top_level = true
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = Vector2(1200, 768)

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_KEEP_SIZE)
	_display.base_font = preload("res://theme/castle/CormorantGaramond.ttf")
	_display.variation_opentype = {"weight": 700.0}
	_body.base_font = ThemeDB.fallback_font
	_body.variation_embolden = 0.35
	_key.set_corner_radius_all(7)
	_key.set_border_width_all(1)
	_key.border_width_bottom = 3
	_key.border_color = Color("ac8e61")
	_key.bg_color = Color("342e2a")

func _draw() -> void:
	draw_texture_rect(FRAME, Rect2(Vector2.ZERO, size), false)
	_text(MIDDLE, 52, tr("Game menu") if _paused else tr("Controls"), _display, 50)
	for index in 3:
		var bounds := Rect2(48 + index * 376, 94, 352, 176)
		draw_texture_rect_region(NIGHT, bounds, Rect2(4, index * 512 + 4, 1016, 504))
		draw_rect(bounds.grow(2), Color("caab75"), false, 1)
		draw_rect(bounds.grow(-4), Color("f6ce8c80"), false, 1)

	_text(LEFT, 300, tr("Find cover"), _display, 34, GOLD)
	_text(LEFT, 340, tr("Crouch by roots or under a cap."))
	_text(LEFT, 378, tr("Logs hide your scent for 10s."))
	_text(MIDDLE, 300, tr("Rescue a friend"), _display, 34, GOLD)
	_binding(MIDDLE, 340, tr("Hold E"), tr("Untie the sack from behind"))
	_binding(MIDDLE, 378, tr("F"), tr("Wriggle inside to slow the troll"))
	_text(RIGHT, 300, tr("Dawn in 100 seconds"), _display, 34, GOLD)
	_text(RIGHT, 340, tr("At dawn, the troll turns to stone."))
	_text(RIGHT, 378, tr("One free gnome saves all five."))

	_role(LEFT, Choice.Icon.GNOME, tr("Gnome · Movement"))
	_binding(LEFT, 488, tr("W A S D"), tr("Move"), true)
	_binding(LEFT, 531, tr("Hold Shift"), tr("Sprint"), true)
	_binding(LEFT, 574, tr("Wheel / V"), tr("Zoom to first person"), true)
	_binding(LEFT, 617, tr("Hold RMB"), tr("Look around on the run"), true)
	_role(MIDDLE, Choice.Icon.KEYS, tr("Gnome · Actions"))
	_binding(MIDDLE, 488, tr("Hold Ctrl"), tr("Crouch"), true)
	_binding(MIDDLE, 531, tr("Space / F"), tr("Jump / Dash"), true)
	_binding(MIDDLE, 574, tr("Q"), tr("Set a snare"), true)
	_binding(MIDDLE, 617, tr("Hold E"), tr("Wake the stone  −6s"), true)
	_role(RIGHT, Choice.Icon.TROLL, tr("Troll · First person"))
	_binding(RIGHT, 488, tr("W A S D"), tr("Move"), true)
	_binding(RIGHT, 531, tr("Mouse"), tr("Look around"), true)
	_binding(RIGHT, 574, tr("LMB"), tr("Reach straight ahead"), true)
	_binding(RIGHT, 617, tr("F"), tr("Stand still to sniff"), true)
	if not _paused:
		_binding(MIDDLE - 135, 704, tr("Esc"), tr("Game menu"))

func _role(center_x: int, icon: Choice.Icon, caption: String) -> void:
	var width := _display.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	var origin := Vector2(center_x - width * 0.5 - 21, 429)
	draw_texture_rect_region(Choice.ICONS, Rect2(origin, Vector2(30, 30)), Rect2(icon * 96, 0, 96, 96), GOLD)
	_text(center_x + 19, 442, caption, _display, 32, GOLD)

func _binding(center_x: int, top: int, key: String, action: String, column := false) -> void:
	var width := maxf(36, get_theme_default_font().get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 20)
	var length := _body.get_string_size(action, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	var start := center_x - 45 - width if column else center_x - (length + width + 12) * 0.5
	draw_style_box(_key, Rect2(roundf(start), top - 16, width, 34))
	_text(start + width * 0.5, top, key, get_theme_default_font(), 17, GOLD)
	_text(start + width + 12 + length * 0.5, top, action)

func _text(center_x: float, center_y: int, caption: String, font: Font = _body, points := 19, tint := PAPER) -> void:
	var baseline := center_y + (font.get_ascent(points) - font.get_descent(points)) * 0.5
	draw_string(font, Vector2(center_x - 190, baseline).round(), caption, HORIZONTAL_ALIGNMENT_CENTER, 380, points, tint)
