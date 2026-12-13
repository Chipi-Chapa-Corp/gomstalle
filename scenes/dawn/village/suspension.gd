extends RefCounted

const Oak := preload("old_oak.gd")
const COPPER := Color("bd7038")
const GOLD := Color("efbd61")
const BRONZE := Color("65352b")
const PATINA := Color("287365")
const HEMP := Color("b08551")
const GLASS := [Color("922405"), Color("d75010"), Color("f79126"), Color("ffac39"), Color("ed711b"), Color("842611")]
const POST := 0.49
const RAIL := 0.112
const HAWSER := 0.417
const KEEL := 0.151
const SIDE := [Vector3.FORWARD, Vector3.BACK]
const BRACKET := [Vector3(0.13, -0.22, -1.0), Vector3(0.79, -0.109, -0.81), Vector3(1, -0.017, -0.18),
	Vector3(0.91, 0.055, 0.65), Vector3(0.76, 0.127, 0.77), Vector3(0.73, 0.166, 0.64),
	Vector3(0.42, 0.225, 0.93), Vector3(0.12, 0.269, 1.0)]
const BANDS := [Color("935532"), Color("d88d51"), Color("ffda8b"), Color("ebaa58"),
	Color("be531d"), Color("f0882d"), Color("ac441c"), Color("64291b")]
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
			var uv := Vector2(side / 20.0, row / 4.0)
			art.vertex(point, radial + Vector3.UP * 0.7, Color(tint, Oak.FINISH[Oak.ENAMEL]), uv)
		if row > 0:
			art.strip(20)
	art.oval(base + Vector3.UP * 0.476, Vector3(0.039, 0.064, 0.039), GOLD, Basis.IDENTITY, 6, Oak.METAL)

func span(start: Vector3, end: Vector3, random: RandomNumberGenerator) -> PackedVector3Array:
	var along := (end - start).slide(Vector3.UP)
	var distance := along.length()
	var rise := end.y - start.y
	var count := roundi(start.distance_to(end)) * 5
	var supports: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var bases := PackedVector3Array()
	var crowns := PackedVector3Array()
	var lights := PackedVector3Array()
	var growth_state := art.rng.state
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
		for side in SIDE.size():
			var facing: float = SIDE[side].z
			var outward := cant.z * facing
			var reach := HAWSER - board.z * facing
			var support := board + outward * reach - cant.y * KEEL
			supports[side].append(support)
			if index % 5 == 1 or index % 5 == 4:
				_bind(support, cant.y, outward, extent.z * 0.5 - reach)
			elif index % 10 == (2 if side else 7) or index % 13 == 3:
				var lip := board + outward * extent.z * 0.5
				_growth(lip, outward, index)
		if index % 5 == 0:
			bases.append(point)
			var height := 0.91 if index % 10 == 0 else 0.733
			var crown := point + Vector3.UP * (height + 0.033 * sin(index * 0.482))
			crowns.append(crown)
			if index % 10 == 0:
				lights.append(art.frame * (crown + Vector3.UP * 0.17))
	for side in SIDE.size():
		_rope(supports[side], 0.069, Color("794a36"), 9)
		_railing(bases, crowns, SIDE[side])
	art.frame = Transform3D.IDENTITY
	art.rng.state = growth_state
	return lights

func _rope(path: PackedVector3Array, gauge: float, color: Color, sides := 6) -> void:
	var first := art.vertices.size()
	var tint := Color(color, Oak.FINISH[Oak.CABLE])
	var across := Vector3.UP if absf(path[0].direction_to(path[1]).y) < 0.9 else Vector3.RIGHT
	var distance := 0.0
	for step in path.size():
		var before := path[maxi(0, step - 1)]
		var after := path[mini(path.size() - 1, step + 1)]
		var tangent := before.direction_to(after)
		var side := tangent.cross(across).normalized()
		across = side.cross(tangent)
		distance += path[step].distance_to(before)
		var turns := distance / (gauge * 4.1)
		for strand in sides + 1:
			var fraction := float(strand) / sides
			var phase := fraction * TAU
			var normal := across * cos(phase) + side * sin(phase)
			var relief := 0.986 - 0.074 * cos(phase * 3.0 + turns * TAU) if sides == 9 else 1.0
			var vertex := path[step] + normal * gauge * relief
			art.vertex(vertex, normal, tint, Vector2(fraction, turns))
		if step > 0:
			art.strip(sides)
	art._caps(first, art.vertices.size() - sides - 1, sides)

func _bind(support: Vector3, up: Vector3, out: Vector3, reach: float) -> void:
	var pin := support - out * 0.11
	var eye := pin + up * (KEEL + 0.0585)
	art.rod(eye - up * 0.002, eye + up * 0.014, 0.029, BRONZE, 0.92, 8, Oak.METAL)
	var return_eye := pin + up * (KEEL - 0.0585)
	art.rod(return_eye - up * 0.018, return_eye + up * 0.002, 0.023, BRONZE, 1.13, 6, Oak.METAL)
	var cord := PackedVector3Array([eye + up * 0.0135, eye + up * 0.021 + out * 0.016])
	for corner: Vector2 in [Vector2(-0.009, 0.229), Vector2(0.019, 0.219), Vector2(0.017, 0.178),
			Vector2(0.017, 0.106), Vector2(0.015, 0.073), Vector2(-0.019, 0.05)]:
		cord.append(support + out * (reach + corner.x) + up * corner.y)
	for step in 8:
		var angle := lerpf(0.68, PI, step / 7.0)
		cord.append(support + (out * cos(angle) - up * sin(angle)) * 0.091)
	cord.append(pin + up * 0.043)
	cord.append(return_eye - up * 0.014)
	_rope(cord, 0.013, HEMP)

func _railing(bases: PackedVector3Array, crowns: PackedVector3Array, out: Vector3) -> void:
	var grip := PackedVector3Array()
	var center := crowns[0] + out * POST
	grip.append(center - out * RAIL + Vector3.RIGHT * 0.169)
	for step in 13:
		var theta := step * PI / 12
		grip.append(center - (out * cos(theta) + Vector3.RIGHT * sin(theta)) * RAIL)
	for index in crowns.size():
		center = crowns[index] + out * POST
		var foot := bases[index] + out * POST
		_stanchion(foot, center, out, index)
		var left := crowns[maxi(0, index - 1)] + out * POST
		var right := crowns[mini(crowns.size() - 1, index + 1)] + out * POST
		if index == 0:
			_seize(center, right, out)
		elif index == crowns.size() - 1:
			_seize(center, left, out)
		else:
			_lash(left, center, right, out)
		if index == crowns.size() - 1:
			break
		for step in range(1, 25):
			grip.append(_line(center, right, out, step / 24.0))
		var mid := _line(center, right, out, 0.5)
		_stay(foot, bases[index + 1] + out * POST, mid, out, center.direction_to(right))
	for step in range(1, 13):
		var theta := step * PI / 12
		grip.append(center + (out * cos(theta) + Vector3.RIGHT * sin(theta)) * RAIL)
	grip.append(center - out * RAIL - Vector3.RIGHT * 0.169)
	_rope(grip, 0.036, HEMP, 9)

func _line(a: Vector3, b: Vector3, out: Vector3, at: float) -> Vector3:
	var sag := pow(sin(at * PI), 2)
	return a.lerp(b, at) + out * RAIL - (Vector3.UP * 0.071 + out * 0.019) * sag

func _seize(center: Vector3, neighbor: Vector3, out: Vector3) -> void:
	for course in 3:
		var length := 0.084 + course * 0.027
		var face := _line(center, neighbor, out, length / absf(neighbor.x - center.x))
		var back := Vector3(face.x, center.y, center.z) - out * RAIL
		var tie := PackedVector3Array()
		for signum: int in [-1, 1]:
			var origin := face if signum > 0 else back
			for step in 9:
				var angle := step * PI * 0.125
				tie.append(origin + (out * sin(angle) + Vector3.UP * cos(angle)) * 0.074 * signum)
		tie.append(tie[0])
		_rope(tie, 0.012, HEMP.darkened(0.085))

func _lash(left: Vector3, center: Vector3, right: Vector3, out: Vector3) -> void:
	for course in 2:
		var radius := 0.087 + 0.027 * course
		var tie := PackedVector3Array()
		for signum: int in [-1, 1]:
			var neighbor := right if signum < 0 else left
			var edge := _line(center, neighbor, out, radius / absf(neighbor.x - center.x))
			for step in 9:
				var angle := step * PI / 8.0
				var wrap := Vector3.RIGHT * signum * cos(angle) - out * sin(angle)
				var side := right if wrap.x > 0 else left
				var lift := (side.y - center.y) * wrap.x * radius / (side.x - center.x)
				tie.append(center + wrap * radius + Vector3.UP * (lift - signum * 0.065))
			for step in 9:
				var angle := step * PI / 8.0
				var wrap := out * sin(angle) - Vector3.UP * signum * cos(angle)
				tie.append(edge + wrap * 0.065)
		tie.append(tie[0])
		_rope(tie, 0.0127, HEMP.lightened(0.074 * course))

func _stay(left: Vector3, right: Vector3, joint: Vector3, out: Vector3, along: Vector3) -> void:
	var brace := PackedVector3Array()
	for step in 15:
		var angle := (step - 14) * TAU / 12.0 + 1.02
		var loop := Vector3.RIGHT * sin(angle) + out * cos(angle)
		brace.append(left + loop * 0.1 + Vector3.UP * (0.14 + 0.003 * step))
	var up := Vector3.BACK.cross(along)
	var eye := joint - along * 0.095 + out * 0.058 - up * 0.073
	_hitch(eye, eye.direction_to(brace[brace.size() - 1]), out)
	brace.append(eye)
	for step in 19:
		var angle := step * PI / 6.0
		var loop := out * cos(angle) + up * sin(angle)
		brace.append(joint + loop * 0.056 + along * (step - 9) * 0.0045)
	brace.append(joint + along * 0.095 - out * 0.056 - up * 0.073)
	for step in 15:
		var angle := step * TAU / 12.0 - 1.02
		var loop := out * cos(angle) + Vector3.RIGHT * sin(angle)
		brace.append(right + loop * 0.099 + Vector3.UP * (0.274 - 0.003 * step))
	_rope(brace, 0.014, HEMP.darkened(0.19))

func _hitch(eye: Vector3, direction: Vector3, out: Vector3) -> void:
	var across := out.cross(direction).normalized()
	var normal := direction.cross(across)
	var knot := PackedVector3Array()
	for step in 21:
		var angle := step * PI * 0.2
		var curl := normal * cos(angle) + across * sin(angle)
		knot.append(eye + direction * (0.068 + step * 0.0021) + curl * 0.025)
	var last := knot[knot.size() - 1]
	knot.append(last + across * 0.023 + normal * 0.006)
	knot.append(last + across * 0.035 - Vector3.UP * 0.037)
	knot.append(last + across * 0.026 - Vector3.UP * 0.067 + normal * 0.012)
	_rope(knot, 0.009, Color("a16a38"), 5)

func _stanchion(foot: Vector3, rail: Vector3, outward: Vector3, index: int) -> void:
	var bend := foot.lerp(rail, 0.54) + Vector3.RIGHT * cos(index * 4.1 + outward.z) * 0.065 + outward * 0.041
	var collar := rail + Vector3.UP * 0.139
	var planted := foot + Vector3.UP * 0.017
	art.limb([Vector4(planted.x, planted.y, planted.z, 0.089), Vector4(foot.x, foot.y + 0.139, foot.z, 0.069),
		Vector4(foot.x, foot.y + 0.307, foot.z, 0.065), Vector4(bend.x, bend.y, bend.z, 0.057),
		Vector4(rail.x, rail.y - 0.16, rail.z, 0.06), Vector4(rail.x, rail.y, rail.z, 0.061),
		Vector4(collar.x, collar.y, collar.z, 0.066)], Color("975a37"), 10, Oak.PLANK)
	var age := index + int(outward.z)
	var origin := bend + outward * 0.039
	if age % 3 != 0:
		var radius := 0.079 + sin(3.2 * bend.x) * 0.012
		_shelf(origin, outward, radius)
		_shelf(origin + Vector3(-0.019, -0.043, 0), outward, radius * 0.69)
		_moss(origin + Vector3.UP * 0.022, outward, 0.047)
	else:
		var axes := Basis(Vector3.UP, PI) if outward.z < 0 else Basis.IDENTITY
		art.burl(bend + outward * 0.045, axes, 0.055)
	if index % 2 == 0:
		lantern(collar)
	else:
		art.rod(collar - Vector3.UP * 0.019, collar + Vector3.UP * 0.009, 0.073, BRONZE, 0.89, 10, Oak.TIMBER)
		_moss(collar + Vector3.UP * 0.012, outward, 0.072)

func _shelf(root: Vector3, out: Vector3, radius: float) -> void:
	var side := Vector3.RIGHT * out.z
	for row in BRACKET.size():
		var ring: Vector3 = BRACKET[row]
		for segment in 11:
			var angle := (segment - 5) * 0.273
			var radial := out * cos(angle) + side * sin(angle)
			var scallop := sin(7.0 * angle + root.x) * 0.075 + cos(11.0 * angle + root.y) * 0.053
			var rise := ring.y + (scallop + 0.069 * angle) * ring.x
			var cap := radial * ring.x * (1.0 + scallop) + Vector3.UP * rise
			var normal := radial * (1.0 - absf(ring.z)) + Vector3.UP * ring.z
			var tint := Color(BANDS[row].darkened(scallop), Oak.FINISH[Oak.STONE])
			art.vertex(root + cap * radius, normal, tint, Vector2(angle * radius, ring.x * radius))
		if row:
			art.strip(10)

func _moss(root: Vector3, out: Vector3, radius: float) -> void:
	for tuft in 6:
		var angle := tuft * 2.4 + root.x
		var direction := out * cos(angle) + Vector3.RIGHT * sin(angle)
		var base := root + direction * radius * 0.53
		var tint := Color("637636").lerp(Color("acba51"), 0.52 + 0.39 * cos(angle))
		art.oval(base, Vector3(0.49, 0.32, 0.47) * radius, tint.darkened(0.29), Basis.IDENTITY, 6)
		for signum: int in [-1, 1]:
			var blade := direction * 0.34 + Vector3.UP * (0.43 + 0.21 * sin(angle)) + Vector3.RIGHT * 0.23 * signum
			art.leaf(base, base + blade * radius, 0.12 * radius, tint, out)

func _growth(lip: Vector3, out: Vector3, index: int) -> void:
	var previous := art.frame
	art.frame *= Transform3D(Basis(Vector3.UP, PI if out.z < 0 else 0.0), lip)
	art.beard(Vector3(0, 0.036, -0.016), 0.118, 0.32 + 0.14 * cos(index))
	_shelf(Vector3(0.024, -0.025, -0.01), Vector3.BACK, 0.089)
	art.frame = previous
