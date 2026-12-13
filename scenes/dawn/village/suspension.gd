extends RefCounted

const Oak := preload("old_oak.gd")
const COPPER := Color("bd7038")
const GOLD := Color("efbd61")
const BRONZE := Color("65352b")
const PATINA := Color("287365")
const HEMP := Color("b08551")
const GLASS := [Color("922405"), Color("d75010"), Color("f79126"), Color("ffac39"), Color("ed711b"), Color("842611")]
const TIE := [Vector2(-0.174, -0.084), Vector2(-0.117, -0.139), Vector2(-0.021, -0.086),
	Vector2(0.012, -0.041), Vector2(0.014, 0.036), Vector2(-0.011, 0.067), Vector2(-0.121, 0.069), Vector2(-0.183, 0.041)]
const BULB := [Vector2(0.063, 0.052), Vector2(0.096, 0.114), Vector2(0.132, 0.193),
	Vector2(0.144, 0.249), Vector2(0.128, 0.313), Vector2(0.084, 0.355)]
const CAP := [Vector2(0.15, 0.314), Vector2(0.162, 0.34), Vector2(0.112, 0.367),
	Vector2(0.067, 0.429), Vector2(0.026, 0.471)]

var art: Oak

func _init(oak: Oak) -> void:
	art = oak

func lantern(base: Vector3) -> void:
	art.rod(base - Vector3.UP * 0.028, base + Vector3.UP * 0.071, 0.049, BRONZE, 2.0, 8)
	art.rod(base + Vector3.UP * 0.059, base + Vector3.UP * 0.079, 0.104, GOLD, 0.91, 8, Oak.METAL)
	for row in BULB.size():
		var profile: Vector2 = BULB[row]
		for side in 11:
			var radial := Vector3.BACK.rotated(Vector3.UP, side * TAU / 10.0)
			var point := base + Vector3.UP * profile.y + radial * profile.x
			art.vertex(point, radial, GLASS[row], Vector2.ZERO)
		if row > 0:
			art.strip(10)
	for side in 5:
		var radial := Vector3.BACK.rotated(Vector3.UP, TAU * side / 5)
		var tangent := Vector3.UP.cross(radial)
		for row in BULB.size():
			var profile: Vector2 = BULB[row]
			var point := base + Vector3.UP * profile.y + radial * (profile.x + 0.006)
			var width := 0.012 if row != 3 else 0.022
			art.vertex(point - tangent * width, radial, Color(BRONZE, 0), Vector2.ZERO)
			art.vertex(point + tangent * width, radial, Color(COPPER, 0), Vector2.ONE)
			if row > 0:
				art.strip(1)
	for row in CAP.size():
		var profile: Vector2 = CAP[row]
		for side in 21:
			var radial := Vector3.BACK.rotated(Vector3.UP, TAU * side / 20)
			var fold := cos(side * PI * 0.5)
			var drop := 0.026 * fold if row < 2 else 0.0
			var point := base + Vector3.UP * (profile.y - drop) + radial * (profile.x + 0.009 * fold)
			var tint := GOLD if row == 0 else COPPER if row == 1 or row == 4 else PATINA.lightened(0.18 * fold)
			art.vertex(point, radial + Vector3.UP * 0.7, Color(tint, 0), Vector2.ZERO)
		if row > 0:
			art.strip(20)
	art.oval(base + Vector3.UP * 0.476, Vector3(0.039, 0.064, 0.039), GOLD, Basis.IDENTITY, 6, Oak.METAL)

func span(start: Vector3, end: Vector3, random: RandomNumberGenerator) -> PackedVector3Array:
	var along := (end - start).slide(Vector3.UP)
	var distance := along.length()
	var rise := end.y - start.y
	var count := roundi(start.distance_to(end)) * 5
	var anchors := PackedVector3Array()
	var rails := PackedVector3Array()
	var lights := PackedVector3Array()
	art.frame = Transform3D(Basis(along.normalized(), Vector3.UP, along.cross(Vector3.UP).normalized()), start)
	for index in count + 1:
		var progress := float(index) / count
		var point := Vector3(progress * distance, progress * rise - sin(progress * PI) * 0.55, 0)
		var slope := atan2(rise - PI * 0.55 * cos(progress * PI), distance)
		var cant := Basis(Vector3.BACK, slope) * Basis(Vector3.RIGHT, 0.026 * cos(index * 3.47))
		var shade := Color("a7643d").darkened(random.randf_range(0.07, 0.29))
		var extent := Vector3(distance / count / cos(slope) - 0.013, 0.117, 1.21 + 0.072 * sin(index * 2.84))
		var board := point + Vector3.BACK * 0.024 * sin(index * 7.61)
		art.block(board, extent, shade, cant)
		if index % 5 == 1 or index % 5 == 4:
			for signum: int in [-1, 1]:
				_bind(board + cant.z * signum * extent.z * 0.5, cant, signum)
		anchors.append(point + Vector3.DOWN * 0.087)
		var rail := point + Vector3.UP * (0.94 - sin(PI * (index % 10) / 10.0) * 0.243 + 0.028 * sin(progress * TAU * 2.0))
		rails.append(rail)
		if index % 10 == 0:
			lights.append(art.frame * (rail + Vector3.UP * 0.108))
	for side: int in [-1, 1]:
		var outward := Vector3.BACK * side
		_cable(rails, outward * 0.515, 0.041, HEMP, 4)
		_cable(anchors, outward * 0.452, 0.084, Color("75412f"), 2)
		for index in count + 1:
			var rail := rails[index] + outward * 0.515
			var foot := anchors[index] + outward * 0.489
			if index % 5 == 0:
				_stanchion(foot, rail, outward, index)
			elif index % 5 == 2:
				var start_joint := anchors[index - 2] + outward * 0.473
				var end_joint := anchors[index + 3] + outward * 0.473
				art.rod(rail, start_joint, 0.017, HEMP.darkened(0.21), 1.0, 5, Oak.LINEN)
				art.rod(rail, end_joint, 0.017, HEMP.darkened(0.15), 1.0, 5, Oak.LINEN)
				art.oval(rail, Vector3(0.056, 0.067, 0.063), BRONZE, Basis.IDENTITY, 6, Oak.TIMBER)
				art.rod(rail + Vector3.DOWN * 0.073, rail + Vector3.DOWN * 0.112, 0.047, GOLD, 0.23, 5, Oak.METAL)
			if index % 10 == (4 if side > 0 else 8):
				_trail(foot + outward * 0.062, outward, 0.32 + 0.23 * cos(index))
	art.frame = Transform3D.IDENTITY
	return lights

func _bind(edge: Vector3, cant: Basis, direction: int) -> void:
	var outward := cant.z * direction
	for row in TIE.size():
		var offset: Vector2 = TIE[row]
		var tangent: Vector2 = TIE[mini(row + 1, TIE.size() - 1)] - TIE[maxi(0, row - 1)]
		var normal := outward * tangent.y - cant.y * tangent.x
		var line := edge + outward * offset.x + cant.y * offset.y
		for side: int in [-1, 1]:
			var point := line + cant.x * (0.023 * side + offset.y * 0.1)
			art.vertex(point, normal, Color(HEMP, Oak.FINISH[Oak.LINEN]), Vector2(side * 0.023, row * 0.053))
		if row > 0:
			art.strip(1)
	art.rod(edge, edge + outward * 0.025, 0.019, BRONZE, 0.64, 6, Oak.METAL)

func _cable(path: PackedVector3Array, offset: Vector3, gauge: float, color: Color, twists: int) -> void:
	for step in (path.size() - 1) * twists + 1:
		var index := mini(step / twists, path.size() - 2)
		var center := path[index].lerp(path[index + 1], float(step) / twists - index) + offset
		var upward := Vector3.BACK.cross(path[index + 1] - path[index]).normalized()
		for strand in 10:
			var phase := TAU * strand / 9
			var normal := upward * cos(phase) + Vector3.BACK * sin(phase)
			var groove := (strand + step) % 3 == 0
			var tint := color.darkened(0.42 if groove else 0.0)
			var vertex := center + normal * gauge * (0.81 if groove else 1.08)
			art.vertex(vertex, normal, Color(tint, 0), Vector2(step * 0.051, phase * gauge))
		if step > 0:
			art.strip(9)

func _stanchion(foot: Vector3, rail: Vector3, outward: Vector3, index: int) -> void:
	var bend := foot.lerp(rail, 0.43) + Vector3.RIGHT * cos(index + outward.z) * 0.094 + outward * 0.082
	var collar := rail + Vector3.UP * 0.091
	var planted := foot + Vector3.DOWN * 0.139
	art.limb([Vector4(planted.x, planted.y, planted.z, 0.079), Vector4(foot.x, foot.y, foot.z, 0.094),
		Vector4(bend.x, bend.y, bend.z, 0.051), Vector4(collar.x, collar.y, collar.z, 0.071)], Color("975a37"), 10)
	art.rod(planted, planted + Vector3.UP * 0.067, 0.051, COPPER, 1.74, 6, Oak.METAL)
	for course in 4:
		var knot := rail + Vector3.UP * (course - 1.5) * 0.032
		var direction := Vector3.UP * 0.036 + Vector3.RIGHT * (0.004 if course == 2 else -0.003)
		art.rod(knot, knot + direction, 0.088, HEMP.darkened(0.09 * course), 0.95, 8, Oak.LINEN)
	var pivot := bend + outward * 0.052
	art.rod(bend, pivot + outward * 0.024, 0.087, COPPER, 0.76, 8, Oak.METAL)
	art.rod(pivot, pivot + outward * 0.035, 0.062, PATINA, 0.5, 6)
	if index % 10 == 0:
		lantern(collar)
		for direction: int in [-1, 1]:
			var waist := rail + Vector3(direction * 0.105, 0.17, 0)
			var tip := waist + Vector3(direction * 0.049, 0.092, 0)
			art.leaf(rail + Vector3.UP * 0.025, tip, 0.073, PATINA, outward)
			art.rod(collar, waist, 0.026, COPPER, 0.41, 5, Oak.METAL)
	else:
		art.rod(collar, collar + Vector3.UP * 0.041, 0.097, COPPER, 0.83, 8, Oak.METAL)
		art.rod(collar + Vector3.UP * 0.04, collar + Vector3.UP * 0.143, 0.081, PATINA, 0.036, 6)

func _trail(root: Vector3, outward: Vector3, length: float) -> void:
	for strand in 5:
		var start := root + Vector3.RIGHT * (strand - 2) * 0.069
		var drop := length * (1.0 - 0.26 * absi(strand - 2))
		var tint := Color("829544").darkened(0.08 * strand)
		for tier in 5:
			var offset := Vector3.RIGHT * sin(tier * 1.18 + strand) * 0.027 + outward * 0.028
			var tip := start + offset + Vector3.DOWN * drop * 0.2
			art.leaf(start, tip + Vector3.DOWN * 0.053, 0.057 - tier * 0.009, tint, outward)
			start = tip
