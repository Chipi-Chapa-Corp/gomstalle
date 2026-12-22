extends RefCounted

const INK := Color("0a1526")
const NIGHT := Color("13253c")
const DUSK := Color("294562")
const EDGE := Color("54728f")
const GOLD := Color("ffc773")
const EMBER := Color("ff9f45")
const CREAM := Color("fff2d9")
const MUTED := Color("a8bdd2")
const BLOOD := Color("b43a35")
const RED := Color("ff6f5c")
const ROSE := Color("ffb3a3")
const LEAF := Color("a5dd8f")
const MOON := Color("a6d4ff")
const BARK := Color("2c1609")

static var shared: Theme = _create()

static func _create() -> Theme:
	var strong := _face(preload("fonts/Nunito.ttf"), {"wght": 850}, {"lnum": 1, "tnum": 1})
	var body := _face(preload("fonts/Nunito.ttf"), {"wght": 650}, {"lnum": 1})
	var display := _face(preload("fonts/Fraunces.ttf"), {"wght": 800, "SOFT": 100, "WONK": 1, "opsz": 72}, {"lnum": 1})
	display.fallbacks = [strong]
	var theme := Theme.new()
	theme.default_font = body
	theme.default_font_size = 21
	_labels(theme, display, strong)
	_panels(theme)
	_buttons(theme, display)
	_fields(theme, strong)
	_sliders(theme)
	return theme

static func _face(file: FontFile, axes: Dictionary, features: Dictionary) -> FontVariation:
	var face := FontVariation.new()
	face.base_font = file
	var tags := {}
	for axis: String in axes:
		tags[TextServerManager.get_primary_interface().name_to_tag(axis)] = axes[axis]
	face.variation_opentype = tags
	face.opentype_features = features
	return face

static func _labels(theme: Theme, display: Font, strong: Font) -> void:
	theme.set_color("font_color", "Label", CREAM)
	theme.set_color("font_shadow_color", "Label", Color(INK, 0.55))
	theme.set_constant("shadow_offset_y", "Label", 2)
	for variant: Array in [["Hero", display, 50, GOLD], ["HeroHunter", display, 50, RED], ["Heading", display, 36, CREAM], ["Name", display, 23, GOLD], ["Accent", strong, 21, GOLD], ["Strong", strong, 21, CREAM]]:
		theme.set_type_variation(variant[0], "Label")
		theme.set_font("font", variant[0], variant[1])
		theme.set_font_size("font_size", variant[0], variant[2])
		theme.set_color("font_color", variant[0], variant[3])

static func _slab(fill: Color, radius: int, rim := Color.TRANSPARENT, width := 0, glow := Color.TRANSPARENT, spread := 0) -> StyleBoxFlat:
	var slab := StyleBoxFlat.new()
	slab.bg_color = fill
	slab.draw_center = fill.a > 0.0
	slab.set_corner_radius_all(radius)
	slab.corner_detail = 12
	slab.border_color = rim
	slab.set_border_width_all(width)
	slab.shadow_color = glow
	slab.shadow_size = spread
	return slab

static func _ring(radius: int) -> StyleBoxFlat:
	var ring := _slab(Color.TRANSPARENT, radius, CREAM, 3)
	ring.set_expand_margin_all(4)
	return ring

static func _buttons(theme: Theme, display: Font) -> void:
	var shade := Color(INK, 0.35)
	var normal := _slab(Color(DUSK, 0.92), 20, Color(EDGE, 0.5), 1, shade, 6)
	var hover := _slab(DUSK.lightened(0.12), 20, Color(GOLD, 0.9), 2, shade, 8)
	var pressed := _slab(NIGHT, 20, GOLD, 2)
	var disabled := _slab(Color(NIGHT, 0.5), 20)
	_states(theme, "Button", [normal, hover, pressed, disabled, _ring(24)])
	_lettering(theme, "Button", display, 23, CREAM, GOLD)

	var gold := _slab(GOLD, 26, Color.TRANSPARENT, 0, Color(EMBER, 0.28), 14)
	gold.border_color = EMBER
	gold.border_width_bottom = 6
	var bright: StyleBoxFlat = gold.duplicate()
	bright.bg_color = Color("ffdc9a")
	bright.shadow_size = 22
	var sunk: StyleBoxFlat = gold.duplicate()
	sunk.bg_color = EMBER
	sunk.border_width_bottom = 0
	theme.set_type_variation("Primary", "Button")
	_states(theme, "Primary", [gold, bright, sunk, disabled, _ring(30)])
	_lettering(theme, "Primary", display, 30, BARK, BARK)

	var bare := StyleBoxEmpty.new()
	theme.set_type_variation("Link", "Button")
	_states(theme, "Link", [bare, _slab(Color(DUSK, 0.7), 20), pressed, bare, _ring(24)])
	_lettering(theme, "Link", display, 21, MUTED, CREAM)

	var chosen := _slab(DUSK.lightened(0.08), 22, GOLD, 3, Color(GOLD, 0.35), 10)
	theme.set_type_variation("Tile", "Button")
	theme.set_type_variation("TileChosen", "Button")
	_states(theme, "TileChosen", [chosen, chosen, chosen, chosen, _ring(26)])

	for variant: Array in [["Segment", MUTED, CREAM], ["SegmentHunter", MUTED, ROSE], ["SegmentOn", BARK, BARK], ["SegmentHunterOn", CREAM, CREAM]]:
		theme.set_type_variation(variant[0], "Button")
		_states(theme, variant[0], [bare, bare, bare, bare, _ring(24)])
		_lettering(theme, variant[0], display, 25, variant[1], variant[2])

	theme.set_type_variation("Chip", "Button")
	_lettering(theme, "Chip", display, 18, MUTED, CREAM)
	for variant: Array in [["ChipChosen", "ThumbTroll", CREAM], ["OptionChosen", "ThumbGnome", BARK]]:
		var fill := theme.get_stylebox("panel", variant[1])
		theme.set_type_variation(variant[0], "Button")
		_states(theme, variant[0], [fill, fill, fill, fill, _ring(24)])
		_lettering(theme, variant[0], display, 18, variant[2], variant[2])

static func _panels(theme: Theme) -> void:
	var shade := Color(INK, 0.4)
	for variant: Array in [
		["Card", _slab(Color(INK, 0.86), 32, Color(EDGE, 0.25), 1, shade, 18)],
		["Plate", _slab(Color(INK, 0.72), 28)],
		["PlateHunter", _slab(Color("2a0f16", 0.76), 28)],
		["Key", _slab(CREAM, 9)],
		["Track", _slab(Color(INK, 0.8), 26, Color(EDGE, 0.25), 1)],
		["ThumbGnome", _slab(GOLD, 22)],
		["ThumbTroll", _slab(BLOOD, 22)],
	]:
		theme.set_type_variation(variant[0], "Panel")
		theme.set_stylebox("panel", variant[0], variant[1])

static func _fields(theme: Theme, strong: Font) -> void:
	var normal := _slab(Color(INK, 0.85), 22, Color(EDGE, 0.5), 1)
	normal.content_margin_left = 24
	normal.content_margin_right = 24
	theme.set_stylebox("normal", "LineEdit", normal)
	theme.set_stylebox("focus", "LineEdit", _slab(Color.TRANSPARENT, 22, GOLD, 3))
	theme.set_font("font", "LineEdit", strong)
	theme.set_font_size("font_size", "LineEdit", 23)
	theme.set_color("font_color", "LineEdit", CREAM)
	theme.set_color("font_placeholder_color", "LineEdit", Color(MUTED, 0.75))
	theme.set_color("caret_color", "LineEdit", GOLD)
	theme.set_color("selection_color", "LineEdit", Color(GOLD, 0.35))

static func _sliders(theme: Theme) -> void:
	var groove := _slab(Color(INK, 0.9), 8, Color(EDGE, 0.4), 1)
	groove.content_margin_top = 8
	groove.content_margin_bottom = 8
	theme.set_stylebox("slider", "HSlider", groove)
	theme.set_stylebox("grabber_area", "HSlider", _slab(EMBER, 8))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _slab(GOLD, 8))
	for state: Array in [["grabber", CREAM], ["grabber_highlight", GOLD], ["grabber_disabled", MUTED]]:
		var bead := GradientTexture2D.new()
		bead.width = 30
		bead.height = 30
		bead.fill = GradientTexture2D.FILL_RADIAL
		bead.fill_from = Vector2(0.5, 0.5)
		bead.fill_to = Vector2(1.0, 0.5)
		bead.gradient = Gradient.new()
		bead.gradient.offsets = PackedFloat32Array([0.0, 0.86, 0.97])
		bead.gradient.colors = PackedColorArray([state[1], state[1], Color(state[1], 0.0)])
		theme.set_icon(state[0], "HSlider", bead)

static func _states(theme: Theme, type: StringName, boxes: Array) -> void:
	for index in 5:
		theme.set_stylebox(["normal", "hover", "pressed", "disabled", "focus"][index], type, boxes[index])
	theme.set_stylebox("hover_pressed", type, boxes[2])

static func _lettering(theme: Theme, type: StringName, font: Font, points: int, rest: Color, lit: Color) -> void:
	theme.set_font("font", type, font)
	theme.set_font_size("font_size", type, points)
	for state: String in ["font_color", "font_pressed_color", "font_disabled_color"]:
		theme.set_color(state, type, rest)
	for state: String in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(state, type, lit)
