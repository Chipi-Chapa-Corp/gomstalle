extends "res://scripts/art/outfits/costume.gd"

const PROFILE := [
	Vector4(115, 5, 6, 18), Vector4(117, 11, 12, 16), Vector4(121, 17, 16, 14),
	Vector4(127, 22, 21, 10.5), Vector4(133, 25, 24, 8), Vector4(137, 26, 25, 7.5),
	Vector4(139, 26.5, 26, 6.6), Vector4(141, 27, 26, 6.6), Vector4(144, 27.5, 27, 5.5),
	Vector4(149, 28, 28, 4.5), Vector4(155, 28.5, 29, 4), Vector4(162, 29, 30, 3.5),
	Vector4(169, 28, 29, 2), Vector4(177, 26, 26, 1), Vector4(185, 19, 20, 0), Vector4(190, 9, 8, 0)
]

var angular := false
var _profile: Array[Vector4]
var _nose: float

func portrait(skin: String, jaw: float, cheeks: float, nose: float) -> void:
	bind("head")
	softness = 1.0
	complexion = true
	_nose = nose
	var rows: Array[PackedVector3Array] = []
	for section: Vector4 in PROFILE:
		section.y += jaw * smoothstep(143, 118, section.x) + cheeks * exp(-pow((section.x - 137) / 9.0, 2))
		_profile.append(section)
		var row := PackedVector3Array()
		for segment in 48:
			var angle := TAU * segment / 48.0
			angle -= 0.42 * sin(angle)
			var lateral := section.y * sin(angle)
			var depth := _front(section, lateral) if cos(angle) > 0 else section.w + section.z * cos(angle)
			row.append(Vector3(lateral, section.x, depth))
		rows.append(row)
	_loft(skin, rows, true, true)
	complexion = false
	for side in SIDES:
		oval(skin, Vector3(28 * side, 143, 4), Vector3(5, 8, 5), 10, 8, side * -0.28)
		oval("b96858bf", Vector3(29.5 * side, 143, 7), Vector3(2.4, 4.3, 1.5), 8)

func _front(section: Vector4, lateral: float) -> float:
	var curve := sqrt(maxf(0, 1.0 - pow(lateral / section.y, 2)))
	var nose := _nose * exp(-pow(lateral / 3.8, 2) - pow((section.x - 140) / 3.6, 2))
	if angular:
		nose += 1.6 * exp(-pow(lateral / 4.1, 2) - pow((section.x - 145) / 9.0, 2))
	return section.w + section.z * curve * (1.3 - 0.3 * curve) + nose

func _depth(lateral: float, height: float) -> float:
	var index := 1
	while _profile[index].x < height:
		index += 1
	var lower := _profile[index - 1]
	var upper := _profile[index]
	return lerpf(_front(lower, lateral), _front(upper, lateral), inverse_lerp(lower.x, upper.x, height))

func stroke(dye: String, knots: Array, lift := 0.42, response := Vector2.ZERO) -> void:
	var path := PackedVector3Array()
	for knot in knots:
		path.append(Vector3(knot[0], knot[1], knot[2]))
	var rows: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for sample in 5 * (path.size() - 1) + 1:
		var index := mini(floori(sample / 5.0), path.size() - 2)
		var start := path[index]
		var end := path[index + 1]
		var point := start.cubic_interpolate(end, path[maxi(0, index - 1)], path[mini(path.size() - 1, index + 2)], sample / 5.0 - index)
		var normal := Vector2(start.y - end.y, end.x - start.x).normalized()
		for row in 2:
			var edge := Vector2(point.x, point.y) + (2 * row - 1) * normal * point.z
			rows[row].append(Vector3(edge.x, edge.y, _depth(edge.x, edge.y) + lift))
	if response != Vector2.ZERO:
		var inner := 0.0 if path[0].x * path[-1].x <= 0.0 else minf(absf(path[0].x), absf(path[-1].x))
		var outer := maxf(absf(path[0].x), absf(path[-1].x))
		var slope := (path[-1].y - path[0].y) / (path[-1].x - path[0].x) if inner == 0.0 else 0.0
		expression_motion = func(point: Vector3) -> Vector3:
			var weight := inverse_lerp(inner, outer, absf(point.x))
			var lift_by := lerpf(response.x, response.y, weight * weight) - slope * point.x
			return Vector3(0, lift_by, _depth(point.x, point.y + lift_by) - _depth(point.x, point.y))
	_loft(dye, rows, false, false)
	expression_motion = Callable()

func spot(dye: String, lateral: float, height: float, width: float, rise: float) -> void:
	oval(dye, Vector3(lateral, height, _depth(lateral, height) + 0.4), Vector3(width, rise, 0.48), 10, 5)

func _upper_lid(phase: float) -> float:
	var arch := maxf(0.0, 1.0 - phase * phase)
	return arch * (1.0 + 0.31 * phase) if angular else pow(arch, 0.69)

func eye(side: int, iris: String, width: float, rise: float, pitch: float, look: Vector2, wing := 0.0) -> void:
	var center := Vector2(12.1 * side, 148.8)
	var slope := pitch * side / width
	lid_motion = func(point: Vector3) -> Vector3:
		var offset := point.x - center.x
		var closed := center.y + offset * slope - 1.8 * (1.0 - pow(offset / width, 2))
		return Vector3(0, closed - point.y, _depth(point.x, closed) - _depth(point.x, point.y))
	var focus := center + look - Vector2(side * 0.55, 0)
	var radius := Vector2.ONE * rise if angular else Vector2(minf(width * 0.8, rise + 0.9), rise * 1.16)
	var lash: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var opening: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	for sample in 21:
		var phase := sample * 0.1 - 1.0
		var arch := pow(1 - phase * phase, 0.69)
		var lateral := center.x + width * phase
		var height := center.y + phase * side * pitch
		var top := height + _upper_lid(phase * side) * rise * 0.78
		var bottom := height - arch * rise
		for row in opening.size():
			var level := lerpf(bottom, top, row * 0.5)
			opening[row].append(Vector3(lateral, level, _depth(lateral, level) + 0.36))
		var thickness := 0.42 + 0.69 * arch + 0.39 * phase * side
		for row in 2:
			var level := top + (2 * row - 1) * thickness
			lash[row].append(Vector3(lateral, level, _depth(lateral, level) + 0.64))
	pupil = Rect2(focus - radius, radius * 2)
	_loft(iris + "40", opening, false, false)
	pupil = Rect2()
	lid_motion = func(point: Vector3) -> Vector3:
		var offset := (point.x - center.x) / width
		var curve := maxf(0.0, 1 - offset * offset)
		var drop := 1.8 * curve + _upper_lid(offset * side) * rise * 0.78
		return Vector3(0, -drop, _depth(point.x, point.y - drop) - _depth(point.x, point.y))
	if wing > 0:
		for row in lash:
			var corner := row[-1] if side > 0 else row[0]
			corner.x += side * wing
			corner.y = center.y + pitch + wing * 0.9
			corner.z = _depth(corner.x, corner.y) + 0.7
			row.insert(row.size() if side > 0 else 0, corner)
	_loft("24132a", lash, false, false)
	lid_motion = Callable()
