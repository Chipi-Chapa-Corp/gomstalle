extends RefCounted

const FACES := preload("faces.png")
const SACK := preload("sack.svg")
const CELL := 256

static func draw(canvas: CanvasItem, center: Vector2, diameter: float, hat: int, phase := 0.0, caught := false) -> void:
	var shut := int(caught or absf(fposmod(phase, 3.87) - 0.5) < 0.08)
	var height := diameter * (1.0 + 0.012 * sin(phase * 2.0))
	var frame := Rect2(center + Vector2(-0.5 * diameter, 0.5 * diameter - height), Vector2(diameter, height))
	canvas.draw_texture_rect_region(FACES, frame, Rect2(Vector2(hat, shut) * CELL, Vector2.ONE * CELL), Color("986977") if caught else Color.WHITE)
	if caught:
		canvas.draw_set_transform(center + Vector2.DOWN * diameter * 0.14, sin(phase * 5.0) * 0.12, Vector2.ONE * diameter / CELL * 0.64)
		canvas.draw_texture_rect(SACK, Rect2(-128, -128, 256, 256), false)
		canvas.draw_set_transform(Vector2.ZERO)
