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
	turn("185461", robe, 56, 0.46, _cassock)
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
	for side in SIDES:
		for course in 3:
			var drop := course * 3.8
			flow(GILT, [[0, 99 - drop, 36, 0.9], [side * 14, 102 - drop, 32, 0.7], [side * 27, 109 - drop, 26, 0.8], [side * 39, 120 - drop, 12, 0.9]], 5)
		for note in 3:
			var offset := 12.0 + note * 8.0
			var pitch := 93.0 + note * 5.2 + 3.8 * (note % 2)
			var depth := 33.4 - note * 3.3
			oval(GILT, Vector3(side * offset, pitch, depth), Vector3(2.4, 1.65, 1.6), 8, 4, side * 0.48)
			sweep(GILT, [[side * (offset + 1.6), pitch, depth, 0.48], [side * (offset + 1.6), pitch + 8, depth - 1, 0.48]], 5)
		flow("711d34", [[side * 5, 95, 29, 2.5], [side * 26, 110, 22, 6], [side * 39, 125, 5, 8], [side * 49, 141, -17, 7], [side * 52, 164, -29, 0.3]], 10)
		flow(GILT, [[side * 32, 116, 22, 1.6], [side * 45, 130, 9, 2.5], [side * 53, 146, -11, 1.8], [side * 52, 164, -29, 0.2]], 7)
	oval(TARNISH, Vector3(0, 94, 34), Vector3(10, 10, 4), 16)
	oval(GILT, Vector3(0, 94, 36), Vector3(8.7, 8.7, 4), 16)
	gem("17364180", Vector3(0, 94, 39), 6.4, 8.3)
	gem(WISP, Vector3(0, 94, 42), 3.3, 5.5)
	gem(GILT, Vector3(0, 78, 35), 4.5, 11)
	gem("3b193080", Vector3(0, 78, 37), 2.4, 6)
	for side in SIDES:
		var suffix := ".l" if side > 0 else ".r"
		bind("upperarm" + suffix)
		sweep(VELVET, [[side * 16, 110, 0, 12], [side * 32, 110, 0, 17], [side * 41, 110, -1, 16], [side * 52, 110, -1, 10]], 14)
		bind("lowerarm" + suffix)
		_chasuble_sleeve(side)
		hand(side, "d2ccad")
	bind("head")
	head_scale = Vector3(0.94, 0.93, 0.95)
	turn("141626", [[104, 13, 12, 0, 6], [127, 26, 21, 0, 4], [143, 32, 18], [164, 34, 17], [182, 33, 23], [195, 24, 18]], 28)
	turn("213542", [[103, 44, 32, 0, -9], [125, 40, 35, 0, -5], [152, 39, 34], [178, 38, 33], [195, 28, 22]], 44, 0.93, _shroud)
	softness = 0.65
	for side in SIDES:
		_orbit(side)
	_singing_jaw()
	_pipe_organ()
	bind("handslot.r", true)
	turn("562432", [[-30, 4.5], [-12, 4.15], [12, 4.15], [21, 4.5]], 12)
	for ring in [-29, -22, 14]:
		turn(GILT, [[ring, 5], [ring + 3, 5.2]], 12)
	gem(GILT, Vector3(0, -32, 0), 6, 10)
	turn(TARNISH, [[17, 5], [21, 6], [28, 4], [32, 7]], 14)
	turn(GILT, [[27, 4], [32, 8], [35, 7], [38, 4]], 14)
	turn(IVORY, [[35, 4.6], [47, 4], [69, 3.4], [93, 2.5], [116, 0.5]], 12)
	turn(GILT, [[89, 2.8], [92, 3.4], [97, 2.5]], 10)
	gem(WISP, Vector3(0, 110, 0), 2.3, 10)
	flow(GILT, [
		[-6, 25, 4, 2], [-10, 21, 3, 3.5], [-5, 17, 2, 2.4], [3, 21, 0, 1.8],
		[6, 34, -1, 1.7], [-6, 76, -2, 2.2], [-5, 89, -2, 2.5], [3, 94, 0, 3.1],
		[9, 85, 3, 3.7], [4, 75, 5, 3.8], [-15, 59, 5, 4.7], [-17, 46, 4, 4.1],
		[-6, 37, 5, 3.6], [10, 39, 5, 3], [15, 51, 5, 3.2], [6, 61, 6, 4.5],
		[-5, 56, 6, 3.3], [-5, 49, 6, 2.1], [1, 47, 6, 0.2]
	], 9, 0.78)
	gem(WISP, Vector3(1, 53, 5), 3.4, 6.5)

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
	_bands(panels, [GILT, TARNISH, "922539", "922539", TARNISH, GILT], false)
	for row in [0, 2]:
		var tip := panels[3][row]
		gem(GILT, tip + Vector3(0, 3, 0.6), 3, 6.5)
		gem("6e2331", tip + Vector3(0, 3, 2), 1.3, 3)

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
	_bands(rings, [PEACOCK, PEACOCK, "6d2134", GILT, "902635", GILT, TARNISH, GILT, "872138", "241627", "100f1a", VELVET])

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

func _orbit(side: int) -> void:
	var rings: Array[PackedVector3Array] = []
	for profile in [
		[[0, 157, 41], [0, 169, 40], [0, 181, 35], [15, 187, 31], [27, 185, 24], [35, 177, 14],
		[38, 166, 9], [38, 155, 9], [35, 148, 14], [36, 142, 18], [32, 136, 23], [25, 137, 27],
		[18, 132, 31], [8, 131, 35], [5, 135, 37], [2, 145, 41], [0, 147, 42], [0, 153, 42]],
		[[3, 158, 40], [6, 164, 41], [11, 169, 40], [18, 173, 36], [25, 174, 31], [31, 170, 24],
		[34, 165, 20], [34, 155, 20], [32, 148, 25], [30, 144, 28], [26, 141, 30], [20, 140, 32],
		[15, 139, 34], [10, 140, 36], [7, 144, 37], [4, 148, 38], [3, 152, 39], [3, 155, 39]],
		[[5, 155, 38], [7, 157, 38], [12, 160, 37], [18, 164, 34], [25, 166, 31], [29, 165, 27],
		[31, 161, 25], [31, 156, 25], [29, 150, 27], [26, 147, 29], [22, 145, 31], [17, 143, 32],
		[13, 142, 33], [10, 143, 34], [8, 145, 35], [6, 148, 36], [5, 151, 37], [5, 153, 37]]
	]:
		var ring := PackedVector3Array()
		for point in profile:
			ring.append(Vector3(side * point[0], point[1], point[2]))
		if side > 0:
			ring.reverse()
		rings.append(ring)
	for inset: float in [0.12, 0.35, 0.97]:
		var ring := PackedVector3Array()
		for point in rings[2]:
			var inner := point.lerp(Vector3(15 * side, 153, 18), inset)
			inner.z -= 11 * inset * (1 - inset)
			ring.append(inner)
		rings.append(ring)
	lid_motion = func(point: Vector3) -> Vector3:
		var brow := smoothstep(152, 159, point.y) * smoothstep(179, 167, point.y)
		return Vector3.UP * brow * (6.2 - absf(point.x) * 0.28)
	_bands(rings, ["c5a17b", "fff0ce", "ad7150", "462833", "081120"])
	lid_motion = Callable()

func _singing_jaw() -> void:
	var upper: Array[PackedVector3Array] = []
	var lower: Array[PackedVector3Array] = []
	for row in 6:
		upper.append(PackedVector3Array())
		lower.append(PackedVector3Array())
	for index in range(-20, 21):
		var phase := index / 20.0
		var angle := phase * 1.46
		var corner := phase * phase
		var groove := 1.0 if absi(index) % 5 == 0 else 0.0
		var arch := 125.0 + 8.5 * corner + 1.85 * groove
		var hinge := 121.8 + 13.5 * corner - groove * 1.4
		var nose := smoothstep(0.0, 0.26, absf(phase))
		var muzzle := 133 + 4 * nose + 4 * corner
		var cheek := 37 - 2.5 * corner
		var width := 21.0 + 6.8 * corner
		var depth := 21.0 + (cheek - 21.0) * cos(angle) - groove * 0.64
		var lateral := width * sin(angle)
		var arch_point := Vector3(lateral, arch, depth)
		var chin := Vector3(lateral, hinge, depth - 1.5)
		upper[0].append(arch_point + Vector3(0, 1.8, -5))
		upper[1].append(arch_point + Vector3(0, 0, -0.8))
		upper[2].append(arch_point + Vector3(0, 0.9, 0.6))
		upper[3].append(Vector3(lateral, 130 + corner * 6, depth + 1.0))
		upper[4].append(Vector3(lateral, muzzle, depth + 0.8 + groove * 0.64))
		upper[5].append(Vector3(lateral, muzzle + 0.5, depth - 4))
		lower[0].append(Vector3(lateral * 0.77, 111 + 17 * corner, depth - 11))
		lower[1].append(Vector3(lateral * 0.90, 109 + 13 * corner, depth - 4))
		lower[2].append(Vector3(lateral * 0.96, 112 + 14 * corner, depth - 1.2 + groove * 0.64))
		lower[3].append(chin + Vector3(0, -1.2, 0))
		lower[4].append(chin + Vector3(0, 0, -1))
		lower[5].append(chin + Vector3(0, -1, -6))
	_bands(upper, ["82513e", "ffe3b4", "fff1cf", "f7d8ac", "805342"], false)
	lid_motion = func(point: Vector3) -> Vector3:
		return Vector3(0, -13.6, -2.7) * smoothstep(28, 1, absf(point.x))
	_bands(lower, ["ad7954", "d5ae80", "ebcd9e", "fff2ca", "845348"], false)
	lid_motion = Callable()
	turn("090e1e", [[108, 13, 6, 0, 20], [119, 22, 12, 0, 18], [135, 23, 12, 0, 18], [147, 7, 8, 0, 26]], 24)
	flow("115a5800", [[-10, 118, 26, 0.12], [-6, 112, 29, 1.6], [0, 110, 30, 2.5], [6, 112, 29, 1.6], [10, 118, 26, 0.12]], 8)

func _pipe_organ() -> void:
	turn("4f172c", [[168, 36, 30], [177, 39, 36], [191, 39, 35], [207, 32, 26], [221, 12, 13]], 32)
	for side in SIDES:
		var ribbons: Array[PackedVector3Array] = []
		for offset: float in [-8, -6.5, 0, 6.5, 8]:
			var ribbon := PackedVector3Array()
			for line in [[178, 14, -33], [163, 16, -37], [141, 15, -39], [118, 17, -43], [97, 21, -48], [84, 24, -47]]:
				var depth: float = line[2] + side * offset * 0.44
				ribbon.append(Vector3(side * line[1] + offset, line[0] + absf(offset) * smoothstep(97, 84, line[0]), depth))
			ribbons.append(ribbon)
		_bands(ribbons, [GILT, "882039", "882039", GILT], false)
		gem(GILT, Vector3(side * 24, 94, -48), 3.4, 7)
		gem(WISP, Vector3(side * 24, 94, -50), 1.4, 3.4)
		for pipe in 4:
			var rise: float = [233, 217, 208, 221][pipe] - (8 if side < 0 and pipe == 3 else 0)
			var width: float = [6.8, 5.9, 5.1, 4.5][pipe]
			frame = Transform3D(Basis(Vector3.BACK, -side * (0.03 + pipe * 0.07)), Vector3(side * (13 + pipe * 9), 179, 27 - pipe * 10))
			var height := rise - 179
			turn("c68a4680", [[0, width], [height - 5, width], [height, width + 0.6], [height, width - 0.6]], 14, 0, Callable(), false)
			turn("44273880", [[height, width - 0.6], [height - 9, width - 0.9]], 14, 0, Callable(), false)
			turn(GILT, [[height - 3, width + 0.5], [height - 2, width + 1.1], [height, width + 1]], 14, 0, Callable(), false)
			var slot := height - 14
			plate("281a28", [[-3.1, slot - 1], [3.1, slot - 1], [3.1, slot + 3], [0, slot + 7], [-3.1, slot + 3]], width + 0.26, 2)
			sweep(GOLD, [[-3.5, slot - 1, width, 0.84], [3.5, slot - 1, width, 0.84]], 6)
		frame = Transform3D.IDENTITY
		flow(GILT, [[side * 34, 182, 13, 3], [side * 43, 177, 10, 3], [side * 43, 168, 9, 1.6], [side * 40, 166, 9, 0.6]], 7)
	turn(TARNISH, [[167, 36, 37], [169, 41, 40]], 48, 0, _diadem, false)
	turn(GILT, [[169, 41, 40], [172, 43, 41]], 48, 0, _diadem, false)
	turn("841c34", [[172, 43, 41], [183, 43, 41]], 48, 0, _diadem, false)
	turn(GILT, [[183, 43, 41], [185, 44, 42], [187, 42, 40]], 48, 0, _diadem, false)
	for side in SIDES:
		frame = Transform3D(Basis(Vector3.UP, PI if side < 0 else 0.0), Vector3(0, 0, 38))
		frame.origin.z *= side
		plate(TARNISH, [[-18, 185], [-16, 208], [0, 232], [16, 208], [18, 185], [0, 168]], 3, 12)
		plate("16333d80", [[-13, 186], [-12, 206], [0, 225], [12, 206], [13, 186], [0, 173]], 4, 3)
		for edge in SIDES:
			flow(GILT, [[0, 168, 4, 1.8], [edge * 16, 185, 4, 2], [edge * 15, 206, 4, 2], [0, 232, 4, 1.5]], 7)
			flow(GILT, [[0, 184, 6, 1.3], [edge * 10, 199, 6, 1.5], [0, 217, 6, 0.5]], 7)
		gem(GILT, Vector3(0, 199, 5), 6.7, 16)
		gem(WISP, Vector3(0, 199, 8), 3.9, 10)
		gem(GOLD, Vector3(0, 229, 1), 4, 10)
	frame = Transform3D.IDENTITY

func _diadem(point: Vector3, angle: float) -> Vector3:
	point.y += 8.5 * pow(absf(sin(angle * 2)), 1.5) - 4 * cos(angle)
	return point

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
	if not cape:
		lid_motion = func(point: Vector3) -> Vector3:
			return Vector3(point.x * 0.17, 7, 24) * smoothstep(63, 40, point.y) * smoothstep(0, 17, point.z)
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
			var barb := 0.61 if index % 6 == 2 else 0.21 if index % 3 == 2 else 0.07
			var rise: float = step + (barb if step >= 0.22 else 0.0)
			stripe.append(rings[0][index].lerp(rings[1][index], rise))
		hem.append(stripe)
	_bands(hem, ["a3e6ff80", "17335e", "438ccb", "b3f3ff80"], false)
	rings[0] = hem[-1]
	_ice(rings, ["4080be", "234890", "11224c", "203576", "2e5d94", "254c7a"], false)
	for side in SIDES:
		var edge: Array[PackedVector3Array] = []
		for ring in rings:
			var outside := ring[0] if side < 0 else ring[-1]
			var inside := ring[1] if side < 0 else ring[-2]
			var trim := PackedVector3Array([outside, outside.lerp(inside, 0.33) + Vector3.BACK, outside.lerp(inside, 0.64)])
			if side > 0:
				trim.reverse()
			edge.append(trim)
		_loft("78bee680", edge, false, false)
	lid_motion = Callable()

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
			var fringe := smoothstep(74, 90, section[0]) * smoothstep(100, 90, section[0])
			var height: float = section[0] + (rise + edge) * smoothstep(135, 106, section[0]) - fringe * (6 * cos(8 * angle) + 3 * cos(4 * angle))
			var radius: float = section[1] + edge
			var depth: float = section[2] + 4 * pow(front, 12) + 0.48 * edge
			ring.append(Vector3(sin(angle) * radius, height, cos(angle) * depth))
		rings.append(ring)
	_ice(rings, ["121c43", "1c3771", "83c9f3", "16346e", "5fa8df", "dcffff", "7bf2ff", "226baf", "1c2856", "111630"])

func _glacier() -> void:
	var fracture: Dictionary[Vector3, Vector3] = {}
	var jaw := [Vector3(0, 107, 34), Vector3(3, 110, 32), Vector3(7, 118, 27), Vector3(14, 121, 26), Vector3(18, 119, 22), Vector3(23, 124, 17), Vector3(26, 123, 10), Vector3(29, 118, 0), Vector3(28, 122, -13), Vector3(22, 126, -21), Vector3(13, 116, -25), Vector3(0, 123, -27)]
	var cheek := [Vector3(0, 119, 38), Vector3(3, 134, 39), Vector3(8, 137, 37), Vector3(15, 137, 33), Vector3(21, 139, 31), Vector3(28, 146, 24), Vector3(33, 154, 15), Vector3(36, 157, 2), Vector3(35, 157, -12), Vector3(28, 153, -24), Vector3(16, 151, -33), Vector3(0, 146, -36)]
	var brow := [Vector3(0, 177, 42), Vector3(3, 153, 43), Vector3(8, 154, 40), Vector3(15, 157, 38), Vector3(21, 160, 34), Vector3(28, 166, 27), Vector3(33, 166, 16), Vector3(36, 161, 2), Vector3(35, 161, -12), Vector3(28, 157, -24), Vector3(16, 155, -33), Vector3(0, 150, -36)]
	var peaks := [Vector3(0, 229, 29), Vector3(6, 211, 32), Vector3(13, 183, 34), Vector3(20, 195, 32), Vector3(31, 208, 24), Vector3(32, 182, 21), Vector3(39, 190, 9), Vector3(52, 222, -8), Vector3(41, 186, -19), Vector3(37, 200, -34), Vector3(20, 181, -37), Vector3(0, 211, -44)]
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
		var split := smoothstep(6, 1, column)
		var lift := (3.0 - 8.0 * split) * hollow
		var spread := Vector3(peak.x * 0.31, 2 + 5 * sin(column * 2.2), -8) * smoothstep(174, 215, peak.y)
		var offsets := [
			-4 * split, -7 * split, -7 * split, -7 * split,
			lift - light.y, lift - light.y * 0.64, lift + light.y * 0.64, lift + light.y,
			3 * split, 3 * split, 3 * split
		]
		for layer in outline.size():
			rings[layer].append(outline[layer])
			if layer < offsets.size():
				fracture[outline[layer]] = Vector3.UP * offsets[layer]
		fracture[fold] = spread * 0.23
		fracture[peak] = spread
	lid_motion = func(point: Vector3) -> Vector3:
		return fracture.get(point, Vector3.ZERO)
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
	lid_motion = Callable()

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
	lid_motion = func(point: Vector3) -> Vector3:
		return Vector3(7, 6, 9) * smoothstep(64, 22, point.y) * smoothstep(-17, 15, point.z)
	turn("74323a", [[38, 41, 31, 5], [50, 37, 28, 4], [63, 23, 20], [72, 20, 17]], 38, 0.0, _tattered, false)
	_patchwork("28665f", "d79249", [[29, 49, 37, 6], [48, 43, 35, 6], [56, 38, 30, 5], [64, 23, 19], [76, 22, 18], [93, 30, 23], [109, 37, 25]], 48, 0.53)
	turn("5b2b26", [[61, 26, 22], [75, 23, 20]], 24, 0, _belt, false)
	for wrap in 3:
		var height := 62 + 4 * wrap
		var width := 27 - wrap
		turn("edac55" if wrap == 1 else "b86c32", [[height, width, width - 3], [height + 2, width + 1, width - 2], [height + 4, width - 1, width - 4]], 26, 0, _belt, false)
	sweep("cf843e", [[6, 70, 21, 2.2], [10, 65, 24, 3.1], [16, 62, 22, 2.4], [18, 54, 25, 1.8], [15, 44, 30, 1.7]], 7)
	sweep("e6a754", [[13, 69, 20, 2.1], [11, 64, 25, 3.2], [7, 57, 26, 2.1], [6, 49, 31, 1.6]], 7)
	lid_motion = Callable()
	bind("chest")
	cloth = true
	_patchwork("722337", "c25836", [[40, 56, 32, 13, -31], [64, 49, 26, 9, -22], [92, 38, 21, 5, -6], [115, 25, 16]], 42, 1.27)
	cloth = false
	_patchwork("84253b", "e4813e", [[86, 45, 33], [97, 40, 30], [106, 34, 26], [116, 25, 18]], 48, 0.0)
	turn("a3282f", [[94, 29, 23], [99, 38, 32], [105, 42, 34], [113, 40, 30], [119, 38, 30], [128, 24, 20]], 34, 0, _collar)
	turn("eb7936", [[103, 41.2, 33.9], [105, 42.5, 34.4]], 34, 0, _collar, false)
	turn("d6462e", [[105, 35, 28], [112, 43, 35], [117, 41, 33], [121, 37, 31], [125, 30, 26]], 34, 0, _belt, false)
	turn("f48a3d", [[109, 40.1, 32.4], [111, 42.6, 34.6], [112, 43.4, 35.4]], 34, 0, _belt, false)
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
	lid_motion = func(point: Vector3) -> Vector3:
		var brim := smoothstep(35, 76, Vector2(point.x, point.z).length())
		var stem := smoothstep(202, 228, point.y)
		return Vector3(0, 7 * brim, -3 * brim) + Vector3(7, -5, -4) * stem
	_hay_hat()
	lid_motion = Callable()
	blade_grip(83)
	flow(STEEL, [[0, 76, 0, 7], [18, 87, 0, 10], [34, 78, 0, 8], [40, 56, 0, 7], [30, 31, 0, 4], [21, 21, 0, 0.4]], 6, 0.56)
	gem(EMBER, Vector3(0, 78, 7), 5, 7)

func _clog(point: Vector3, angle: float) -> Vector3:
	var toe := smoothstep(13, 26, point.z) * pow(maxf(0, cos(angle)), 9)
	point.z += 7 * toe
	point.y += 9 * toe
	return point

func _patchwork(dye: String, thread: String, profile: Array, steps: int, opening: float) -> void:
	var rings: Array[PackedVector3Array] = []
	for section: Array in profile.slice(0, 2):
		var ring := PackedVector3Array()
		for index in steps + 1:
			var angle := lerpf(opening, TAU - opening, float(index) / steps)
			var point := Vector3(section[1] * sin(angle), section[0], section[2] * cos(angle))
			if section.size() > 3:
				point.x += section[3]
			if section.size() > 4:
				point.z += section[4]
			ring.append(_tattered(point, angle))
		rings.append(ring)
	var hem: Array[PackedVector3Array] = [rings[0]]
	for step in [0.09, 0.19, 0.26]:
		var strip := PackedVector3Array()
		for index in steps + 1:
			var rise: float = step + (0.18 if index % 2 == 0 else 0.0)
			strip.append(rings[0][index].lerp(rings[1][index], rise))
		hem.append(strip)
	hem.append(rings[1])
	_bands(hem, ["472638", dye, thread, dye], false)
	turn(dye, profile.slice(1), steps, opening, _tattered, false)

func _tattered(point: Vector3, angle: float) -> Vector3:
	var fringe := smoothstep(56, 30, point.y) + smoothstep(98, 86, point.y) * smoothstep(78, 86, point.y)
	var folds := (sin(7 * angle + 0.03 * point.y) + 0.63 * cos(13 * angle)) * smoothstep(0, 17, absf(point.y - 69)) * smoothstep(110, 91, point.y)
	point.x += sin(angle) * folds * 3
	point.z += cos(angle) * folds * 3
	var tear := 7 * sin(13 * angle + 1.3) + 4 * cos(23 * angle) + 0.24 * point.x + 3 * folds
	point.y += fringe * minf(tear, 8 if point.y > 78 else 17)
	return point

func _lantern() -> void:
	var expression: Dictionary[Vector3, Vector3] = {}
	var cuts := [
		Vector4(126, 142, 156, 156), Vector4(126, 142, 155, 155), Vector4(126, 142, 152, 157),
		Vector4(127, 142, 151, 159), Vector4(127, 142, 150, 161), Vector4(128, 143, 150, 163),
		Vector4(129, 143, 150, 165), Vector4(130, 144, 151, 167), Vector4(131, 145, 152, 169),
		Vector4(133, 146, 154, 171), Vector4(135, 148, 156, 173), Vector4(137, 150, 159, 174),
		Vector4(140, 152, 163, 175), Vector4(143, 155, 168, 176), Vector4(146, 158, 176, 176),
		Vector4(150, 162, 176, 176), Vector4(155, 165, 176, 176), Vector4(162, 168, 176, 176),
		Vector4(171, 171, 176, 176)
	]
	var skin: Array[PackedVector3Array] = []
	for level in 16:
		skin.append(PackedVector3Array())
	for index in range(-40, 40):
		var angle := TAU * index / 80
		var cut: Vector4 = cuts[mini(18, absi(index))]
		if index in [-7, -6, 9, 10]:
			cut.y -= 6.5
		if index in [2, 3, -12, -11]:
			cut.x += 5.5
		if index < 0:
			cut.w += (cut.w - cut.z) * 0.09
		var heights := [118.1, 119.5, 122, lerpf(122, cut.x, 0.34), lerpf(122, cut.x, 0.7), cut.x,
			cut.y, lerpf(cut.y, cut.z, 0.35), lerpf(cut.y, cut.z, 0.68), cut.z,
			cut.w, lerpf(cut.w, 185, 0.38), lerpf(cut.w, 185, 0.74), 187, 190, 191.9]
		var jaw := Vector3(0, -9, 4) * smoothstep(17, 0, absi(index))
		var curl := Vector3.UP * 4 * smoothstep(3, 14, absi(index)) * smoothstep(19, 16, absi(index))
		var squint := Vector3.UP * (cut.w - cut.z)
		var shifts := [
			jaw * 0.7, jaw * 0.76, jaw * 0.82, jaw * 0.88 + curl * 0.34, jaw * 0.94 + curl * 0.7, jaw + curl,
			curl, curl * 0.65 + squint * 0.04, curl * 0.32 + squint * 0.08, squint * 0.13,
			-squint * 0.29, -squint * 0.15, -squint * 0.05
		]
		for level in heights.size():
			var height: float = heights[level]
			var latitude := (height - 155) / 37
			var lobe := pow(absf(cos(5 * angle + latitude * 0.43 + 0.27)), 0.56)
			var radius := (42 + 6.5 * lobe + sin(3 * angle)) * pow(1 - pow(absf(latitude), 2.45), 0.42)
			var width := radius * sin(angle)
			var point := Vector3(width - 3 * latitude, height - 0.08 * width + 1.6 * sin(3 * angle), 1 + radius * cos(angle) * 0.88)
			skin[level].append(point)
			if level < shifts.size():
				expression[point] = shifts[level]
	lid_motion = func(point: Vector3) -> Vector3:
		return expression.get(point, Vector3.ZERO)
	softness = 0.88
	_loft("c44314", skin.slice(0, 6), true, false)
	_loft("ed6317", skin.slice(6, 10), true, false)
	_loft("df5612", skin.slice(10), true, false)
	_carve(skin[5], skin[6], 22, 58, expression)
	_carve(skin[9], skin[10], 26, 39, expression)
	_carve(skin[9], skin[10], 41, 54, expression)
	var fire: Array[PackedVector3Array] = []
	for section in [[119, 8], [125, 24], [134, 33], [141, 36], [152, 39], [167, 37], [181, 25]]:
		var ring := PackedVector3Array()
		for index in 32:
			var angle := TAU * index / 32
			ring.append(Vector3(section[1] * sin(angle), section[0], section[1] * cos(angle) * 0.9))
			expression[ring[-1]] = Vector3(0, -9, 4) * smoothstep(142, 122, section[0]) * smoothstep(0, 0.95, cos(angle))
		fire.append(ring)
	_bands(fire, ["de360600", "ff760900", "ffab1900", "ff931500", "ffbc2b00", "ff670900"])
	lid_motion = Callable()

func _carve(lower: PackedVector3Array, upper: PackedVector3Array, start: int, end: int, expression: Dictionary[Vector3, Vector3]) -> void:
	for side in SIDES:
		var edge := lower if side > 0 else upper
		var rows: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
		for index in range(start, end + 1):
			var point := edge[index]
			var wall: Vector3 = (upper[index] - lower[index]) * (0.12 * side)
			var inside := Vector3(point.x * 0.72, lerpf(point.y, 155, 0.12), point.z * 0.72)
			rows[0].append(point)
			rows[1].append(point.lerp(inside, 0.32) + wall)
			rows[2].append(inside)
			expression[rows[1][-1]] = expression[point]
			expression[inside] = expression[point]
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
				var tail := smoothstep(-0.4, -1.0, direction.z) * (1.0 - 0.55 * layer)
				var end := direction * Vector3(61 + 8 * layer, 0, 38) + Vector3(side * 6, 73 + 19 * layer + 16 * flank + 5 * sin(7 * angle) - 25 * tail, -12 - 20 * flank - 20 * tail)
				var fold := direction * Vector3(59, 0, 43) + Vector3(0, 105 + 13 * layer, -2)
				_quill(["244055", "345868", raven, "20535a"][(index + layer) % 4], start, fold, end, direction, 11.6, index < 5)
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
		_balefire(side, "54ffcb00", 7.9, 2.2)
		flow("222331", [[-side * 22, 1, -6, 5], [-side * 12, 3, 3, 6], [side * 1, 8, 5, 5.7], [side * 15, 12, 1, 4], [side * 24, 12, -9, 0.2]], 8)
		flow("4d566480", [[-side * 14, 0, 7, 0.3], [0, 6, 10, 1.9], [side * 14, 11, 5, 1.4], [side * 24, 12, -9, 0.1]], 6)
	frame = mask
	softness = 0.74

func _balefire(side: int, color: String, width: float, height: float, curve := 0.0) -> void:
	var axis := frame.basis * Vector3(-side * 0.38, 1, 0).normalized()
	var center := frame.origin
	lid_motion = func(point: Vector3) -> Vector3:
		return axis * axis.dot(center - point) * 0.97
	var reach := side * width
	sweep(color, [
		[-reach, -height, 2 - curve, 0.08], [-reach * 0.57, -height * 0.83, 2.4 - curve * 0.4, height * 0.78],
		[0, -height * 0.35, 2.6, height], [reach * 0.62, height * 0.72, 2.4 - curve * 0.4, height * 0.61],
		[reach, height * 1.8, 1.8 - curve, 0.06]
	], 10, 0.57)
	lid_motion = Callable()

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
	point.y += edge * (6 * sin(2 * angle + 0.7) + 4.6 * cos(3 * angle) - 2.5 + 9 * pow(maxf(0, cos(angle + 0.81)), 8))
	point.y += dent * (3 * sin(3 * angle) - 0.15 * point.x + 2 * cos(5 * angle))
	point.z += dent * (1.7 * cos(4 * angle) - 3.0 * cos(2 * angle))
	point.x += 1.4 * sin(3 * angle + point.y * 0.12)
	return point

func _procession_limbs(sleeve: String, lining: String, metal: String, gown: bool) -> void:
	var leather := lining if gown else "3b2932"
	bind("hips")
	oval(lining, Vector3(0, 48, 0), Vector3(25, 18, 18), 12)
	for side in SIDES:
		var suffix := ".l" if side > 0 else ".r"
		var offset: int = side * 17
		bind("upperleg" + suffix)
		oval(lining, Vector3(offset, 40, 0), Vector3(8, 18, 8) if gown else Vector3(10, 20, 11), 12)
		bind("lowerleg" + suffix)
		if gown:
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
		if gown:
			turn(sleeve, [[40, 7], [45, 10], [53, 10], [60, 12], [67, 16], [74, 20]], 24, 0, _bell_sleeve, false)
			turn(metal, [[70, 18.2], [71.5, 19.2]], 24, 0, _bell_sleeve, false)
			turn(lining, [[74, 20], [75, 19], [73, 17.5], [66, 14], [61, 10], [61, 6]], 24, 0, _bell_sleeve, false)
			turn(lining, [[60, 6], [69, 6.5], [74, 6]], 12)
		else:
			turn(sleeve, [[41, 7], [46, 10], [52, 9.5], [64, 9], [73, 10]], 16)
			turn(lining, [[64, 10], [71, 11], [74, 11], [74, 9]], 16)
			turn(metal, [[65, 10.4], [67, 11]], 16, 0, Callable(), false)
		hand(side, "9289b9" if gown else "271f2c")

func _bell_sleeve(point: Vector3, angle: float) -> Vector3:
	var flare := smoothstep(56, 75, point.y)
	point.y += 8 * sin(angle + 0.7) * flare
	point.z += (cos(5 * angle) * 2 + 3.5) * flare
	return point

func veil_witch() -> void:
	var plum := "822350"
	var damson := "421847"
	var mourning := "221931"
	var bronze := "e69b6380"
	var amethyst := "de57f300"
	_procession_limbs(plum, mourning, bronze, true)
	bind("spine")
	turn(mourning, [[10, 48, 36], [20, 45, 35], [43, 37, 29], [61, 26, 21], [75, 20, 17], [94, 26, 21], [109, 32, 19], [126, 16, 15]], 56, 0, _velvet)
	turn("965273", [[10, 48.4, 36.5], [13, 47.5, 36]], 56, 0, _velvet, false)
	var skirt := [[15, 60, 46, 0, -6], [21, 57, 44, 0, -5], [40, 43, 33, 0, -3], [55, 31, 24, 0, -1], [70, 22, 18, 0, 0]]
	turn(plum, skirt, 60, 0.48, _velvet)
	turn(bronze, [[15, 60.4, 46.5, 0, -6], [16.8, 59.6, 46, 0, -5.7]], 60, 0.48, _velvet)
	turn("932e55", [[18, 59, 45.4, 0, -5.5], [21, 57.5, 44.6, 0, -5]], 60, 0.48, _velvet)
	turn("2e1b4180", [[56, 39, 33], [64, 30, 25], [75, 22, 18], [85, 24, 21], [98, 31, 24], [106, 34, 24]], 32, 0, _corset, false)
	turn(bronze, [[56, 39.4, 33.4], [58, 37.2, 31.6]], 32, 0, _corset, false)
	var depth := [29.6, 24.5, 20.7, 19.4, 21]
	for side in SIDES:
		var edging: Array = []
		var angle: float = side * 0.48
		for row in skirt:
			var point := _velvet(Vector3(row[1] * sin(angle), row[0], row[2] * cos(angle) + row[4]), angle)
			edging.append([point.x, point.y, point.z, 1.1])
		sweep(bronze, edging, 6)
		for jewel in 3:
			var angle_at: float = side * (0.68 + jewel * 0.39)
			var stitch := _velvet(Vector3(51 * sin(angle_at), 31, 40 * cos(angle_at) - 4), angle_at)
			frame = Transform3D(Basis(Vector3.UP, angle_at) * Basis(Vector3.RIGHT, -0.5), stitch)
			gem(bronze, Vector3.ZERO, 3.7, 7.5)
			gem("bbb9f980", Vector3(0, 0, 2), 1.8, 4)
		frame = Transform3D.IDENTITY
		sweep(bronze, [[side * 9, 51, 32.5, 1.4], [side * 7, 63, 24.5, 1.4], [side * 6, 74, 18.4, 1.4], [side * 9, 87, 21, 1.5], [side * 17, 103, 21, 2.5]], 7)
		for lace in 4:
			var level := 56 + lace * 7
			sweep("d07283", [[side * 7, level, depth[lace], 0.88], [0, level + 3.5, (depth[lace] + depth[lace + 1]) * 0.5 + 1.3, 0.85], [-side * 7, level + 7, depth[lace + 1], 0.88]], 5)
	bind("chest")
	cloth = true
	turn(damson, [[29, 75, 37, 5, -40], [45, 68, 34, 4, -35], [68, 53, 31, 0, -26], [96, 45, 27, 0, -18], [125, 34, 23]], 56, 1.5, _velvet)
	turn("b23863", [[29, 75.5, 37.5, 5, -40], [32, 74.2, 37, 5, -39.1]], 56, 1.5, _velvet)
	turn(bronze, [[33, 73.8, 36.8, 4.8, -38.8], [34, 73.4, 36.6, 4.7, -38.5]], 56, 1.5, _velvet)
	frame = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.5), Vector3(3, 58, -65))
	_crescent(Vector3.ZERO, 0.82, bronze)
	_splinter(Vector3(6, 0, 3), 5, 11, -0.21)
	for side in SIDES:
		flow(bronze, [[side * 8, 4, 1, 0.7], [side * 24, 0, -2, 0.8], [side * 42, 4, -7, 0.8], [side * 54, 18, -16, 0.45]], 5)
		gem(bronze, Vector3(side * 28, -5, -2), 2.8, 6)
	frame = Transform3D.IDENTITY
	cloth = false
	turn(plum, [[86, 33, 24], [91, 40, 27], [106, 43, 28], [114, 39, 27], [126, 28, 20]], 40, 0, _gorget)
	turn(bronze, [[86, 33.5, 24.5], [89, 37.8, 26.4]], 40, 0, _gorget, false)
	turn(damson, [[94, 41, 28], [99, 46, 30], [113, 44, 28], [127, 24, 22]], 40, 0, _gorget)
	for side in SIDES:
		flow(mourning, [[0, 88, 30, 2], [side * 22, 102, 24, 6], [side * 42, 118, 10, 9], [side * 54, 138, -7, 5], [side * 57, 156, -16, 0.15]], 9)
		flow(bronze, [[0, 88, 31, 2], [side * 24, 100, 28, 2], [side * 47, 118, 16, 2.5], [side * 57, 139, -2, 1.5], [side * 57, 156, -16, 0.14]], 7)
		flow(bronze, [[side * 6, 89, 32, 0.85], [side * 20, 91, 29, 0.65], [side * 35, 101, 24, 0.76], [side * 43, 114, 20, 1]], 5)
		for shard in 3:
			_splinter(Vector3(side * (13 + 9 * shard), 98 + 5.5 * shard, 32 - 2.9 * shard), 3.8, 7 + shard, side * 0.31)
		_splinter(Vector3(side * 52, 124, 8), 6, 18, side * -0.82)
	gem(bronze, Vector3(0, 92, 31), 8, 15)
	gem(amethyst, Vector3(0, 92, 35), 4.4, 9.5)
	_moonlit_veil(plum, mourning, bronze, amethyst)
	bind("handslot.r", true)
	turn("32133680", [[-36, 1.2], [-27, 4.8], [-12, 4.15], [12, 4.15], [24, 5.8], [42, 3.6], [54, 7]], 14)
	for level in [-29, -24, 17, 23, 41]:
		turn(bronze, [[level, 5.5], [level + 3, 6]], 12)
	gem(bronze, Vector3(0, -34, 0), 6.5, 11)
	gem(amethyst, Vector3(0, -34, 3), 3.5, 6)
	frame *= Transform3D(Basis.IDENTITY, Vector3(0, 77, 0))
	oval("68355f80", Vector3.ZERO, Vector3(23, 28, 4), 28, 14)
	for side in SIDES:
		var rim := []
		for segment in 21:
			var angle := segment * PI / 20
			rim.append([side * sin(angle) * 22, cos(angle) * 27, 0, 2.5])
		sweep(bronze, rim, 8)
		flow(bronze, [[0, -36, 0, 5], [side * 9, -27, 2, 3.4], [side * 20, -22, 1, 2.5], [side * 28, -10, 0, 0.1]], 8)
		flow("f7c78880", [[0, 33, 0, 2], [side * 9, 27, 1, 2.4], [side * 17, 28, 0, 1.6], [side * 19, 34, 0, 0.14]], 7)
	gem(bronze, Vector3(0, 31, 0), 5.8, 10)
	gem(amethyst, Vector3(0, 31, 3), 3.2, 6)
	for side in SIDES:
		var mirror := frame
		if side < 0:
			frame *= Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		oval("38285680", Vector3(0, 0, 2), Vector3(20.3, 25.2, 3.6), 24, 10)
		_crescent(Vector3(-2, 1, 5.6), 0.84, "c4c6ff80")
		for eye in SIDES:
			sweep("ffadf900", [[eye * 3 + 4, 3, 6, 0.12], [eye * 7 + 4, 4, 6, 1.8], [eye * 12 + 4, 8, 6, 0.08]], 7, 0.45)
		flow("f256eb00", [[-2, -4, 6, 0.1], [4, -7, 6, 0.91], [12, -3, 6, 0.1]], 6)
		sweep("aea2fe80", [[-1, 24, 5, 0.1], [5, 17, 6, 0.7], [3, 12, 6, 0.6], [13, 16, 6, 0.1]], 5)
		frame = mirror

func _crescent(center: Vector3, size: float, silver: String) -> void:
	var original := frame
	frame *= Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), center)
	var arc: Array[PackedVector3Array] = []
	for sample in 27:
		var angle := -2.04 + sample * 4.08 / 26.0
		var outside := Vector3(-21 * cos(angle), 24 * sin(angle), 0)
		var inside := Vector3(11 - 21 * cos(angle * 0.73), 21.4 * sin(angle * 0.73), 0)
		var weight := pow(maxf(0.001, sin(sample * PI / 26.0)), 0.6)
		inside = outside.lerp(inside, minf(1, 2.0 * weight))
		var ridge := outside.lerp(inside, 0.38) + Vector3.BACK * (2.4 * weight)
		arc.append(PackedVector3Array([outside, ridge, inside, inside + Vector3.FORWARD * 2, outside + Vector3.FORWARD * 2]))
	_loft(silver, arc, true, true)
	frame = original

func _splinter(center: Vector3, width: float, length: float, tilt: float) -> void:
	var original := frame
	frame *= Transform3D(Basis(Vector3.BACK, tilt), center)
	var outline := PackedVector3Array([
		Vector3(0.2 * width, length, 0), Vector3(width, 0.13 * length, 0.3),
		Vector3(-0.1 * width, -length, 0), Vector3(-width, -0.1 * length, -0.6)
	])
	var peak := Vector3(-0.26 * width, 0.3 * length, width * 0.57)
	var hues := ["ffeded80", "988acc80", "57499580", "bedaff80"]
	for edge in outline.size():
		var corner := outline[edge]
		var next := outline[(edge + 1) % outline.size()]
		_triangle(corner, next, peak, Color(hues[edge]))
		_triangle(next, corner, -peak, Color(hues[3 - edge]))
	frame = original

func _looking_glass(side: int) -> void:
	var porcelain := "ffe6db" if side > 0 else "42385d80"
	var rim := "e6a56c80"
	var mask: Array[PackedVector3Array] = []
	var expression: Dictionary[Vector3, Vector3] = {}
	for row in 19:
		mask.append(PackedVector3Array())
	for column in 17:
		var width := column * 2.1
		var edge := column / 16.0
		var depth := 37 - width * width * (0.014 + 0.005 * edge)
		var lower := 114 + 23 * pow(edge, 1.46)
		var lip := minf(1.0, column / 9.0)
		var smile := 129.6 + (7.5 + side * 2.0) * lip * lip + maxf(column - 9, 0) * 0.63
		var part := maxf(0, 1 - lip * lip)
		var cupid := 1.1 * exp(-pow((width - 3.0) * 0.64, 2))
		var corner := (column - 8.0) / 6.0
		var arch := pow(maxf(0.0, 1.0 - corner * corner), 0.72)
		var lid := 148.7 + 4.7 * corner + 2.9 * corner * corner
		var gaze := 4.65 * arch * (1.0 - 0.24 * corner)
		var brow := lid + 6.5 + arch * (4.1 + side * 1.35)
		var heights := [
			lower, lower + 1.6, lerpf(lower, smile, 0.49), smile - 4.3 * part, smile - 2.2 * part,
			smile + 0.75 * part, smile + 2.3 * part + cupid, lerpf(smile, lid, 0.47),
			lid - gaze - arch * 3.2, lid - gaze - arch * 1.6, lid - gaze * 0.76,
			lid, lid + gaze * 0.66, lid + gaze + arch * 1.1, lid + gaze + arch * 3.6,
			brow, brow + 2.8 * arch, 176 + 5.0 * edge, 182 + 5.0 * edge
		]
		var contour := [-8, -5, -2.7, 0, 1, 1, 0.3, 1.2, 0.8, 0, -3, -3.4, -3, 0.75, 1.4, 2, 1.9, 0.4, -3]
		for level in heights.size():
			var height: float = heights[level]
			var nose := 6.2 * exp(-pow(width / 3.9, 2) - pow((height - 140) / 7.6, 2))
			var offset: float = contour[level]
			if level >= 8 and level <= 14:
				offset *= arch
			if level >= 3 and level <= 6:
				offset *= part
			var point := Vector3(side * width, height, depth + offset + nose)
			mask[level].append(point)
			var shift := Vector3.ZERO
			if level in range(3, 7):
				shift.y = 3.2 * smoothstep(0, 9, column) * smoothstep(15, 9, column) + (0.6 if level < 5 else -0.5) * part
			elif level in range(8, 15):
				shift.y = (lid - height) * (0.42 if level in [8, 14] else 0.95)
			elif level in [15, 16]:
				shift.y = arch * (2.1 * side - corner)
			expression[point] = shift
	if side < 0:
		for row in mask:
			row.reverse()
	lid_motion = func(point: Vector3) -> Vector3:
		return expression.get(point, Vector3.ZERO)
	_bands(mask.slice(0, 4), [rim, porcelain, porcelain], false)
	_bands(mask.slice(6, 9), [porcelain, porcelain], false)
	_loft(porcelain, mask.slice(14, 16), false, false)
	_loft("37122e" if side > 0 else rim, [mask[15].slice(2, 15), mask[16].slice(2, 15)], false, false)
	_loft(porcelain, mask.slice(16), false, false)
	_inlay(mask.slice(3, 7), 0 if side > 0 else 7, 9 if side > 0 else 16, ["a11953", "3d102f" if side > 0 else "ce45ab00", "720f42"])
	_inlay(mask.slice(8, 15), 2, 14, ["813458", "160d23", "ff93fa00", "ec50ec00", "150c25", "291128"])
	lid_motion = Callable()
	var crack := []
	for location in [[15, 177], [8, 169], [10, 166], [5, 161], [6, 158]]:
		var width: float = location[0]
		crack.append([side * width, location[1], 39.4 - 0.015 * width * width, 0.47])
	sweep(rim, crack, 5)
	sweep(rim, [[side * 8, 169, 38.5, 0.4], [side * 2, 171, 39.1, 0.16]], 5)
	sweep(rim, [[side * 18, 145, 33, 0.47], [side * 16, 140, 34.8, 0.73], [side * 22, 137, 30.5, 0.57], [side * 21, 129, 29.5, 0.13]], 5)
	gem("9e2451" if side > 0 else "f69bfd00", Vector3(side * 13, 139.7, 35.8), 1.3, 2.9)

func _inlay(rows: Array[PackedVector3Array], start: int, end: int, dyes: Array) -> void:
	var inside: Array[PackedVector3Array] = []
	var left := int(rows.front()[start] == rows.back()[start])
	var right := int(rows.front()[end] == rows.back()[end])
	for row in rows:
		inside.append(row.slice(start + left, end + 1 - right))
	_bands(inside, dyes, false)
	for band in dyes.size():
		if left:
			_triangle(rows[band][start], inside[band + 1][0], inside[band][0], Color(dyes[band]))
		if right:
			_triangle(inside[band][-1], inside[band + 1][-1], rows[band][end], Color(dyes[band]))

func _moonlit_veil(plum: String, mourning: String, bronze: String, amethyst: String) -> void:
	bind("head")
	head_scale = Vector3(0.91, 0.88, 0.93)
	turn("160e27", [[115, 4, 6, 0, 21], [123, 17, 18, 0, 8], [137, 29, 25, 0, 4], [153, 35, 27], [173, 36, 30], [185, 29, 25]], 32)
	turn("554368", [[105, 38, 35, 0, -10], [126, 38, 38, 0, -6], [149, 40, 37], [165, 37, 35], [176, 33, 30]], 54, 0.91, _tresses)
	for lock in 13:
		var phase := (lock - 6) * 0.335
		var sine := sin(phase)
		var cosine := cos(phase)
		var length := 99 + 7 * cos(phase * 5) - 10 * cosine
		var color: String = ["776099", "463965", "a393c0", "65517d"][lock % 4]
		flow(color, [
			[32 * sine, 171, -32 * cosine, 10], [39 * sine, 152, -39 * cosine, 10],
			[39 * sine, 129, -41 * cosine - 6, 9.5], [37 * sine - 2, length + 12, -42 * cosine - 11, 6],
			[37 * sine - 9, length, -42 * cosine - 15, 0.12]
		], 8, 0.72)
	for side in SIDES:
		var tuck := 12 if side > 0 else 0
		flow("9376aa", [[side * 23, 174, 19, 9], [side * 34, 158, 21, 10], [side * 37, 136, 27, 8], [side * 32, 118 + tuck * 0.45, 29 - tuck * 0.5, 5], [side * 45, 105 + tuck, 28 - tuck, 0.1]], 11, 0.72)
		flow("e1cee9", [[side * 23, 173, 25, 4], [side * 30, 159, 28, 4.6], [side * 34, 137, 33, 3.4], [side * 29, 121 + tuck * 0.5, 32 - tuck * 0.4, 0.1]], 9, 0.61)
		flow("665080", [[side * 36, 165, 12, 4], [side * 46, 148, 14, 6], [side * 47, 132, 22, 4], [side * 39, 121 + tuck * 0.5, 30 - tuck * 0.4, 2.4], [side * 42, 115 + tuck * 0.5, 32 - tuck, 0.1]], 8)
		_looking_glass(side)
	sweep(bronze, [[0, 180, 38, 0.9], [0, 160, 39, 0.68], [0, 149, 38.6, 0.5], [0, 141, 43.1, 0.45], [0, 139, 43.4, 0.2]], 6)
	turn("811a48", [[178, 30, 29], [173, 53, 45], [168, 74, 57], [166, 87, 67]], 64, 0, _blackthorn, false)
	turn(bronze, [[166, 87, 67], [167, 89, 68], [169, 89, 68], [170, 87, 67]], 64, 0, _blackthorn, false)
	turn(mourning, [[170, 87, 67], [172, 81, 63], [175, 70, 55], [178, 51, 44], [185, 39, 38]], 64, 0, _blackthorn, false)
	turn("d1467580", [[172.4, 80, 62], [173, 78.9, 61.2]], 64, 0, _blackthorn, false)
	sweep("321f47", [
		[0, 175, 0, 44], [0, 192, 0, 38], [-3, 202, 0, 32], [-4, 206, -1, 32.5],
		[-5, 209, -2, 28], [-6, 219, -4, 23], [-5, 226, -6, 19], [0, 234, -8, 16],
		[10, 241, -9, 13], [22, 245, -10, 10], [36, 245, -9, 8.5], [50, 241, -6, 7],
		[60, 233, -2, 4.2], [61, 226, 2, 2.6], [57, 220, 4, 0.3]
	], 24, 0.92)
	flow(bronze, [[36, 245, -9, 8.7], [39, 244, -8, 8.7], [42, 243, -8, 7.8]], 12)
	sweep(bronze, [[58, 236, 0, 5], [61, 230, 1, 4], [61, 226, 3, 2.8], [58, 222, 4, 1.1], [57, 208, 4, 0.62]], 9)
	_splinter(Vector3(57, 204, 4), 5.5, 11, 0.0)
	turn(plum, [[180, 44, 41], [186, 43, 40], [194, 39, 36], [200, 36, 34, -2]], 40, 0, _sash, false)
	for side in SIDES:
		flow(bronze, [[0, 179, 45, 1.4], [side * 15, 184, 41, 1.6], [side * 31, 194, 28, 2.1], [side * 41, 202, 11, 0.17]], 7)
		flow(bronze, [[side * 11, 186, 43, 0.55], [side * 23, 183, 37, 0.75], [side * 36, 188, 24, 0.85], [side * 40, 198, 13, 0.7]], 6)
		_splinter(Vector3(side * 26, 184, 36), 2.6, 5.5, -0.16 * side)
	_crescent(Vector3(0, 201, 46), 1.05, bronze)
	gem("51204580", Vector3(3, 200, 45), 10, 17)
	gem(amethyst, Vector3(3, 200, 51), 5.4, 12)
	lid_motion = func(point: Vector3) -> Vector3:
		return Vector3(2.5 * signf(point.x), sin(point.x * 0.14) * 7.5, -3.0)
	for shard in [[-37, 211, 34, 5, 12, 0.6], [-47, 204, 31, 3, 6, 0.87], [-27, 222, 32, 3, 7, 0.35],
			[54, 155, -9, 5, 15, -0.29], [67, 164, -13, 3.6, 8, -0.72], [70, 150, -15, 2.7, 5, -0.55]]:
		_splinter(Vector3(shard[0], shard[1], shard[2]), shard[3], shard[4], shard[5])
	lid_motion = Callable()

func _velvet(point: Vector3, angle: float) -> Vector3:
	var fall := smoothstep(76, 11, point.y)
	var pleat := fall * (4 * cos(12 * angle - point.y * 0.026) + 1.6 * cos(6 * angle))
	point.y += fall * (7 + 11 * cos(angle) - 6 * cos(6 * angle))
	point.x += pleat * sin(angle)
	point.z += pleat * cos(angle)
	return point

func _corset(point: Vector3, angle: float) -> Vector3:
	point.y -= smoothstep(78, 56, point.y) * 6 * pow(maxf(cos(angle), 0), 9)
	return point

func _gorget(point: Vector3, angle: float) -> Vector3:
	point.y += 14 * absf(sin(angle)) - 7 * cos(angle)
	return point

func _tresses(point: Vector3, angle: float) -> Vector3:
	var ripple := 2 * sin(9 * angle + point.y * 0.069)
	point.y += smoothstep(144, 96, point.y) * (8 * cos(9 * angle) + 16 * cos(angle))
	point.x += ripple * sin(angle)
	point.z += ripple * cos(angle)
	return point

func _blackthorn(point: Vector3, angle: float) -> Vector3:
	var lip := smoothstep(42, 85, Vector2(point.x, point.z).length())
	var curl := pow(maxf(0, -sin(angle - 0.43)), 4)
	point.x += lip * 25 * curl
	point.y += 0.13 * point.x + lip * (16 * sin(2 * angle - 0.9) + 7 * sin(angle) + 12 * cos(3 * angle) + 35 * curl)
	return point
