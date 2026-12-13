extends BaseButton

enum Kind { PRIMARY, SECONDARY, LINK, FACE }
enum Icon { GNOME, TROLL, PLAY, HOST, JOIN, KEYS, QUIT, BACK, NONE }

const CARVING := preload("carving.svg")
const ICONS := preload("icons.svg")
const Portrait := preload("../hud/portrait.gd")
const ELDER := preload("elder.svg")
const CREAM := Color("fff3d8")
const GOLD := Color("ffcd68")
const INK := Color("261829")

var kind: Kind
var icon: Icon
var caption: String
var hat: int
var selected := false:
	set(value):
		if selected and not value:
			release_focus()
		selected = value
		queue_redraw()

var _plate := StyleBoxFlat.new()
var _lift: Tween

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_plate.set_corner_radius_all(18)
	_plate.shadow_size = 6
	_plate.shadow_offset = Vector2(0, 3)
	_plate.shadow_color = Color("100c1877")
	pivot_offset = size * 0.5
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var lifted := 1.09 if kind == Kind.FACE else 1.035
	mouse_entered.connect(_animate.bind(lifted))
	mouse_exited.connect(_animate.bind(1.0))
	button_down.connect(_animate.bind(0.96))
	button_up.connect(func(): _animate(lifted if is_hovered() else 1.0))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func _animate(amount: float) -> void:
	if _lift:
		_lift.kill()
	_lift = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_lift.tween_property(self, "scale", Vector2.ONE * amount, 0.1)

func _draw() -> void:
	var active := is_hovered() or has_focus()
	var tint := GOLD if active or selected else CREAM
	var center := size * 0.5
	var bounds := Rect2(Vector2.ZERO, size)
	if kind == Kind.PRIMARY:
		draw_texture_rect(CARVING, bounds, false, Color(1.13, 1.12, 1.1) if active else Color.WHITE)
		center.y -= 4
		tint = Color("4a241c")
	elif kind != Kind.LINK:
		_plate.bg_color = Color("624027") if selected else Color("423042f5") if active else Color("211a29de")
		_plate.set_border_width_all(3 if selected else 2)
		_plate.border_color = tint if selected or active else Color("f6ddbc88")
		draw_style_box(_plate, bounds)
	if kind == Kind.FACE:
		match icon:
			Icon.TROLL:
				draw_texture_rect(ELDER, bounds.grow(3), false)
			Icon.HOST:
				draw_texture_rect_region(ICONS, bounds.grow(-6), Rect2(icon * 96, 0, 96, 96), GOLD)
			_:
				_face(center)
		return
	var font := get_theme_default_font()
	var letter_size := 27 if kind == Kind.PRIMARY else 20 if kind == Kind.LINK else 22
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size).x
	var start := center.x - width * 0.5
	if icon != Icon.NONE:
		start += 18
		draw_texture_rect_region(ICONS, Rect2(start - 38, center.y - 14, 28, 28), Rect2(icon * 96, 0, 96, 96), tint)
	var baseline := center.y + (font.get_ascent(letter_size) - font.get_descent(letter_size)) * 0.5
	draw_string(font, Vector2(start, baseline), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, letter_size, tint)

func _face(center: Vector2) -> void:
	Portrait.draw(self, center, size.x * 1.03, hat)
	if selected:
		var mark := size - Vector2(6, 6)
		draw_circle(mark, 13, INK, true, -1, true)
		draw_circle(mark, 11, GOLD, true, -1, true)
		draw_polyline(PackedVector2Array([mark + Vector2(-5, 0), mark + Vector2(-1, 4), mark + Vector2(6, -4)]), INK, 3, true)
