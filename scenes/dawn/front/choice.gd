extends Button

enum Kind { PRIMARY, SECONDARY, LINK, FACE, SEGMENT, CHIP }
enum Icon { GNOME, TROLL, PLAY, HOST, JOIN, KEYS, QUIT, BACK, NONE }

const DawnTheme := preload("res://theme/dawn/dawn_theme.gd")
const ICONS := preload("icons.svg")
const Portrait := preload("../hud/portrait.gd")
const ELDER := preload("elder.svg")
const INKS := ["font_color", "font_pressed_color", "font_hover_color", "font_disabled_color", "font_hover_pressed_color"]

var kind: Kind
var glyph: Icon
var caption: String
var hat: int
var selected := false:
	set(value):
		if selected and not value:
			release_focus()
		selected = value
		_dress()

var _lift: Tween

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pivot_offset = size * 0.5
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var lifted := 1.09 if kind == Kind.FACE else 1.0 if kind == Kind.SEGMENT else 1.03
	mouse_entered.connect(_animate.bind(lifted))
	mouse_exited.connect(_animate.bind(1.0))
	button_down.connect(_animate.bind(0.97))
	button_up.connect(func(): _animate(lifted if is_hovered() else 1.0))
	_dress()

func _dress() -> void:
	match kind:
		Kind.PRIMARY:
			theme_type_variation = &"Primary"
		Kind.LINK:
			theme_type_variation = &"Link"
		Kind.FACE:
			theme_type_variation = &"TileChosen" if selected else &"Tile"
		Kind.SEGMENT:
			theme_type_variation = StringName(("SegmentHunter" if glyph == Icon.TROLL else "Segment") + ("On" if selected else ""))
		Kind.CHIP:
			theme_type_variation = &"ChipChosen" if selected else &"Chip"
	queue_redraw()

func _animate(amount: float) -> void:
	if _lift:
		_lift.kill()
	_lift = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_lift.tween_property(self, "scale", Vector2.ONE * amount, 0.1)

func _draw() -> void:
	var center := size * 0.5
	if kind == Kind.FACE:
		match glyph:
			Icon.TROLL:
				draw_texture_rect(ELDER, Rect2(Vector2.ZERO, size).grow(-2), false)
			Icon.HOST:
				draw_texture_rect_region(ICONS, Rect2(Vector2.ZERO, size).grow(-9), Rect2(glyph * 96, 0, 96, 96), DawnTheme.GOLD)
			_:
				_face(center)
		return
	var mode := get_draw_mode()
	var tint := get_theme_color("font_focus_color" if mode == DRAW_NORMAL and has_focus() else INKS[mode])
	if mode == DRAW_PRESSED or mode == DRAW_HOVER_PRESSED:
		center.y += 4.0 if kind == Kind.PRIMARY else 2.0 if kind != Kind.SEGMENT else 0.0
	var font := get_theme_font("font")
	var points := get_theme_font_size("font_size")
	var mark := points + 1.0
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var start := center.x - (width + (mark + 10.0 if glyph != Icon.NONE else 0.0)) * 0.5
	var emboss := Color("fff0b8", 0.8) if tint == DawnTheme.WOOD_INK else Color(DawnTheme.INK, 0.85)
	if glyph != Icon.NONE:
		var source := Rect2(glyph * 96, 0, 96, 96)
		draw_texture_rect_region(ICONS, Rect2(start, center.y - mark * 0.5 + 2, mark, mark), source, emboss)
		draw_texture_rect_region(ICONS, Rect2(start, center.y - mark * 0.5, mark, mark), source, tint)
		start += mark + 10.0
	var origin := Vector2(start, center.y + (font.get_ascent(points) - font.get_descent(points)) * 0.5).round()
	draw_string(font, origin + Vector2(0, 2), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, points, emboss)
	draw_string(font, origin, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, points, tint)

func _face(center: Vector2) -> void:
	Portrait.draw(self, center, size.x * 1.03, hat)
	if selected:
		var mark := size - Vector2(5, 5)
		draw_circle(mark, 13, DawnTheme.INK, true, -1, true)
		draw_circle(mark, 11, DawnTheme.GOLD, true, -1, true)
		draw_polyline(PackedVector2Array([mark + Vector2(-5, 0), mark + Vector2(-1, 4), mark + Vector2(6, -4)]), DawnTheme.INK, 3, true)
