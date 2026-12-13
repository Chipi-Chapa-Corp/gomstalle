extends "res://scripts/art/outfits/costume.gd"

const FROST := "84d4ed80"
const PITCH := "16152280"
const CHARCOAL := "32334480"
const GUNMETAL := "55596c80"
const COPPER := "b0613580"
const OXBLOOD := "891e31"
const GARNET := "ba2a39"
const TARNISH := "8e573080"
const GILT := "dfa95980"
const VELVET := "28243d"
const PEACOCK := "225560"
const WISP := "68ffce00"

func _init() -> void:
	grip_radius = -4.15

func blade_grip(length: int) -> void:
	bind("handslot.r", true)
	sweep(BOOT, [[0, -30, 0, 4.5], [0, length, 0, 3.8]])
	for notch in [-26, -19, 14, 20, length - 9]:
		sweep(BRASS, [[0, notch, 0, 5], [0, notch + 3, 0, 5]])
	gem(STEEL, Vector3(0, -32, 0), 6, 9)

func _bands(rings: Array[PackedVector3Array], colors: Array, closed := true) -> void:
	var start := 0
	for band in colors.size():
		if band + 1 == colors.size() or colors[band] != colors[band + 1]:
			_loft(colors[band], rings.slice(start, band + 2), closed, false)
			start = band + 1

func _shoes(armor: String, size: float) -> void:
	bind("hips")
	oval(INK, Vector3(0, 49, 0), Vector3(28, 19, 18))
	for side in SIDES:
		var suffix := ".l" if side > 0 else ".r"
		bind("upperleg" + suffix)
		oval(INK, Vector3(17 * side, 39, 0), Vector3(13, 21, 14))
		bind("lowerleg" + suffix)
		turn(armor, [[8, 9 + size, 10, 17 * side], [17, 9 + size, 11, 17 * side], [28, 12 + size, 15, 17 * side, 2], [35, 10 + size, 13, 17 * side]], 16)
		bind("foot" + suffix)
		turn(PITCH, [[0, 11 + size, 20, 17 * side, 7], [2, 12 + size, 21, 17 * side, 7], [5, 12 + size, 21, 17 * side, 7]], 16)
		turn(armor, [[4, 12 + size, 21, 17 * side, 7], [7, 12.3 + size, 21.3, 17 * side, 7], [11, 12 + size, 19, 17 * side, 6], [14, 11 + size, 14, 17 * side, 2], [18, 9 + size, 10, 17 * side]], 16)

func horned_warden() -> void:
	_shoes(CHARCOAL, 2.5)
	bind("spine")
	turn(PITCH, [[44, 30, 18], [72, 27, 20], [104, 35, 24], [123, 17, 16]], 24)
	turn(OXBLOOD, [[24, 43, 30], [45, 37, 27], [71, 31, 24], [81, 28, 23]], 36, 0.0, _hem)
	softness = 0.51
	for tier in 3:
		_tassets(tier)
	turn(CHARCOAL, [[75, 29, 22], [78, 35, 28], [91, 40, 32], [101, 42, 33], [111, 40, 29], [122, 31, 23]], 28, 0.0, _fauld)
	turn(GUNMETAL, [[77, 34, 27], [79, 36, 29], [81, 36.7, 29.5]], 28, 0.0, _fauld, false)
	bind("chest")
	cloth = true
	turn(OXBLOOD, [[13, 62, 33, 12, -32], [24, 59, 31, 12, -29], [55, 54, 29, 8, -23], [86, 45, 25, 4, -16], [113, 42, 24, 0, -8], [125, 29, 22]], 42, 1.53, _processional_cape)
	cloth = false
	softness = 0.86
	turn(OXBLOOD, [[95, 29, 28, 0, 4], [100, 39, 32, 0, 4], [105, 43, 35, 0, 3], [114, 44, 36, 0, 2], [123, 39, 34], [130, 30, 28], [133, 18, 14]], 40, 0.0, _baldric)
	turn(GARNET, [[105, 42, 34, 0, 3], [110, 45, 37, 0, 2], [114, 46, 37, 0, 1], [116, 44, 36]], 40, 0.0, _baldric, false)
	for side in SIDES:
		var suffix := ".l" if side > 0 else ".r"
		bind("upperarm" + suffix)
		sweep(PITCH, [[side * 16, 110, 0, 15], [side * 34, 110, 0, 19], [side * 47, 110, 0, 12]], 14)
		softness = 0.48
		sweep(CHARCOAL, [[side * 14, 111, 0, 18], [side * 21, 112, 0, 23], [side * 29, 112, 0, 26], [side * 39, 112, 0, 27], [side * 43, 112, 0, 27.5], [side * 45, 112, 0, 25]], 16)
		sweep(GUNMETAL, [[side * 40, 112, 0, 27.4], [side * 43, 112, 0, 28], [side * 45, 112, 0, 25.3]], 16)
		sweep(COPPER, [[side * 38, 112, 0, 27.2], [side * 39, 112, 0, 27.5]], 16)
		bind("lowerarm" + suffix)
		sweep(PITCH, [[side * 41, 110, 0, 12], [side * 57, 110, 0, 12], [side * 73, 110, 0, 9]], 12)
		sweep(CHARCOAL, [[side * 50, 110, 0, 14], [side * 52, 110, 0, 16], [side * 57, 110, 0, 16], [side * 69, 110, 0, 11], [side * 74, 110, 0, 10]], 14)
		sweep(GUNMETAL, [[side * 50, 110, 0, 14.5], [side * 52, 110, 0, 16.4], [side * 54, 110, 0, 16.3]], 14)
		sweep(COPPER, [[side * 70, 110, 0, 11], [side * 73, 110, 0, 11]], 14)
		hand(side, "45405480")
	bind("head")
	head_scale = Vector3(0.94, 0.93, 0.94)
	_great_helm()
	for side in SIDES:
		_aurochs(side)
	blade_grip(84)
	frame.basis = frame.basis.scaled_local(Vector3(0.9, 1, 1))
	for face in 2:
		frame.basis *= Basis(Vector3.UP, PI)
		plate("8f889580", [[0, 55], [13, 51], [29, 33], [35, 49], [37, 67], [34, 83], [25, 98], [15, 84], [0, 80]], 5, 10, 0.23)
		for side in SIDES:
			plate(CHARCOAL, [[0, 57], [side * 14, 54], [side * 27, 44], [side * 29, 60], [side * 26, 78], [side * 22, 87], [side * 14, 79], [0, 77]], 6.5, 6, 0.21)
			plate(COPPER, [[0, 64], [side * 13, 66], [side * 25, 75], [side * 13, 70], [0, 72]], 7, 3)
		gem(COPPER, Vector3(0, 68, 6), 7, 15)
		gem(EMBER, Vector3(0, 68, 9.5), 2.4, 8)

func _processional_cape(point: Vector3, angle: float) -> Vector3:
	var weight := smoothstep(122, 18, point.y)
	point.z += (1.0 + weight * 3.8) * sin(11 * angle + point.y * 0.027)
	point.y += weight * (14 + 14 * cos(angle) - 0.19 * point.x + 3.5 * sin(6 * angle))
	return point

func _baldric(point: Vector3, angle: float) -> Vector3:
	point.y += point.x * 0.21 - 5 * cos(angle) + 2 * sin(angle * 3 + point.y * 0.13)
	return point

func _tassets(tier: int) -> void:
	var rings: Array[PackedVector3Array] = []
	for line in [[1, -3], [0, -0.5], [2, 0.5], [4, 0], [13, -3], [18, -7]]:
		var ring := PackedVector3Array()
		var height: float = 36 + tier * 13 + line[0]
		var width: float = 44 - tier * 4 + line[1]
		var depth: float = 34 - tier * 3 + line[1]
		var gap: float = 0.37 - tier * 0.13 - 0.1 * line[0] / 18.0
		for index in 33:
			var angle := lerpf(gap, TAU - gap, index / 32.0)
			var point := _fauld(Vector3(width * sin(angle), height, depth * cos(angle)), angle)
			point.y -= 3 * smoothstep(0.82, 1.0, cos(angle))
			ring.append(point)
		rings.append(ring)
	_bands(rings, [PITCH, COPPER if tier == 0 else GUNMETAL, CHARCOAL, CHARCOAL, CHARCOAL], false)
	for side in SIDES:
		var turned := PackedVector3Array()
		var edge := PackedVector3Array()
		for row in rings:
			var corner := row[0 if side > 0 else -1]
			edge.append(corner)
			turned.append(corner + Vector3(1.5 * side, 0, -5))
		_loft(PITCH, [edge if side > 0 else turned, turned if side > 0 else edge], false, false)

func _great_helm() -> void:
	var rings: Array[PackedVector3Array] = []
	for section in [
		[119, 32, 32], [118, 38, 38], [120, 40, 40], [122, 40, 40], [126, 38, 39],
		[151, 34, 38], [152, 33, 37], [152, 30, 34],
		[154, 30, 34], [155.3, 30, 34], [157, 30, 34], [158.5, 30, 34], [160, 30, 34],
		[160, 37, 40], [162, 38, 41], [164, 38, 41], [170, 37, 39], [181, 35, 35],
		[193, 30, 29], [201, 22, 23], [207, 11, 13], [210, 0.5, 0.5]
	]:
		var ring := PackedVector3Array()
		for index in 40:
			var angle := TAU * index / 40
			var front := maxf(cos(angle), 0.0)
			var crest := pow(front, 14)
			var height: float = section[0]
			var brow := smoothstep(128, 150, height) * smoothstep(193, 164, height)
			var depth: float = cos(angle) * section[2] + crest * 6.5 - smoothstep(165, 210, height) * 7
			if height >= 151 and height <= 162:
				var closure := smoothstep(0.64, 0.24, front)
				height = lerpf(height, 156 + (height - 156) * 0.015, closure)
				depth += 3 * closure * cos(angle)
			height += brow * (9 * absf(sin(angle)) - 6 * front) - 9 * crest * smoothstep(143, 118, height)
			ring.append(Vector3(sin(angle) * section[1], height, depth))
		rings.append(ring)
	_bands(rings.slice(0, 5), [PITCH, COPPER, GUNMETAL, CHARCOAL])
	_vented_visor(rings[4], rings[5])
	_bands(rings.slice(5), [GUNMETAL, PITCH,
		"360f14", "e8310500", "ffbc3800", "ff500600", "651519", PITCH, COPPER, GUNMETAL,
		CHARCOAL, CHARCOAL, CHARCOAL, CHARCOAL, CHARCOAL, CHARCOAL])

func _vented_visor(lower: PackedVector3Array, upper: PackedVector3Array) -> void:
	_loft(CHARCOAL, [lower.slice(5, 36), upper.slice(5, 36)], false, false)
	_loft(CHARCOAL, [lower.slice(38) + lower.slice(0, 3), upper.slice(38) + upper.slice(0, 3)], false, false)
	for side in SIDES:
		for vent in 3:
			var index := 2 + vent if side > 0 else 37 - vent
			var outer := PackedVector3Array([lower[index], lower[index + 1], upper[index + 1], upper[index]])
			var bevel := PackedVector3Array()
			var well := PackedVector3Array()
			var top := 0.78 - vent * 0.077
			for corner in [Vector2(0.23, 0.19), Vector2(0.77, 0.19), Vector2(0.71, top), Vector2(0.29, top)]:
				var offset: float = corner.x + side * (corner.y - 0.4) * 0.24
				var base := outer[0].lerp(outer[1], offset)
				var point := base.lerp(outer[3].lerp(outer[2], offset), corner.y)
				bevel.append(point)
				well.append(point - Vector3(point.x, 0, point.z).normalized() * 1.25)
			_bands([outer, bevel, well], [CHARCOAL, GUNMETAL])
			_quad(well[0], well[3], well[2], well[1], Color("090811"), 0.55, 0.9)

func _aurochs(side: int) -> void:
	var curve := [
		Vector4(22, 174, -2, 17), Vector4(33, 174, -2, 18), Vector4(42, 174, -2, 17),
		Vector4(44, 174.5, -2, 16), Vector4(48, 175.5, -2, 15.5), Vector4(55, 179, -3, 14),
		Vector4(62, 185, -3, 12), Vector4(67, 193, -2, 10), Vector4(69, 202, 0, 8.3),
		Vector4(68, 212, 4, 6.5), Vector4(65, 221, 9, 4.7), Vector4(60, 229, 15, 3),
		Vector4(54, 236, 22, 1.5), Vector4(49, 241, 30, 0.1)
	]
	var rings: Array[PackedVector3Array] = []
	for joint in curve.size():
		var knot: Vector4 = curve[joint]
		var axis: Vector4 = curve[mini(joint + 1, curve.size() - 1)] - curve[maxi(0, joint - 1)]
		var tangent := Vector3(axis.x * side, axis.y, axis.z).normalized()
		var normal := tangent.cross(Vector3.BACK).normalized()
		var front := normal.cross(tangent)
		var ring := PackedVector3Array()
		for sample in 14:
			var angle := TAU * sample / 14 + 0.09 * side * joint
			var radius := knot.w * (1.0 + 0.045 * cos(angle * 5 + joint * 0.7))
			ring.append(Vector3(knot.x * side, knot.y, knot.z) + radius * (normal * sin(angle) + front * cos(angle)))
		rings.append(ring)
	_bands(rings, [CHARCOAL, CHARCOAL, COPPER, PITCH, "553235", "764535", "a76742", "c88e54", "dba66c", "edbf82", "edbf82", "edbf82", "edbf82"])

func bone_lord() -> void:
	_shoes(VELVET, 0)
	bind("spine")
	softness = 0.9
	turn(VELVET, [[11, 45, 37, 0, -6], [21, 42, 34, 0, -5], [45, 34, 26], [72, 24, 19], [98, 29, 21], [115, 32, 23], [123, 16, 15]], 56, 0.0, _cassock)
	turn(TARNISH, [[12, 45.3, 37.2, 0, -6], [14, 44.8, 36.7, 0, -5.8]], 56, 0.0, _cassock, false)
	var robe := [[14, 56, 43, 0, -10], [24, 51, 40, 0, -8], [42, 43, 32, 0, -4], [63, 31, 26, 0, 0], [74, 27, 21, 0, 0], [86, 28, 22, 0, 0], [104, 35, 25, 0, 0], [121, 32, 21, 0, 0]]
	turn(PEACOCK, robe, 56, 0.46, _cassock)
	turn(GILT, [[14, 56.4, 43.4, 0, -10], [16, 55.4, 42.8, 0, -9.6]], 56, 0.46, _cassock)
	turn("44918b", [[18, 54.4, 42.2, 0, -9.2], [21, 52.9, 41.3, 0, -8.6]], 56, 0.46, _cassock)
	for side in SIDES:
		_stole(side, robe)
	bind("chest")
	cloth = true
	turn("183441", [[7, 68, 34, -9, -34], [17, 63, 32, -9, -31], [51, 48, 28, -6, -26], [92, 40, 27, -2, -15], [122, 34, 23]], 52, 1.49, _processional_cape)
	turn("408982", [[7, 68.3, 34.3, -9, -34], [10, 66.8, 33.7, -9, -33.1]], 52, 1.49, _processional_cape)
	cloth = false
	turn("193440", [[81, 31, 24, 0, 3], [87, 41, 28, 0, 3], [103, 45, 29, 0, 1], [116, 35, 25], [130, 23, 21]], 40, 0.0, _cope)
	turn(GILT, [[86, 40.1, 28.1, 0, 3], [89, 42, 29, 0, 3]], 40, 0.0, _cope, false)
	turn(PEACOCK, [[91, 43, 29, 0, 2], [99, 46, 31, 0, 2], [110, 43, 29, 0, 2], [122, 30, 24], [131, 18, 16]], 40, 0.0, _cope)
	turn(TARNISH, [[91, 43.2, 29.5, 0, 2], [96, 45.3, 31, 0, 2]], 40, 0.0, _cope, false)
	turn(GILT, [[95.3, 45.1, 31.3, 0, 2], [97, 45.9, 31.5, 0, 2]], 40, 0.0, _cope, false)
	turn("399088", [[101, 46.3, 31.1, 0, 2], [107, 44.3, 30.2, 0, 2]], 40, 0.0, _cope, false)
	gem(GILT, Vector3(0, 84, 31), 8, 18)
	gem(WISP, Vector3(0, 85, 35), 3.8, 9.5)
	for side in SIDES:
		var suffix := ".l" if side > 0 else ".r"
		bind("upperarm" + suffix)
		sweep(VELVET, [[side * 16, 110, 0, 12], [side * 32, 110, 0, 17], [side * 41, 110, -1, 16], [side * 52, 110, -1, 10]], 14)
		bind("lowerarm" + suffix)
		_chasuble_sleeve(side)
		hand(side, "d2ccad")
	bind("head")
	head_scale = Vector3(0.91, 0.89, 0.94)
	turn("131324", [[111, 12, 11, 0, 9], [127, 26, 22, 0, 4], [143, 32, 24], [164, 34, 23], [181, 32, 24], [189, 24, 18]], 28)
	turn("284554", [[99, 46, 29, 0, -8], [115, 43, 32, 0, -4], [133, 38, 31, 0, -2], [157, 36, 31], [184, 33, 30], [194, 21, 17]], 44, 0.78, _shroud)
	softness = 0.52
	for side in SIDES:
		_funerary_mask(side)
	_reliquary()
	blade_grip(71)
	turn(TARNISH, [[27, 4.7], [47, 5], [60, 6], [65, 9], [71, 6]], 12)
	turn(GILT, [[56, 5.9], [62, 8.6], [65, 10], [68, 8]], 12)
	for side in SIDES:
		flow(GILT, [[0, 59, 0, 4], [13 * side, 72, 0, 4.8], [16 * side, 84, 0, 4.2], [11 * side, 98, 0, 3.2], [0, 117, 0, 0.7]], 8)
		flow(TARNISH, [[0, 63, 0, 6], [12 * side, 72, 1, 4.8], [23 * side, 76, 0, 2.8], [29 * side, 88, 0, 0.2]], 8)
	turn(WISP, [[66, 0.1], [77, 6], [85, 7.5], [94, 4.3], [106, 0.1]], 8)

func _cassock(point: Vector3, angle: float) -> Vector3:
	var weight := smoothstep(97, 14, point.y)
	var pleat := sin(11 * angle - point.y * 0.044) * (1.0 + 2.3 * weight)
	point.x += pleat * sin(angle)
	point.z += pleat * cos(angle)
	point.y += weight * (8.0 + 10 * cos(angle) - 6 * cos(4 * angle) + 2 * cos(7 * angle))
	return point

func _stole(side: int, robe: Array) -> void:
	var panels: Array[PackedVector3Array] = []
	for ratio: float in [-1, -0.78, -0.66, 0, 0.66, 0.78, 1]:
		var ridge := PackedVector3Array()
		var angle := 0.46 * side
		for row in robe:
			var edge := _cassock(Vector3(sin(angle) * row[1], row[0], row[4] + cos(angle) * row[2]), angle)
			var width: float = row[1] * 0.16
			edge.x -= ratio * width
			edge.y -= (1.0 - absf(ratio)) * smoothstep(32, 14, row[0]) * 10
			edge.z += 4.0 + side * ratio * width * 0.46 - 1.2 * ratio * ratio - 8 * smoothstep(75, 96, row[0])
			ridge.append(edge)
		panels.append(ridge)
	_bands(panels, [GILT, TARNISH, "493544", "493544", TARNISH, GILT], false)

func _chasuble_sleeve(side: int) -> void:
	var rings: Array[PackedVector3Array] = []
	for line in [
		[41, 110, 11], [49, 110, 12], [59, 109, 13], [66, 108, 16], [68, 107, 17.5],
		[70, 106, 19], [73, 105, 21], [74, 105, 21], [74, 105, 19.5],
		[69, 107, 16], [61, 110, 11], [61, 110, 7], [74, 110, 6.5]
	]:
		var ring := PackedVector3Array()
		for sample in 24:
			var angle := sample * TAU / 24
			var fold: float = line[2] * (1.0 + 0.057 * sin(6 * angle))
			ring.append(Vector3(side * line[0], line[1] - side * sin(angle) * fold, cos(angle) * fold * 0.9))
		rings.append(ring)
	_bands(rings, [PEACOCK, PEACOCK, PEACOCK, "3e9484", PEACOCK, GILT, TARNISH, GILT, VELVET, "161427", "100f1a", VELVET])

func _cope(point: Vector3, angle: float) -> Vector3:
	point.y += 14 * absf(sin(angle)) - 10 * pow(maxf(cos(angle), 0.0), 5)
	point.z += 2.4 * cos(6 * angle)
	return point

func _shroud(point: Vector3, angle: float) -> Vector3:
	var weight := smoothstep(188, 100, point.y)
	var wave := sin(18 * angle + weight) * (1.2 + weight * 1.6)
	point.x += sin(angle) * wave
	point.z += cos(angle) * wave
	point.y += weight * (6.0 * cos(angle * 4.0) + 8.0 * cos(angle))
	return point

func _funerary_mask(side: int) -> void:
	var rings: Array[PackedVector3Array] = []
	for profile in [
		[[0, 157, 39], [0, 165, 37], [0, 180, 33], [12, 183, 31], [23, 182, 25], [30, 174, 15],
		[33, 164, 9], [33, 154, 9], [31, 145, 12], [25, 139, 16], [20, 128, 19], [12, 116, 23],
		[0, 108, 29], [0, 123, 33], [0, 131, 36], [3.7, 135, 37], [0, 146, 41], [0, 153, 40]],
		[[3, 157, 37], [6, 163, 37], [9, 169, 35], [15, 173, 32], [23, 172, 28], [28, 169, 23],
		[30, 164, 20], [30, 155, 20], [28, 148, 24], [24, 144, 27], [19, 139, 30], [13, 135, 32],
		[6, 123, 32], [6, 134, 34], [6, 141, 35], [5, 146, 35], [4, 150, 36], [3, 154, 37]],
		[[4, 156, 36], [7, 158, 36], [11, 161, 35], [17, 164, 33], [22, 165, 30], [25, 164, 27],
		[27, 161, 25], [27, 156, 25], [25, 151, 27], [22, 147, 29], [18, 144, 31], [14, 142, 32],
		[10, 139, 33], [9, 143, 33.5], [7, 145, 34], [5, 149, 35], [4, 152, 35], [4, 154, 36]]
	]:
		var ring := PackedVector3Array()
		for point in profile:
			ring.append(Vector3(side * point[0], point[1], point[2]))
		if side > 0:
			ring.reverse()
		rings.append(ring)
	for inset: float in [0.11, 0.3, 0.93]:
		var ring := PackedVector3Array()
		for point in rings[2]:
			var inner := point.lerp(Vector3(15 * side, 153, 19), inset)
			inner.z -= 10 * inset * (1 - inset)
			ring.append(inner)
		rings.append(ring)
	_bands(rings, ["cfb98e", "fff0c8", "986a4c", "352732", "070719"])

func _reliquary() -> void:
	var crown: Array[PackedVector3Array] = []
	for level in [
		[169, 34, 34], [171, 37, 36], [174, 38, 36], [178, 36, 35],
		[187, 37, 36], [190, 39, 38], [192, 39, 38], [194, 37, 36]
	]:
		var ring := PackedVector3Array()
		for index in 48:
			var angle := TAU * index / 48
			var peak := cos(8 * angle) * 0.5 + 0.5
			var height: float = level[0] - 8 * pow(peak, 2) * smoothstep(193, 169, level[0])
			var radius: float = peak * 2 + smoothstep(170, 192, level[0])
			ring.append(Vector3(sin(angle) * (level[1] + radius), height, cos(angle) * (level[2] + radius)))
		crown.append(ring)
	_bands(crown, [TARNISH, GILT, TARNISH, "b67e4080", TARNISH, GILT, TARNISH])
	turn("123139", [[181, 33, 32], [194, 34, 33], [203, 30, 28], [210, 14, 14], [212, 1, 1]], 24)
	for peak in 8:
		frame.basis = Basis(Vector3.UP, peak * TAU / 8)
		var height := 239 if peak == 0 else (228 if peak % 2 == 0 else 218)
		var spire: Array[PackedVector3Array] = []
		for level in [[187, 12.5, 33], [193, 14, 35.5], [200, 11, 37.4], [height - 10, 3, 43], [height, 0.15, 47]]:
			var ring := PackedVector3Array()
			for point in [[0, 3.5], [0.8, 0.4], [1, -2], [0.8, -5.8], [0, -7], [-0.8, -5.8], [-1, -2], [-0.8, 0.4]]:
				ring.append(Vector3(point[0] * level[1], level[0], level[2] + point[1] * minf(1, level[1] * 0.25)))
			spire.append(ring)
		_loft(GILT, spire, true, true)
		gem(TARNISH, Vector3(0, 192, 39), 7.5, 20)
		gem("17404480", Vector3(0, 192, 41.3), 5, 14)
		if peak == 0:
			gem(WISP, Vector3(0, 192, 43.5), 2.6, 8.3)

func frost_regent() -> void:
	_shoes("26345680", 0.0)
	bind("spine")
	turn("171c3a", [[29, 33, 25], [47, 31, 22], [72, 21, 17], [97, 30, 21], [115, 33, 20], [128, 15, 13]], 24)
	softness = 0.37
	_winter_robe(false)
	turn("22315880", [[63, 29, 23], [69, 28, 22], [77, 26, 21], [92, 33, 26], [108, 38, 27]], 20, 0, _fauld)
	turn(FROST, [[63, 30, 25], [65, 29, 24], [67, 28.5, 23]], 20, 0, _fauld, false)
	bind("chest")
	cloth = true
	_winter_robe(true)
	cloth = false
	_frozen_mantle()
	for side in SIDES:
		var suffix := ".l" if side > 0 else ".r"
		bind("upperarm" + suffix)
		sweep("202448", [[side * 17, 110, 0, 12], [side * 27, 110, 0, 17], [side * 37, 110, 0, 13], [side * 48, 110, 0, 8]], 12)
		bind("lowerarm" + suffix)
		sweep("212342", [[side * 41, 110, 0, 9], [side * 51, 110, 0, 10], [side * 71, 110, 0, 7]], 12)
		sweep("4177a880", [[side * 48, 110, -3, 13], [side * 51, 110, -2, 14], [side * 68, 110, 0, 8.5], [side * 75, 110, 0, 9]], 8)
		sweep(FROST, [[side * 47, 110, -3, 11], [side * 48, 110, -3, 14], [side * 51, 110, -2, 14.5]], 8)
		sweep("9ce5f580", [[side * 69, 110, 0, 8.6], [side * 72, 110, 0, 9.6], [side * 73, 110, 0, 9]], 8)
		hand(side, "6e99bb80")
	bind("head")
	head_scale = Vector3(0.94, 0.92, 0.94)
	_glacier()
	blade_grip(40)
	plate(FROST, [[-10, 26], [10, 26], [14, 76], [0, 115], [-14, 76]], 5, 10, 0.35)
	plate(AQUA, [[-2, 30], [2, 30], [4, 74], [0, 98], [-4, 74]], 5.3, 4)
	plate(IRON, [[-25, 35], [-14, 19], [14, 19], [25, 35], [10, 28], [0, 34], [-10, 28]], 8, 16)
	gem(AQUA, Vector3(0, 26, 8), 7, 11)

func _winter_robe(cape: bool) -> void:
	var opening := 1.53 if cape else 0.13
	var profile := [
		[12, 77, 36, 22, -43], [37, 67, 34, 18, -41], [69, 53, 35, 11, -36],
		[99, 49, 32, 4, -16], [117, 41, 23, 1, -6], [129, 25, 18, 0, 0]
	] if cape else [
		[14, 52, 48, 2, -4], [39, 43, 37, 0, 0], [63, 28, 22, 0, 0],
		[76, 24, 19, 0, 0], [95, 31, 25, 0, 0], [115, 38, 24, 0, 0]
	]
	var rings: Array[PackedVector3Array] = []
	for section in profile:
		var ring := PackedVector3Array()
		for index in 49:
			var angle := lerpf(opening, TAU - opening, index / 48.0)
			var point := Vector3(sin(angle) * section[1] + section[3], section[0], cos(angle) * section[2] + section[4])
			if cape:
				var train := smoothstep(122, 12, point.y)
				point.z += (2 + 5 * train) * sin(10 * angle + point.y * 0.031)
				point.y += train * (16 + 17 * cos(angle) + 6 * cos(9 * angle) + 0.14 * point.x)
			else:
				var flare := smoothstep(77, 14, point.y)
				point.y += flare * (6 + 8 * cos(angle) - point.x * 0.17 + 5 * cos(6 * angle))
				point.x += flare * 3 * sin(7 * angle)
				point.z += flare * 3 * cos(7 * angle)
			ring.append(point)
		rings.append(ring)
	var hem: Array[PackedVector3Array] = [rings[0]]
	for step in [0.07, 0.17, 0.22, 0.26]:
		var stripe := PackedVector3Array()
		for index in 49:
			var barb := 0.42 if index % 6 == 2 else 0.07
			var rise: float = step + (barb if step >= 0.22 else 0.0)
			stripe.append(rings[0][index].lerp(rings[1][index], rise))
		hem.append(stripe)
	_bands(hem, ["95d9ed80", "1b4278", "4890bc", "b3f3ff80"], false)
	rings[0] = hem[-1]
	_ice(rings, ["376cb0", "224886", "172954", "203576", "2e5d94", "254c7a"], false)

func _frozen_mantle() -> void:
	var rings: Array[PackedVector3Array] = []
	for section in [[74, 30, 25], [83, 41, 31], [87, 43, 32], [94, 48, 34], [99, 51, 35], [102, 52, 35], [105, 50, 34], [109, 39, 31], [120, 23, 22], [134, 19, 17]]:
		var ring := PackedVector3Array()
		for index in 32:
			var angle := TAU * index / 32
			var shoulder := absf(sin(angle))
			var wind := sin(angle - 0.53)
			var front := maxf(0, cos(angle))
			var rise := 21 * shoulder + 9 * wind + 7 * pow(shoulder, 8) + 12 * (1 - front)
			var flare := smoothstep(79, 104, section[0]) * smoothstep(122, 104, section[0])
			var edge := flare * (3 * cos(7 * angle) + shoulder * 6 * cos(13 * angle) + 17 * pow(maxf(0, wind), 7))
			var height: float = section[0] + (rise + edge) * smoothstep(135, 106, section[0])
			var radius: float = section[1] + edge
			var depth: float = section[2] + 4 * pow(front, 12) + 0.48 * edge
			ring.append(Vector3(sin(angle) * radius, height, cos(angle) * depth))
		rings.append(ring)
	_ice(rings, ["121c43", "273c78", "508ec0", "16346e", "5fa8df", "dcffff", "7bf2ff", "226baf", "1c2856", "111630"])

func _glacier() -> void:
	var jaw := [Vector3(0, 107, 34), Vector3(3, 110, 32), Vector3(7, 118, 27), Vector3(14, 121, 26), Vector3(18, 119, 22), Vector3(23, 124, 17), Vector3(26, 123, 10), Vector3(29, 118, 0), Vector3(28, 122, -13), Vector3(22, 126, -21), Vector3(13, 116, -25), Vector3(0, 123, -27)]
	var cheek := [Vector3(0, 119, 38), Vector3(3, 134, 39), Vector3(8, 137, 37), Vector3(15, 137, 33), Vector3(21, 139, 31), Vector3(28, 146, 24), Vector3(33, 154, 15), Vector3(36, 157, 2), Vector3(35, 157, -12), Vector3(28, 153, -24), Vector3(16, 151, -33), Vector3(0, 146, -36)]
	var brow := [Vector3(0, 177, 42), Vector3(3, 153, 43), Vector3(8, 154, 40), Vector3(15, 157, 38), Vector3(21, 160, 34), Vector3(28, 166, 27), Vector3(33, 166, 16), Vector3(36, 161, 2), Vector3(35, 161, -12), Vector3(28, 157, -24), Vector3(16, 155, -33), Vector3(0, 150, -36)]
	var peaks := [Vector3(0, 239, 29), Vector3(6, 218, 32), Vector3(13, 183, 34), Vector3(20, 195, 32), Vector3(31, 213, 24), Vector3(32, 182, 21), Vector3(39, 190, 9), Vector3(52, 230, -8), Vector3(41, 186, -19), Vector3(37, 200, -34), Vector3(20, 181, -37), Vector3(0, 216, -44)]
	var rings: Array[PackedVector3Array] = []
	for layer in 14:
		rings.append(PackedVector3Array())
	for index in range(-10, 12):
		var column := absi(index)
		var mirror := Vector3(-1 if index < 0 else 1, 1, 1)
		var base: Vector3 = jaw[column] * mirror
		var lower: Vector3 = cheek[column] * mirror
		var upper: Vector3 = brow[column] * mirror
		var peak: Vector3 = peaks[column] * mirror
		peak.x += 8 * pow(maxf(0, peak.z / 34.0), 6)
		if index < 0:
			peak.y -= 27 if index == -7 else 9
		var inward := Vector3(lower.x, 0, lower.z).normalized()
		var hollow := smoothstep(7, 4, column)
		var floor := lower.lerp(upper, 0.28 * (1 - hollow)) - inward * 6.8 * hollow
		var roof := upper.lerp(lower, 0.17 * (1 - hollow)) - inward * 9.5 * hollow
		var heart := floor.lerp(roof, 0.53 + 0.21 * smoothstep(1, 6, column))
		var light: Vector3 = (roof - floor) * [0.39, 0.075, 0.14, 0.13, 0.093, 0.052, 0.006][mini(column, 6)]
		var fold := upper.lerp(peak, 0.16 if column % 2 == 0 else 0.46) + inward * (4.4 if column % 2 else 0.2)
		var outline := [
			base, lower, lower + (upper - lower).limit_length(12) * 0.1 - inward * 1.5 * hollow,
			floor, heart - light, heart - light * 0.64, heart + light * 0.64, heart + light, roof,
			upper, upper + inward * 0.85 + Vector3.UP * 1.5, fold, peak,
			peak * Vector3(0.53, 0, 0.54) + Vector3.UP * 175
		]
		for layer in outline.size():
			rings[layer].append(outline[layer])
	for index in range(1, rings[0].size() - 1):
		_triangle(rings[0][0], rings[0][index], rings[0][index + 1], Color("16244e"))
		_triangle(rings[-1][0], rings[-1][index + 1], rings[-1][index], Color("255993"))
	_ice(rings.slice(0, 4), ["14224d", "428fbc", "a7fdff", "0e2148"])
	_ice(rings.slice(9), ["74dfff", "b3f6ff", "2769ba", "caffff", "2169a9"])
	var rift: Array[PackedVector3Array] = []
	var temples: Array[PackedVector3Array] = []
	for ring in rings.slice(3, 10):
		rift.append(ring.slice(4, 17))
		temples.append(ring.slice(16) + ring.slice(0, 5))
	_bands(rift, ["070d23", "137ef700", "65ffff00", "137ef700", "070d23", "163460"], false)
	_loft("204779", temples, false, false)

func _ice(rings: Array[PackedVector3Array], colors: Array, closed := true) -> void:
	for level in rings.size() - 1:
		var lower := rings[level]
		var upper := rings[level + 1]
		for index in lower.size() if closed else lower.size() - 1:
			var next := (index + 1) % lower.size()
			var tint := 1.0 if index % 2 else 0.82
			var normal := (upper[next] - lower[index]).cross(upper[index] - lower[index]).normalized()
			_vertex(lower[index], normal, tint, Color(colors[level]))
			_vertex(upper[index], normal, tint, Color(colors[level + 1]))
			_vertex(upper[next], normal, tint, Color(colors[level + 1]))
			normal = (lower[next] - lower[index]).cross(upper[next] - lower[index]).normalized()
			_vertex(lower[index], normal, tint, Color(colors[level]))
			_vertex(upper[next], normal, tint, Color(colors[level + 1]))
			_vertex(lower[next], normal, tint, Color(colors[level]))

func harvest_fiend() -> void:
	bind("hips")
	turn("4a2828", [[46, 22, 14], [52, 23, 16], [61, 20, 14]], 16)
	bind("spine")
	turn("57322b", [[48, 27, 21], [65, 20, 16], [78, 18, 14], [104, 30, 20], [116, 22, 16]], 18)
	for stalk in range(-4, 5):
		var bend := sin(stalk * 1.7)
		sweep("c78341" if stalk % 2 else "8c5034", [[stalk * 4, 63, 16 - stalk * stalk * 0.34, 2.7], [stalk * 3.8, 71, 16 - stalk * stalk * 0.34, 2.3], [stalk * 4 + 3 * bend, 87, 18 - stalk * stalk * 0.36, 3.4], [stalk * 6, 111, 21 - stalk * stalk * 0.43, 3.8]], 6)
	turn("65303b", [[38, 41, 31, 5], [50, 37, 28, 4], [63, 23, 20], [72, 20, 17]], 38, 0.0, _tattered, false)
	turn("24615c", [[29, 49, 37, 6], [48, 43, 35, 6], [56, 38, 30, 5], [64, 23, 19], [76, 22, 18], [93, 30, 23], [109, 37, 25]], 48, 0.53, _tattered)
	turn("5b2b26", [[61, 26, 22], [75, 23, 20]], 24, 0, _belt, false)
	for wrap in 3:
		var height := 62 + 4 * wrap
		var width := 27 - wrap
		turn("edac55" if wrap == 1 else "b86c32", [[height, width, width - 3], [height + 2, width + 1, width - 2], [height + 4, width - 1, width - 4]], 26, 0, _belt, false)
	sweep("cf843e", [[6, 70, 21, 2.2], [10, 65, 24, 3.1], [16, 62, 22, 2.4], [18, 54, 25, 1.8], [15, 44, 30, 1.7]], 7)
	sweep("e6a754", [[13, 69, 20, 2.1], [11, 64, 25, 3.2], [7, 57, 26, 2.1], [6, 49, 31, 1.6]], 7)
	bind("chest")
	cloth = true
	turn("612333", [[40, 56, 32, 13, -31], [64, 49, 26, 9, -22], [92, 38, 21, 5, -6], [115, 25, 16]], 42, 1.27, _tattered)
	cloth = false
	turn("84253b", [[86, 45, 33], [97, 40, 30], [106, 34, 26], [116, 25, 18]], 48, 0.0, _tattered, false)
	turn("a3282f", [[94, 29, 23], [99, 38, 32], [105, 42, 34], [113, 40, 30], [119, 38, 30], [128, 24, 20]], 34, 0, _collar)
	turn("eb7936", [[103, 41.2, 33.9], [105, 42.5, 34.4]], 34, 0, _collar, false)
	turn("d6462e", [[105, 35, 28], [112, 43, 35], [117, 41, 33], [121, 37, 31], [125, 30, 26]], 34, 0, _belt, false)
	for side in SIDES:
		var suffix := ".l" if side > 0 else ".r"
		bind("upperleg" + suffix)
		turn("5f3928", [[21, 6, 6, side * 17], [34, 6.5, 7, side * 18], [44, 6, 6, side * 16], [55, 7, 7, side * 14]], 8)
		bind("lowerleg" + suffix)
		turn("61332d", [[8, 8, 10, side * 17], [21, 8, 10, side * 17], [32, 7, 8, side * 17]], 11)
		turn("995632", [[16, 8, 10, side * 17], [21, 10, 11, side * 17], [24, 11, 13, side * 17], [28, 9, 11, side * 17]], 12, 0, _boot)
		bind("foot" + suffix)
		turn("4d2a32", [[0, 9, 14, side * 17, 3], [2, 11, 18, side * 17, 5], [6, 12, 20, side * 17, 6], [10, 11, 20, side * 17, 6], [13, 9, 14, side * 17, 2], [18, 8, 10, side * 17]], 16, 0, _clog)
		bind("upperarm" + suffix)
		sweep("284343", [[side * 15, 110, 0, 12], [side * 27, 110, 0, 16], [side * 38, 110, 0, 12], [side * 47, 110, 0, 9]], 12)
		bind("lowerarm" + suffix)
		sweep("32625b", [[side * 40, 110, 0, 8], [side * 47, 110, 0, 10], [side * 56, 110, 0, 14], [side * 62, 110, 0, 11], [side * 66, 110, 0, 8], [side * 73, 110, 0, 10]], 14)
		for cord in [62, 65]:
			sweep("d6964d", [[side * cord, 110, 0, 11], [side * (cord + 1), 110, 0, 11.6], [side * (cord + 3), 110, 0, 10]], 12)
		for straw in 13:
			var angle := TAU * straw / 13
			var root := Vector3(side * 65, 110 + 7 * sin(angle), 7 * cos(angle))
			_straw(root, Vector3(side * (12 + 4 * sin(angle * 4)), 7 * sin(angle), 7 * cos(angle)), straw)
		hand(side, "57302c")
	bind("head")
	_lantern()
	_hay_hat()
	blade_grip(83)
	flow(STEEL, [[0, 76, 0, 7], [18, 87, 0, 10], [34, 78, 0, 8], [40, 56, 0, 7], [30, 31, 0, 4], [21, 21, 0, 0.4]], 6, 0.56)
	gem(EMBER, Vector3(0, 78, 7), 5, 7)

func _clog(point: Vector3, angle: float) -> Vector3:
	var toe := smoothstep(13, 26, point.z) * pow(maxf(0, cos(angle)), 9)
	point.z += 7 * toe
	point.y += 9 * toe
	return point

func _tattered(point: Vector3, angle: float) -> Vector3:
	var fringe := smoothstep(56, 30, point.y) + smoothstep(98, 86, point.y) * smoothstep(78, 86, point.y)
	var folds := (sin(7 * angle + 0.03 * point.y) + 0.63 * cos(13 * angle)) * smoothstep(0, 17, absf(point.y - 69)) * smoothstep(110, 91, point.y)
	point.x += sin(angle) * folds * 3
	point.z += cos(angle) * folds * 3
	var tear := 7 * sin(13 * angle + 1.3) + 4 * cos(23 * angle) + 0.24 * point.x + 3 * folds
	point.y += fringe * minf(tear, 8 if point.y > 78 else 17)
	return point

func _lantern() -> void:
	var cuts := [
		Vector4(128, 143, 157, 157), Vector4(128, 143, 157, 157), Vector4(129, 143, 153, 158),
		Vector4(129, 144, 151, 160), Vector4(130, 144, 150, 162), Vector4(131, 145, 150, 164),
		Vector4(132, 146, 151, 166), Vector4(133, 147, 152, 168), Vector4(134, 148, 154, 170),
		Vector4(136, 149, 156, 172), Vector4(138, 150, 159, 174), Vector4(140, 151, 162, 175),
		Vector4(142, 153, 166, 176), Vector4(144, 154, 170, 176), Vector4(147, 156, 175, 175),
		Vector4(150, 158, 175, 175), Vector4(154, 160, 175, 175), Vector4(159, 163, 175, 175),
		Vector4(165, 165, 175, 175)
	]
	var skin: Array[PackedVector3Array] = []
	for level in 16:
		skin.append(PackedVector3Array())
	for index in range(-40, 40):
		var angle := TAU * index / 80
		var cut: Vector4 = cuts[mini(18, absi(index))]
		if index in [-6, -5, 8, 9]:
			cut.y -= 6
		if index in [2, 3, -11, -10]:
			cut.x += 6
		if index < 0:
			cut.w += (cut.w - cut.z) * 0.09
		var heights := [118.1, 119.5, 122, lerpf(122, cut.x, 0.34), lerpf(122, cut.x, 0.7), cut.x,
			cut.y, lerpf(cut.y, cut.z, 0.35), lerpf(cut.y, cut.z, 0.68), cut.z,
			cut.w, lerpf(cut.w, 185, 0.38), lerpf(cut.w, 185, 0.74), 187, 190, 191.9]
		for level in heights.size():
			var height: float = heights[level]
			var latitude := (height - 155) / 37
			var lobe := pow(absf(cos(5 * angle + latitude * 0.43 + 0.27)), 0.56)
			var radius := (42 + 6.5 * lobe + sin(3 * angle)) * pow(1 - pow(absf(latitude), 2.45), 0.42)
			var width := radius * sin(angle)
			skin[level].append(Vector3(width - 3 * latitude, height - 0.08 * width + 1.6 * sin(3 * angle), 1 + radius * cos(angle) * 0.88))
	softness = 0.88
	_loft("c44314", skin.slice(0, 6), true, false)
	_loft("ed6317", skin.slice(6, 10), true, false)
	_loft("df5612", skin.slice(10), true, false)
	_carve(skin[5], skin[6], 22, 58)
	_carve(skin[9], skin[10], 26, 39)
	_carve(skin[9], skin[10], 41, 54)
	var fire: Array[PackedVector3Array] = []
	for section in [[123, 23], [137, 35], [152, 39], [167, 37], [181, 25]]:
		var ring := PackedVector3Array()
		for index in 32:
			var angle := TAU * index / 32
			ring.append(Vector3(section[1] * sin(angle), section[0], section[1] * cos(angle) * 0.9))
		fire.append(ring)
	_bands(fire, ["ee490500", "ff851500", "ffbc2b00", "ff670900"])

func _carve(lower: PackedVector3Array, upper: PackedVector3Array, start: int, end: int) -> void:
	for side in SIDES:
		var edge := lower if side > 0 else upper
		var rows: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
		for index in range(start, end + 1):
			var point := edge[index]
			var wall: Vector3 = (upper[index] - lower[index]) * (0.105 * side)
			var inside := Vector3(point.x * 0.72, lerpf(point.y, 155, 0.12), point.z * 0.72)
			rows[0].append(point)
			rows[1].append(point.lerp(inside, 0.23) + wall)
			rows[2].append(inside)
		if side < 0:
			rows.reverse()
		_bands(rows, ["70141b", "e33a0600"] if side > 0 else ["a8210600", "441320"], false)

func _hay_hat() -> void:
	turn("62302a", [[177, 29, 27], [180, 51, 42], [176, 67, 55], [178, 69, 57]], 48, 0, _thatch, false)
	turn("bc7234", [[178, 69, 57], [181, 67, 56], [185, 56, 47], [191, 44, 37, -2], [199, 31, 27, -6], [205, 24, 21, -11], [210, 14, 14, -15], [211, 7, 7, -15]], 48, 0, _thatch, false)
	turn("532332", [[194, 39, 33, -4], [197, 37, 31, -5], [202, 29, 26, -8], [204, 27, 24, -10]], 36, 0, _thatch, false)
	turn("8c3925", [[189, 50, 42, -1], [191, 47, 39, -2], [192, 44, 38, -2]], 48, 0, _thatch, false)
	for stalk in 80:
		var angle := TAU * stalk / 80
		var point := _thatch(Vector3(49 * sin(angle) - 1, 188, 41 * cos(angle)), angle)
		var length := 24 + sin(angle * 17) * 6 + cos(angle * 7) * 4
		var tip := _thatch(Vector3((49 + length) * sin(angle), 176, (41 + length * 0.88) * cos(angle)), angle)
		_straw(point, tip - point - Vector3.UP * 4 * sin(angle * 27), stalk)
	sweep("57512b", [[-14, 201, 0, 14], [-15, 215, 0, 11], [-8, 225, -2, 9], [10, 232, -3, 7], [25, 231, -3, 5], [31, 222, -2, 4], [28, 217, -1, 3], [23, 218, 0, 0.4]], 9)
	sweep("928033", [[-16, 202, 10, 3], [-17, 214, 9, 2], [-10, 224, 6, 2.6], [9, 230, 3, 1.7], [24, 230, 1, 1.4], [31, 222, 1, 0.35]], 6)

func _thatch(point: Vector3, angle: float) -> Vector3:
	var flare := smoothstep(14, 62, Vector2(point.x, point.z).length())
	var straw := 2.6 * sin(21 * angle) + 1.9 * sin(12 * angle)
	point.y += 0.19 * point.x + flare * (7 * cos(angle) - 6 * sin(3 * angle) + 3 * cos(5 * angle) + straw * 0.43)
	point.x += sin(angle) * straw * flare
	point.z += cos(angle) * straw * flare
	return point

func _straw(root: Vector3, reach: Vector3, index: int) -> void:
	var mid := root + reach * 0.56 + Vector3.UP
	var tip := root + reach
	var dye: String = ["ca8031", "f7bc5d", "995022"][index % 3]
	sweep(dye, [[root.x, root.y, root.z, 2.3], [mid.x, mid.y, mid.z, 1.7], [tip.x, tip.y, tip.z, 0.14]], 4, 0.54)

func plague_crow() -> void:
	var petrol := "174447"
	var raven := "162332"
	var brass := "d5944f80"
	_procession_limbs(petrol, raven, brass, false)
	bind("spine")
	turn("633438", [[49, 21, 18], [60, 25, 19], [75, 21, 17], [89, 24, 19], [104, 31, 21], [115, 25, 16]], 24, 0, _waistcoat)
	var coat := [[18, 46, 37, 0, -7], [25, 44, 35, 0, -5], [48, 34, 26, 0, 0], [62, 27, 21, 0, 0], [75, 23, 18, 0, 0], [85, 25, 19, 0, 0], [98, 31, 23, 0, 0], [107, 35, 23, 0, 0], [117, 26, 19, 0, 0]]
	turn(petrol, coat, 40, 0.3, _frock)
	turn(brass, [[18, 46.3, 37.3, 0, -7], [19.5, 46, 37, 0, -6.5]], 40, 0.3, _frock)
	for side in SIDES:
		var edging: Array = []
		for row in coat:
			var point := _frock(Vector3(side * sin(0.3) * row[1], row[0], cos(0.3) * row[2] + row[4]), side * 0.3)
			edging.append([point.x, point.y, point.z, 0.84])
		sweep(brass, edging, 5)
		sweep("276262", [[side * 6, 73, 18, 0.3], [side * 10, 87, 18, 5], [side * 15, 97, 17, 8], [side * 20, 107, 12, 9], [side * 20, 113, 9, 2]], 6, 0.41)
		for button in range(4):
			oval(brass, Vector3(side * 3.5, 57 + 10 * button + side * 1.5, 17.5 + absf(button - 1.65) * 1.4), Vector3(1.7, 1.7, 1.1), 8, 4)
	bind("chest")
	cloth = true
	turn(raven, [[14, 53, 26, -6, -34], [34, 48, 25, -5, -31], [78, 40, 25, -2, -22], [106, 38, 21, 0, -13], [126, 28, 22, 0, -7]], 32, 1.56, _wing)
	cloth = false
	turn(raven, [[91, 23, 24], [99, 40, 29], [108, 48, 33], [118, 47, 34], [128, 40, 32], [137, 32, 26], [141, 22, 19]], 32, 0, _hackles)
	for side in SIDES:
		for layer in 2:
			for index in 9:
				var angle: float = side * (0.18 + index * 0.34 + 0.15 * layer)
				var direction := Vector3(sin(angle), 0, cos(angle))
				var flank := absf(direction.x)
				var start := direction * Vector3(29, 0, 27) + Vector3(0, 126 + 10 * layer, 3)
				var end := direction * Vector3(53 + 5 * layer, 0, 36) + Vector3(side * 7, 77 + 17 * layer + 10 * flank + 4 * sin(7 * angle), -12 - 12 * flank)
				var fold := direction * Vector3(56, 0, 41) + Vector3(0, 104 + 10 * layer, -2)
				_quill(["244055", "324f5c", raven, "20535a"][(index + layer) % 4], start, fold, end, direction, 10.5, index < 3)
	bind("head")
	head_scale = Vector3(0.91, 0.87, 0.93)
	frame.origin = Vector3(0, -4, 8)
	turn(raven, [[113, 16, 21, 0, -6], [127, 28, 29, 0, -3], [144, 36, 34], [157, 38, 35], [171, 33, 30], [180, 27, 24]], 28)
	for side in SIDES:
		for index in 5:
			var height := 131.0 + index * 7.0
			_quill("284452" if index % 2 else "1a2a3b", Vector3(side * 19, height + 5, 25), Vector3(side * 42, height - 5, 10), Vector3(side * (39 + index * 2), height - 19 + 3 * index, -18), Vector3(side, 0.15, 0.5), 7)
	_crow_mask(brass)
	frame *= Transform3D(Basis(Vector3.BACK, 0.128) * Basis(Vector3.RIGHT, 0.074), Vector3(0, 179, -1))
	turn("211b2a", [[-3, 26, 25], [-5, 46, 43], [-7, 57, 53], [-6, 63, 58], [-3, 64, 59], [-1, 60, 55], [0, 54, 50], [1, 43, 40], [4, 34, 34]], 44, 0, _battered, false)
	turn("8c563980", [[-5.8, 63.5, 58.5], [-4.3, 64.4, 59.4], [-3.6, 64.4, 59.4]], 44, 0, _battered, false)
	turn("28212d", [[-2, 39, 37], [8, 37, 35], [23, 33, 31, 1], [27, 34, 32, 2], [29, 32, 30, 3], [36, 32, 31, 6], [49, 37, 33, 10], [53, 39, 34, 11], [56, 38, 33, 12], [57, 35, 30, 12], [56, 30, 25, 12], [53, 25, 22, 12], [53, 9, 8, 12]], 36, 0, _battered)
	turn("723731", [[2, 40, 38], [5, 41, 39], [13, 37.5, 36], [16, 38, 36], [20, 36, 34]], 32, 0, _sash, false)
	turn(brass, [[17, 38.3, 36.3], [18.4, 38, 36]], 32, 0, _sash, false)
	_quill("2c6264", Vector3(29, 10, 21), Vector3(41, 54, 25), Vector3(70, 56, 1), Vector3.BACK, 8.8, true)
	_quill(raven, Vector3(29, 11, 22), Vector3(43, 36, 29), Vector3(63, 31, 13), Vector3.BACK, 7.5, true)
	frame *= Transform3D(Basis(Vector3.UP, 0.54) * Basis(Vector3.BACK, -0.07), Vector3(20, 9.5, 33))
	for side in SIDES:
		sweep(brass, [[side * 10, -7, 1, 1.4], [side * 10, 7, 1, 1.4], [-side * 10, 7, 1, 1.4]], 6)
	sweep(brass, [[-10, 0, 1, 1.1], [1, -1, 3, 1.6]], 6)
	blade_grip(48)
	turn("46313b80", [[34, 5], [39, 10], [45, 15], [47, 16], [50, 15]], 8)
	turn(brass, [[45, 15.6], [47, 16.8], [49, 16.4]], 8)
	turn("287c7000", [[48, 10], [56, 12], [70, 10], [76, 8]], 8)
	turn("28344380", [[73, 13], [76, 16], [79, 16], [84, 9], [86, 7], [90, 6]], 8)
	turn(brass, [[75, 15], [76, 17], [78, 17], [79, 16]], 8)
	sweep(brass, [[-5, 89, 0, 1.5], [-6, 95, 0, 1.5], [0, 99, 0, 1.5], [6, 95, 0, 1.5], [5, 89, 0, 1.5]], 6)
	for bar in 8:
		frame.basis *= Basis(Vector3.UP, TAU / 8.0)
		sweep("563d3580", [[0, 47, 14, 2.9], [0, 56, 15, 1.3], [0, 69, 13, 1.1], [0, 77, 14, 3]], 6)
		frame.basis *= Basis(Vector3.UP, PI / 8.0)
		sweep("70ffbd00", [[0, 49, 9.7, 1], [0, 57, 10.2, 4], [1, 63, 9.6, 3], [-1, 70, 9.2, 1.7], [0, 74, 8.6, 0.2]], 6)
		frame.basis *= Basis(Vector3.UP, -PI / 8.0)

func _crow_mask(brass: String) -> void:
	var mask := frame
	var rows: Array[PackedVector3Array] = []
	var seam: Array = []
	for bend in [
		[33, 176, 18, 143, 10, 126, 5], [30, 174, 30, 140, 23, 124, 19],
		[24, 171, 37, 137, 31, 124, 27], [18, 159, 44, 135, 43, 125, 35],
		[14, 154, 57, 134, 54, 127, 47], [11, 148, 68, 131, 64, 125, 58],
		[8, 139, 76, 126, 71, 120, 66], [5.5, 129, 81, 118, 76, 115, 71],
		[3, 116, 82, 111, 78, 108, 75], [0.35, 101, 78, 101, 77.5, 101, 77]
	]:
		var row := PackedVector3Array()
		var ridge := Vector3(0, bend[1], bend[2])
		var edge := Vector3(bend[0], bend[3], bend[4])
		var jaw := Vector3(0, bend[5], bend[6])
		row.append(ridge)
		for side in SIDES:
			var cheek := edge * Vector3(side, 1, 1)
			var fullness := smoothstep(25, 60, edge.z)
			var contour := PackedVector3Array([
				ridge.lerp(cheek, 0.24) + Vector3(side * edge.x * (0.03 + 0.15 * fullness), 0, 0),
				ridge.lerp(cheek, 0.69) + Vector3(side * edge.x * (0.05 + 0.21 * fullness), 0, 0),
				cheek, cheek.lerp(jaw, 0.43) + Vector3(side * edge.x * 0.22, 0, 0)
			])
			if side > 0:
				contour.reverse()
				row.append(jaw)
			row.append_array(contour)
		rows.append(row)
		seam.append([edge.x, edge.y, edge.z, minf(1.12, edge.x * 0.15)])
	softness = 0.51
	_loft("28334380", rows, true, true)
	for side in SIDES:
		frame = mask
		for knot in seam:
			knot[0] = side * absf(knot[0])
		sweep(brass, seam, 6)
		for vent in 3:
			var center := Vector3(side * (16 - 2 * vent), 141 - vent * 1.5, 46 + vent * 4.9)
			oval("131021", center, Vector3(1.1, 1.7, 1.65), 7, 4)
		frame *= Transform3D(Basis(Vector3.UP, side * 0.55), Vector3(side * 21, 155, 34.6))
		var lens := frame
		frame.basis *= Basis(Vector3.RIGHT, PI / 2)
		turn("21232d", [[-18, 21], [-5, 19], [1, 16.6], [3, 14.5]], 24, 0, Callable(), false)
		turn(brass, [[1.8, 15.2], [3, 15], [4.1, 13.7], [4.2, 12.6], [3, 11.6]], 24, 0, Callable(), false)
		turn("37263680", [[3, 11.6], [1.5, 11], [0, 10.7]], 24, 0, Callable(), false)
		turn("0d252980", [[1, 11.1], [1.4, 8], [1.7, 4]], 24)
		frame = lens
		flow("4d9d8900", [[-8, -5.3, 1.6, 0.1], [-3.5, -8, 1.7, 0.82], [1, -8.7, 1.65, 0.38], [5, -8.1, 1.6, 0.06]], 5)
		sweep("77b9ac00", [[-7, 0, 1.7, 0.16], [-6, 3.1, 1.8, 0.73], [-3.5, 6, 1.7, 0.17]], 6)
		flow("222331", [[-side * 22, 0, -6, 5], [-side * 12, 7, 2, 5], [side * 1, 12, 1.5, 5.1], [side * 15, 11, -2, 4.4], [side * 21, 8, -12, 1]], 8)
	frame = mask
	softness = 0.74

func _quill(color: String, start: Vector3, bend: Vector3, tip: Vector3, facing: Vector3, width: float, highlight := false) -> void:
	var rows: Array[PackedVector3Array] = []
	var rachis: Array = []
	for section in 7:
		var progress := section / 6.0
		var first := start.lerp(bend, progress)
		var last := bend.lerp(tip, progress)
		var center := first.lerp(last, progress)
		var direction := (last - first).normalized()
		var normal := facing.slide(direction).normalized()
		var span: Vector3 = direction.cross(normal) * width * [0.38, 0.82, 1, 0.93, 0.73, 0.42, 0.01][section]
		var keel := normal * span.length()
		rows.append(PackedVector3Array([center + keel * 0.34, center + span, center - keel * 0.21, center - span]))
		if highlight:
			var ridge := center + keel * 0.34
			rachis.append([ridge.x, ridge.y, ridge.z, span.length() * 0.042])
	_loft(color, rows, true, true)
	if highlight:
		sweep("488085", rachis, 5)

func _frock(point: Vector3, angle: float) -> Vector3:
	var hem := smoothstep(70, 18, point.y)
	point.y += hem * (14.0 * cos(angle) + 12.0 * absf(sin(angle * 2)) + 6.0 + 5.0 * maxf(0, cos(angle)))
	point.x += hem * (10.0 * sin(angle * 2.0) + 1.8 * sin(8 * angle))
	point.z += hem * (2.0 * cos(8 * angle) - 6.0)
	return point

func _waistcoat(point: Vector3, angle: float) -> Vector3:
	point.y -= smoothstep(60, 49, point.y) * 7.0 * sin(5 * angle) * sin(5 * angle)
	return point

func _wing(point: Vector3, angle: float) -> Vector3:
	var wind := smoothstep(123, 17, point.y)
	point.y += wind * (18 + 10 * cos(4 * angle) - 12 * cos(2 * angle))
	point.z += (2.0 + wind * 2.5) * cos(11 * angle)
	point.x -= wind * 7.0
	return point

func _hackles(point: Vector3, angle: float) -> Vector3:
	point.y += 6 * absf(sin(angle)) - 7 * cos(angle)
	point.z -= 5.0
	return point

func _battered(point: Vector3, angle: float) -> Vector3:
	var edge := smoothstep(39, 63, Vector2(point.x, point.z).length())
	var dent := smoothstep(18, 48, point.y)
	point.y += edge * (6 * sin(2 * angle + 0.7) + 4.6 * cos(3 * angle) - 2.5)
	point.y += dent * (3 * sin(3 * angle) - 0.15 * point.x + 2 * cos(5 * angle))
	point.z += dent * (1.7 * cos(4 * angle) - 3.0 * cos(2 * angle))
	point.x += 1.4 * sin(3 * angle + point.y * 0.12)
	return point

func _procession_limbs(sleeve: String, lining: String, metal: String, silk: bool) -> void:
	var leather := lining if silk else "3b2932"
	bind("hips")
	oval(lining, Vector3(0, 48, 0), Vector3(25, 18, 18), 12)
	for side in SIDES:
		var suffix := ".l" if side > 0 else ".r"
		var offset: int = side * 17
		bind("upperleg" + suffix)
		oval(lining, Vector3(offset, 40, 0), Vector3(8, 18, 8) if silk else Vector3(10, 20, 11), 12)
		bind("lowerleg" + suffix)
		if silk:
			turn(leather, [[9, 8, 9, offset], [21, 7, 8, offset], [32, 7.5, 8, offset]], 12)
		else:
			turn(leather, [[9, 8, 9, offset], [15, 8.5, 10, offset], [25, 11, 12, offset], [30, 11.5, 12.5, offset], [34, 12.5, 13, offset]], 16)
			turn(metal, [[30, 12, 13, offset], [32.5, 12.5, 13.5, offset]], 16, 0, _boot, false)
		bind("foot" + suffix)
		turn(INK, [[0, 10, 17, offset, 6], [1, 11, 20, offset, 7], [4, 11, 21, offset, 7]], 16)
		turn(leather, [[3.5, 11, 21, offset, 7], [7, 11, 21, offset, 7], [10, 10.5, 18, offset, 5], [12, 9, 14, offset, 3], [16, 8.5, 10, offset]], 16)
		turn(lining, [[11, 10.5, 15, offset, 3], [14, 10, 12, offset, 2]], 14, 0, Callable(), false)
		bind("upperarm" + suffix)
		sweep(sleeve, [[side * 19, 110, 0, 10], [side * 26, 110, 0, 13], [side * 34, 110, 0, 12], [side * 43, 110, -1, 9], [side * 49, 110, -1, 8]], 14)
		bind("lowerarm" + suffix)
		frame = Transform3D(Basis(Vector3.BACK, -side * PI / 2), Vector3(0, 110, 0))
		if silk:
			turn(sleeve, [[40, 7], [45, 10], [53, 10], [60, 12], [67, 16], [74, 20]], 24, 0, _bell_sleeve, false)
			turn(metal, [[70, 18.2], [71.5, 19.2]], 24, 0, _bell_sleeve, false)
			turn(lining, [[74, 20], [75, 19], [73, 17.5], [66, 14], [61, 10], [61, 6]], 24, 0, _bell_sleeve, false)
			turn(lining, [[60, 6], [69, 6.5], [74, 6]], 12)
		else:
			turn(sleeve, [[41, 7], [46, 10], [52, 9.5], [64, 9], [73, 10]], 16)
			turn(lining, [[64, 10], [71, 11], [74, 11], [74, 9]], 16)
			turn(metal, [[65, 10.4], [67, 11]], 16, 0, Callable(), false)
		hand(side, "9289b9" if silk else "271f2c")

func _bell_sleeve(point: Vector3, angle: float) -> Vector3:
	var flare := smoothstep(56, 75, point.y)
	point.y += 8 * sin(angle + 0.7) * flare
	point.z += (cos(5 * angle) * 2 + 3.5) * flare
	return point

func veil_witch() -> void:
	var indigo := "3f418e"
	var midnight := "21194b"
	var moon := "ffcf8080"
	var ghost := "b8e4ff00"
	_procession_limbs(indigo, midnight, moon, true)
	bind("spine")
	softness = 0.95
	turn(midnight, [[12, 50, 39], [23, 48, 37], [42, 40, 31], [57, 29, 22], [71, 20, 16], [82, 20, 16], [98, 26, 19, 0, 2], [110, 30, 18], [123, 14, 12]], 48, 0, _silk)
	turn(moon, [[12.2, 50.3, 39.4], [13.7, 50, 39.2]], 48, 0, _silk, false)
	turn(indigo, [[15, 57, 43], [22, 55, 42], [40, 48, 38], [56, 35, 29], [72, 22, 18]], 48, 0.56, _train)
	turn(moon, [[15, 57.4, 43.4], [16.4, 57.2, 43.2]], 48, 0.56, _train)
	turn("847ed0", [[19, 56.5, 43], [22, 55.8, 42.8]], 48, 0.56, _train)
	turn("53408a", [[65, 26, 21], [70, 24, 20], [76, 22, 18], [84, 23, 19]], 32, 0, _girdle)
	turn(moon, [[65, 26.4, 21.3], [67, 25.9, 21.2]], 32, 0, _girdle, false)
	turn(moon, [[82, 23.3, 19.3], [84, 23.6, 19.5]], 32, 0, _girdle, false)
	for side in SIDES:
		flow(moon, [[side * 15, 111, 13, 1.7], [side * 10, 97, 21, 1.1], [side * 2, 78, 20, 1.1], [side * 7, 61, 24, 0.85], [side * 1, 47, 33, 0.5]], 6)
	gem(moon, Vector3(0, 75, 21), 5.5, 9)
	gem(ghost, Vector3(0, 75, 24), 2.5, 5.3)
	gem(moon, Vector3(0, 42, 34), 2.8, 7.5)
	bind("chest")
	cloth = true
	turn("4a4490", [[21, 64, 34, 17, -33], [42, 61, 32, 10, -32], [66, 54, 28, 1, -28], [83, 54, 24, -4, -21], [104, 49, 25, -2, -13], [126, 28, 20, 0, -4]], 48, 1.44, _billow)
	turn(moon, [[21, 64.5, 34.6, 17, -33], [23, 64.1, 34.4, 16.3, -33]], 48, 1.44, _billow)
	turn("8579bc", [[25, 64, 34, 15.6, -33], [30, 63.5, 34, 14, -33]], 48, 1.44, _billow)
	for side in SIDES:
		flow(moon, [[-2, 76, -57, 2.9], [side * 13, 80, -53, 2.5], [side * 22, 91, -47, 2.1], [side * 22, 103, -41, 0.2]], 6)
	gem(moon, Vector3(-2, 66, -58), 3.2, 10)
	gem(ghost, Vector3(-2, 87, -53), 3.6, 8)
	cloth = false
	turn(indigo, [[94, 29, 21], [102, 39, 26], [113, 42, 28], [122, 34, 25], [131, 23, 19]], 36, 0, _chasuble)
	turn(moon, [[94, 29.5, 21.4], [95.7, 31.4, 22.7]], 36, 0, _chasuble, false)
	bind("head")
	head_scale = Vector3(0.88, 0.88, 0.89)
	var halo := Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(-5, 175, -38))
	frame = halo * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
	turn("48366a80", [[-2, 43, 43, 1, 7], [-2, 56], [2, 56], [2, 43, 43, 1, 7]], 56, 0, Callable(), false)
	turn(moon, [[-2, 55], [-1, 58], [1, 58], [2, 55]], 56, 0, Callable(), false)
	turn("ffe6a900", [[-2.1, 54], [-2.2, 56], [2.2, 56], [2.1, 54]], 56, 0, Callable(), false)
	turn(moon, [[2.3, 44, 44, 1, 7], [2.3, 42, 42, 1, 7], [-2.3, 42, 42, 1, 7], [-2.3, 44, 44, 1, 7]], 56, 0, Callable(), false)
	for index in range(-6, 7):
		var phase := index * PI / 12
		var size := 4 if index % 2 else 10
		frame = halo * Transform3D(Basis(Vector3.BACK, phase), Vector3.ZERO)
		plate(moon, [[-2.8, 56], [0, 58 + size], [2.8, 56], [0, 45 + absi(index)]], 3.5, 7, 0.46)
	frame = Transform3D.IDENTITY
	turn("100d27", [[112, 14, 19], [126, 25, 26], [144, 32, 31], [160, 32, 32], [178, 30, 30], [190, 23, 22], [195, 11, 12]], 32)
	_mantilla(indigo, moon)
	for side in SIDES:
		frame = Transform3D(Basis(Vector3.UP, side * 0.42), Vector3(side * 13, 153, 29))
		flow(ghost, [[-side * 8, -1, 2, 0.16], [-side * 4, -2, 2.8, 1.1], [side * 2, -1, 2.8, 1.45], [side * 8, 3, 2, 0.71], [side * 11, 7, 1, 0.07]], 7)
		sweep(ghost, [[side * 3, -1, 2.5, 0.94], [side * 3, -10, 2.3, 0.2]], 6)
		frame = Transform3D.IDENTITY
		flow(moon, [[0, 169, 38, 1.1], [side * 12, 174, 36, 0.75], [side * 22, 181, 29, 1.3]], 6)
		flow(moon, [[side * 15, 174, 39, 0.72], [side * 24, 168, 39, 0.88], [side * 34, 161, 33, 0.94], [side * 40, 158, 20, 0.52]], 5)
		for strand in 3:
			var offset: float = side * (24 + strand * 5.5)
			var level: float = 125 + 8 * strand + 6 * side
			var depth := 39 - strand * 3.0
			sweep(moon, [[offset, level, depth, 0.45], [offset, 168 - strand * 3.4, depth, 0.66]], 5)
			gem(moon, Vector3(offset, level, depth), 2.6, 5.6)
			gem(ghost, Vector3(offset, level + 0.4, depth + 1.1), 1, 3.1)
	turn("413d82", [[101, 19, 13, 6, 21], [109, 20, 16, 4, 21], [121, 24, 25, 0, 15], [131, 27, 27, 0, 10], [142, 32, 32, 0, 4]], 48, 0, _mourning)
	turn(moon, [[140.6, 32, 32, 0, 5], [142, 32.4, 32.4, 0, 4.5]], 48, 0, _mourning, false)
	turn("9384d7", [[101, 19.5, 13.6, 6, 21], [104.2, 20, 15, 5, 21]], 48, 0, _mourning, false)
	gem(moon, Vector3(0, 166, 38), 3.5, 7.5)
	gem(ghost, Vector3(0, 166, 40), 1.5, 4.1)
	bind("handslot.r", true)
	turn(midnight, [[-42, 0.4], [-34, 2], [-10, 4.15], [10, 4.15], [37, 2.6], [53, 4]], 12)
	turn(moon, [[-43, 0.25], [-34, 3], [-28, 3.2]], 12)
	turn(moon, [[32, 3.4], [43, 4.4], [47, 7], [51, 5.5], [57, 2]], 12)
	for side in SIDES:
		flow(moon, [[0, 48, 0, 4.5], [side * 13, 56, 0, 4.2], [side * 19, 70, 0, 2.6], [side * 17, 83, 0, 1.2], [side * 11, 91, 0, 0.12]], 8)
	oval(ghost, Vector3(0, 71, 0), Vector3(11, 11, 6), 24, 10)
	oval("211745", Vector3(0, 74, 0), Vector3(10.3, 10.3, 7), 24, 10)
	gem(moon, Vector3(0, 94, 0), 3, 8)

func _mantilla(color: String, moon: String) -> void:
	var folds: Array[PackedVector3Array] = []
	for section in [
		[82, 57, 34, 0.68, 11, -9], [102, 49, 32, 0.64, 4, 1], [119, 43, 34, 0.71, 0, 3],
		[137, 40, 36, 0.77, -1, 3], [153, 40, 38, 0.73, 0, 3], [166, 40, 38, 0.64, 0, 3],
		[176, 38, 37, 0.47, 0, 3], [184, 35, 34, 0.31, 0, 2], [190, 31, 31, 0, 0, 2],
		[196, 25, 26, 0, 0, 0], [201, 17, 17, 0, -1, -2], [204, 7, 8, 0, -2, -4], [204, 0.1, 0.1, 0, -2, -4]
	]:
		var ring := PackedVector3Array()
		var drape := smoothstep(192, 87, section[0])
		for sample in 57:
			var angle := lerpf(section[3], TAU - section[3], sample / 56.0)
			var ripple := (sin(10 * angle + section[0] * 0.057) * 2.7 + cos(6 * angle) * 2.3) * drape
			var hem := smoothstep(125, 82, section[0])
			var lip := pow(absf(sample / 28.0 - 1), 14)
			var height: float = section[0] + hem * (9 * cos(4 * angle) - 11 * sin(angle) + 32 * smoothstep(0.35, -0.8, cos(angle))) - 4.6 * lip * smoothstep(204, 189, section[0])
			var lateral: float = section[4] + (section[1] + ripple) * sin(angle) + drape * 2.6 * sin(section[0] * 0.07)
			var depth: float = section[5] + (section[2] + ripple) * cos(angle) + 8 * lip * smoothstep(204, 189, section[0])
			ring.append(Vector3(lateral, height, depth))
		folds.append(ring)
	_loft(color, folds, false, false)
	gem(moon, Vector3(0, 185, 41), 3.1, 6.4)
	gem("e2d9ff00", Vector3(0, 185, 43), 1.5, 3.8)
	for edge in [0, 56]:
		var braid: Array = []
		for row in folds.slice(0, 9):
			var point: Vector3 = row[edge]
			braid.append([point.x, point.y, point.z, 1.35])
		sweep(moon, braid, 8)

func _silk(point: Vector3, angle: float) -> Vector3:
	var fall := smoothstep(72, 12, point.y)
	var wave := fall * (2.7 * cos(8 * angle + 0.036 * point.y) + 1.7 * sin(5 * angle))
	point.y += fall * (6 + 7 * cos(3 * angle) - 4 * sin(angle))
	point.x += wave * sin(angle) + 6 * fall
	point.z += wave * cos(angle)
	return point

func _train(point: Vector3, angle: float) -> Vector3:
	var fall := smoothstep(74, 15, point.y)
	var pleat := fall * (3.3 * sin(11 * angle + point.y * 0.058) + cos(7 * angle) * 2.3)
	point.y += fall * (16 + 7 * cos(3 * angle) - 13 * sin(angle))
	point.x += pleat * sin(angle) + 11 * fall
	point.z += pleat * cos(angle) + 4 * fall * sin(2 * angle)
	return point

func _girdle(point: Vector3, angle: float) -> Vector3:
	point.y += 7 * sin(angle + 0.07 * point.y) + 4 * sin(angle)
	return point

func _billow(point: Vector3, angle: float) -> Vector3:
	var rise := smoothstep(122, 20, point.y)
	point.y += rise * (20 + 10 * cos(5 * angle) + 19 * sin(angle))
	point.x += rise * 6 * cos(7 * angle)
	point.z += 5 * cos(10 * angle + 0.018 * point.y)
	return point

func _chasuble(point: Vector3, angle: float) -> Vector3:
	point.y += 10 * sin(angle) - 6 * cos(angle) + 2.1 * sin(5 * angle + point.y * 0.07)
	return point

func _mourning(point: Vector3, angle: float) -> Vector3:
	var weight := smoothstep(146, 100, point.y)
	point.y += 9 * absf(sin(angle)) + 3 * sin(2 * angle) - 14 * weight * sin(angle)
	point.x += weight * 4
	point.z += (0.6 + 2.1 * weight) * sin(angle * 10 + 0.053 * point.y)
	return point
