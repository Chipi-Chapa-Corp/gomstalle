extends "res://scripts/art/outfits/costume.gd"

const WINE := "982443"
const FROST := "84d4ed80"
const VIOLET := "773990"
const SPIRIT := "f078ff00"
const VENOM := "adff5500"

func _init() -> void:
	grip_radius = -4.15

func skull(armored: bool) -> void:
	bind("head")
	head_scale = Vector3(0.91, 0.88, 0.92)
	softness = 0.56
	turn("b98b6f", [[121, 11, 12, 0, 17], [126, 18, 15, 0, 15], [134, 21, 17, 0, 9], [149, 27, 23, 0, 2]], 16)
	turn(BONE, [[129, 10, 7, 0, 24], [132, 16, 12, 0, 21.5], [137, 17, 15, 0, 19], [141, 25, 21, 0, 13], [145, 30, 26, 0, 6], [151, 31, 28, 0, 3], [162, 34, 31, 0, 2], [175, 33, 31], [185, 26, 24], [190, 19, 17]], 22)
	turn(INK, [[120, 10, 9, 0, 20], [124, 17, 14, 0, 17], [131, 18, 13, 0, 19], [135, 14, 12, 0, 19]], 16)
	turn(BONE, [[115, 6, 6, 0, 22], [117, 12, 9, 0, 20], [121, 15, 10, 0, 20], [123, 15, 9, 0, 20]], 14)
	plate(INK, [[-5.8, 136], [-4.6, 140], [-1.4, 146], [1.4, 146], [4.6, 140], [5.8, 136], [2.4, 136.5], [0, 138.3], [-2.4, 136.5]], 35.6, 5)
	for side in SIDES:
		frame = Transform3D.IDENTITY
		flow(BONE, [[side * 8, 119, 22, 4], [side * 15, 123, 17, 5], [side * 21, 135, 9, 5], [side * 24, 144, 5, 4]], 8)
		sweep("d0a47d", [[side * 12, 133, 28, 3], [side * 18, 139, 25, 5], [side * 26, 142, 18, 6], [side * 28, 151, 11, 4]], 9)
		flow(IVORY, [[side * 12, 136, 30, 1], [side * 19, 140, 28, 2.7], [side * 25, 143, 23, 4.3], [side * 30, 151, 13, 2]], 8)
		for tooth in 3:
			if not armored and side == -1 and tooth == 0:
				continue
			var gap := 5.2 * tooth + 2.65
			var root := 33.4 - tooth * tooth * 0.97
			var enamel := GOLD if side == 1 and tooth == 1 and not armored else IVORY
			var end: float = 122.8 if tooth == 2 else 127.0 - 0.6 * side
			sweep(enamel, [[side * gap, 134.4, root - 1.6, 2.8], [side * gap, 130, root, 2.85], [side * (gap - 0.3), end, root + 0.5, 0.4 if tooth == 2 else 2.08]], 6, 0.82)
			if not armored:
				sweep("d6af87", [[side * gap, 121, root - 4.7, 2.55], [side * gap, 124, root - 3.1, 2.55], [side * gap, 125 + tooth * 0.5, root - 2.5, 1.66]], 6)
		frame = Transform3D(Basis(Vector3.UP, side * 0.45), Vector3(side * 14.4, 151.8, 28.5))
		if armored:
			plate("211524", [[-side * 12, 2], [side * 10, 12], [side * 13, 7], [side * 11, -2], [side * 6, -7], [-side * 2, -9], [-side * 8, -7], [-side * 11, -3]], 4, 6, 0.15)
			sweep(BONE, [[-side * 13, 5.1, 3.6, 2.5], [-side * 9, 5.8, 4.1, 2.6], [side * 6, 12.9, 3.8, 2.9], [side * 13, 13.6, 0, 1.3]], 9)
			if side < 0:
				plate(EMBER, [[8.6, 0.1], [-6.8, 6.6], [-7.3, 1.8], [-5, -3.2], [0.7, -5.3], [6.5, -3.7]], 4.8, 3, 0.2)
				oval(FIRE, Vector3(0, -0.5, 5.3), Vector3(4, 3.2, 1.5))
			else:
				plate(IRON, [[-11, 3], [10, 12], [12, 4], [8, -6], [-2, -10], [-9, -6]], 6.8, 6, 0.28)
				sweep(BRASS, [[-6, -7, 7, 0.6], [0, -2, 7, 1.5], [6, 10, 7, 0.6]], 6)
				for stud in [[-6, 1], [7, 3]]:
					oval(GOLD, Vector3(stud[0], stud[1], 6.8), Vector3.ONE * 1.4, 7, 4)
		else:
			var socket := Vector3(12.4, 11.7 + 1.4 * side, 4.7)
			oval("885343", Vector3(0, 2, 0), socket + Vector3(1.7, 1.7, 0), 16, 8)
			oval("1b1022", Vector3(0, 2, 1.7), socket, 16, 8)
			spirit_eye(EMBER, Vector3(-1, 1.4 + side, 6.1), Vector3(3.9 + side, 5 + side, 1.25))
			spirit_eye(FIRE, Vector3(-1, 1.4 + side, 7.2), Vector3(1.4, 2.6, 0.5))
	frame = Transform3D.IDENTITY
	softness = 0.74

func blade_grip(length: int) -> void:
	bind("handslot.r", true)
	sweep(BOOT, [[0, -30, 0, 4.5], [0, length, 0, 3.8]])
	for notch in [-26, -19, 14, 20, length - 9]:
		sweep(BRASS, [[0, notch, 0, 5], [0, notch + 3, 0, 5]])
	gem(STEEL, Vector3(0, -32, 0), 6, 9)

func horned_warden() -> void:
	suit(STEEL_BLUE, WINE, SILVER, BONE, BONE, Cut.PLATE, 44, 4)
	for side in SIDES:
		bind("upperarm.l" if side == 1 else "upperarm.r")
		sweep("39334780", [[side * 17, 112, 0, 12], [side * 21, 113, 0, 19], [side * 28, 113, 0, 23.8], [side * 34, 113, 0, 24.5]], 12)
		sweep(STEEL_BLUE, [[side * 33, 113, 0, 24.9], [side * 35, 113, 0, 25.1], [side * 36.3, 113, 0, 23.4]], 12)
		sweep(SILVER, [[side * 26, 132, 0, 6], [side * 25, 137, 0, 6.4], [side * 20, 148, 1, 0.35]], 7)
		sweep(IRON, [[side * 25, 131, -12, 4], [side * 20, 142, -19, 0.3]], 7)
		oval(BRASS, Vector3(side * 29, 113, 23), Vector3(4.4, 4.4, 3.4), 9, 5)
		bind("spine")
		plate(IRON, [[side * 3, 97], [side * 21, 104], [side * 17, 96], [side * 4, 91]], 30, 6)
		plate(BRASS, [[side * 3, 99], [side * 24, 106], [side * 18, 101], [side * 4, 96]], 30.8, 4)
		bind("lowerarm.l" if side == 1 else "lowerarm.r")
		sweep(STEEL, [[side * 54, 117, 0, 6.1], [side * 59, 118, 0, 6.4], [side * 70, 116, 0, 3.7]], 7)
	skull(true)
	plate(IRON, [[-19, 127], [0, 122], [19, 127], [15, 116], [0, 111], [-15, 116]], 34, 15, 0.24)
	plate(STEEL, [[-17, 124], [0, 120], [17, 124], [13, 118], [0, 113], [-13, 118]], 35, 7, 0.28)
	gem(BRASS, Vector3(0, 119, 36), 3.5, 5.8)
	turn("39334780", [[118, 31, 26, 0, -6], [125, 35, 34, 0, -4], [142, 38, 37, 0, -3], [164, 40, 37], [176, 35, 34]], 18, 0.92)
	turn("443d5080", [[163, 38, 36], [176, 39, 36], [187, 36, 34], [194, 30, 29], [201, 21, 20], [205, 8, 8]], 22)
	turn(IRON, [[160, 39, 38], [164, 41, 39], [174, 41, 39], [178, 39, 37]], 24, 0.0, _visor)
	turn(STEEL, [[161, 41.5, 39.5], [163.7, 42, 40], [166, 41.6, 39.5]], 24, 0.0, _visor, false)
	turn(BRASS, [[174, 41.4, 39.6], [176, 41.2, 39.3]], 24, 0.0, _visor, false)
	flow(STEEL_BLUE, [[0, 164, 38, 7], [0, 185, 35, 7], [0, 202, 19, 6.7], [0, 206, -2, 6], [0, 201, -21, 5.6], [0, 172, -37, 6]], 10)
	flow(SILVER, [[0, 167, 45, 1.6], [0, 186, 42, 2.2], [0, 208, 21, 3], [0, 213, -1, 2.4], [0, 207, -23, 2], [0, 175, -43, 2]], 7)
	plate(IRON, [[-10, 172], [0, 188], [10, 172], [5, 158], [0, 146], [-5, 158]], 44.6, 13, 0.31)
	gem(BRASS, Vector3(0, 170, 45), 7.5, 12)
	gem(EMBER, Vector3(0, 170, 49), 4, 7)
	for side in SIDES:
		frame = Transform3D(Basis(Vector3.UP, side * 0.85), Vector3(side * 30, 148, 21))
		plate(STEEL_BLUE, [[-side * 5, 21], [side * 11, 23], [side * 11, -18], [-side * 6, -30], [-side * 8, -14], [-side * 1, -6]], 4, 10, 0.24)
		plate(IRON, [[-side * 3, 12], [side * 7, 12], [side * 7, -16], [-side * 5, -24], [side * 1, -8]], 5, 6, 0.16)
		gem(BRASS, Vector3(side * 3, 4, 5), 3.7, 7)
		frame = Transform3D.IDENTITY
		if side < 0:
			flow(BONE, [[-34, 180, -1, 12], [-48, 183, -1, 12.5], [-59, 192, 1, 10.2], [-62, 204, 6, 7], [-58, 216, 11, 3.8], [-49, 226, 18, 0.32]], 12)
			flow(IVORY, [[-51, 183, 11, 0.8], [-59, 192, 11, 1.5], [-62, 204, 13, 1.3], [-58, 216, 15, 0.8], [-52, 223, 17, 0.16]], 7)
		else:
			flow(BONE, [[34, 180, -1, 12], [48, 183, -1, 12.5], [59, 192, 1, 10.2], [61, 199, 4, 8]], 12)
			sweep(IVORY, [[57, 196, 8, 5.1], [58, 206, 12, 0.25]], 6)
			sweep(BRASS, [[60, 195, 3, 10.5], [61.5, 199, 4, 10]], 12)
		sweep(IRON, [[32 * side, 179, -1, 16], [40 * side, 180, -1, 16.4], [47 * side, 183, -1, 14.5]], 12)
		sweep(BRASS, [[43 * side, 181, -1, 15.9], [47 * side, 183, -1, 15.6], [49 * side, 184, -1, 13.8]], 12)
		sweep("a06743", [[54 * side, 186.5, -0.4, 12.6], [55.6 * side, 188.3, -0.1, 12.4]], 12)
		for angle in [0.43, 0.95, 1.58, 2.25, 2.72]:
			oval(SILVER, Vector3(side * sin(angle) * 41, 170 + sin(angle) * 4, cos(angle) * 39), Vector3.ONE * 2.55, 8, 5)
	blade_grip(84)
	for side in SIDES:
		frame.basis *= Basis(Vector3.UP, PI)
		plate(STEEL, [[-1, 57], [12, 55], [25, 42], [31, 55], [33, 72], [30, 86], [24, 95], [16, 84], [9, 80], [-1, 78]], 5, 10, 0.2)
		for half in SIDES:
			plate(IRON, [[0, 58], [half * 13, 57], [half * 23, 49], [half * 26, 67], [half * 22, 85], [half * 11, 78], [0, 77]], 6, 5)
			plate(BRASS, [[half * 4, 71], [half * 18, 76], [half * 21, 70], [half * 17, 73], [half * 8, 68]], 6.7, 3)
		gem(BRASS, Vector3(0, 68, 6), 8, 13)
		gem(EMBER, Vector3(0, 68, 10), 4, 8)
	gem(STEEL, Vector3(0, 85, 0), 5, 9)

func bone_lord() -> void:
	suit("7b2544", "581b3b", BRASS, BONE, IVORY, Cut.MANTLE, 34, 3)
	skull(false)
	sweep("704039", [[-10, 180, 28.9, 1.3], [-6, 171, 32, 1.1], [-11, 168, 31.7, 0.77], [-7, 161, 32.8, 0.38]], 6)
	sweep("704039", [[-6, 171, 32, 0.8], [-1, 169, 33.5, 0.12]], 5)
	hood("962441", "e46949")
	plate("57233680", [[-18, 188], [-22, 206], [-10, 200], [0, 220], [10, 200], [22, 206], [18, 188], [0, 177]], 43, 21, 0.18)
	plate(BRASS, [[-18, 188], [-21, 205], [-8, 196], [0, 219], [8, 196], [21, 205], [18, 188], [0, 177]], 45, 12, 0.22)
	gem(LINING, Vector3(0, 194, 44), 8, 16)
	gem(EMBER, Vector3(0, 194, 48), 5.7, 11.5)
	for side in SIDES:
		flow(BRASS, [[side * 14, 193, 39, 3], [side * 27, 194, 27, 2.8], [side * 35, 185, 16, 2.5], [side * 41, 171, -5, 1.8]], 8)
		gem(GOLD, Vector3(side * 29, 192, 26), 5.6, 11)
		gem(EMBER, Vector3(side * 29, 192, 30), 2.3, 5)
		bind("upperarm.l" if side == 1 else "upperarm.r")
		sweep("74203e", [[side * 19, 110, 0, 13], [side * 25, 110, 0, 17], [side * 30, 110, 0, 17.4], [side * 38, 110, 0, 15]], 12)
		sweep(BRASS, [[side * 36, 110, 0, 16.4], [side * 38, 110, 0, 16]], 12)
		for tooth in range(3):
			var front := 13 - tooth * 8
			flow(BONE, [[side * 27, 117, front, 3.5], [side * 32, 123, front, 4], [side * 41, 126, front, 2.6], [side * 49, 122, front, 0.26]], 7)
		bind("head")
	bind("spine")
	flow(BONE, [[0, 66, 19, 1.4], [0, 79, 19, 2.5], [0, 92, 23, 3], [0, 106, 25, 3.2]], 9)
	for side in SIDES:
		for rib in range(3):
			var height := 94 - rib * 7
			flow(BONE, [[side * 1.8, height, 23 - rib * 2, 1.6], [side * 7, height + 3, 22 - rib * 2, 2.3], [side * 15, height + 3.6, 19 - rib * 2, 2.1], [side * (24 - rib * 1.6), height, 13 - rib, 0.1]], 8)
		flow(BRASS, [[side * 1, 96, 27, 1.1], [side * 16, 97, 25, 1.3], [side * 30, 107, 17, 1.5]], 6)
		for tooth in range(3):
			var offset: float = side * (11 + tooth * 7)
			sweep(IVORY, [[offset, 111, 28 - tooth * 3, 3.8], [offset, 105, 30 - tooth * 3, 3.1], [offset - side * 3, 99 - 3 * tooth, 31 - tooth * 3, 0.4]], 7)
	gem(BRASS, Vector3(0, 102, 29), 8, 12)
	gem(EMBER, Vector3(0, 102, 33), 4, 8)
	blade_grip(54)
	plate(STEEL, [[-9, 25], [7, 25], [15, 58], [14, 79], [3, 101], [-4, 72], [-15, 79], [-11, 51], [-20, 54]], 5, 10, 0.25)
	for face in 2:
		frame.basis *= Basis(Vector3.UP, PI)
		var side := 1 if face == 1 else -1
		plate(IRON, [[-7 * side, 26], [3 * side, 26], [10 * side, 60], [5 * side, 83], [side, 61], [-8 * side, 63]], 5.5, 7)
		plate(EMBER, [[-3 * side, 35], [side, 32], [5 * side, 65], [side, 53], [-4 * side, 57]], 6, 2)
		gem(BRASS, Vector3(0, 26, 6), 9, 13)
		gem(EMBER, Vector3(0, 26, 11), 4.5, 8)
	for side in SIDES:
		flow(BRASS, [[0, 23, 0, 7], [side * 13, 23, 0, 5], [side * 21, 27, 0, 3.8], [side * 24, 38, 0, 0.3]], 8)

func frost_regent() -> void:
	suit("234365", "326397", FROST, IRON, STEEL, Cut.PLATE, 38, 4)
	bind("head")
	head_scale = Vector3(0.91, 0.88, 0.92)
	turn("142039", [[112, 7, 9, 0, 18], [123, 24, 23, 0, 9], [146, 33, 33, 0, 1], [169, 34, 33], [179, 31, 31]], 18)
	for side in SIDES:
		frame = Transform3D(Basis(Vector3.UP, side * 0.45), Vector3(side * 14, 150, 30))
		plate("2778d400", [[-side * 11, -1], [side * 13, 9], [side * 6, 0], [-side * 4, -4]], 4, 6)
		spirit_eye(AQUA, Vector3(0, 0.9, 4.1), Vector3(8, 1.42, 0.75), side * 0.39)
		plate(FROST, [[-side * 11, -12], [side * 15, -3], [side * 11, -20], [-side * 2, -40], [0, -22]], 4, 12, 0.35)
		plate(SILVER, [[-side * 8, -15], [side * 12, -9], [side * 6, -23], [-side * 7, -44]], 6, 9, 0.34)
		gem(AQUA, Vector3(side * 6, -12, 6.2), 1.4, 5)
	frame = Transform3D.IDENTITY
	plate("42789a80", [[-14, 134], [0, 149], [14, 134], [0, 97]], 41, 18, 0.65)
	gem(FROST, Vector3(0, 126, 40), 6.9, 28)
	gem(AQUA, Vector3(0, 131, 43), 2.7, 10)
	turn("28497380", [[122, 29, 24], [134, 37, 36], [175, 39, 36]], 14, 0.92)
	turn(STEEL_BLUE, [[166, 38, 35], [182, 38, 36], [198, 29, 27], [205, 5, 5]], 12)
	turn(SILVER, [[161, 40, 37], [172, 41, 38], [181, 41, 38]], 24, 0, _visor)
	turn(IRON, [[163, 40.7, 37.8], [167, 41.3, 38.3]], 24, 0, _visor, false)
	for peak in 8:
		frame.basis = Basis(Vector3.UP, TAU * peak / 8.0)
		var high := 227 if peak % 2 == 0 else 208
		sweep(FROST, [[0, 169, 34, 7], [0, 187, 37, 12], [0, high - 14, 42, 4.9], [0, high, 48, 0.3]], 5, 0.7)
		plate(STEEL_BLUE, [[-15, 192], [-11, 172], [0, 155], [11, 172], [15, 192], [6, 184], [0, 202], [-6, 184]], 42, 13, 0.23)
		gem(FROST, Vector3(0, 177, 42), 7.6, 17)
		gem(AQUA, Vector3(0, 177, 46), 3.4, 9)
	for side in SIDES:
		bind("upperarm.l" if side == 1 else "upperarm.r")
		for shard in 3:
			sweep(FROST, [[side * (27 + 6 * shard), 125, 5, 7], [side * (23 + 5 * shard), 153 - shard * 5, 4, 0.4]], 5)
	blade_grip(40)
	plate(FROST, [[-10, 26], [10, 26], [14, 76], [0, 115], [-14, 76]], 5, 10, 0.35)
	plate(AQUA, [[-2, 30], [2, 30], [4, 74], [0, 98], [-4, 74]], 5.3, 4)
	plate(IRON, [[-25, 35], [-14, 19], [14, 19], [25, 35], [10, 28], [0, 34], [-10, 28]], 8, 16)
	gem(AQUA, Vector3(0, 26, 8), 7, 11)

func harvest_fiend() -> void:
	suit("583646", "783549", CARAMEL, "542c30", BOOT, Cut.PELT, 40, 4)
	bind("head")
	oval("be3d19", Vector3(0, 160, 1), Vector3(41, 38, 40), 14, 8)
	for rib in 10:
		frame.basis = Basis(Vector3.UP, TAU * rib / 10.0)
		oval("ec641f" if rib % 2 == 0 else "dc4b1f", Vector3(0, 162, 26), Vector3(16, 40, 19), 9, 8)
	frame.basis = Basis.IDENTITY
	flow("53532b", [[0, 191, 0, 11], [0, 205, 0, 10], [6, 216, -4, 7.6], [18, 220, -6, 5.3], [26, 217, -6, 6.4]], 9)
	flow("91a042", [[4, 202, 0, 1], [-10, 211, 2, 8], [-21, 210, 4, 8.6], [-33, 201, 6, 0.32]], 9, 0.54)
	flow("8e8536", [[-4, 197, 8, 2.8], [-16, 200, 15, 2.6], [-33, 190, 23, 1.8], [-41, 186, 24, 1.2], [-46, 191, 26, 1], [-42, 195, 25, 0.32]], 7)
	for side in SIDES:
		frame = Transform3D(Basis(Vector3.UP, side * 0.48), Vector3(side * 18, 165, 37))
		if side < 0:
			plate("531a25", [[17, -1], [-4, 8], [-16, 20], [-16, 7], [-11, -6], [-1, -13], [8, -11]], 6, 11, 0.14)
			plate(EMBER, [[12, -2], [-11, 13], [-9, -4], [-1, -10], [7, -8]], 6.6, 4)
			plate(FIRE, [[9, -2], [-8, 8], [-6, -3], [-1, -8], [5, -6]], 7.4, 2)
		else:
			plate("531a25", [[-14, -3], [-12, 9], [-4, 16], [9, 14], [15, 5], [12, -7], [3, -12], [-9, -10]], 6, 12, 0.18)
			plate(EMBER, [[-11, -2], [-9, 7], [-3, 13], [7, 11], [12, 4], [9, -5], [2, -9], [-7, -7]], 6.7, 5)
			for crossing in SIDES:
				sweep(BOOT, [[-10, 2 + crossing * 11, 7, 2.8], [0, 2, 9 + crossing, 2.7], [10, 2 - crossing * 11, 7, 2.8]], 7)
				oval(CARAMEL, Vector3(10, 2 - crossing * 11, 7.5), Vector3.ONE * 2.8, 7, 4)
	frame = Transform3D.IDENTITY
	plate("531a25", [[-5, 151], [0, 160], [5, 151]], 45, 8)
	_grin("531a25", 0.0, 0.0)
	_grin(EMBER, 2.1, 0.8)
	bind("spine")
	for side in SIDES:
		flow(CARAMEL, [[side * 7, 64, 21, 1], [side * 12, 78, 16, 1.7], [side * 14, 95, 19, 1.4], [side * 20, 109, 20, 2.2]], 8)
		for seam in range(3):
			var height := 74 + seam * 9
			sweep("946141", [[side * 8, height, 20, 0.9], [-side * 8, height + 6, 21, 0.9]], 6)
	bind("chest")
	for side in SIDES:
		for thorn in 6:
			flow("b46a33" if thorn % 2 == 0 else "80572c", [[side * (15 + thorn * 3), 115, 24 - thorn * 7, 6], [side * (22 + thorn * 4), 108, 24 - thorn * 7, 8.4], [side * (28 + thorn * 5), 87 + thorn * 3, 19 - thorn * 6, 0.44]], 7, 0.58)
	gem(BRASS, Vector3(0, 108, 32), 6, 10)
	gem(EMBER, Vector3(0, 108, 35), 3.3, 7)
	blade_grip(83)
	flow(STEEL, [[0, 76, 0, 7], [18, 87, 0, 10], [34, 78, 0, 8], [40, 56, 0, 7], [30, 31, 0, 4], [21, 21, 0, 0.4]], 6, 0.56)
	gem(EMBER, Vector3(0, 78, 7), 5, 7)

func _grin(pigment: String, inset: float, lift: float) -> void:
	var grin: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
	for knot in [[-35, 155, 154.5], [-30, 152, 144], [-22, 149, 138], [-19, 149, 136], [-17, 141, 134], [-11, 140, 132], [-9, 147, 131], [-4, 146, 131], [1, 146, 132], [5, 146, 139], [10, 148, 139], [12, 148, 133], [19, 150, 135], [26, 153, 140], [31, 156, 146], [35, 159, 158.5]]:
		var lateral: float = knot[0] * (1.0 - inset * 0.02)
		var margin := minf(inset, (knot[1] - knot[2]) * 0.44)
		for level in 3:
			var height := lerpf(knot[2] + margin, knot[1] - margin, level * 0.5)
			var depth := sqrt(46.4 * 46.4 - lateral * lateral - pow(height - 162, 2)) + lift
			grin[level].append(Vector3(lateral, height, depth))
	_loft(pigment, grin, false, false)

func plague_crow() -> void:
	suit("223c40", "394266", BRASS, "3a3b54", IRON, Cut.TUNIC, 31, 3)
	bind("head")
	oval("28233b", Vector3(0, 156, -1), Vector3(38, 42, 34), 14, 8)
	frame = Transform3D(Basis(Vector3.BACK, -0.105), Vector3(-18, 2, 0))
	turn(INK, [[172, 35, 33], [171, 49, 45], [173, 56, 53], [178, 57, 54], [179, 54, 51], [181, 38, 36], [184, 32, 30], [201, 30, 28], [218, 35, 32], [222, 38, 35], [225, 36, 33], [225, 30, 28]], 22, 0, _brim)
	turn(BRASS, [[174, 56.9, 54], [176, 57.4, 54.7]], 22, 0, _brim, false)
	turn("397775", [[182, 35, 33], [197, 32, 30]], 22)
	turn(BRASS, [[195, 32.8, 31], [198, 32.7, 31.7]], 22, 0, Callable(), false)
	flow("403459", [[-18, 189, 24, 2], [-34, 202, 19, 7], [-42, 221, 12, 8.7], [-41, 234, 5, 0.23]], 9, 0.42)
	flow("537977", [[-19, 188, 25, 2], [-33, 196, 23, 5], [-45, 207, 17, 6], [-54, 220, 9, 0.18]], 9, 0.4)
	oval(BRASS, Vector3(-20, 192, 27), Vector3(9, 9, 5), 14, 6)
	gem(VENOM, Vector3(-20, 192, 32), 4, 7)
	frame = Transform3D.IDENTITY
	flow(BONE, [[0, 145, 22, 16], [0, 145, 42, 13], [0, 138, 57, 8], [0, 122, 67, 1]], 12)
	for side in SIDES:
		var lens := Vector3(side * 17, 155, 30)
		var rim: float = 15 + side * 2.7
		oval(BOOT, lens, Vector3(rim + 2, rim + 2, 12), 16, 8)
		oval(GOLD, lens + Vector3.BACK * 5, Vector3(rim, rim, 10), 16, 8)
		oval(INK, lens + Vector3.BACK * 9, Vector3(rim - 3, rim - 3, 9), 16, 8)
		oval(VENOM, lens + Vector3.BACK * 13, Vector3(rim - 5, rim - 5, 7), 16, 8)
		oval(INK, lens + Vector3(-1.6, 0, 19.8), Vector3(4 + 2.4 * side, 6 + 2 * side, 1.5), 12, 8, side * -0.18)
		oval("f8ffd000", lens + Vector3(-3.2, 3.5, 21), Vector3(1.7, 2.1, 1.1), 8, 4)
		oval(BRASS, Vector3(side * 10, 144, 48), Vector3.ONE * 2.5, 7, 4)
		flow(BRASS, [[side * 11, 138, 41, 1.4], [side * 9, 136, 51, 1.2], [side * 4, 128, 62, 0.3]], 7)
		for feather in range(3):
			flow("272237", [[side * 28, 153, 12, 8], [side * (36 + 4 * feather), 146 + feather * 3, -feather * 4, 6.7], [side * (38 + 6 * feather), 136 + feather * 7, -12, 0.2]], 8)
	for link in 5:
		var angle := link * 0.44
		oval(BRASS, Vector3(33 + 4 * sin(angle), 151 - link * 4, 34 - link * 2), Vector3(1.45, 2.8, 1.5), 8, 4)
	gem(GOLD, Vector3(36, 128, 26), 3.7, 6.2)
	bind("chest")
	for side in SIDES:
		for quill in 5:
			sweep("474162" if quill % 2 else "272841", [[side * (35 + quill * 5), 73 + quill * 6, 5 - quill * 7, 0.5], [side * 39, 101, 9 - quill * 6, 10], [side * 22, 116, 10 - quill * 6, 10]], 6, 0.7)
	blade_grip(84)
	turn(BRASS, [[50, 8], [56, 18], [60, 16]], 8)
	turn(BRASS, [[82, 16], [86, 18], [96, 7]], 8)
	oval(VENOM, Vector3(0, 71, 0), Vector3(12, 15, 12), 8)
	for bar in 6:
		frame.basis *= Basis(Vector3.UP, TAU / 6.0)
		sweep(IRON, [[0, 57, 15, 2], [0, 86, 15, 2]], 6)

func veil_witch() -> void:
	suit("482951", "82276c", GOLD, VIOLET, BONE, Cut.ROBE, 32)
	bind("head")
	head_scale = Vector3(0.91, 0.88, 0.92)
	turn("1d102c", [[115, 8, 10, 0, 14], [125, 22, 24, 0, 10], [144, 32, 32, 0, 3], [162, 34, 32, 0, 3], [182, 29, 30]], 24)
	turn("502052", [[109, 6, 6, 0, 24], [116, 22, 20, 0, 14], [131, 29, 27, 0, 10], [140, 32, 33, 0, 5]], 24, 0, _veil)
	turn(GOLD, [[138, 32, 33, 0, 5.3], [140, 32.6, 33, 0, 5.4]], 24, 0, _veil, false)
	for side in SIDES:
		frame = Transform3D(Basis(Vector3.UP, side * 0.43), Vector3(side * 14.5, 151, 31.7))
		flow(SPIRIT, [[-side * 9, -1, 3.8, 0.29], [-side * 4, -2, 4, 1.15], [side * 2, 0, 4, 1.72], [side * 9, 5, 4, 1.12], [side * 13, 11, 3, 0.17]], 8)
		flow(SPIRIT, [[side * 3, 1, 4, 1.18], [side * 8, 1, 4, 0.95], [side * 12, 3, 4, 0.14]], 6)
		gem(GOLD, Vector3(side, -6.9, 4), 1.7, 3)
		gem(SPIRIT, Vector3(side, -7, 4.5), 1.1, 1.8)
	frame = Transform3D.IDENTITY
	plate(GOLD, [[-9, 161], [0, 169], [9, 161], [0, 154]], 36.2, 6, 0.19)
	plate(INK, [[-8, 161], [0, 167], [8, 161], [0, 155]], 36.5, 2)
	spirit_eye(SPIRIT, Vector3(0, 161, 36.7), Vector3(2.4, 4.6, 1.2))
	gem(GOLD, Vector3(0, 136, 39), 3.4, 6.5)
	gem(SPIRIT, Vector3(0, 136, 41), 1.4, 3.6)
	turn("39264e", [[108, 34, 30], [132, 38, 37], [172, 41, 37], [181, 36, 34]], 16, 0.94)
	for side in SIDES:
		sweep("b18ada", [[side * 45, 79, -19, 0.6], [side * 45, 93, -23, 8], [side * 34, 107, -23, 6], [side * 38, 126, -11, 12], [side * 34, 144, 3, 10], [side * 32, 173, 9, 11]])
		oval(GOLD, Vector3(side * 35, 107, -23), Vector3(9, 5, 9))
	witch_hat("4e3269", WINE, GOLD, SPIRIT)
	for side in SIDES:
		flow(BRASS, [[0, 187, 42, 3], [side * 14, 190, 39, 3.6], [side * 23, 201, 35, 3], [side * 22, 211, 33, 1.9], [side * 18, 218, 32, 0.2]], 8)
		flow(GOLD, [[0, 185, 42, 1.5], [side * 19, 189, 37, 1.1], [side * 31, 194, 27, 1.2]], 7)
		for strand in 3:
			var offset: float = side * (40 + 5.8 * strand)
			var height := 127 + strand * 11
			sweep(GOLD, [[offset, 176, 17, 0.5], [offset, height, 16, 0.65]], 6)
			gem(GOLD, Vector3(offset, height, 16), 3.1, 6.8)
			gem(SPIRIT, Vector3(offset, height, 18), 1.5, 4.1)
	gem(GOLD, Vector3(0, 195, 43), 9, 16)
	gem(SPIRIT, Vector3(0, 195, 49), 5, 11)
	blade_grip(75)
	for side in SIDES:
		sweep(GOLD, [[0, 59, 0, 8], [side * 17, 73, 0, 5], [side * 21, 92, 0, 4], [side * 14, 109, 0, 0.6]], 6)
	gem(SPIRIT, Vector3(0, 89, 0), 11, 21)

func _veil(point: Vector3, angle: float) -> Vector3:
	point.y += 8.0 * absf(sin(angle))
	point.z += 2.2 * sin(angle * 7) * smoothstep(140.0, 113.0, point.y)
	return point
