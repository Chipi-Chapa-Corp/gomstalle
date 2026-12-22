extends Control

const DawnTheme := preload("res://theme/dawn/dawn_theme.gd")
const Choice := preload("../front/choice.gd")
const Night := preload("../night.gd")
const LESSONS := preload("lessons.webp")
const SHOT := Vector2(1016, 504)
const LEFT := 224
const MIDDLE := 600
const RIGHT := 976

var _paused: bool
var _display: Font
var _body: Font
var _strong: Font

func _init(paused: bool) -> void:
	_paused = paused
	top_level = true
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = Vector2(1200, 768)

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_KEEP_SIZE)
	_display = get_theme_font("font", &"Heading")
	_body = get_theme_default_font()
	_strong = get_theme_font("font", &"Strong")

func _draw() -> void:
	draw_style_box(get_theme_stylebox("panel", &"Card"), Rect2(Vector2.ZERO, size))
	_text(MIDDLE, 52, tr("Game menu") if _paused else tr("Controls"), _display, 46, DawnTheme.GOLD)
	for index in 3:
		var bounds := Rect2(48 + index * 376, 92, 352, 175)
		draw_texture_rect_region(LESSONS, bounds, Rect2(Vector2(0, index * SHOT.y), SHOT))
	for column in 3:
		draw_style_box(get_theme_stylebox("panel", &"Track"), Rect2(48 + column * 376, 414, 352, 236))

	_text(LEFT, 300, tr("Freeze"), _display, 30, DawnTheme.GOLD)
	_text(LEFT, 340, tr("Hold Ctrl in the open: play a statue."))
	_text(LEFT, 378, tr("Lose your nerve and you sneeze."))
	_text(MIDDLE, 300, tr("Rescue a friend"), _display, 30, DawnTheme.GOLD)
	_binding(MIDDLE, 340, tr("Hold E"), tr("Untie the sack from behind"))
	_binding(MIDDLE, 378, tr("Hold E"), tr("Open the cage by his cave"))
	_text(RIGHT, 300, tr("Light the lamp"), _display, 30, DawnTheme.GOLD)
	_text(RIGHT, 340, tr("Bring %d glowing seeds to the lamp.") % Night.Harvest.NEED)
	_text(RIGHT, 378, tr("Then get %d gnomes home.") % Night.HOME_NEED)

	_role(LEFT, Choice.Icon.GNOME, tr("Gnome · Movement"))
	_binding(LEFT, 488, tr("W A S D"), tr("Move"), true)
	_binding(LEFT, 531, tr("Hold Shift"), tr("Sprint"), true)
	_binding(LEFT, 574, tr("Wheel / V"), tr("Zoom to first person"), true)
	_binding(LEFT, 617, tr("Hold RMB"), tr("Look while running"), true)
	_role(MIDDLE, Choice.Icon.KEYS, tr("Gnome · Actions"))
	_binding(MIDDLE, 488, tr("Hold Ctrl"), tr("Freeze / Crouch"), true)
	_binding(MIDDLE, 531, tr("Space / F"), tr("Jump / Dash"), true)
	_binding(MIDDLE, 574, tr("Q"), tr("Set a snare"), true)
	_binding(MIDDLE, 617, tr("Hold E"), tr("Feed the lamp / Untie"), true)
	_role(RIGHT, Choice.Icon.TROLL, tr("Troll · First person"))
	_binding(RIGHT, 488, tr("W A S D"), tr("Move"), true)
	_binding(RIGHT, 531, tr("Mouse"), tr("Look around"), true)
	_binding(RIGHT, 574, tr("LMB"), tr("Grab / Slap a stall"), true)
	_binding(RIGHT, 617, tr("F"), tr("Sniff out lingerers"), true)
	if not _paused:
		_binding(MIDDLE - 135, 706, tr("Esc"), tr("Game menu"))

func _role(center_x: int, icon: Choice.Icon, caption: String) -> void:
	var width := _display.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
	var origin := Vector2(center_x - width * 0.5 - 21, 429)
	var tint := DawnTheme.RED if icon == Choice.Icon.TROLL else DawnTheme.GOLD
	draw_texture_rect_region(Choice.ICONS, Rect2(origin, Vector2(30, 30)), Rect2(icon * 96, 0, 96, 96), tint)
	_text(center_x + 19, 444, caption, _display, 27, tint)

func _binding(center_x: int, top: int, key: String, action: String, column := false) -> void:
	var width := maxf(36, _strong.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 20)
	var length := _body.get_string_size(action, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var start := center_x - 58 - width if column else center_x - (length + width + 12) * 0.5
	draw_style_box(get_theme_stylebox("panel", &"Key"), Rect2(roundf(start), top - 16, width, 30))
	_text(start + width * 0.5, top, key, _strong, 16, DawnTheme.BARK)
	_text(start + width + 12 + length * 0.5, top, action)

func _text(center_x: float, center_y: int, caption: String, font: Font = _body, points := 21, tint := DawnTheme.CREAM) -> void:
	var baseline := center_y + (font.get_ascent(points) - font.get_descent(points)) * 0.5
	draw_string(font, Vector2(center_x - 190, baseline).round(), caption, HORIZONTAL_ALIGNMENT_CENTER, 380, points, tint)
