extends Control

var divisions: int
var fraction := 0.0:
	set(value):
		if is_equal_approx(value, fraction):
			return
		fraction = value
		queue_redraw()

func _init(length: float, segments: int) -> void:
	divisions = segments
	custom_minimum_size = Vector2(length, 13)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var track := Rect2(Vector2.ZERO, size)
	draw_rect(track, CastleTheme.BORDER)
	draw_rect(track.grow(-1), CastleTheme.INK)
	draw_rect(track.grow(-3), Color("252f42"))
	var fill := track.grow(-3)
	var tint := CastleTheme.MINT
	if divisions == 1 and fraction < 0.25:
		tint = CastleTheme.DANGER
	fill.size.x *= fraction
	if fraction > 0.0:
		draw_rect(fill.grow(4), Color(tint, 0.13))
		draw_rect(fill, tint.darkened(0.25))
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, 4)), tint)
		draw_line(fill.end - Vector2(1, fill.size.y), fill.end - Vector2(1, 0), tint.lightened(0.62), 2)
		draw_line(fill.position, fill.position + Vector2(fill.size.x, 0), tint.lightened(0.55))
	for division in range(1, divisions):
		var offset := roundf(3.0 + (size.x - 6.0) * division / divisions)
		draw_line(Vector2(offset, 1), Vector2(offset, size.y - 1), CastleTheme.INK, 3)
