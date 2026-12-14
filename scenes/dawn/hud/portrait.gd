extends RefCounted

const FACES := preload("portraits.svg")
const EYES := [Color("589dc5"), Color("c16530"), Color("299568"), Color("e5862d"), Color("a975e4")]
const SKIN := [Color("f6e5dc"), Color("f3ccb9"), Color("fff5ee"), Color("f4d0b1"), Color("d9aeb6")]

static func draw(canvas: CanvasItem, center: Vector2, diameter: float, hat: int, phase := 0.0, caught := false) -> void:
	var scale := diameter / 256.0
	var tilt := sin(phase * 2.0) * 0.035
	var head := center + Vector2.UP * diameter * (0.075 - 0.02 * sin(phase * 3.0))
	canvas.draw_set_transform(head, tilt, Vector2.ONE * scale)
	var tint := Color("986977") if caught else Color("e9ddd3")
	_layer(canvas, 0, tint * SKIN[hat])
	if hat == 0:
		_layer(canvas, 1, tint)
	elif hat == 3:
		_layer(canvas, 1, tint * Color("de6b36"))
	_layer(canvas, hat + 2, tint)
	if caught:
		canvas.draw_set_transform(center + Vector2.DOWN * diameter * 0.14, sin(phase * 5.0) * 0.12, Vector2.ONE * scale * 0.64)
		_layer(canvas, 7, Color.WHITE)
	else:
		var blink := smoothstep(0.0, 0.12, absf(fposmod(phase, 3.87) - 0.5))
		var eye_scale := Vector2(1.0, lerpf(0.1, 0.53, blink)) * scale
		var iris_scale := Vector2(1.0, maxf(0.11, blink)) * scale
		for side: int in [-1, 1]:
			var eye := head + (Vector2(side * 35, 16 - side) * scale).rotated(tilt)
			var angle := tilt - side * (0.25 if hat == 4 or hat == 2 else 0.12)
			canvas.draw_set_transform(eye, angle, eye_scale)
			canvas.draw_circle(Vector2.ZERO, 17, Color(Color("ffebc7"), blink), true, -1, true)
			canvas.draw_arc(Vector2.ZERO, 17, PI, TAU, 12, Color("261523"), 5, true)
			canvas.draw_set_transform(eye, angle, iris_scale)
			var iris := Vector2(sin(phase) * 2.8 + 1.5, -0.5)
			canvas.draw_circle(iris, 9.5, Color("1b1524"), true, -1, true)
			canvas.draw_circle(iris + Vector2.DOWN, 7.5, EYES[hat], true, -1, true)
			canvas.draw_circle(iris + Vector2.UP, 6, Color("1b1524"), true, -1, true)
			canvas.draw_circle(iris + Vector2(-4, -4), 2.8, Color(Color.WHITE, blink), true, -1, true)
	canvas.draw_set_transform(Vector2.ZERO)

static func _layer(canvas: CanvasItem, cell: int, tint: Color) -> void:
	var source := Rect2((cell % 4) * 256, (cell >> 2) * 256, 256, 256)
	canvas.draw_texture_rect_region(FACES, Rect2(-128, -128, 256, 256), source, tint)
