extends RefCounted

const Plate := preload("plate.gd")

const INK := Color("170f1f")
const PLUM := Color("2b1e36")
const DUSK := Color("43304f")
const BARK := Color("6a4226")
const BRASS := Color("b98a55")
const GOLD := Color("ffc962")
const CREAM := Color("f7e8c9")
const MUTED := Color("c9b5bf")
const BLOOD := Color("b8332f")
const RED := Color("ec5a45")
const ROSE := Color("ffa391")
const LEAF := Color("a9d27c")
const MOON := Color("93d3d6")
const WOOD_INK := Color("3b1c18")

static var shared: Theme = _create()

static func _create() -> Theme:
	var strong := _face(preload("fonts/AlegreyaSans-Bold.ttf"), {"lnum": 1, "tnum": 1})
	var body := _face(preload("fonts/AlegreyaSans-Medium.ttf"), {"lnum": 1})
	var display := _face(preload("fonts/Almendra-Bold.ttf"), {})
	display.fallbacks = [strong]
	var theme := Theme.new()
	theme.default_font = body
	theme.default_font_size = 23
	_labels(theme, display, strong)
	_panels(theme)
	_buttons(theme, display)
	_fields(theme, strong)
	return theme

static func _face(file: FontFile, features: Dictionary) -> FontVariation:
	var face := FontVariation.new()
	face.base_font = file
	face.opentype_features = features
	return face

static func _labels(theme: Theme, display: Font, strong: Font) -> void:
	theme.set_color("font_color", "Label", CREAM)
	theme.set_color("font_shadow_color", "Label", Color(INK, 0.9))
	theme.set_constant("shadow_offset_y", "Label", 2)
	for variant: Array in [["Hero", display, 50, GOLD], ["HeroHunter", display, 50, RED], ["Heading", display, 36, GOLD], ["Name", display, 24, GOLD], ["Accent", strong, 23, GOLD], ["Strong", strong, 23, CREAM]]:
		theme.set_type_variation(variant[0], "Label")
		theme.set_font("font", variant[0], variant[1])
		theme.set_font_size("font_size", variant[0], variant[2])
		theme.set_color("font_color", variant[0], variant[3])

static func _buttons(theme: Theme, display: Font) -> void:
	var normal := _plate(PLUM.lightened(0.04), INK, BRASS)
	normal.trim = Color(BRASS, 0.28)
	normal.shadow = Color(INK, 0.6)
	var hover := _plate(DUSK, PLUM, GOLD)
	hover.trim = Color(GOLD, 0.45)
	hover.shadow = Color(GOLD, 0.22)
	var pressed := _plate(INK, PLUM, GOLD)
	pressed.drop = 2.0
	var focus := _plate(Color.TRANSPARENT, Color.TRANSPARENT, CREAM)
	focus.expand = 5.0
	focus.notch = 12.0
	var disabled := _plate(Color(PLUM, 0.6), Color(INK, 0.6), Color(BRASS, 0.35))
	_states(theme, "Button", [normal, hover, pressed, disabled, focus])
	_lettering(theme, "Button", display, 25, CREAM, GOLD)

	var gold := _plate(Color("ffe393"), Color("f08c2e"), Color("7c3a20"))
	gold.trim = Color("fff6cc", 0.85)
	gold.notch = 14.0
	gold.lip = Color("5c2a1d")
	gold.lip_depth = 5.0
	gold.shadow = Color(INK, 0.65)
	gold.studs = Color("a5561f")
	var bright: Plate = gold.duplicate()
	bright.top = Color("fff3bd")
	bright.bottom = Color("ffa640")
	bright.shadow = Color(GOLD, 0.34)
	var sunk: Plate = gold.duplicate()
	sunk.top = Color("f5b64c")
	sunk.bottom = Color("d4701f")
	sunk.drop = 4.0
	sunk.lip_depth = 1.0
	var halo: Plate = focus.duplicate()
	halo.notch = 17.0
	halo.sag = 5.0
	theme.set_type_variation("Primary", "Button")
	_states(theme, "Primary", [gold, bright, sunk, disabled, halo])
	_lettering(theme, "Primary", display, 31, WOOD_INK, WOOD_INK)

	var bare := StyleBoxEmpty.new()
	var faint := _plate(Color(DUSK, 0.75), Color(PLUM, 0.75), Color(BRASS, 0.6))
	theme.set_type_variation("Link", "Button")
	_states(theme, "Link", [bare, faint, pressed, bare, focus])
	_lettering(theme, "Link", display, 23, CREAM, GOLD)

	var chosen := _plate(Color("8a5a30"), BARK.darkened(0.35), GOLD)
	chosen.rim_width = 3.0
	chosen.trim = Color(CREAM, 0.35)
	chosen.shadow = Color(GOLD, 0.4)
	theme.set_type_variation("Tile", "Button")
	theme.set_type_variation("TileChosen", "Button")
	_states(theme, "TileChosen", [chosen, chosen, chosen, chosen, focus])

	for variant: Array in [["Segment", CREAM, Color.WHITE], ["SegmentHunter", ROSE, Color("ffc4b8")], ["SegmentOn", WOOD_INK, WOOD_INK], ["SegmentHunterOn", Color.WHITE, Color.WHITE]]:
		theme.set_type_variation(variant[0], "Button")
		_states(theme, variant[0], [bare, bare, bare, bare, focus])
		_lettering(theme, variant[0], display, 27, variant[1], variant[2])

	var ember := theme.get_stylebox("panel", "ThumbTroll")
	theme.set_type_variation("Chip", "Button")
	_lettering(theme, "Chip", display, 19, ROSE, GOLD)
	theme.set_type_variation("ChipChosen", "Button")
	_states(theme, "ChipChosen", [ember, ember, ember, ember, focus])
	_lettering(theme, "ChipChosen", display, 19, Color.WHITE, Color.WHITE)

static func _panels(theme: Theme) -> void:
	var card := _plate(Color(PLUM, 0.94), Color(INK, 0.96), BRASS)
	card.trim = Color(BRASS, 0.4)
	card.notch = 18.0
	card.shadow = Color(INK, 0.55)
	var hud := _plate(Color(PLUM, 0.94), Color(INK, 0.94), BRASS)
	hud.trim = Color(BRASS, 0.3)
	hud.shadow = Color(INK, 0.55)
	var hunted: Plate = hud.duplicate()
	hunted.rim = RED
	hunted.trim = Color(RED, 0.4)
	var key := _plate(Color("4a3940"), Color("2a1f28"), Color("c7a069"))
	key.notch = 5.0
	key.rim_width = 1.5
	key.lip = Color("8d6b47")
	key.lip_depth = 3.0
	var track := _plate(Color(INK, 0.95), Color(PLUM, 0.95), BRASS)
	track.notch = 12.0
	track.shadow = Color(INK, 0.6)
	var gnome := _plate(Color("ffe393"), Color("f09a35"), Color("7c3a20"))
	gnome.trim = Color("fff6cc", 0.8)
	var troll := _plate(RED, BLOOD.darkened(0.25), Color("ff9c85"))
	troll.trim = Color("ffd0c4", 0.45)
	for variant: Array in [["Card", card], ["Plate", hud], ["PlateHunter", hunted], ["Key", key], ["Track", track], ["ThumbGnome", gnome], ["ThumbTroll", troll]]:
		theme.set_type_variation(variant[0], "Panel")
		theme.set_stylebox("panel", variant[0], variant[1])

static func _fields(theme: Theme, strong: Font) -> void:
	var normal := _plate(Color(INK, 0.92), Color(PLUM, 0.92), BRASS)
	normal.content_margin_left = 24
	normal.content_margin_right = 24
	var focus := _plate(Color.TRANSPARENT, Color.TRANSPARENT, GOLD)
	focus.rim_width = 3.0
	theme.set_stylebox("normal", "LineEdit", normal)
	theme.set_stylebox("focus", "LineEdit", focus)
	theme.set_font("font", "LineEdit", strong)
	theme.set_font_size("font_size", "LineEdit", 24)
	theme.set_color("font_color", "LineEdit", CREAM)
	theme.set_color("font_placeholder_color", "LineEdit", Color(MUTED, 0.75))
	theme.set_color("caret_color", "LineEdit", GOLD)
	theme.set_color("selection_color", "LineEdit", Color(GOLD, 0.35))

static func _plate(top: Color, bottom: Color, rim: Color) -> Plate:
	var plate := Plate.new()
	plate.top = top
	plate.bottom = bottom
	plate.rim = rim
	return plate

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
