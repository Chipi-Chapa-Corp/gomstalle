extends "res://scripts/art/outfits/costume.gd"

const CRANIUM := [
	Vector4(115, 3.5, 6, 20), Vector4(117, 8, 10, 19.5), Vector4(119, 11, 12.5, 18.3),
	Vector4(122, 15, 16, 15.6), Vector4(126, 19, 20, 11.6), Vector4(131, 22.5, 23.8, 9.0),
	Vector4(136, 24.2, 25.9, 7.3), Vector4(142, 26.5, 27.1, 6), Vector4(145, 27.4, 27.8, 5),
	Vector4(150, 27.5, 28.1, 4.1), Vector4(155, 27.9, 28.9, 4.1), Vector4(161, 28.5, 29.8, 3.7),
	Vector4(167, 28.7, 29.5, 2.8), Vector4(174, 27, 27, 2), Vector4(183, 21, 21, 0), Vector4(190, 9, 8, 0)
]

var _soft_features: bool
var _expression: float

func portrait(skin: String, hair: String, soft: bool, iris: String, expression: float) -> void:
	_soft_features = soft
	_expression = expression
	bind("head")
	softness = 1.0
	complexion = 1.0 if soft else 0.21
	var rows: Array[PackedVector3Array] = []
	for height in [115, 117, 119, 122, 124, 126, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137, 138, 139, 140, 141, 142, 143.5, 145, 146, 147, 149, 151, 153, 155, 157, 159, 161, 165, 169, 174, 183, 190]:
		var shape := _section(height)
		var row := PackedVector3Array()
		for segment in 76:
			var angle := TAU * segment / 76.0
			angle -= 0.54 * sin(angle)
			var lateral := shape.y * sin(angle)
			var depth := shape.w + shape.z * cos(angle)
			if cos(angle) > 0.0:
				depth += _sculpt(lateral, height)
			row.append(Vector3(lateral, height, depth))
		rows.append(row)
	_loft(skin, rows, true, true)
	complexion = 0.0
	for side in SIDES:
		oval(skin, Vector3(28 * side, 143, 4), Vector3(5, 8, 5), 10, 8, side * -0.28)
		oval("b96858bf", Vector3(29.5 * side, 143, 7), Vector3(2.4, 4.3, 1.5), 8)
		_eye(side, iris, hair, skin)
		_line("844037bf", [[1.8, 137.4, 0.05], [2.8, 137.5, 0.38], [3.6, 137.75, 0.4], [4.1, 138.05, 0.07]], side, 0.1)
		if soft:
			for freckle in 4:
				var cheek: float = side * (11.8 + freckle * 2.5)
				var height: float = 140.6 - freckle % 2 * 1.5 + 0.1 * side
				oval("bc6655bf", Vector3(cheek, height, _depth(cheek, height)), Vector3.ONE * (0.32 + 0.09 * (freckle % 3)), 7, 4)
	_lips()
	softness = 0.74

func _section(height: float) -> Vector4:
	var index := 1
	while CRANIUM[index].x < height:
		index += 1
	var lower: Vector4 = CRANIUM[index - 1]
	var upper: Vector4 = CRANIUM[index]
	var shape := lower.lerp(upper, inverse_lerp(lower.x, upper.x, height))
	if not _soft_features:
		shape.y += 4.6 * exp(-pow((height - 124.0) / 8.0, 2))
		shape.w += 1.75 * exp(-pow((height - 120.0) / 4.4, 2))
	return shape

func _sculpt(lateral: float, height: float) -> float:
	var distance := absf(lateral)
	var bridge := exp(-pow(distance / 2.75, 2)) * (2.8 * exp(-pow((height - 147) / 8.7, 2)) + 4.4 * exp(-pow((height - 139.8) / 2.75, 2)))
	var nose := 2.35 * exp(-pow((distance - 3.2) / 2.0, 2) - pow((height - 138.7) / 1.9, 2))
	var orbit := -2.0 * exp(-pow((distance - 12) / 7.5, 2) - pow((height - 150) / 4.3, 2))
	var arch := 1.55 * exp(-pow((distance - 11.8) / 9.6, 2) - pow((height - 157.4) / 3.7, 2))
	var cheek := 2.55 * exp(-pow((distance - 16.4) / 6.2, 2) - pow((height - 142.5) / 4.6, 2))
	var hollow := -1.3 * exp(-pow((distance - 16.5) / 5.4, 2) - pow((height - 131) / 5.7, 2))
	var muzzle := exp(-pow(distance / 7.3, 2)) * (1.3 * exp(-pow((height - 131.5) / 3.2, 2)) - 0.6 * exp(-pow((height - 125.5) / 1.2, 2)))
	var planes := 1.0 if _soft_features else 1.36
	return bridge * planes + nose + orbit + arch * planes + cheek + hollow + muzzle

func _depth(lateral: float, height: float) -> float:
	var shape := _section(height)
	return shape.w + shape.z * sqrt(maxf(0.0, 1.0 - pow(lateral / shape.y, 2))) + _sculpt(lateral, height)

func _line(pigment: String, points: Array, side: int, lift: float, width := 1.0) -> void:
	var path := []
	for knot: Array in points:
		var lateral: float = side * knot[0]
		var depth := _depth(lateral, knot[1])
		path.append([lateral, knot[1], depth + lift, knot[2] * width])
	flow(pigment, path, 7, 0.56)

func _eye_bounds(distance: float) -> Vector2:
	var span := 7.25 if _soft_features else 6.7
	var phase := clampf((distance - 12.0) / span, -1.0, 1.0)
	var curve := maxf(0.0, 1.0 - phase * phase)
	var slope := 149.4 + phase * (1.13 + _expression * 0.18)
	var rise := 3.6 if _soft_features else 2.9
	return Vector2(slope - 2.46 * curve, slope + rise * pow(curve, 0.78))

func _eye_surface(distance: float, height: float) -> float:
	return _depth(distance, height) + 0.45 + 1.45 * exp(-pow((distance - 11.7) / 6.0, 2) - pow((height - 149.6) / 3.3, 2))

func _eye_layer(pigment: String, side: int, lift: float, radius := 0.0) -> void:
	var rows: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var span := 7.25 if _soft_features else 6.7
	var focus := 11.19 + side * 0.36
	for sample in 21:
		var phase := (sample * 0.1 - 1.0) * side
		var distance := focus + phase * radius if radius > 0.0 else 12.0 + phase * span
		var bounds := _eye_bounds(distance)
		if radius > 0.0:
			var half := sqrt(maxf(0, 1.0 - phase * phase)) * radius * 1.05
			bounds.x = maxf(bounds.x, 150.25 - half)
			bounds.y = minf(bounds.y, 150.25 + half)
		for row in rows.size():
			var height := lerpf(bounds.x, bounds.y, row * 0.25)
			rows[row].append(Vector3(distance * side, height, _eye_surface(distance, height) + lift))
	_loft(pigment, rows, false, false)

func _eye(side: int, iris: String, brow: String, skin: String) -> void:
	var span := 7.25 if _soft_features else 6.7
	eye_light = 0.18
	_eye_layer("ffe8d6", side, 0.0)
	_eye_layer("20162a", side, 0.17, 3.88)
	eye_light = 0.36
	_eye_layer(iris, side, 0.34, 3.37)
	eye_light = 0.0
	_eye_layer("1b1020", side, 0.53, 2.26)
	var catchlight := 11.19 - 0.83 * side
	eye_light = 1.0
	oval("fff9e8", Vector3(side * catchlight, 150.8, _eye_surface(catchlight, 150.8) + 0.73), Vector3(0.86, 0.87, 0.18), 9, 4)
	eye_light = 0.0
	var upper := []
	var lower := []
	var lid: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	var crease := []
	for sample in 17:
		var phase := sample / 8.0 - 1.0
		var distance := 12.0 + span * phase
		var bounds := _eye_bounds(distance)
		var arch := sqrt(1.0 - phase * phase)
		var width := 0.18 + (0.62 if _soft_features else 0.38) * arch + 0.14 * phase
		upper.append([side * distance, bounds.y, _eye_surface(distance, bounds.y) + 0.75, width])
		lower.append([side * distance, bounds.x, _eye_surface(distance, bounds.x) + 0.36, 0.13 + 0.19 * arch])
		for row in lid.size():
			var height := bounds.y + (arch + 0.05) * 1.09 * row
			var depth := lerpf(_eye_surface(distance, height) + 1.22, _depth(distance, height) - 0.22, row / 3.0)
			lid[row].append(Vector3(side * distance, height, depth))
		var crease_height := bounds.y + arch * 2.6
		crease.append([side * distance, crease_height, _depth(distance, crease_height) + 0.32, 0.03 + arch * 0.2])
	if _soft_features:
		upper[16][3] = 0.8
		upper.append([21.8 * side, 152.9 + _expression * 0.2, _depth(21.8, 152.9) + 0.64, 0.04])
	if side < 0:
		for row in lid.size():
			lid[row].reverse()
	lid_motion = _lower_lid
	_loft(skin, lid, false, false)
	lid_motion = _lower_lashes
	sweep("241626", upper, 8, 0.95)
	lid_motion = Callable()
	sweep("844a41bf", lower, 7, 0.66)
	sweep("a6594bbf", crease, 6)
	var tension := _expression + (1.55 if side < 0 else -0.55)
	_line(brow, [[4.8, 157.8 - tension * 0.71, 0.54], [7, 158.3 - tension * 0.52, 1.18], [14, 159.8 + tension * 0.24, 1.09], [17.5, 159 + tension * 0.35, 0.7], [21, 156.5 + tension * 0.42, 0.07]], side, 0.53, 1.0 if _soft_features else 1.86)

func _lower_lashes(point: Vector3) -> Vector3:
	var distance := absf(point.x)
	var bounds := _eye_bounds(distance)
	return Vector3(0, bounds.x - bounds.y, _eye_surface(distance, bounds.x) - _eye_surface(distance, bounds.y))

func _lower_lid(point: Vector3) -> Vector3:
	var bounds := _eye_bounds(absf(point.x))
	var stretch := 1.0 - smoothstep(bounds.y, bounds.y + 3.18, point.y)
	return _lower_lashes(point) * stretch

func _lips() -> void:
	if not _soft_features:
		_line("c58161bf", [[-5, 129.5, 0.06], [0, 129, 1.03], [4, 129.3, 0.4], [6.8, 130.3, 0.1]], 1, 0.16)
		_line("73382fbf", [[-8.3, 130.6, 0.18], [-5, 130.3, 0.48], [0, 130.36, 0.37], [5.4, 130.1, 0.47], [8.6, 131.5, 0.1]], 1, 0.47)
		return
	var dark := "973e46bf"
	var warm := "e17973bf"
	var smile := 0.94 - _expression * 0.27
	_line(dark, [[-7.9, 130.4 + smile, 0.14], [-4.6, 130.8, 0.76], [-2.4, 131.4, 1.04], [0, 131.1, 0.83], [2.4, 131.35, 1.02], [5.2, 131, 0.68], [8, 131 + smile, 0.12]], 1, 0.25)
	_line(warm, [[-7, 130.2 + smile, 0.06], [-4.2, 129.5, 0.73], [0, 129.15, 1.23], [4.2, 129.72, 0.88], [7.6, 130.8 + smile, 0.12]], 1, 0.38)
	_line("672734bf", [[-8, 130.4 + smile, 0.18], [-4.8, 130.25, 0.39], [-1, 130.45, 0.35], [0, 130.3, 0.4], [3.6, 130.47, 0.38], [6.8, 130.75 + 0.4 * smile, 0.4], [8, 131 + smile, 0.11]], 1, 0.96)
