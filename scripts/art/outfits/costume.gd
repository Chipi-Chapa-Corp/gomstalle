extends "res://scripts/art/outfits/hands.gd"

enum Cut { TUNIC, PLATE, PELT, ROBE, MANTLE }

const SKIN := "f8b47cbf"
const PEACH := "ffd6abbf"
const TAN := "ce855bbf"

func suit(coat: String, cloak: String, trim: String, sleeve: String, glove: String, cut := Cut.TUNIC, hem := 47, bulk := 0) -> void:
	var armor := cut == Cut.PLATE
	bind("spine")
	turn(coat, [[54, 27 + bulk, 20], [65, 23 + bulk, 16], [76, 20 + bulk, 15], [84, 22 + bulk, 16, 0, 0.6], [97, 27 + bulk, 19, 0, 2], [108, 30 + bulk, 18, 0, 1], [116, 22 + bulk, 15], [122, 14, 12]], 22)
	if cut != Cut.PELT:
		var opening := 0.37 if cut == Cut.ROBE else (0.46 if cut == Cut.PLATE else 0.12)
		turn(LINING, [[hem + 3, 31 + bulk, 23], [52, 29 + bulk, 21], [65, 23 + bulk, 17]], 28, 0.0, _hem)
		turn(coat, [[hem, 38 + bulk, 30], [hem + 6, 37 + bulk, 29], [56, 30 + bulk, 23], [70, 23 + bulk, 17]], 38, opening, _hem)
		turn(trim, [[hem - 0.7, 38.5 + bulk, 30.5], [hem + 1.6, 38.5 + bulk, 30.5]], 38, opening, _hem)
		turn(trim, [[hem + 3.2, 38 + bulk, 30], [hem + 3.9, 38 + bulk, 30]], 38, opening, _hem)
	match cut:
		Cut.TUNIC:
			for seam in SIDES:
				flow(trim, [[seam * 5, 65, 16, 1.2], [seam * 6, 77, 15.6, 0.78], [seam * 6, 95, 20.5, 0.9], [seam * 4, 109, 18, 1.1]], 5)
			for height in [81, 92, 103]:
				oval(BRASS, Vector3(0, height, 17 if height == 81 else 20.3), Vector3(2.2, 2.2, 1.7), 9, 5)
		Cut.PLATE:
			for section in 3:
				var width := 23.8 + bulk + 2.45 * section
				var depth := 18.3 + 2.1 * section
				var height := 76 + 8 * section
				turn(coat, [[height - 2, width - 1.5, depth - 1], [height, width + 1.3, depth + 1.1], [height + 5, width, depth], [height + 9, width - 1, depth - 1]], 16, 0, _fauld)
				turn(IRON, [[height - 1.4, width + 0.2, depth + 0.7], [height + 0.2, width + 1.6, depth + 1.4]], 16, 0, _fauld, false)
			plate(trim, [[-26, 107], [26, 107], [22, 94], [0, 81], [-22, 94]], 26, 12, 0.25)
			plate(coat, [[-25, 106], [25, 106], [21, 97], [0, 85], [-21, 97]], 28, 8, 0.24)
			gem(trim, Vector3(0, 97, 29), 5, 8)
			frame = Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0, 59, 23))
			plate(cloak, [[-11, 0], [11, 0], [12, -24], [0, -36], [-12, -24]], 2, 6)
			plate(trim, [[-9, -18], [0, -23], [9, -18], [0, -27]], 2.7, 2)
			frame = Transform3D.IDENTITY
		Cut.PELT:
			turn(BOOT, [[hem, 39, 25], [66, 33, 22]])
			for tooth in range(-3, 4):
				var offset := 9 * tooth
				sweep(cloak, [[offset, 38 + 2 * absi(tooth), 23 - tooth * tooth, 0.45], [offset, 58, 21 - tooth * tooth, 8]], 6)
		Cut.ROBE:
			turn(LINING, [[62, 24 + bulk, 17.6], [75, 21 + bulk, 16], [82, 23 + bulk, 16.8], [88, 25 + bulk, 18.5]], 22)
			for side in SIDES:
				flow(trim, [[side * 9, 66, 17, 1.0], [side * 10, 79, 15.5, 1.3], [side * 14, 94, 18, 1.0], [side * 22, 111, 12, 2.1]], 7)
				for lace in [71, 77, 83]:
					sweep(CARAMEL, [[side * 6, lace, 17.1, 0.7], [0, lace + 3, 18.7, 0.8], [-side * 6, lace + 6, 18.7, 0.6]], 5)
			star(Vector3(0, 94, 22), 6.8, cloak)
			for side in SIDES:
				for angle in [0.61, 0.89, 1.17]:
					var location := _hem(Vector3(sin(angle) * side * 35, hem + 8.5, cos(angle) * 28), angle * side)
					gem(trim, location, 1.9, 3.3)
		Cut.MANTLE:
			turn(LINING, [[64, 25 + bulk, 18], [76, 22 + bulk, 17], [89, 27 + bulk, 19], [104, 31 + bulk, 22]], 20)
			for side in SIDES:
				flow(trim, [[side * 7, 64, 19, 1.5], [side * 14, 77, 15, 1.4], [side * 22, 94, 15, 1.5], [side * 29, 109, 13, 2]], 7)
			frame = Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, 60, 22))
			plate(cloak, [[-7, 0], [8, 0], [13, -27], [0, -42], [-14, -29]], 2, 6)
			plate(trim, [[0, -3], [3, -18], [9, -23], [2, -22], [0, -35], [-2, -22], [-9, -23], [-3, -18]], 3.2, 3)
			frame = Transform3D.IDENTITY
	var belt_width := 28 + bulk
	turn("462032", [[60, belt_width, 21], [63, belt_width, 21], [70, belt_width - 2, 20], [73, belt_width - 3, 19]], 24, 0, _belt)
	turn(LEATHER, [[62, belt_width + 0.5, 21.6], [68, belt_width - 1, 20.8], [71, belt_width - 1, 20.2]], 24, 0, _belt, false)
	oval(BRASS, Vector3(2, 64, 22), Vector3(8.7, 8.5, 3.1), 12, 6)
	oval(BOOT, Vector3(2, 64, 24), Vector3(6.6, 6.7, 2.0), 12, 5)
	gem(trim, Vector3(2, 64, 26), 3.5, 5.2)
	for rivet in [-15, -10, 13, 18]:
		oval(BRASS, Vector3(rivet, 64 + rivet * 0.14, 21.3 - rivet * rivet / 72.0), Vector3.ONE * 1.2, 8, 4)
	bind("hips")
	oval(INK, Vector3(0, 48, 0), Vector3(27, 18, 17))
	bind("chest")
	cloth = true
	var length := hem + 8 if cut == Cut.PELT else hem - 12
	turn(cloak, [[length, 51 + bulk, 24, -10, -31], [length + 13, 49 + bulk, 23, -8, -29], [75, 39 + bulk, 19, -4, -19], [107, 35 + bulk, 18, 0, -9], [121, 21, 19]], 36, 1.31, _cape)
	turn(trim, [[length - 1, 51.6 + bulk, 25, -10, -31], [length + 1.2, 51.5 + bulk, 25, -10, -31]], 36, 1.31, _cape)
	if armor:
		var original := frame
		frame.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.39)
		frame.origin = Vector3(-4, 73, -41)
		for side in SIDES:
			plate(trim, [[side * 4, 4], [side * 23, 11], [side * 14, -1], [side * 5, -4]], 3, 6)
		gem(trim, Vector3(0, 0, 3), 5, 15)
		frame = original
	cloth = false
	turn(cloak, [[104, 22, 19], [108, 33 + bulk, 27], [111, 35 + bulk, 27], [117, 32, 24], [122, 27, 22], [127, 24, 19], [131, 18, 15]], 32, 0, _collar)
	turn(trim, [[107, 33.5 + bulk, 26.8], [108.25, 34.5 + bulk, 27.8]], 32, 0, _collar, false)
	flow(cloak, [[-29, 119, -1, 4.5], [-28, 116, 14, 6], [-13, 111, 23, 6.8], [4, 111, 26, 6], [21, 116, 18, 5], [26, 119, 7, 3]], 12)
	oval(BRASS, Vector3(13, 109, 25), Vector3(7, 7, 4), 12)
	gem(trim, Vector3(13, 109, 28), 4.5, 6.6)
	for side in SIDES:
		var suffix := ".l" if side > 0 else ".r"
		bind("upperleg" + suffix)
		oval(INK, Vector3(17 * side, 39, 0), Vector3(12.5, 20, 13))
		bind("lowerleg" + suffix)
		var greave := IRON if armor else BOOT
		turn(greave, [[9, 8, 9, side * 17], [16, 8.6, 9.5, side * 17], [21, 10.1, 11.6, side * 17], [29, 11.3, 12.5, side * 17], [34, 10.5, 12, side * 17]], 14)
		turn(STEEL if armor else "7e463d", [[22, 12.8, 13.5, side * 17], [25, 14, 14.4, side * 17], [30, 13.4, 14.1, side * 17], [32, 12.8, 13.7, side * 17], [32.4, 11.3, 11.6, side * 17]], 18, 0, _boot)
		turn(trim, [[22, 13.2, 14.1, side * 17], [24.7, 14.5, 14.9, side * 17]], 18, 0, _boot, false)
		if armor:
			oval(STEEL, Vector3(side * 17, 29, 11), Vector3(9, 10, 4), 8, 4)
		bind("foot" + suffix)
		turn(INK, [[0, 10.7, 18.2, 17 * side, 6], [1, 11.8, 19.7, 17 * side, 6], [4, 11.9, 20, 17 * side, 6]], 16)
		turn(greave, [[3.5, 11.7, 19.8, 17 * side, 6], [6, 12, 20.4, 17 * side, 6], [10, 11.2, 19, 17 * side, 5], [12, 10.4, 16, 17 * side, 3], [16, 9, 10.5, 17 * side, -1], [18, 8.7, 9, 17 * side, -1]], 16)
		turn(STEEL if armor else LEATHER, [[12, 10, 12, side * 17], [15.5, 10.2, 12.5, side * 17]], 14)
		bind("upperarm" + suffix)
		flow(sleeve, [[side * 20, 110, 0, 10.4], [side * 26, 110, 0, 13.6], [side * 31, 110, 0, 13.8], [side * 38, 110, -1, 10], [side * 47, 110, -1, 7.7]], 14)
		if armor:
			sweep(IRON, [[side * 23, 111, 0, 14], [side * 32, 111, 0, 17 + bulk], [side * 43, 111, 0, 15 + bulk]], 12)
			sweep(trim, [[side * 40, 111, 0, 16.3 + bulk], [side * 43, 111, 0, 16 + bulk], [side * 44, 111, 0, 14.8 + bulk]], 12)
			sweep(STEEL, [[side * 19, 110, 0, 12], [side * 23, 111, 0, 16], [side * 31, 111, 0, 19 + bulk], [side * 36, 111, 0, 19 + bulk], [side * 37, 111, 0, 17.5 + bulk]], 12)
		else:
			sweep(trim, [[side * 34, 110, -0.5, 13.8], [side * 35, 110, -0.5, 14.1], [side * 38.3, 110, -0.9, 11.5]], 14)
		bind("lowerarm" + suffix)
		var robe := cut == Cut.ROBE
		var top := 10.4 if robe else 11.5
		var wrist := 16 if robe else 8
		flow(sleeve, [[side * 41, 110, -1, 6.5], [side * 45, 110, -1, 8.9], [side * 49, 110, -1, 8.1], [side * 53, 110, -1, 8.8], [side * 58, 110, -1, 7.2]], 12)
		sweep(coat if robe else greave, [[side * 51, 110, -1, top], [side * 55, 110, -1, top + 0.7], [side * 59, 110, -1, 10.3], [side * 66, 110, 0, wrist * 0.92], [side * 73, 110, 0, wrist], [side * 74, 110, 0, wrist - 1.1]], 14)
		sweep(trim, [[side * 51.1, 110, -1, top + 0.7], [side * 54, 110, -1, top + 1.5]], 14)
		sweep(trim, [[side * 69, 110, 0, wrist + 0.4], [side * 71.8, 110, 0, wrist + 0.8]], 14)
		if robe:
			sweep(cloak, [[side * 72.5, 110, 0, 16.2], [side * 74, 110, 0, 16], [side * 75, 110, 0, 13.5]], 14)
		hand(side, glove)

func _hem(point: Vector3, angle: float) -> Vector3:
	var weight := smoothstep(67.0, 34.0, point.y)
	point.x += weight * 1.8 * sin(6.0 * angle)
	point.z += weight * (cos(7.0 * angle) * 2.5 - 4.0)
	point.y += weight * (5.0 * cos(angle) + 2.5 * sin(3.0 * angle) + 0.13 * point.x)
	return point

func _cape(point: Vector3, angle: float) -> Vector3:
	var fold := smoothstep(122.0, 48.0, point.y)
	point.z -= fold * cos(angle * 10) * 2.3
	point.y += fold * (1.0 + cos(angle)) * 8.0
	return point

func _belt(point: Vector3, angle: float) -> Vector3:
	point.y += 0.155 * point.x - 2.0 * cos(angle * 2.0)
	return point

func _boot(point: Vector3, angle: float) -> Vector3:
	point.y += 1.7 * sin(angle * 3.0) + point.z * 0.12
	return point

func _collar(point: Vector3, angle: float) -> Vector3:
	point.y += point.x * 0.13 - 3.0 * cos(angle * 1.9) + 1.5 * sin(angle * 3.0)
	return point

func spirit_eye(color: String, center: Vector3, radii: Vector3, tilt := 0.0) -> void:
	var origin := frame * center
	var vertical := frame.basis * Vector3(-sin(tilt), cos(tilt), 0)
	lid_motion = func(point: Vector3) -> Vector3:
		return vertical * vertical.dot(origin - point) * 0.94
	oval(color, center, radii, 14, 8, tilt)
	lid_motion = Callable()

func _visor(point: Vector3, angle: float) -> Vector3:
	point.y += absf(sin(angle)) * 5.2 - pow(maxf(0.0, cos(angle)), 7) * 5.7
	return point

func _fauld(point: Vector3, angle: float) -> Vector3:
	point.y += 5.3 * absf(sin(angle)) - 2.8 * cos(angle)
	point.z += 2.1 * pow(maxf(0.0, cos(angle)), 9)
	return point

func hood(color: String, piping: String) -> void:
	var original := frame
	frame *= Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 151, 0))
	turn(LINING, [[-19, 25, 25], [-34, 27, 27], [-38, 30, 30]], 36, 0.0, _cowl, false)
	turn(piping, [[-37.6, 29, 29], [-39, 30.5, 30.5], [-39, 32, 32], [-38.4, 33, 33]], 36, 0.0, _cowl, false)
	turn(color, [[-38.4, 32.5, 32.5], [-39.4, 36, 36], [-36, 39, 40], [-30, 39, 41], [-23, 40, 43], [-15, 43, 45], [-5, 42, 45, 0, 2], [6, 43, 44, -1, 3], [17, 41, 41, -2, 5], [30, 35, 36, -4, 9], [41, 26, 28, -6, 17], [49, 16, 19, -9, 28], [54, 6, 8, -15, 39], [56, 1, 1, -21, 40]], 36, 0.0, _cowl, false)
	frame = original
	for side in SIDES:
		flow(color, [[side * 39, 159, 12, 3], [side * 39, 146, 12, 6], [side * 34, 131, 18, 7], [side * 25, 120, 23, 6], [side * 10, 112, 22, 3]], 10)

func _cowl(point: Vector3, angle: float) -> Vector3:
	var crown := maxf(0.0, cos(angle))
	var rim := smoothstep(-8.0, -37.0, point.y)
	point.x += sin(angle * 5) * 1.7 + sin(angle * 3 + point.y * 0.09)
	point.y -= rim * (10.0 * crown - 6.5 * absf(sin(angle)) + minf(0, cos(angle)) * 12)
	point.z += rim * (4 * absf(sin(angle)) - 12 * pow(crown, 13)) + smoothstep(13.0, 36.0, point.y) * crown * 7
	point.z += 1.8 * cos(angle * 4 + point.y * 0.1) - 0.048 * point.x
	return point

func witch_hat(felt: String, ribbon: String, trim: String, jewel: String) -> void:
	softness = 0.96
	turn("352049", [[177, 32, 27], [175, 48, 43], [172, 62, 54], [171, 71, 61], [171.5, 74, 63]], 48, 0, _brim, false)
	turn(trim, [[171.4, 73.8, 62.9], [172, 75, 64], [173.8, 75.5, 64.5], [175, 74.6, 63.8]], 48, 0, _brim, false)
	turn(felt, [[174.5, 74.9, 64.1], [176, 74, 63], [176.7, 70, 60], [177, 63, 54], [179, 52, 45], [183, 41, 38], [188, 37, 34]], 48, 0, _brim, false)
	turn("bb794b", [[176.85, 68, 58.3], [177.24, 67, 57.4]], 48, 0, _brim, false)
	turn(felt, [[181, 39, 36], [194, 35, 33], [202, 32, 30, -3], [207, 32.4, 30.5, -4], [210, 29, 27, -4], [217, 24, 24, -4, -2], [223, 25, 22, -2, -3], [225, 23, 21, -2, -4], [228, 19, 19, 0, -5], [236, 16, 15, 7, -7], [241, 11, 12, 12, -9]], 32, 0, _fold)
	flow(felt, [[3, 228, -5, 17], [12, 238, -9, 14], [25, 243, -12, 10.5], [38, 243, -10, 8.5], [48, 237, -4, 6], [50, 227, 2, 3.6], [47, 222, 6, 0.7]], 16)
	turn(ribbon, [[184, 39, 36], [188, 41.5, 38.5], [195, 38.5, 35.5, -1], [199, 38.7, 35, -1], [201, 36.5, 34, -1]], 32, 0, _sash, false)
	for hem in [188, 199]:
		var radius := 42 if hem == 188 else 39
		turn(trim, [[hem - 1, radius, radius - 3.4, -0.5], [hem + 0.8, radius + 0.1, radius - 3.3, -0.5]], 32, 0, _sash, false)
	flow(BRASS, [[50, 228, 2, 4], [49, 224, 5, 3.5], [47, 221, 6, 2.4]], 9)
	sweep(GOLD, [[47, 221, 6, 0.7], [47, 208, 6, 0.7]], 6)
	gem(trim, Vector3(47, 215, 6), 2.8, 3.6)
	star(Vector3(47, 205, 6), 7.5, jewel)
	softness = 0.74

func plumes(trim: String) -> void:
	flow("aa385d", [[-18, 194, 27, 1], [-32, 214, 24, 6.5], [-45, 226, 18, 8.4], [-59, 229, 8, 6.2], [-66, 224, 1, 0.35]], 10, 0.37)
	flow("d98268", [[-20, 193, 31, 1], [-33, 214, 27, 1.25], [-45, 226, 21, 0.8], [-57, 229, 12, 0.18]], 6)
	flow("427989", [[-19, 192, 27, 1], [-39, 207, 24, 4.8], [-52, 208, 17, 5.1], [-64, 203, 9, 0.16]], 9, 0.42)
	oval(BRASS, Vector3(-19, 193, 33), Vector3(12, 12, 5), 16, 8)
	star(Vector3(-19, 193, 38), 16, AQUA)
	flow(GOLD, [[-12, 193, 36, 0.8], [0, 187, 40, 0.76], [13, 186, 38, 0.72], [26, 192, 29, 0.8]], 6)
	for bead in range(3):
		gem(trim, Vector3(5 + 6 * bead, 185 + bead, 40 - 1.2 * bead), 1.6, 2.7)

func _brim(point: Vector3, angle: float) -> Vector3:
	var edge := smoothstep(25.0, 73.0, Vector2(point.x, point.z).length())
	point.y += 0.045 * point.x + edge * (10.0 * sin(2 * angle - 0.7) + 4.5 * cos(3 * angle) + 0.11 * point.x + 0.1 * point.z)
	point.x += edge * (5.0 * sin(3 * angle + 1.6) + 2.0)
	return point

func _fold(point: Vector3, angle: float) -> Vector3:
	point.y += 3.8 * sin(2.0 * angle - 0.13 * point.y) + 0.17 * point.x
	point.x += 1.3 * sin(4.0 * angle + 0.07 * point.y)
	return point

func _sash(point: Vector3, angle: float) -> Vector3:
	point.y -= 0.13 * point.x + 2.0 * sin(2.0 * angle)
	return point
