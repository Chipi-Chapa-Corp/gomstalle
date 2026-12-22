extends RefCounted
class_name StorybookTheme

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

static func display_font() -> Font:
	return shared.get_font("font", "Heading")

static func strong_font() -> Font:
	return shared.get_font("font", "Strong")

static func body_font() -> Font:
	return shared.default_font

static func _create() -> Theme:
	var strong := _face(preload("res://theme/storybook/fonts/Nunito.ttf"), {"wght": 850}, {"lnum": 1, "tnum": 1})
	var body := _face(preload("res://theme/storybook/fonts/Nunito.ttf"), {"wght": 650}, {"lnum": 1})
	var display := _face(preload("res://theme/storybook/fonts/Fraunces.ttf"), {"wght": 800, "SOFT": 100, "WONK": 1, "opsz": 72}, {"lnum": 1})
	display.fallbacks = [strong]
	var theme := Theme.new()
	theme.default_font = body
	theme.default_font_size = 18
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
	for variant: Array in [
		["Hero", display, 46, GOLD],
		["HeroHunter", display, 46, RED],
		["Heading", display, 32, CREAM],
		["SectionLabel", display, 24, GOLD],
		["Name", display, 22, GOLD],
		["Accent", strong, 19, GOLD],
		["Strong", strong, 19, CREAM],
		["MutedLabel", strong, 16, MUTED],
	]:
		theme.set_type_variation(variant[0], "Label")
		theme.set_font("font", variant[0], variant[1])
		theme.set_font_size("font_size", variant[0], variant[2])
		theme.set_color("font_color", variant[0], variant[3])

static func _slab(fill: Color, radius: int, rim := Color.TRANSPARENT, width := 0, glow := Color.TRANSPARENT, spread := 0, pad_x := 0.0, pad_y := 0.0) -> StyleBoxFlat:
	var slab := StyleBoxFlat.new()
	slab.bg_color = fill
	slab.draw_center = fill.a > 0.0
	slab.set_corner_radius_all(radius)
	slab.corner_detail = 12
	slab.border_color = rim
	slab.set_border_width_all(width)
	slab.shadow_color = glow
	slab.shadow_size = spread
	if pad_x > 0.0:
		slab.content_margin_left = pad_x
		slab.content_margin_right = pad_x
	if pad_y > 0.0:
		slab.content_margin_top = pad_y
		slab.content_margin_bottom = pad_y
	return slab

static func _ring(radius: int) -> StyleBoxFlat:
	var ring := _slab(Color.TRANSPARENT, radius, CREAM, 3)
	ring.set_expand_margin_all(4)
	return ring

static func _buttons(theme: Theme, display: Font) -> void:
	var shade := Color(INK, 0.35)
	var normal := _slab(Color(DUSK, 0.92), 18, Color(EDGE, 0.55), 1, shade, 6, 20.0, 8.0)
	var hover := _slab(DUSK.lightened(0.12), 18, Color(GOLD, 0.9), 2, shade, 8, 20.0, 8.0)
	var pressed := _slab(NIGHT, 18, GOLD, 2, Color.TRANSPARENT, 0, 20.0, 8.0)
	var disabled := _slab(Color(NIGHT, 0.5), 18, Color.TRANSPARENT, 0, Color.TRANSPARENT, 0, 20.0, 8.0)
	_states(theme, "Button", [normal, hover, pressed, disabled, _ring(22)])
	_lettering(theme, "Button", display, 20, CREAM, GOLD)

	var gold := _slab(GOLD, 22, Color.TRANSPARENT, 0, Color(EMBER, 0.28), 14, 22.0, 10.0)
	gold.border_color = EMBER
	gold.border_width_bottom = 5
	var bright: StyleBoxFlat = gold.duplicate()
	bright.bg_color = Color("ffdc9a")
	bright.shadow_size = 20
	var sunk: StyleBoxFlat = gold.duplicate()
	sunk.bg_color = EMBER
	sunk.border_width_bottom = 0
	for primary_name in ["Primary", "PrimaryButton"]:
		theme.set_type_variation(primary_name, "Button")
		_states(theme, primary_name, [gold, bright, sunk, disabled, _ring(26)])
		_lettering(theme, primary_name, display, 24, BARK, BARK)

	var danger_normal := _slab(Color(BLOOD, 0.88), 18, Color(RED, 0.65), 1, shade, 6, 20.0, 8.0)
	var danger_hover := _slab(BLOOD.lightened(0.12), 18, ROSE, 2, shade, 8, 20.0, 8.0)
	theme.set_type_variation("DangerButton", "Button")
	_states(theme, "DangerButton", [danger_normal, danger_hover, pressed, disabled, _ring(22)])
	_lettering(theme, "DangerButton", display, 19, CREAM, CREAM)

	var bare := StyleBoxEmpty.new()
	bare.content_margin_left = 14.0
	bare.content_margin_right = 14.0
	for link_name in ["Link", "GhostButton"]:
		theme.set_type_variation(link_name, "Button")
		_states(theme, link_name, [bare, _slab(Color(DUSK, 0.7), 16, Color.TRANSPARENT, 0, Color.TRANSPARENT, 0, 14.0, 6.0), pressed, bare, _ring(20)])
		_lettering(theme, link_name, display, 18, MUTED, CREAM)

	var chosen := _slab(GOLD, 16)
	theme.set_type_variation("OptionChosen", "Button")
	_states(theme, "OptionChosen", [chosen, chosen, chosen, chosen, _ring(20)])
	_lettering(theme, "OptionChosen", display, 16, BARK, BARK)

static func _panels(theme: Theme) -> void:
	var shade := Color(INK, 0.4)
	var card := _slab(Color(INK, 0.86), 24, Color(EDGE, 0.35), 1, shade, 16)
	card.content_margin_left = 20
	card.content_margin_right = 20
	card.content_margin_top = 18
	card.content_margin_bottom = 18
	for variant: Array in [
		["Card", card],
		["ChroniclePanel", card],
		["Plate", _slab(Color(INK, 0.74), 22)],
		["PlateHunter", _slab(Color("2a0f16", 0.78), 22)],
		["Key", _slab(CREAM, 8)],
		["Track", _slab(Color(INK, 0.8), 20, Color(EDGE, 0.25), 1)],
		["ThumbGnome", _slab(GOLD, 18)],
		["ThumbKnight", _slab(BLOOD, 18)],
	]:
		theme.set_type_variation(variant[0], "Panel")
		theme.set_stylebox("panel", variant[0], variant[1])
		theme.set_type_variation(variant[0], "PanelContainer")
		theme.set_stylebox("panel", variant[0], variant[1])

static func _fields(theme: Theme, strong: Font) -> void:
	var normal := _slab(Color(INK, 0.85), 18, Color(EDGE, 0.5), 1)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	theme.set_stylebox("normal", "LineEdit", normal)
	theme.set_stylebox("focus", "LineEdit", _slab(Color.TRANSPARENT, 18, GOLD, 2))
	theme.set_font("font", "LineEdit", strong)
	theme.set_font_size("font_size", "LineEdit", 19)
	theme.set_color("font_color", "LineEdit", CREAM)
	theme.set_color("font_placeholder_color", "LineEdit", Color(MUTED, 0.75))
	theme.set_color("caret_color", "LineEdit", GOLD)
	theme.set_color("selection_color", "LineEdit", Color(GOLD, 0.35))

static func _sliders(theme: Theme) -> void:
	var groove := _slab(Color(INK, 0.9), 8, Color(EDGE, 0.4), 1)
	groove.content_margin_top = 7
	groove.content_margin_bottom = 7
	theme.set_stylebox("slider", "HSlider", groove)
	theme.set_stylebox("grabber_area", "HSlider", _slab(EMBER, 8))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _slab(GOLD, 8))
	for state: Array in [["grabber", CREAM], ["grabber_highlight", GOLD], ["grabber_disabled", MUTED]]:
		var bead := GradientTexture2D.new()
		bead.width = 26
		bead.height = 26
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
