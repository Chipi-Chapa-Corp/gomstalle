extends RefCounted

enum Icon { RITUAL, PORTAL, HUNTER, WOOD, MAP, HOURGLASS, SPRINT, CROUCH, SLIDE, AIM, STRIKE, EYE }

const ICONS := preload("res://theme/castle/hud_icons.svg")
const DIAL := preload("res://theme/castle/hud_clock.svg")
const FRAME := preload("res://theme/castle/hud_portrait.svg")
const SOCKET := preload("res://theme/castle/hud_socket.svg")

static func shadow() -> GradientTexture2D:
	var wash := GradientTexture2D.new()
	wash.width = 128
	wash.height = 64
	wash.fill = GradientTexture2D.FILL_RADIAL
	wash.fill_from = Vector2(0.5, 0.5)
	wash.fill_to = Vector2(1, 0.5)
	wash.gradient = Gradient.new()
	wash.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	wash.gradient.colors = PackedColorArray([Color("040916ed"), Color("060b19b0"), Color("060b1900")])
	return wash

static func icon(index: Icon) -> AtlasTexture:
	var tile := AtlasTexture.new()
	tile.atlas = ICONS
	tile.region = Rect2(index % 6 * 128, floori(index / 6.0) * 128, 128, 128)
	tile.filter_clip = true
	return tile

static func title(value: String, font_size: int, tint := CastleTheme.PAPER) -> Label:
	var label := CastleTheme.label(value, font_size, tint)
	label.add_theme_color_override("font_outline_color", Color("070b15db"))
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_shadow_color", Color("000107bf"))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_constant_override("shadow_outline_size", 5)
	return label

static func key(value: String) -> Label:
	var cap := CastleTheme.label(value, 16, CastleTheme.INK)
	var surface := CastleTheme.panel(Color("f9e9c5"), Color("211c27"), 8, 2, 2)
	surface.border_width_bottom = 4
	surface.content_margin_bottom = 5
	surface.shadow_color = Color("02040bbe")
	surface.shadow_size = 3
	surface.shadow_offset = Vector2(0, 2)
	cap.custom_minimum_size.x = 31
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_stylebox_override("normal", surface)
	return cap

static func gauge(width: int) -> ColorRect:
	var bar := ColorRect.new()
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://theme/castle/hud_gauge.gdshader")
	glass.set_shader_parameter("tint", CastleTheme.MINT)
	bar.material = glass
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size = Vector2(width, 17)
	return bar

static func portrait(outfit: int, caught: bool, escaped: bool) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(60, 66)
	var face := CastleTheme.image(CastleTheme.portrait(false, outfit), Vector2(50, 50))
	face.position = Vector2(5, 5)
	slot.add_child(face)
	var frame := CastleTheme.image(FRAME, slot.custom_minimum_size)
	slot.add_child(frame)
	if caught or escaped:
		face.self_modulate = Color("455066")
		frame.self_modulate = Color("524a56")
		var marker := CastleTheme.icon(CastleTheme.Icon.GHOST) if caught else icon(Icon.PORTAL)
		var badge := CastleTheme.image(marker, Vector2(34, 34), CastleTheme.PAPER)
		badge.position = Vector2(13, 12)
		slot.add_child(badge)
	return slot
