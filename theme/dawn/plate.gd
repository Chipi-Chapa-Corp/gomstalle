extends StyleBox

const ARC_STEPS := 6

@export var top := Color.TRANSPARENT
@export var bottom := Color.TRANSPARENT
@export var rim := Color.TRANSPARENT
@export var rim_width := 2.0
@export var trim := Color.TRANSPARENT
@export var notch := 9.0
@export var lip := Color.TRANSPARENT
@export var lip_depth := 0.0
@export var drop := 0.0
@export var shadow := Color.TRANSPARENT
@export var studs := Color.TRANSPARENT
@export var expand := 0.0
@export var sag := 0.0

func _draw(item: RID, rect: Rect2) -> void:
	var face := Rect2(rect.position + Vector2(0, drop), rect.size).grow(expand).grow_side(SIDE_BOTTOM, sag)
	var outline := _outline(face, notch)
	if shadow.a > 0.0:
		for spread: int in [6, 3]:
			_fill(item, _outline(face.grow(spread * 0.5).grow_side(SIDE_BOTTOM, spread), notch + spread), Color(shadow, shadow.a * 0.5))
	if lip_depth > 0.0:
		_fill(item, _outline(Rect2(face.position + Vector2(0, lip_depth), face.size), notch), lip)
	if bottom.a > 0.0:
		var shades := PackedColorArray()
		for point in outline:
			shades.append(top.lerp(bottom, clampf((point.y - face.position.y) / face.size.y, 0.0, 1.0)))
		RenderingServer.canvas_item_add_polygon(item, outline, shades)
	if trim.a > 0.0:
		_stroke(item, _outline(face.grow(-4.0), notch - 2.0), trim, 1.0)
	if rim.a > 0.0:
		_stroke(item, outline, rim, rim_width)
	if studs.a > 0.0:
		var middle := face.get_center().y
		for edge: float in [face.position.x + 13.0, face.end.x - 13.0]:
			var stud := PackedVector2Array([Vector2(edge, middle - 5), Vector2(edge + 4, middle), Vector2(edge, middle + 5), Vector2(edge - 4, middle)])
			_fill(item, stud, studs)

func _outline(rect: Rect2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var corners: Array[Vector2] = [Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y), rect.position]
	var starts: Array[float] = [PI, PI * 1.5, 0.0, PI * 0.5]
	for corner in 4:
		for step in ARC_STEPS + 1:
			var angle := starts[corner] - PI * 0.5 * step / ARC_STEPS
			points.append(corners[corner] + Vector2.from_angle(angle) * radius)
	return points

func _fill(item: RID, points: PackedVector2Array, color: Color) -> void:
	RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([color]))

func _stroke(item: RID, points: PackedVector2Array, color: Color, width: float) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	RenderingServer.canvas_item_add_polyline(item, closed, PackedColorArray([color]), width, true)
