extends RefCounted

const Elder := preload("../troll/troll.gd")
const CELL := 0.5
const CELLS := Vector2i(128, 96)
const LAYERS := 4
const ORIGIN := Vector2(-32, -24)
const REACH := 1.12
const HEEL := 0.43
const TOE := 0.24
const STRIDE := 0.25
const TWIN := 0.15
const SKEW := 0.35
const FOOT := Vector3(0, -0.261, 0.16)

var field := Image.create_empty(CELLS.x * LAYERS, CELLS.y, false, Image.FORMAT_RGBAF)
var texture := ImageTexture.create_from_image(field)
var _last: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _raised: Array[bool] = [false, false]

func clear() -> void:
	_last.fill(Vector3.INF)
	_raised.fill(false)
	field.fill(Color(0, 0, 0, 0))
	texture.update(field)

func walk(elder: Elder) -> Node3D:
	var changed := false
	var landed: Node3D
	for index in elder._sides.size():
		var foot := elder._sides[index].foot
		var boot := foot.global_transform
		var point := boot * FOOT
		if point.y > 0.10:
			_raised[index] = true
		if point.y > 0.04:
			continue
		if _raised[index]:
			landed = foot
		elif point.distance_squared_to(_last[index]) < STRIDE * STRIDE:
			continue
		_raised[index] = false
		_last[index] = point
		_stamp(Vector2(point.x, point.z), Vector2(boot.basis.z.x, boot.basis.z.z).normalized())
		changed = true
	if changed:
		texture.update(field)
	return landed

static func spine(point: Vector2, record: Color) -> float:
	var at := Vector2(record.r, record.g)
	var forward := Vector2(sin(record.b), cos(record.b))
	return Geometry2D.get_closest_point_to_segment(point, at - forward * HEEL, at + forward * TOE).distance_to(point)

func _stamp(at: Vector2, forward: Vector2) -> void:
	var record := Color(at.x, at.y, atan2(forward.x, forward.y), 1.0)
	var lower := Vector2i(((at - Vector2.ONE * (REACH + HEEL) - ORIGIN) / CELL).floor()).max(Vector2i.ZERO)
	var upper := Vector2i(((at + Vector2.ONE * (REACH + HEEL) - ORIGIN) / CELL).ceil()).min(CELLS)
	for row in range(lower.y, upper.y):
		for column in range(lower.x, upper.x):
			var center := ORIGIN + (Vector2(column, row) + Vector2.ONE * 0.5) * CELL
			var farthest := spine(center, record)
			if farthest > REACH:
				continue
			var slot := -1
			for layer in LAYERS:
				var held := field.get_pixel(column * LAYERS + layer, row)
				if held.a == 0.0 or Vector2(held.r, held.g).distance_to(at) < TWIN and absf(angle_difference(held.b, record.b)) < SKEW:
					slot = layer
					break
				var distance := spine(center, held)
				if distance > farthest:
					farthest = distance
					slot = layer
			if slot >= 0:
				field.set_pixel(column * LAYERS + slot, row, record)
