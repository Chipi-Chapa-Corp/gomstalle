extends RefCounted

const Elder := preload("../troll/troll.gd")
const PIXELS := 16
const SIZE := Vector2i(48, 40) * PIXELS
const CENTER := Vector2(SIZE) * 0.5
const FOOT := Vector3(0, -0.261, 0.16)

var field := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
var texture := ImageTexture.create_from_image(field)
var _last: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _raised: Array[bool] = [false, false]

func clear() -> void:
	_last.fill(Vector3.INF)
	_raised.fill(false)
	field.fill(Color(0.5, 0.5, 0.0, 0.0))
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
		elif point.y <= 0.04 and _raised[index]:
			_raised[index] = false
			landed = foot
		if point.y > 0.29:
			_last[index] = Vector3.INF
			continue
		if point.distance_squared_to(_last[index]) < 0.0016:
			continue
		_last[index] = point
		var facing := boot.basis.z
		var forward := Vector2(facing.x, facing.z).normalized()
		_stamp(point, forward, facing.y)
		changed = true
	if changed:
		texture.update(field)
	return landed

func _stamp(point: Vector3, forward: Vector2, pitch: float) -> void:
	var center := CENTER + Vector2(point.x, point.z) * PIXELS
	var across := forward.orthogonal()
	var heel := 1.0 - smoothstep(0.0, 0.29, point.y - pitch * 0.32)
	var toe := 1.0 - smoothstep(0.0, 0.29, point.y + pitch * 0.35)
	var extent := (forward.abs() * 0.95 + across.abs() * 0.78) * PIXELS
	var lower := Vector2i((center - extent).floor()).max(Vector2i.ZERO)
	var upper := Vector2i((center + extent).ceil()).min(SIZE)
	for row in range(lower.y, upper.y):
		var start := (Vector2(lower.x + 0.5, row + 0.5) - center) / PIXELS
		for column in range(lower.x, upper.x):
			var offset := start + Vector2(float(column - lower.x) / PIXELS, 0.0)
			var along := offset.dot(forward)
			var lateral := offset.dot(across)
			var waist := 0.115 * (1.0 - smoothstep(0.0, 0.26, absf(along + 0.118)))
			var edge := maxf(absf(lateral) - 0.24 + waist, 0.0)
			var end := maxf(absf(along) - 0.38, 0.0)
			var border := edge * edge + end * end * 0.69
			if border >= 0.28:
				continue
			var weight := lerpf(heel, toe, smoothstep(-0.2, 0.19, along))
			var previous := field.get_pixel(column, row)
			var force := weight * (1.0 - smoothstep(0.012, 0.23, border))
			var front := Vector2(maxf(absf(lateral) - 0.17, 0.0), maxf(absf(along - 0.20) - 0.16, 0.0))
			var back := Vector2(maxf(absf(lateral) - 0.16, 0.0), maxf(absf(along + 0.36) - 0.08, 0.0))
			var edge_distance := minf(front.length() - 0.205, back.length() - 0.127) + waist * 0.66
			var compression := weight * (1.0 - smoothstep(-0.066, 0.079, edge_distance))
			if force <= previous.b + 0.003:
				if compression > previous.a + 0.003:
					previous.a = compression
					field.set_pixel(column, row, previous)
				continue
			var flow := (forward * (0.66 + along * 0.48) + across * lateral * 1.15).normalized()
			field.set_pixel(column, row, Color(flow.x * 0.5 + 0.5, flow.y * 0.5 + 0.5, force, maxf(previous.a, compression)))
