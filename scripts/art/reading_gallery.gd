extends "res://scripts/art/tracery_detail.gd"

const NUT := Color("75452f")
const BURL := Color("905940")
const EBONY := Color("382127")
const GILT := Color("d49c51")
const LIMESTONE := Color("938e8b")
const BASALT := Color("646578")
const BRONZE := Color("66503b")
const VERDIGRIS := Color("415655")

var hall := Node3D.new()

func _gallery() -> void:
	for horizontal: float in [-34.5, -30.9, -27.3, -23.7, -20.1, -16.5, -13.8]:
		_support(Vector3(horizontal, 0, -7.52))
		if horizontal < -16.5:
			_vault(Vector3(horizontal + 1.8, 1.71, -7.216), 1.55, 0.451, 0.17, LIMESTONE)
	finish(hall, "Arcade")
	for depth: float in [0.0, -2.4, -4.8, -7.2]:
		_support(Vector3(-32.08, 0, depth))
	finish(hall, "WestArcade")
	_railing(Transform3D(Basis.IDENTITY, Vector3(-34.5, 0, -7.4)), [3.6, 3.6, 3.6, 3.6, 2.9])
	finish(hall, "Balustrade")
	_railing(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-32.08, 0, 0)), [2.4, 2.4, 2.4])
	finish(hall, "Return")
	_owl(Vector3(-27.3, 3.776, -7.4), 0.81)
	_owl(Vector3(-20.1, 3.776, -7.4), 0.29)
	_owl(Vector3(-32.08, 3.761, 0), 1.03)
	finish(hall, "NightWatch")
	_stair()
	finish(hall, "Stair")

func _support(origin: Vector3) -> void:
	frame = Transform3D(Basis.IDENTITY, origin)
	box(Vector3.UP * 0.125, Vector3(0.65, 0.177, 0.65), BASALT, 0.034)
	shaft(Vector3.UP * 0.232, 0.365, 0.088, CHALK, 8, 0.325)
	shaft(Vector3.UP * 0.33, 0.321, 0.126, STONE, 8, 0.272)
	shaft(Vector3.UP * 0.398, 0.298, 0.048, BRONZE)
	for block in 3:
		var foot := 0.418 + block * 0.404
		var rock := LIMESTONE.darkened(rng.randf_range(0.067, 0.174))
		shaft(Vector3.UP * (foot + 0.198), 0.248, 0.396, rock)
		shaft(Vector3.UP * (foot + 0.391), 0.248, 0.015, rock, 8, 0.231)
	shaft(Vector3.UP * 1.644, 0.301, 0.095, LIMESTONE)
	shaft(Vector3.UP * 1.702, 0.318, 0.042, BRASS)
	shaft(Vector3.UP * 1.824, 0.277, 0.227, STONE, 8, 0.389)
	for side: int in [-1, 1]:
		var rib := Vector3(side * 0.157, 0, 0.173)
		shaft(rib + Vector3.UP * 1.019, 0.057, 1.206, LIMESTONE, 6)
		shaft(rib + Vector3.UP * 1.561, 0.083, 0.105, CHALK, 6)
		shaft(rib + Vector3.UP * 0.473, 0.082, 0.122, LIMESTONE, 6, 0.058)
	box(Vector3.UP * 1.971, Vector3(0.709, 0.13, 0.709), LIMESTONE, 0.026)
	box(Vector3.UP * 2.144, Vector3(0.594, 0.236, 0.57), BASALT, 0.024)
	box(Vector3.UP * 2.318, Vector3(0.78, 0.13, 0.658), WALNUT, 0.023)
	frame *= Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 1.843, 0.328))
	shaft(Vector3.ZERO, 0.112, 0.081, BRONZE)
	star(Vector3.UP * 0.042, 0.091, 0.04, GILT, 4)

func _vault(center: Vector3, span: float, rise: float, width: float, stone: Color) -> void:
	frame = Transform3D(Basis.IDENTITY, center)
	for side: int in [-1, 1]:
		var last := Vector3.RIGHT * span * side
		for segment in 6:
			var outline := PackedVector2Array()
			for corner in 4:
				var phase := (segment + (0.984 if corner in [1, 2] else 0.011)) / 6.0
				var edge := width if corner >= 2 else 0.0
				var angle := phase * acos(0.30)
				outline.append(Vector2(side * (span + edge) * (cos(angle) - 0.30) / 0.70, (rise + edge) * sin(angle) / 0.954))
			var point := Vector3(outline[1].x, outline[1].y, 0.017)
			rod(last, point, 0.024, BRONZE, 5)
			last = point
			if side > 0:
				outline.reverse()
			panel(outline, 0.0, 0.206, stone.darkened(rng.randf_range(0.025, 0.16)), 0.012)
	panel([Vector2(-0.081, rise - 0.069), Vector2(0.081, rise - 0.069), Vector2(0.148, rise + width + 0.02), Vector2(-0.148, rise + width + 0.02)], 0.054, 0.177, stone.lightened(0.09), 0.014)

func _crown(origin: Vector3, index: int) -> void:
	_vault(origin, 1.249, 0.486, 0.13, NUT)
	for side: int in [-1, 1]:
		var jamb := Vector3(1.317 * side, 0.151, 0.024)
		shaft(jamb, 0.113, 0.307, EBONY)
		shaft(jamb + Vector3.UP * 0.172, 0.127, 0.073, BRASS)
		shaft(jamb + Vector3.UP * 0.312, 0.112, 0.235, NUT, 6, 0.013)
		rod(Vector3(side * 0.341, 0.017, 0), Vector3(side * 0.857, 0.31, 0), 0.029, BURL)
		rod(Vector3(side * 0.438, 0.342, 0), Vector3(side * 0.843, 0.017, 0), 0.029, BURL)
	frame *= Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.216, 0.055))
	shaft(Vector3.ZERO, 0.237, 0.105, EBONY, 16)
	ring(Vector3.UP * 0.054, 0.216, 0.024, GILT, 16)
	star(Vector3.UP * 0.056, 0.161, 0.072, GILT, 4 if index % 2 == 0 else 8)

func _railing(base: Transform3D, spans: Array[float]) -> void:
	var distance := 0.0
	for index in spans.size() + 1:
		frame = base.translated_local(Vector3.RIGHT * distance)
		box(Vector3.UP * 3.161, Vector3(0.192, 0.825, 0.202), EBONY, 0.028)
		for height in [2.814, 3.461]:
			box(Vector3.UP * height, Vector3(0.26, 0.101, 0.266), NUT, 0.017)
			shaft(Vector3.UP * (height + 0.048), 0.146, 0.043, BRASS)
		shaft(Vector3.UP * 3.64, 0.178, 0.108, NUT, 8, 0.159)
		shaft(Vector3.UP * 3.724, 0.147, 0.083, BRASS, 8, 0.102)
		if index == spans.size():
			break
		var length := spans[index]
		box(Vector3(length * 0.5, 2.748, 0), Vector3(length, 0.118, 0.144), WALNUT, 0.014)
		box(Vector3(length * 0.5, 2.804, 0), Vector3(length, 0.027, 0.16), BRASS)
		box(Vector3(length * 0.5, 3.614, 0), Vector3(length, 0.075, 0.229), NUT, 0.017)
		box(Vector3(length * 0.5, 3.552, 0.102), Vector3(length, 0.022, 0.028), BRASS)
		var count := roundi(length / 0.6)
		var step := length / count
		for bay in count:
			var post := Vector3.RIGHT * (step * bay)
			if bay > 0:
				shaft(post + Vector3.UP * 3.149, 0.043, 0.731, BRONZE, 6)
				shaft(post + Vector3.UP * 2.916, 0.068, 0.214, NUT, 6, 0.035)
				shaft(post + Vector3.UP * 3.215, 0.074, 0.056, BRASS)
			var point := post + Vector3(step * 0.5, 3.492, 0)
			for side: int in [-1, 1]:
				var spring := point + Vector3(step * 0.5 * side, -0.307, 0)
				var turn := point + Vector3(step * 0.333 * side, -0.127, 0)
				rod(spring, turn, 0.031, BRONZE, 5)
				rod(turn, point, 0.031, BRONZE, 5)
		distance += length

func _owl(origin: Vector3, turn: float) -> void:
	var perch := Transform3D(Basis(Vector3.UP, turn), origin)
	frame = perch
	shaft(Vector3.UP * 0.02, 0.183, 0.09, BRONZE, 8, 0.197)
	shaft(Vector3.UP * 0.074, 0.194, 0.024, GILT)
	shaft(Vector3.UP * 0.234, 0.144, 0.268, VERDIGRIS, 10, 0.242)
	shaft(Vector3.UP * 0.426, 0.242, 0.135, VERDIGRIS, 10, 0.191)
	for side: int in [-1, 1]:
		for feather in 3:
			var wing := Vector3(side * (0.201 + feather * 0.021), 0.301, 0.097 - feather * 0.089)
			shaft(wing, 0.031, 0.314 - feather * 0.036, BRONZE if feather == 0 else VERDIGRIS, 6, 0.083)
			var claw := Vector3((0.057 + feather * 0.035) * side, 0.109, 0.131)
			rod(claw, claw + Vector3(0, -0.02, 0.067), 0.021, GILT, 5)
	for row in 3:
		for scale_index in row + 1:
			frame = perch.rotated_local(Vector3.UP, (scale_index - row * 0.5) * 0.467)
			var height := 0.192 + row * 0.078
			panel([Vector2(0, height - 0.047), Vector2(0.053, height + 0.034), Vector2(-0.053, height + 0.034)], 0.199 + row * 0.027, 0.046, BRONZE.lightened(0.15), 0.011)
	frame = perch * Transform3D(Basis(Vector3.RIGHT, -0.28) * Basis(Vector3.BACK, turn - 0.57), Vector3(0, 0.583, 0.024))
	shaft(Vector3.DOWN * 0.028, 0.208, 0.219, VERDIGRIS, 12, 0.253)
	shaft(Vector3.UP * 0.111, 0.25, 0.081, VERDIGRIS, 12, 0.156)
	var mask := frame
	for side: int in [-1, 1]:
		frame = mask
		rod(Vector3(side * 0.043, 0.074, 0.206), Vector3(side * 0.236, 0.175, 0.119), 0.055, BRONZE, 6)
		frame *= Transform3D(Basis(Vector3.BACK, -side * 0.391), Vector3(side * 0.228, 0.157, 0.119))
		shaft(Vector3.UP * 0.017, 0.096, 0.214, VERDIGRIS, 5, 0.004)
		frame = mask * Transform3D(Basis(Vector3.UP, side * 0.267) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(side * 0.111, 0, 0.18))
		shaft(Vector3.ZERO, 0.141, 0.096, BRONZE, 10, 0.123)
		shaft(Vector3.UP * 0.051, 0.101, 0.018, EBONY, 12)
		ring(Vector3.UP * 0.065, 0.078, 0.028, GILT, 12, 0.128)
		shaft(Vector3.UP * 0.068, 0.037, 0.008, LEAD, 8)
		shaft(Vector3(-0.017, 0.072, -0.029), 0.013, 0.008, PARCHMENT, 6, -1.0, 0.89)
	frame = mask
	shaft(Vector3(0, -0.071, 0.232), 0.004, 0.151, GILT, 5, 0.047)

func _stair() -> void:
	for step in 14:
		var rise := 2.67 / 14
		var height := (step + 1) * rise
		var depth := -1.55 - step * 0.41
		frame = Transform3D(Basis.IDENTITY, Vector3(-15.15, height + 0.008, depth))
		for trim in [[0.0, 0.498, Color("4a4664")], [-0.446, 0.021, GILT], [0.446, 0.021, GILT], [-0.389, 0.011, GILT], [0.389, 0.011, GILT]]:
			var left := Vector3(trim[0] - trim[1], 0 if trim[0] == 0.0 else 0.004, 0.222 if trim[0] == 0.0 else 0.226)
			var right: Vector3 = left + Vector3.RIGHT * trim[1] * 2.0
			var tread := Vector3.FORWARD * 0.412
			face([left, right, right + tread, left + tread], trim[2])
			face([left, left + Vector3.DOWN * rise, right + Vector3.DOWN * rise, right], trim[2].darkened(0.239))
		rod(Vector3(-0.561, 0.018, -0.143), Vector3(0.561, 0.018, -0.143), 0.019, BRASS)
		for side: int in [-1, 1]:
			var post := Vector3.RIGHT * 0.88 * side
			if step in [0, 4, 8, 13]:
				shaft(post + Vector3.UP * 0.379, 0.067, 0.768, NUT)
				for lift in [0.069, 0.671]:
					shaft(post + Vector3.UP * lift, 0.097, 0.091, BRONZE)
			else:
				shaft(post + Vector3.UP * 0.391, 0.027, 0.784, BRONZE, 6)
				shaft(post + Vector3.UP * 0.416, 0.05, 0.086, BRASS, 6)
