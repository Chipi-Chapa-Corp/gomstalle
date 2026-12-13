extends "res://scripts/art/outfits/portrait.gd"

const IRIS := "5840a3"
const BERRY := "9c2a52"
const EMERALD := "26866b"
const ROYAL := "2a589f"
const FUR := "805043"
const SUN := "ec8b30"
const SCARLET := "ce4150"

var _raised_hem := false

func face(skin: String, hair: String, jaw: float, cheeks: float, nose: float, sharp := true) -> void:
	angular = sharp
	portrait(skin, jaw, cheeks, nose)
	oval(hair, Vector3(0, 159, -4), Vector3(30, 34, 27), 20, 12)
	softness = 0.74

func _mage_face() -> void:
	face("f1bb9bbf", "472535", -3.25, -2.35, 3.7)
	for side in SIDES:
		eye(side, "44d5dd", 7.35, 4.04 + side * 0.16, 1.16, Vector2(0.42, -0.02), 2.32)
	stroke("452139", [[-21, 156.3, 0.1], [-16, 158.7, 0.76], [-11, 158, 1], [-5.4, 156.4, 0.51]], 0.42, Vector2(-3.2, 0.6))
	stroke("452139", [[5.6, 156.9, 0.46], [12, 159.6, 1.04], [16, 160.1, 0.7], [21, 157.9, 0.1]], 0.42, Vector2(-3.8, -0.3))
	stroke("ae5652bf", [[-2.4, 138.9, 0.1], [-0.4, 138.1, 0.48], [1.2, 138.5, 0.1]])
	stroke("c54b58bf", [[-5.8, 131.4, 0.12], [-1.6, 130.7, 0.76], [0.8, 130.4, 1.12], [4.5, 131.1, 0.39], [6.8, 132.1, 0.1]], 0.42, Vector2(0.1, -2.4))
	stroke("702139bf", [[-6.2, 131.4, 0.08], [-1.6, 131.6, 0.65], [0.8, 131.35, 0.56], [4.5, 131.6, 0.4], [6.8, 132.45, 0.12]], 0.57, Vector2(0.1, -2.4))
	spot("652639bf", 15.3, 140.4, 0.66, 0.66)
	stroke("ffc36400", [[18.3, 143.9, 0.05], [18.3, 141.5, 0.72], [18.3, 139, 0.05]])
	stroke("ffc36400", [[16.3, 141.5, 0.05], [18.3, 141.5, 0.64], [20.3, 141.5, 0.05]])

func star_mage() -> void:
	grip_radius = 3.5
	suit("504390", BERRY, GOLD, IRIS, BOOT, Cut.ROBE, 36)
	_mage_face()
	softness = 0.96
	oval("472535", Vector3(0, 177, 14), Vector3(31, 16, 20), 20, 10)
	flow("532639", [[13, 182, 23, 10], [4, 173, 31, 8.6], [-9, 168, 32, 6.2], [-21, 162, 25, 4.8], [-27, 149, 21, 2.1], [-24, 144, 22, 0.18]], 12, 0.74)
	flow("532639", [[10, 178, 30, 5], [6, 169, 34, 3.9], [0, 163, 35, 2.2], [-9, 161, 33, 0.1]], 9, 0.68)
	flow("6f3543", [[12, 180, 30, 4], [3, 173, 36, 3.1], [-11, 169, 36, 1.5], [-22, 163, 28, 0.18]], 9, 0.55)
	flow("472535", [[11, 180, 24, 9], [18, 171, 27, 8], [26, 164, 20, 6.4], [31, 157, 8, 4], [34, 160, -1, 0.3]], 12)
	flow("532639", [[-24, 171, 8, 10], [-33, 155, 6, 8], [-39, 143, 2, 7], [-38, 131, 2, 6.35], [-36, 119, 11, 5], [-44, 113, 15, 3.2], [-50, 117, 13, 0.2]], 12, 0.78)
	flow("93414a", [[-35, 158, 10, 0.2], [-42, 145, 6.9, 1.25], [-41, 130, 6.9, 1.6], [-39, 119, 14.5, 0.89], [-46, 114, 17.1, 0.1]], 8, 0.55)
	for side in SIDES:
		flow("321d35", [[side * 21, 174, -2, 16], [side * 23, 154, -12, 14], [side * 18, 132, -18, 12], [side * 24, 111, -25, 10], [side * 36, 102, -28, 5], [side * 41, 108, -30, 0.3]], 12)
		flow("5f2d3b", [[side * 23, 175, 9, 11], [side * 31, 158, 5, 8], [side * 31, 149, -6, 6], [side * 26, 143, -13, 4], [side * 29, 133, -20, 0.3]], 10)
		flow("4b2939", [[side * 23, 167, 17, 7], [side * 29, 155, 17, 5.4], [side * 26, 145, 18, 3.6], [side * 27, 137, 19, 1.8], [side * 31, 135, 19, 0.16]], 10, 0.73)
		flow("8a4147", [[side * 29, 160, 19, 0.3], [side * 31, 154, 20, 1.1], [side * 28, 146, 20.1, 0.94], [side * 27, 138, 20.5, 0.1]], 7, 0.5)
	softness = 0.74
	witch_hat(IRIS, "a95141", GOLD, AQUA)
	plumes(GOLD)
	for side in SIDES:
		oval(GOLD, Vector3(30 * side, 137, 8), Vector3.ONE * 2.4, 7, 4)
		gem(AQUA, Vector3(30 * side, 130.6, 8), 2.3, 4.65)
	bind("handslot.l", true)
	sweep(BOOT, [[0, -21, 0, 3.8], [0, 42, 0, 2.8], [0, 50, 0, 5]])
	for ring in [-18, 13, 37]:
		sweep(GOLD, [[0, ring, 0, 4.3], [0, ring + 2.4, 0, 4.3]], 10)
	flow(BRASS, [[0, 14, 3, 1], [3, 20, 0, 1], [0, 25, -3, 1], [-3, 30, 0, 1], [0, 36, 3, 1]], 6)
	sweep(GOLD, [[0, 42, 0, 5], [0, 45, 0, 6.4], [0, 49, 0, 5.3]], 10)
	for side in SIDES:
		flow(GOLD, [[0, 48, 0, 4.5], [side * 10, 54, 0, 3.3], [side * 13, 63, 0, 2.3], [side * 11, 71, 0, 0.35]])
		gem(BERRY, Vector3(side * 10, 54, 2), 2.6, 4)
	gem(AQUA, Vector3(0, 66, 0), 7.4, 14)
	gem(GOLD, Vector3(0, 53, 0), 5, 7)
	star(Vector3(0, 54, 4), 6.7, BERRY)
	gem(GOLD, Vector3(0, -22, 0), 5, 7)
	bind("chest")
	cloth = true
	frame = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.31), Vector3(-4, 69, -47))
	star(Vector3(0, 0, 2), 16, BERRY)

func moss_rogue() -> void:
	grip_radius = 3.0
	_raised_hem = true
	suit("265355", "144c47", CARAMEL, "358675", BOOT)
	face("d48c64bf", "312133", -2.0, -1.3, 3.1)
	eye(-1, "ff9b23", 7.35, 3.15, 1.86, Vector2(-0.88, 0.22), 2.5)
	eye(1, "ffbc34", 7.75, 3.66, 1.54, Vector2(-0.88, 0.22), 2.1)
	stroke("351928", [[-21, 157.4, 0.08], [-16, 158.4, 1.06], [-10, 156, 1.52], [-5, 154, 0.63]], 0.49, Vector2(3.9, -1.4))
	stroke("351928", [[4.8, 155, 0.62], [9.5, 157.4, 1.46], [14, 159.1, 1.04]], 0.48, Vector2(-2.2, -0.2))
	stroke("351928", [[15.8, 159.1, 0.87], [21, 157.6, 0.1]], 0.48, Vector2(-0.2, 0.6))
	stroke("ffc897bf", [[18.1, 164, 0.07], [14.7, 159.2, 0.68], [11.4, 153.2, 0.14]], 0.58)
	stroke("ffc897bf", [[9.5, 145.4, 0.74], [6, 138.9, 0.1]])
	for side in SIDES:
		stroke("6e3238bf", [[side * 10, 144.1, 0.06], [side * 16.4, 145.2, 0.44], [side * 20.2, 148, 0.14]])
		flow("392131", [[side * 21, 172, 20, 7], [side * 25, 158, 21, 5], [side * 23, 148, 25, 2.6], [side * 20, 141, 27, 0.16]], 9, 0.66)
	flow("472237", [[19, 173, 21, 8], [7, 169, 30, 8.4], [-6, 165, 33, 5.3], [-17, 162, 28, 3], [-23, 157, 27, 0.18]], 10, 0.75)
	flow("b56648", [[8, 173, 35, 1.6], [-3, 167, 37, 2.45], [-14, 164, 33, 1.6], [-21, 161, 29, 0.1]], 8, 0.61)
	flow("753538", [[-20, 173, 21, 4], [-9, 167, 32, 4.6], [-4, 160, 35, 2.8], [-4.7, 153.1, 35.6, 0.15]], 10, 0.82)
	flow("382135", [[14, 172, 27, 4.8], [6, 165, 33, 3.7], [3, 159, 35, 1.6], [-1, 156, 35, 0.14]], 8)
	hood(EMERALD, "84cf88")
	turn("1c343e", [[114, 22, 25, 0, 4], [119, 26, 32, 0, 5], [127, 28, 33, 0, 5], [136, 30, 33, 0, 5], [139, 29, 32, 0, 5]], 24, 0, _mask)
	turn("336059", [[136.6, 30.1, 33.6, 0, 5], [139.5, 29.5, 32.6, 0, 5]], 24, 0, _mask, false)
	flow("31524c", [[-21, 132, 29, 1.1], [-9, 130, 38, 1.3], [0, 128, 41.4, 1.1], [7, 127, 39.5, 1], [19, 127, 30, 0.6]], 7)
	for stitch in 3:
		var offset := 4 * stitch
		sweep(CARAMEL, [[8 + offset, 126 + offset, 38.6 - offset * 0.4, 0.76], [13 + offset, 125 + offset, 35.8 - offset * 0.6, 0.7]], 6)
	flow(EMERALD, [[-1, 189, -8, 8], [-9, 201, -20, 11], [-19, 202, -34, 8], [-21, 193, -47, 5], [-18, 184, -56, 1.1]])
	flow("a6df65", [[19, 171, 37, 1], [33, 185, 32, 6.3], [39, 200, 21, 7.8], [40, 211, 13, 3.5], [37, 218, 7, 0.2]], 9, 0.42)
	flow("4d9d59", [[19, 171, 37, 1], [33, 185, 35, 1.4], [39, 200, 25, 1.1], [39, 212, 13, 0.16]], 7)
	oval(BRASS, Vector3(24, 177, 38), Vector3(6, 6, 4), 11)
	gem("97d87f", Vector3(24, 177, 42), 3.5, 5)
	_baldric()
	bind("chest")
	cloth = true
	sweep(BOOT, [[-19, 56, -44, 7], [18, 110, -31, 11]], 10)
	sweep(LEATHER, [[-16, 60, -43, 7.8], [-12, 66, -42, 8.6]], 10)
	sweep(BRASS, [[-20, 55, -44, 7.8], [-18, 58, -43, 8.1]], 10)
	sweep(CARAMEL, [[13, 102, -33, 11.6], [17, 109, -31, 12]], 10)
	for arrow in 3:
		var offset := 6 * arrow
		sweep(CARAMEL, [[12 + offset, 103, -32, 1.2], [25 + offset, 126, -33, 1.2]], 6)
		sweep("d0de88", [[20 + offset, 119, -33, 2.2], [30 + offset, 133, -34, 3]], 4)
	bind("handslot.l", true)
	turn(BOOT, [[-14, 3], [13, 3]], 8)
	turn(GOLD, [[11, 9, 4], [15, 9, 4]], 8)
	plate(SILVER, [[-5, 15], [6, 15], [8, 38], [0, 53], [-5, 37]], 2.5, 5, 0.35)
	plate(EMERALD, [[-1.6, 17], [2, 17], [3, 35], [0, 44]], 2.8, 1)

func _hem(point: Vector3, angle: float) -> Vector3:
	if _raised_hem:
		point.y = lerpf(point.y, 70.0, 0.56 * exp(-pow((angle - 1.36) / 0.65, 2)))
	return super._hem(point, angle)

func _baldric() -> void:
	bind("spine")
	var leather: Array[PackedVector3Array] = []
	var lining: Array[PackedVector3Array] = []
	for span in [
		[Vector3(-24, 69, 19.5), Vector3(-15, 63, 23)],
		[Vector3(-20, 75, 14), Vector3(-11, 69, 20.4)],
		[Vector3(-15, 82, 14.5), Vector3(-6, 75.5, 17.3)],
		[Vector3(-9, 88, 19.5), Vector3(-1, 80.5, 18)],
		[Vector3(-3, 94.5, 22.1), Vector3(5, 87, 19)],
		[Vector3(2, 100, 22), Vector3(10, 93, 19.9)],
		[Vector3(8, 107, 19.2), Vector3(16, 100, 17.5)],
		[Vector3(12, 114, 16), Vector3(21, 108, 13)]
	]:
		var left: Vector3 = span[0]
		var right: Vector3 = span[1]
		lining.append(PackedVector3Array([left, right, right + Vector3.FORWARD * 1.8, left + Vector3.FORWARD * 1.8]))
		leather.append(PackedVector3Array([
			left, left.lerp(right, 0.09) + Vector3.BACK, left.lerp(right, 0.5) + Vector3.BACK * 1.8,
			left.lerp(right, 0.91) + Vector3.BACK, right
		]))
	_loft(BOOT, lining, true, true)
	_loft(LEATHER, leather, false, false)
	frame = Transform3D(Basis(Vector3.BACK, -0.79) * Basis(Vector3.RIGHT, 0.24) * Basis(Vector3.UP, 0.23), Vector3(1, 91, 22.6))
	for side in SIDES:
		sweep(BRASS, [[side * 5.85, -4.7, 0, 1], [side * 5.85, 4.7, 0, 1]], 7)
		sweep(GOLD, [[-5.8, side * 4.7, 0, 1.05], [5.8, side * 4.7, 0, 1.05]], 7)
	sweep(GOLD, [[0, 0, 0.3, 0.85], [0, 4.8, 0.9, 0.79]], 7)
	frame = Transform3D(Basis(Vector3.UP, -0.22) * Basis(Vector3.BACK, 0.13), Vector3(-22, 59, 20))
	turn("763b32", [[-10, 7, 4], [-8, 10.3, 6.5], [-4, 11.6, 7.3], [3, 11, 7], [8, 10, 5]], 16, 0, _pouch)
	turn(LEATHER, [[1.8, 12, 8], [2.5, 12.5, 8.5], [7.1, 11.6, 7.7], [9.4, 10, 6.2], [10, 8, 4.7]], 16, 0, _pouch)
	turn(CARAMEL, [[2.9, 12.55, 8.57], [3.6, 12.46, 8.5]], 16, 0, _pouch, false)
	plate(BOOT, [[-2.7, 4], [2.7, 4], [2.7, -5], [0, -7], [-2.7, -5]], 9.2, 4)
	oval(GOLD, Vector3(0, -1.5, 9.2), Vector3(2.2, 2.2, 1.2), 9, 5)

func _pouch(point: Vector3, angle: float) -> Vector3:
	point.x *= 1.0 + 0.35 * cos(angle) ** 2
	point.z *= 1.0 + 0.35 * sin(angle) ** 2
	point.y -= 6.4 * maxf(0.0, cos(angle)) ** 2 * smoothstep(0.0, 1.8, point.y) * smoothstep(8.0, 3.6, point.y)
	return point

func _mask(point: Vector3, angle: float) -> Vector3:
	var center := pow(maxf(0, cos(angle)), 10)
	point.z += (2.6 + 0.9 * smoothstep(128.0, 139.0, point.y)) * center
	point.y += (4.4 * center - 1.6) * smoothstep(116.0, 138.0, point.y) - 0.8 * sin(angle * 3)
	return point

func dawn_knight() -> void:
	grip_radius = 3.5
	suit(STEEL_BLUE, ROYAL, GOLD, IRON, STEEL, Cut.PLATE, 44, 1)
	bind("head")
	turn("171326", [[118, 16, 23], [133, 31, 31], [150, 33, 35], [163, 34, 36], [180, 33, 35]], 24)
	turn(STEEL, [[114, 13, 16, 0, 15], [121, 24, 21, 0, 12], [139, 32, 31, 0, 5], [142, 31, 30, 0, 5]], 24, 0, _bevor)
	turn(GOLD, [[140.2, 32, 31, 0, 5], [142, 31.5, 30.5, 0, 5]], 24, 0, _bevor, false)
	for side in SIDES:
		_dawn_eye(side)
		for slot in 3:
			var offset: float = side * (0.18 + 0.237 * slot)
			frame = Transform3D(Basis(Vector3.UP, offset), Vector3(0, 2.45 * slot, 4.6 - 1.13 * slot))
			plate("2e354e", [[-1.6, 124], [0, 122], [1.6, 124], [1.8, 135], [0, 137], [-1.8, 135]], 34, 6)
		frame = Transform3D.IDENTITY
	plate(BRASS, [[0, 116], [-4, 138], [0, 142], [4, 138]], 40.3, 9.5, 0.48)
	turn(IRON, [[118, 26, 23], [126, 34, 30], [141, 37, 34], [162, 38, 36], [180, 34, 32]], 22, 0.79)
	turn(STEEL, [[162, 38, 35], [178, 39, 36], [187, 36, 34], [195, 30, 29], [201, 21, 20], [205, 8, 8]], 24)
	expression_motion = func(point: Vector3) -> Vector3:
		var hinge := smoothstep(0.0, 38.0, point.z) * smoothstep(181.0, 162.0, point.y)
		return Vector3(0, 5.3, 0.9) * hinge
	turn(IRON, [[160, 38.5, 36.5], [164, 40, 38], [181, 39, 37]], 24, 0, _visor)
	turn(SILVER, [[162, 40, 39], [165, 41, 40], [178, 40, 39], [182, 38.5, 38]], 24, 0, _visor)
	turn(BRASS, [[161, 40.3, 39.5], [163.7, 41.5, 40.5]], 24, 0, _visor, false)
	for side in SIDES:
		for slot in range(3):
			var offset: float = side * (0.17 + 0.242 * slot)
			var shift := 2.4 * slot
			frame = Transform3D(Basis(Vector3.UP, offset), Vector3(0, shift, 0))
			plate(IRON, [[-2.6, 162], [0, 160], [2.6, 162], [2.2, 173], [0, 175], [-2.2, 173]], 40.5, 4)
		frame = Transform3D.IDENTITY
	flow(GOLD, [[0, 159, 40, 1.4], [0, 181, 39, 4], [0, 203, 16, 5], [0, 205, -8, 4], [0, 184, -36, 3]], 8)
	expression_motion = Callable()
	for side in SIDES:
		frame = Transform3D(Basis(Vector3.UP, side * 0.98), Vector3(side * 29, 148, 18))
		plate(STEEL, [[-side * 6, 23], [side * 14, 19], [side * 9, -17], [-side * 9, -27], [-side * 5, -5]], 4, 11, 0.22)
		plate(STEEL_BLUE, [[-side * 5, 13], [side * 8, 12], [side * 5, -14], [-side * 6, -20]], 4.6, 5, 0.25)
		gem(GOLD, Vector3(0, -4, 4), 3.3, 7)
		frame = Transform3D.IDENTITY
		oval(BRASS, Vector3(38 * side, 170, 2), Vector3(6, 10, 10), 12, 8)
		oval(GOLD, Vector3(43 * side, 170, 2), Vector3(4, 6, 6))
		flow(SILVER, [[side * 17, 180, 34, 3.2], [side * 16, 193, 24, 3], [side * 10, 203, 5, 2.7], [side * 11, 200, -19, 3], [side * 17, 181, -33, 3]], 8)
	gem(SCARLET, Vector3(0, 178, 43), 3.9, 6)
	turn(BRASS, [[201, 8], [205, 9], [210, 8], [213, 10]], 12)
	flow(SCARLET, [[0, 209, 0, 6], [-3, 222, -4, 11], [-9, 228, -21, 13], [-15, 223, -40, 11], [-22, 201, -57, 6], [-29, 195, -65, 0.22]], 12)
	flow("f16c55", [[-4, 215, 8, 0.25], [-11, 228, 0, 4], [-19, 233, -22, 4.6], [-25, 225, -44, 3.6], [-28, 208, -58, 0.22]], 9)
	_dawn_shield()

func _dawn_eye(side: int) -> void:
	var rows: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	for sample in 21:
		var phase := side * (sample * 0.1 - 1.0)
		var lateral := 13.2 + 9.6 * phase
		var center := 151.1 + 2.8 * phase + side * 0.36
		var depth := 36.1 * sqrt(1.0 - pow(lateral / 33.0, 2))
		var arch := 1.0 - phase * phase
		var lower := center - 3.65 * arch * (1.0 - 0.42 * phase)
		var upper := center + (3.3 - side * 0.46) * arch
		for row in rows.size():
			rows[row].append(Vector3(lateral * side, lerpf(lower, upper, row * 0.5), depth))
	lid_motion = func(point: Vector3) -> Vector3:
		var phase := (absf(point.x) - 13.2) / 9.6
		return Vector3.UP * (150.3 + 2.8 * phase + phase * phase * 0.8 - point.y)
	pupil = Rect2(Vector2(side * 12.2, 151.2) - Vector2(3.8, 3.4), Vector2(7.6, 6.8))
	_loft("ff9c2720", rows, false, false)
	pupil = Rect2()
	lid_motion = Callable()

func _dawn_shield() -> void:
	bind("handslot.l", true)
	frame.basis *= Basis(Vector3.DOWN, Vector3.RIGHT, Vector3.BACK)
	turn(BOOT, [[-12, grip_radius], [12, grip_radius]], 12)
	for side in SIDES:
		sweep(BRASS, [[0, side * 10.4, 0, 3.7], [0, side * 13, 0, 4]], 10)
		sweep(IRON, [[0, side * 12.6, 0, 3.8], [0, side * 15, 2, 3.5], [0, side * 15, 11, 3.4], [0, side * 15, 14, 5.6]], 10)
		oval(BRASS, Vector3(0, side * 15, 13.4), Vector3(7, 6, 1.8), 12, 5)
	var outline := PackedVector2Array([
		Vector2(0, -38), Vector2(9, -32), Vector2(17, -24), Vector2(23, -15), Vector2(26.5, -5),
		Vector2(28, 6), Vector2(28, 21), Vector2(25, 24), Vector2(15, 25), Vector2(7, 27), Vector2(0, 31)
	])
	for index in range(outline.size() - 2, 0, -1):
		outline.append(outline[index] * Vector2(-1, 1))
	var previous := PackedVector3Array()
	for band in [
		[0.32, 14.2, BOOT], [0.65, 14.2, BOOT], [0.87, 14.2, BOOT], [0.91, 13.1, IRON],
		[0.97, 13.1, STEEL], [1.0, 14.4, STEEL], [1.0, 19.2, IRON], [0.956, 21.3, SILVER],
		[0.875, 21.3, STEEL], [0.84, 19.1, IRON], [0.81, 19.6, GOLD], [0.785, 18.8, BRASS],
		[0.68, 18.8, "213a72"], [0.5, 18.8, ROYAL], [0.27, 18.8, ROYAL]
	]:
		var ring := PackedVector3Array()
		for corner in outline:
			var point := corner * float(band[0])
			ring.append(Vector3(point.x, point.y, band[1] - _bow(point.x, point.y)))
		if previous.is_empty():
			for index in ring.size():
				_triangle(Vector3(0, 0, 14.2), ring[index - 1], ring[index], Color(BOOT))
		else:
			_loft(band[2], [previous, ring], true, false)
		previous = ring
	for index in previous.size():
		_triangle(Vector3(0, 0, 18.8), previous[index], previous[index - 1], Color(ROYAL))
	var shield := frame
	for side in SIDES:
		for corner in [2, 4, 7]:
			var point := outline[corner] * 0.916
			oval(GOLD, Vector3(side * point.x, point.y, 21.2 - _bow(point.x, point.y)), Vector3(1.43, 1.43, 1.12), 8, 4)
		frame = shield * Transform3D(Basis(Vector3.UP, side * 0.24), Vector3(0, 0, 1.4))
		plate(GOLD, [[side * 2, 5], [side * 15, 15], [side * 13, 8], [side * 6, 3], [side * 12.4, 5.8], [side * 10, 0], [side * 1, -8]], 21.4, 4, 0.26)
		frame = shield
	plate(GOLD, [[0, 21], [4.1, 9], [0, 4], [-4.1, 9]], 21.3, 4, 0.47)
	plate(GOLD, [[0, -24], [5.4, -4], [-5.4, -4]], 21.3, 4, 0.46)
	gem(SCARLET, Vector3(0, 2, 24.1), 4.6, 6.5)
	frame *= Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 2, 0))
	turn(BRASS, [[18, 9.5], [21.8, 10.2], [22.6, 9.4]], 16)
	turn(GOLD, [[22.6, 9.4], [23.9, 8.3], [24.35, 7], [23.9, 6.5]], 16)

func _bow(across: float, height: float) -> float:
	return 0.009 * across * across + 0.0016 * height * height

func _bevor(point: Vector3, angle: float) -> Vector3:
	point.y += 8.0 * absf(sin(angle))
	point.z += 4.0 * pow(maxf(0, cos(angle)), 7)
	return point

func bear_barbarian() -> void:
	grip_radius = 3.85
	suit(TAN, FUR, BONE, TAN, TAN, Cut.PELT, 51, 3)
	face(TAN, "622f2a", 7.8, 1.5, 3.6, false)
	for side in SIDES:
		eye(side, "ce702e", 6.4, 3.4, -0.7, Vector2(0.44, -0.45))
		stroke("58232b", [[4 * side, 156, 1.1], [9 * side, 158 - side, 2.45], [16 * side, 158 - side, 2.1], [22 * side, 154, 0.15]], 0.42, Vector2(-3.7, 2.3))
	oval("c16547bf", Vector3(0, 141, 35), Vector3(6.7, 4.3, 4.8), 13, 7)
	oval(FUR, Vector3(0, 178, -4), Vector3(42, 34, 41), 18, 10)
	oval("653637", Vector3(0, 175, 30), Vector3(25, 11, 15), 14)
	oval("bc7852", Vector3(0, 179, 36), Vector3(22, 11, 16), 16, 8)
	plate("2e202c", [[-10, 186], [-7, 190], [7, 190], [10, 186], [4, 179], [0, 177], [-4, 179]], 54, 12, 0.21)
	for side in SIDES:
		oval(FUR, Vector3(side * 31, 203, -8), Vector3(14, 15, 10), 12, 8)
		oval("452732", Vector3(side * 31, 203, -1), Vector3(9, 9, 5))
		oval(INK, Vector3(side * 17, 190, 30), Vector3(5, 4, 4.7), 12, 6)
		oval("f3bb6b", Vector3(side * 17, 190, 34), Vector3.ONE * 1.8, 8, 4)
		flow("5e3334", [[side * 10, 190, 33, 1.8], [side * 17, 194, 30, 4], [side * 26, 196, 23, 4.4], [side * 30, 192, 16, 1.2]], 9)
		flow(IVORY, [[side * 17, 174, 42, 3.6], [side * 17, 166, 44, 2.5], [side * 14, 159, 43, 0.27]], 9)
		flow(FUR, [[side * 37, 118, 0, 0.4], [side * 35, 136, 0, 10], [side * 32, 163, 2, 12], [side * 27, 180, 7, 14]], 11)
		for tuft in range(5):
			var start := 181 - 7 * tuft
			flow("643332" if tuft % 2 == 0 else FUR, [[side * 29, start, 8, 9], [side * 38, start - 9, 11, 7], [side * (48 - tuft), start - 14, 10, 0.25]], 8)
		flow("773c30", [[side * 13, 118, 26, 4], [side * 21, 133, 21, 8], [side * 28, 154, 12, 7]], 10)
		flow("773627", [[side * 17, 132, 24, 8], [side * 20, 118, 23, 7], [side * 15, 105, 26, 0.3]], 10)
		flow("aa5433", [[side * 1, 136, 33, 3], [side * 7, 136, 36, 5], [side * 15, 132, 33, 4], [side * 20, 134, 31, 3], [side * 22, 138, 29, 0.3]], 10)
	turn("8c432d", [[94, 1, 2, 0, 31], [101, 9, 8, 0, 30], [109, 12, 10, 0, 27], [117, 18, 12, 0, 24], [127, 24, 14, 0, 20], [134, 22, 13, 0, 19]], 14)
	turn(BRASS, [[103, 10, 10, 0, 30], [108, 13, 11, 0, 28]], 12)
	flow("b86139", [[-6, 128, 33, 2], [-3, 117, 35, 3], [-5, 110, 36, 1.3]], 8)
	for petal in 6:
		var angle := TAU * petal / 6.0
		oval(IVORY, Vector3(19 - 4.4 * sin(angle), 122 + 4.4 * cos(angle), 30), Vector3(2.15, 3.6, 1.7), 8, 4, angle)
	oval("ffad30", Vector3(19, 122, 32), Vector3(3.2, 3.1, 2.1))
	bind("spine")
	flow(BOOT, [[-26, 70, 13, 7], [0, 92, 23, 8], [26, 115, 13, 9]], 10, 0.54)
	for tuft in 5:
		sweep(FUR, [[26 + tuft * 5, 92 + tuft, 17 - tuft * 5, 1], [25 + tuft * 4, 104, 15 - tuft * 5, 9], [21 + tuft * 4, 111, 14 - tuft * 5, 8]], 9)
	for tooth in range(3):
		sweep(BONE, [[11 + tooth * 4, 99 + tooth * 3, 24 - tooth, 3.5], [12 + tooth * 5, 91 + tooth * 2, 24 - tooth, 0.45]], 6)
	gem(GOLD, Vector3(2, 93, 28), 6, 8)
	bind("handslot.l", true)
	flow(BOOT, [[-5, -26, 0, 4.8], [0, -8, 0, 3.8], [0, 21, 0, 3.9], [-3, 54, 0, 5]], 10)
	for ring in [-15, 12, 17, 29]:
		sweep(CARAMEL, [[0, ring, 0, 4.9], [0, ring + 3, 0, 4.9]], 9)
	plate(STEEL, [[-13, 36], [7, 31], [20, 17], [26, 28], [28, 41], [20, 57], [10, 51], [-17, 48]], 5, 10, 0.22)
	for face in 2:
		frame.basis *= Basis(Vector3.UP, PI)
		var side := 1 if face == 1 else -1
		plate(IRON, [[-9 * side, 38], [8 * side, 33], [18 * side, 24], [19 * side, 49], [-10 * side, 46]], 6, 4)
		gem(BRASS, Vector3(0, 41, 6), 6, 9)

func sun_alchemist() -> void:
	grip_radius = 3.5
	suit(SUN, "246477", BRASS, "ffc451", LEATHER, Cut.TUNIC, 44)
	face("f0aa78bf", "87352b", -2.5, -0.65, 4.6)
	eye(-1, "73df78", 7.05, 4.08, 0.49, Vector2(0.75, 0.2), 1.42)
	eye(1, "91eb63", 6.97, 3.42, 0.9, Vector2(0.75, 0.2), 1.73)
	stroke("772533", [[-21, 156.5, 0.1], [-16.1, 159.8, 0.83], [-12, 160.4, 1.3], [-6.6, 159.2, 0.69]], 0.44, Vector2(1.8, -2.2))
	stroke("772533", [[5, 154.5, 0.69], [12.6, 157.4, 1.36], [16, 157.2, 0.75], [20.4, 155.2, 0.1]], 0.44, Vector2(5.2, 0.9))
	for freckle in [[-20, 140, 0.52], [-16.8, 139.4, 0.68], [-15, 142, 0.42], [-12.4, 140.5, 0.49], [-10.2, 138.6, 0.55], [-6.3, 141.3, 0.42], [5.4, 142.1, 0.59], [9.4, 139.3, 0.5], [11.6, 141.8, 0.58], [15.1, 140.3, 0.37]]:
		spot("9a402cbf", freckle[0], freckle[1], freckle[2], freckle[2])
	stroke("ae4a37bf", [[-3.1, 139.8, 0.06], [-1, 138.4, 0.64], [1, 138.5, 0.47], [3, 139.2, 0.08]])
	stroke("ffc183bf", [[-1.6, 141.7, 0.08], [-0.6, 142.1, 0.44], [1.5, 141.9, 0.1]])
	stroke("af3b32bf", [[-6.1, 131.4, 0.1], [0.8, 130.2, 1.21], [4, 130.8, 0.89], [8, 134.2, 0.13]], 0.43, Vector2(-1.2, -3.2))
	stroke("612235bf", [[-6.4, 131.5, 0.07], [-1.4, 131.5, 0.6], [2.4, 131.7, 1.02], [5, 132.4, 0.67], [8.2, 134.6, 0.14]], 0.64, Vector2(-0.2, -3.8))
	stroke("ffedc5", [[1.1, 132.1, 0.17], [3.1, 132.4, 0.41], [5.7, 133.1, 0.06]], 0.83, Vector2(-0.2, -3.8))
	stroke("593435bf", [[14, 135.7, 0.09], [18, 138.7, 1.16], [22, 141.1, 0.76]])
	stroke("774033bf", [[16.1, 134.1, 0.12], [20.1, 136.6, 0.57], [22.2, 138.2, 0.21]])
	spot("52363abf", 13.9, 136.9, 0.54, 0.63)
	flow("b44925", [[-16, 177, 19, 12], [-9, 171, 28, 9.2], [4, 165, 33, 6], [15, 162, 31, 4.2], [23, 157, 24, 0.2]], 11, 0.76)
	flow("f18a38", [[-8, 171, 36, 1], [2, 165, 37.6, 2.2], [15, 162, 34, 0.26]], 8, 0.65)
	flow("ae4025", [[-3, 173, 28, 6.6], [3, 163.5, 36, 4.3], [3.5, 157, 37, 2.5], [-0.4, 154.6, 36, 1.5], [-2.4, 157.8, 35, 0.15]], 10, 0.77)
	flow("c8552a", [[-4, 177, 28, 7], [-12, 170, 30, 6], [-22, 165, 22, 5], [-27, 153, 21, 3.2], [-23, 147, 24, 0.14]], 10)
	turn(LEATHER, [[169, 36, 34], [178, 37, 34], [190, 33, 32], [198, 27, 24], [203, 18, 16], [205, 5, 6]], 22)
	turn(BOOT, [[171, 37, 35], [180, 38, 35]], 22)
	flow(CARAMEL, [[0, 186, 30, 2.4], [0, 202, 19, 2.8], [0, 205, 0, 3.2], [0, 199, -20, 2.5], [0, 176, -35, 2.7]], 7)
	sweep(BRASS, [[-10, 179, 36, 3.2], [10, 179, 36, 3.2]])
	for side in SIDES:
		oval("9f4227", Vector3(34 * side, 141, -16), Vector3(18, 23, 19), 14, 8)
		for lock in 3:
			flow("d36632" if lock % 2 == 0 else "bc502b", [[side * 26, 155 - lock * 5, -12, 8], [side * 38, 157 - lock * 5, -13 + lock * 5, 10.1], [side * 47, 150 - lock * 6, -12, 8.6], [side * 45, 136 - lock * 5, -17, 5], [side * 36, 132 - lock * 5, -19, 0.3]], 9)
		flow("b94a28", [[side * 23, 170, 13, 9], [side * 28, 155, 16, 6], [side * 25, 143, 18, 4.2], [side * 30, 132, 16, 2.8], [side * 35, 135, 16, 1.8], [side * 33, 139, 16, 0.15]], 10)
		flow("e87a35", [[side * 31, 161, 19, 0.2], [side * 29, 151, 21.3, 1.2], [side * 26, 143, 22, 0.82], [side * 28, 136, 20, 0.16]], 7, 0.6)
		oval(BRASS, Vector3(side * 36, 175, 0), Vector3(4, 7, 7))
		gem(GOLD, Vector3(side * 29, 130, 10), 3.6, 6)
		oval(BOOT, Vector3(16 * side, 179, 31), Vector3(16, 16, 12), 12, 6)
		oval(GOLD, Vector3(16 * side, 180, 37), Vector3(14, 14, 9), 12, 6)
		oval("34babb80", Vector3(16 * side, 181, 41), Vector3(11, 11, 7), 12, 6)
		oval("b0fbec", Vector3(16 * side - 3, 185, 47), Vector3(3.1, 4.5, 1.8), 7, 4, -0.6)
	bind("spine")
	plate(LEATHER, [[-14, 99], [14, 99], [20, 77], [-20, 77]], 24, 10)
	for side in SIDES:
		sweep(BOOT, [[side * 11, 97, 23, 3.4], [side * 21, 112, 16, 3.4]], 5)
	gem(GOLD, Vector3(0, 88, 25), 6, 8)
	for side in SIDES:
		var offset: float = side * 22
		var potion := "9ef83b00" if side == -1 else "49d9dd00"
		oval(potion, Vector3(offset, 61, 21), Vector3(7.5, 9, 7), 8, 5)
		turn(BRASS, [[66, 6, 6, offset, 21], [71, 5, 5, offset, 21]], 8)
		turn(CARAMEL, [[71, 3, 3, offset, 21], [75, 4, 4, offset, 21]], 8)
	bind("chest")
	cloth = true
	frame.basis = Basis(Vector3.UP, PI)
	plate(LEATHER, [[-22, 62], [22, 62], [24, 98], [15, 106], [-16, 106], [-24, 98]], 46, 22)
	plate(CARAMEL, [[-23, 98], [23, 98], [19, 86], [0, 79], [-19, 86]], 48, 7)
	oval(GOLD, Vector3(0, 85, 49), Vector3(5, 5, 2), 8, 4)
	sweep(IVORY, [[-30, 104, 35, 6], [30, 104, 35, 6]], 10)
	for side in SIDES:
		sweep(BOOT, [[side * 15, 104, 35, 7], [side * 20, 104, 35, 7]])
	bind("handslot.l", true)
	turn(BRASS, [[-14, 5.8], [-11, 4.7], [-8, 3.5], [10, 3.5], [13, 6], [17, 5.4]], 12)
	turn("24997f80", [[15, 5.5], [19, 10], [25, 13], [31, 14], [39, 11], [44, 5.2]], 16)
	turn("65f2b600", [[19, 10.3], [25, 13.5], [31, 14.4], [34, 13.9]], 16)
	turn(GOLD, [[15, 6.7], [18, 10.5], [20, 11.6]], 16)
	turn(GOLD, [[42, 7.8], [44, 6.7], [49, 6.7]], 12)
	turn(LEATHER, [[48, 4.5], [54, 6.0]], 10)
	oval("efffd9", Vector3(-5, 37, 10), Vector3(2.4, 3.6, 1.7), 8, 5, -0.5)
	for side in SIDES:
		flow(BRASS, [[0, 16, 0, 2.4], [side * 13, 21, 0, 2], [side * 15, 30, 0, 1.8], [side * 12, 39, 0, 1.7], [side * 6, 44, 0, 1.8]], 7)

func storm_bard() -> void:
	grip_radius = 3.5
	suit(SCARLET, ROYAL, GOLD, "89294f", BOOT)
	face("af694fbf", "584357", -3.15, -1.5, 5.3)
	for side in SIDES:
		eye(side, "74c5ff", 7.58, 3.42 - 0.24 * side, 1.4, Vector2(-0.61, 0.37), 3.4)
		stroke("6f3145bf", [[side * 5, 151, 0.07], [side * 12, 153.5, 0.38], [side * 20, 152.8, 0.08]])
		stroke("54253abf", [[side * 12, 145, 0.06], [side * 17, 146.2, 0.52], [side * 19.8, 149.6, 0.21]])
	stroke("3d2031", [[-21, 156, 0.1], [-14.4, 160.2, 0.89], [-9.4, 160.6, 1.18], [-5.7, 159.8, 0.52]], 0.5, Vector2(-5.4, 1.2))
	stroke("3d2031", [[5.2, 155.4, 0.63], [14, 157.4, 1.2], [17.5, 156.9, 0.79], [21, 154.4, 0.1]], 0.5, Vector2(-1.7, 1.9))
	stroke("793344bf", [[-2.6, 140.3, 0.07], [-1, 138, 0.55], [1.1, 137.6, 0.52], [3.8, 138.8, 0.13]])
	stroke("ca4258bf", [[-8.8, 133.5, 0.2], [-5, 131.1, 0.82], [0.1, 129.5, 1.69], [3.6, 129.8, 1.1], [6.5, 131.2, 0.1]], 0.48, Vector2(0.9, -2.4))
	stroke("5b142ebf", [[-9.2, 134.1, 0.2], [-5, 132.1, 0.74], [-1.5, 131.9, 1.05], [0.6, 131.2, 0.84], [2.6, 131.6, 0.86], [6.8, 131.6, 0.09]], 0.69, Vector2(0.6, -2.45))
	spot("321731bf", 9.3, 134.2, 0.81, 0.84)
	stroke("ffcf6280", [[16, 144.4, 0.05], [15, 140.1, 1.58], [14.7, 135.4, 0.04]])
	stroke("ffcf6280", [[11.2, 140.4, 0.07], [15.1, 140.1, 1.27], [19, 140.3, 0.1]], 0.56)
	flow("af8c91", [[-21, 177, 18, 11], [-10, 178, 26, 11], [10, 170, 26, 11], [23, 164, 19, 7], [28, 152, 15, 2]], 12)
	flow("f3d9bb", [[-15, 178, 28, 6], [-2, 169.6, 34, 7], [12, 164.1, 32, 4.6], [25, 167, 25, 0.26]], 12, 0.69)
	flow("fff0d6", [[-15, 175, 31, 2], [-3, 171, 38, 2.2], [10, 166, 35.5, 1.35], [21, 165, 29, 0.06]], 8, 0.56)
	flow("d8b8b2", [[-13, 179, 28, 5], [-6, 166, 34.4, 3.9], [2, 159, 35.5, 2.3], [10, 158.2, 34.4, 0.12]], 10, 0.66)
	flow("f9dcbc", [[-8, 178, 26, 7], [-19, 169, 25, 6], [-26, 158, 20.4, 5], [-25, 146, 21, 3.7], [-20, 138, 25, 1.8], [-22, 133, 25, 0.15]], 10, 0.76)
	for side in SIDES:
		for lock in 3:
			var height := 176 - 9 * lock
			flow(["f3ddc1", "c6a3a0", "926f7b"][lock], [[side * 23, height, 12 - 5 * lock, 8], [side * 31, height - 11, 15 - 5 * lock, 9], [side * 34, height - 23, 14 - 5 * lock, 7], [side * 30, height - 31, 15 - 5 * lock, 4.5], [side * 35, height - 36, 18 - 5 * lock, 2], [side * 41, height - 33, 19 - 5 * lock, 0.2]], 10)
		gem(GOLD, Vector3(31 * side, 129, 14), 3.8, 7)
	turn(ROYAL, [[170, 35, 31], [181, 40, 36], [196, 35, 34, 3, -5], [203, 24, 24, 5, -6], [206, 12, 12, 6, -6]], 20)
	turn("243459", [[170, 34, 32], [171, 43, 40], [175, 51, 45], [185, 56, 49], [192, 57, 48], [192, 53, 45], [183, 51, 43], [175, 39, 35]], 36, 0, _tricorn, false)
	turn(BRASS, [[189, 57.6, 49.4], [192.2, 58, 49.2], [193, 56, 47.5], [192, 52, 44]], 36, 0, _tricorn, false)
	flow(SCARLET, [[-31, 190, 35, 2.3], [-40, 206, 30, 8], [-53, 222, 21, 10.5], [-64, 227, 12, 8.6], [-75, 223, 4, 4.3], [-80, 214, 0, 0.18]], 10, 0.47)
	flow("ffc467", [[-31, 190, 39, 1.6], [-39, 206, 34, 1.6], [-53, 222, 26, 1.1], [-64, 227, 16, 0.5], [-72, 224, 9, 0.1]], 7)
	oval(BRASS, Vector3(-30, 187, 38), Vector3(8, 9, 4), 12, 6)
	gem(SCARLET, Vector3(-30, 187, 42), 4, 6)
	bind("spine")
	for row in [83, 93, 103]:
		sweep(GOLD, [[-15, row, 18, 1], [0, row - 4, 23, 1], [15, row, 18, 1]], 5)
		for side in SIDES:
			oval(GOLD, Vector3(side * 15, row, 18), Vector3.ONE * 2.5, 6, 4)
	bind("chest")
	cloth = true
	frame.basis = Basis(Vector3.UP, PI) * Basis(Vector3.BACK, -0.57)
	frame.origin = Vector3(9, 77, -42)
	oval(LEATHER, Vector3(0, -7, 0), Vector3(20, 25, 10), 12)
	oval("eaa456", Vector3(0, -7, 6), Vector3(18, 23, 7), 12)
	oval(INK, Vector3(0, 0, 13), Vector3(6, 6, 1.5))
	turn(BOOT, [[8, 4, 3, 0, 8], [48, 4, 3, 0, 8], [56, 6, 4, 0, 8]], 8)
	for string in [-2, 0, 2]:
		sweep(GOLD, [[string, -17, 13, 0.6], [string, 53, 12, 0.6]], 4)
	bind("handslot.l", true)
	turn(BOOT, [[-18, 4], [-9, 3.5], [11, 3.5], [21, 5]], 10)
	turn(GOLD, [[-22, 4], [-18, 5], [-15, 5]], 10)
	turn(BRASS, [[11, 5], [15, 6], [20, 5], [28, 7], [37, 11], [43, 17]], 16)
	turn(GOLD, [[41, 16.5], [43, 18], [45, 18], [45, 15]], 16)
	turn(BOOT, [[22, 3], [36, 9], [44.8, 15]], 16, 0, Callable(), false)
	turn(SCARLET, [[20, 5.6], [23, 6.4], [26, 6.9]], 16)
	for loop in [0, 1]:
		flow(GOLD, [[-4, 14, 0, 1.6], [-15, 15, 0, 1.6], [-20, 24 + 3 * loop, 0, 1.6], [-14, 32 + 3 * loop, 0, 1.6], [-8, 31 + 3 * loop, 0, 1.6]], 8)

func _tricorn(point: Vector3, angle: float) -> Vector3:
	var rise := 0.35 + smoothstep(168.0, 194.0, point.y)
	point.y -= rise * (8.5 * cos(3 * angle) + 0.13 * point.x)
	point.z += rise * cos(2 * angle) * 2.6
	return point
