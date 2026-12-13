class_name CastleTheme
extends RefCounted

enum Icon {
	RITUAL, CLOCK, WOOD, SPRINT, EYE, HIDDEN, SLIDE, STRIKE,
	HIDER, HUNTER, PLAY, PARTY, JOIN, BOOK, GEAR, QUIT,
	PORTAL, GHOST, LANTERN, CHECK, NEXT, BACK, REPLAY, CONTROLS,
}

const INK := Color("080c16")
const BORDER := Color("74634e")
const GOLD := Color("e9ca91")
const PAPER := Color("fff3dc")
const MUTED := Color("bcc3ce")
const MINT := Color("72f3e5")
const DANGER := Color("ff9980")
const FRAME := preload("res://theme/castle/panel.svg")
const BAND := preload("res://theme/castle/band.svg")
const RIBBON := preload("res://theme/castle/ribbon.svg")
const SASH := preload("res://theme/castle/sash.svg")
const SPOTLIGHT := preload("res://theme/castle/spotlight.svg")
const ICONS := preload("res://theme/castle/icons.svg")
const PORTRAITS := preload("res://theme/castle/portraits.svg")
const CREST := preload("res://theme/castle/crest.svg")

static var display_font: FontVariation = _make_display_font()

static func _make_display_font() -> FontVariation:
	var typeface := FontVariation.new()
	typeface.base_font = preload("res://theme/castle/CormorantGaramond.ttf")
	typeface.variation_opentype = {"weight": 650.0}
	typeface.opentype_features = {"lnum": 1}
	return typeface

static func create() -> Theme:
	var result := Theme.new()
	var strong := FontVariation.new()
	strong.base_font = ThemeDB.fallback_font
	strong.variation_embolden = 0.25
	result.default_font = strong
	result.default_font_size = 20
	for variant in [&"Primary", &"Quiet", &"Entry", &"Play"]:
		result.set_type_variation(variant, "Button")
		result.set_stylebox("focus", variant, StyleBoxEmpty.new())
		result.set_font("font", variant, display_font)
		result.set_color("font_focus_color", variant, GOLD)
		result.set_color("font_hover_color", variant, Color("fff2bf"))
		result.set_color("font_pressed_color", variant, MINT)
	for control in [&"Button", &"CheckButton"]:
		result.set_color("font_color", control, PAPER)
		result.set_color("font_hover_color", control, Color.WHITE)
		result.set_color("font_focus_color", control, Color.WHITE)
		result.set_color("font_pressed_color", control, MINT)
		result.set_color("font_hover_pressed_color", control, MINT)
		result.set_color("font_disabled_color", control, MUTED.darkened(0.35))
		result.set_color("icon_normal_color", control, GOLD)
		result.set_color("icon_hover_color", control, PAPER)
		result.set_color("icon_pressed_color", control, MINT)
		result.set_color("icon_hover_pressed_color", control, MINT)
		result.set_constant("icon_max_width", control, 23)
		result.set_constant("h_separation", control, 10)
	result.set_stylebox("normal", "Button", panel(Color("171e2dee"), BORDER, 14, 6))
	result.set_stylebox("hover", "Button", panel(Color("2e3546"), GOLD, 14, 6))
	result.set_stylebox("pressed", "Button", panel(Color("153f47"), MINT, 14, 6))
	result.set_stylebox("hover_pressed", "Button", panel(Color("21555a"), MINT, 14, 6))
	result.set_stylebox("disabled", "Button", panel(Color("161a26"), Color("383d49"), 14, 6))
	result.set_stylebox("focus", "Button", panel(Color.TRANSPARENT, GOLD, 0, 0, 2))
	for state in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		var sash := StyleBoxTexture.new()
		sash.texture = SASH
		sash.texture_margin_left = 56
		sash.texture_margin_right = 56
		sash.modulate_color = Color.WHITE if state == &"normal" else Color(1.3, 1.3, 1.3)
		if state == &"pressed":
			sash.modulate_color = Color(0.8, 0.8, 0.8)
		result.set_stylebox(state, "Primary", sash)
		var beam := StyleBoxTexture.new()
		beam.texture = SPOTLIGHT
		beam.modulate_color = sash.modulate_color
		result.set_stylebox(state, "Play", beam)
		for variant in [&"Quiet", &"Entry"]:
			result.set_stylebox(state, variant, StyleBoxEmpty.new())
	var focus := StyleBoxTexture.new()
	focus.texture = preload("res://theme/castle/focus.svg")
	var underline := StyleBoxFlat.new()
	underline.draw_center = false
	underline.border_color = GOLD
	underline.border_width_bottom = 1
	underline.content_margin_bottom = 0
	for state in [&"hover", &"focus"]:
		result.set_stylebox(state, "Entry", focus)
		result.set_stylebox(state, "Quiet", underline)
	result.set_font_size("font_size", "Primary", 31)
	result.set_font_size("font_size", "Play", 46)
	result.set_font_size("font_size", "Entry", 34)
	result.set_font_size("font_size", "Quiet", 23)
	result.set_color("font_color", "Quiet", Color("d7cdb5"))
	result.set_color("font_color", "Entry", Color("ece2c9"))
	result.set_color("font_focus_color", "Play", PAPER)
	result.set_constant("icon_max_width", "Quiet", 19)
	result.set_stylebox("panel", "PanelContainer", frame(32, 27))
	result.set_stylebox("normal", "LineEdit", panel(INK, BORDER, 14, 10))
	result.set_stylebox("focus", "LineEdit", panel(INK, MINT, 14, 10))
	result.set_color("font_color", "LineEdit", PAPER)
	result.set_color("font_placeholder_color", "LineEdit", MUTED)
	result.set_color("caret_color", "LineEdit", MINT)
	result.set_stylebox("slider", "HSlider", panel(INK, BORDER, 0, 4))
	result.set_stylebox("grabber_area", "HSlider", panel(MINT, MINT, 0, 4))
	result.set_stylebox("grabber_area_highlight", "HSlider", panel(PAPER, PAPER, 0, 4))
	result.set_constant("separation", "VBoxContainer", 12)
	result.set_constant("separation", "HBoxContainer", 10)
	return result

static func frame(horizontal: int, vertical: int) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = FRAME
	style.set_texture_margin_all(18)
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical + 2
	return style

static func band(texture: Texture2D) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = 80 if texture == RIBBON else 38
	style.texture_margin_right = 39
	style.content_margin_left = 22 if texture == RIBBON else 32
	style.content_margin_right = 40 if texture == RIBBON else 32
	style.content_margin_top = 12
	style.content_margin_bottom = 14
	return style

static func panel(fill: Color, outline: Color, horizontal: int, vertical: int, border: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(border)
	style.set_corner_radius_all(4)
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	return style

static func icon(index: Icon) -> AtlasTexture:
	var result := AtlasTexture.new()
	result.atlas = ICONS
	result.region = Rect2(index % 8 * 48, floori(index / 8.0) * 48, 48, 48)
	result.filter_clip = true
	return result

static func portrait(hunter: bool, index: int) -> AtlasTexture:
	var result := AtlasTexture.new()
	result.atlas = PORTRAITS
	result.region = Rect2(index * 128, int(hunter) * 128, 128, 128)
	result.filter_clip = true
	return result

static func image(texture: Texture2D, extent: Vector2, tint: Color = Color.WHITE) -> TextureRect:
	var result := TextureRect.new()
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.texture = texture
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.custom_minimum_size = extent
	result.self_modulate = tint
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return result

static func label(value: String, font_size: int = 20, color: Color = PAPER, display: bool = false) -> Label:
	var result := Label.new()
	result.text = value
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	if display:
		result.add_theme_font_override("font", display_font)
		result.add_theme_color_override("font_shadow_color", INK)
		result.add_theme_constant_override("shadow_offset_y", 3)
		result.add_theme_constant_override("shadow_outline_size", 4)
	return result

static func button(value: String, callback: Callable, variant: StringName = &"Button", symbol: int = -1) -> Button:
	var result := Button.new()
	result.text = value
	if variant != &"Button":
		result.theme_type_variation = variant
	if symbol >= 0:
		result.icon = icon(symbol)
	result.custom_minimum_size.y = 64 if variant == &"Primary" else 38 if variant == &"Quiet" else 48
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	result.pressed.connect(callback)
	return result

static func full_rect(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE

static func paragraph(value: String, font_size: int = 19, color: Color = MUTED) -> Label:
	var result := label(value, font_size, color)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return result

static func keycap(value: String) -> Label:
	var result := label(value, 16, PAPER)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.add_theme_stylebox_override("normal", panel(Color("111621ed"), Color("928570"), 7, 2))
	return result

static func row(parent: Control, gap: int = 10) -> HBoxContainer:
	var result := HBoxContainer.new()
	result.add_theme_constant_override("separation", gap)
	parent.add_child(result)
	return result

static func column(parent: Control, gap: int = 12) -> VBoxContainer:
	var result := VBoxContainer.new()
	result.add_theme_constant_override("separation", gap)
	parent.add_child(result)
	return result

static func clear(container: Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
