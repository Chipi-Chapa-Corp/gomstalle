extends "sculpt.gd"

const WOOL := Color("dac5a0cc")
const GOLD := Color("bb884855")
const FLAX := Color("e6b870")


func _init(index: int, felt: Color) -> void:
	match index:
		0:
			_pointed(felt)
		1:
			_beanie(felt)
		2:
			_scout(felt)
		3:
			_trapper(felt)
		4:
			_witch(felt)


func _curled(profile: Array[Vector4], felt: Color, bend: int) -> void:
	lathe(Vector3.ZERO, profile, felt, 32)
	for row in range(bend, profile.size()):
		var delta := profile[mini(row + 1, profile.size() - 1)] - profile[row - 1]
		var tilt := -atan2(delta.w, delta.y)
		var pivot := Vector3(profile[row].w, profile[row].y, 0)
		for side in 32:
			var index := row * 32 + side
			vertices[index] = pivot + (vertices[index] - pivot).rotated(Vector3.BACK, tilt)
	_smooth(0, profile.size(), 32)


func _roll(edge: int, slope: float) -> void:
	for index in edge * 32:
		var angle := TAU * (index % 32) / 32
		var bias := slope * (0.65 * sin(2 * angle + 0.41) + 0.37 * cos(3 * angle) + 0.16 * sin(5 * angle))
		vertices[index].y += bias * smoothstep(7.0, 20.0, Vector2(vertices[index].x, vertices[index].z).length())
	_smooth(0, vertices.size() / 32, 32)


func _welt(first: int, sides: int, piping: Color, thread: Color) -> void:
	var edge := vertices.slice(first, first + sides)
	edge.append(edge[0])
	cord(edge, 0.35, piping)
	for step in sides:
		var start := edge[step]
		var end := start.lerp(edge[step + 1], 0.61)
		var outward := normals[first + step]
		cord([start, (start + end) * 0.5 + outward * 0.57, end], 0.18, thread, 5)


func _seam(column: int, first: int, last: int, sides: int, shade: Color, thread: Color) -> void:
	var ridge := PackedVector3Array()
	for row in range(first, last + 1):
		var index := row * sides + column
		ridge.append(vertices[index])
		if row == last:
			break
		var delta := vertices[index + sides] - vertices[index]
		var across := (vertices[index + 1] - vertices[index - 1]).normalized()
		var runs := maxi(1, roundi(delta.length() / 1.87))
		for step in runs:
			var start := vertices[index] + delta * ((step + 0.16) / runs)
			var end := start + 0.49 * delta / runs
			var crown := (start + end) * 0.5 + normals[index] * 0.57
			cord([start - across * 0.81, crown, end + across * 0.81], 0.21, thread, 6)
	cord(ridge, 0.31, shade)


func _pointed(felt: Color) -> void:
	_curled(
		[
			Vector4(0.1, -1.6, 0.1, 0),
			Vector4(15.7, -1.65, 15, 0),
			Vector4(16.83, -1.2, 16.3, 0),
			Vector4(17.41, -0.1, 16.81, 0),
			Vector4(17.35, 2.7, 16.69, 0),
			Vector4(16.96, 4.41, 16.29, 0),
			Vector4(16.23, 4.84, 15.9, 0),
			Vector4(15.12, 4.29, 14.47, 0),
			Vector4(14.86, 5.13, 14.21, 0),
			Vector4(14.99, 5.81, 14.38, 0),
			Vector4(13.9, 9, 13, 0),
			Vector4(11.5, 15, 10.7, -1.42),
			Vector4(8.7, 20.8, 8.1, -3.92),
			Vector4(6.3, 25, 6, -7.39),
			Vector4(4.81, 27.3, 4.56, -11.31),
			Vector4(3.65, 27.19, 3.67, -15.23),
			Vector4(2.2, 25.55, 2, -18.49),
			Vector4(1.1, 22.67, 1.1, -19.94),
			Vector4(0.04, 21.3, 0.1, -20.24)
		],
		felt,
		11
	)
	for index in vertices.size():
		vertices[index] = vertices[index].rotated(Vector3.UP, 0.56)
		normals[index] = normals[index].rotated(Vector3.UP, 0.56)
	_roll(9, 1.35)
	_welt(5 * 32, 32, Color("682523"), Color("d68244"))
	_seam(17, 8, 16, 32, Color("672120"), FLAX)
	for step in 32:
		colors[7 * 32 + step] = felt.darkened(0.56)
		colors[6 * 32 + step] = felt.lightened(0.12)
		var next := (step + 1) % 32
		var start := vertices[3 * 32 + step]
		var end := vertices[4 * 32 + next]
		var peak := start.lerp(end, 0.44) + normals[3 * 32 + step] * 0.36
		cord([start.lerp(end, 0.08), peak, start.lerp(end, 0.76)], 0.23, Color("e3894e"), 6)
	for row in [9, 10]:
		for slant in [2, 4]:
			var start := vertices[row * 32 + slant]
			var end := vertices[(row + 1) * 32 + 6 - slant]
			var center := vertices[row * 32 + 3].lerp(vertices[(row + 1) * 32 + 3], 0.46)
			var lift := normals[row * 32 + 3]
			cord([start.lerp(center, 0.46), center + lift * (0.25 if slant == 2 else 0.09), end.lerp(center, 0.46)], 0.23, Color("cda36c"), 6)
	const SIDES := 64
	var brim := vertices.size()
	lathe(
		Vector3.ZERO,
		[
			Vector4(15.9, 0.6, 15.9, 0), Vector4(21, -0.3, 21, 0), Vector4(26.4, -2.5, 26.4, 0), Vector4(27.3, -3.2, 27.3, 0),
			Vector4(26.5, -3.7, 26.5, 0), Vector4(21, -1.4, 21, 0), Vector4(15.9, -0.4, 15.9, 0)
		],
		felt.darkened(0.12),
		SIDES
	)
	var front := Vector2(0.825, 0.565)
	for index in range(brim, vertices.size()):
		var point := vertices[index]
		var flat := Vector2(point.x, point.z)
		var angle := atan2(point.x, point.z)
		var reach := smoothstep(17.0, 27.0, flat.length())
		point.y += reach * (1.7 * sin(2.0 * angle + 0.4) + 0.8 * cos(3.0 * angle) + 2.4 * flat.normalized().dot(front))
		vertices[index] = point
	_smooth(brim, 7, SIDES)
	_welt(brim + 3 * SIDES, SIDES, Color("682523"), Color("d68244"))


func _beanie(felt: Color) -> void:
	fiber = 0.87
	lathe(
		Vector3.ZERO,
		[
			Vector4(0.1, -1, 0.1, 0),
			Vector4(15, -1, 14, 0),
			Vector4(16.6, 1, 15.6, 0),
			Vector4(16.25, 7, 15.25, 0),
			Vector4(15, 12, 14, 0),
			Vector4(12.7, 16, 11.8, 0),
			Vector4(9.3, 19.5, 8.7, 0.74),
			Vector4(5, 21.6, 4.3, 1.53),
			Vector4(0.1, 22.4, 0.1, 2.71)
		],
		felt,
		48
	)
	var first := vertices.size()
	fiber = 0.91
	const RIBS := 28
	const SIDES := RIBS * 5
	lathe(
		Vector3.ZERO,
		[
			Vector4(14, -1.6, 13, 0),
			Vector4(16.81, -1.98, 15.81, 0),
			Vector4(17.73, -1.41, 16.73, 0),
			Vector4(18.12, -0.5, 17.12, 0),
			Vector4(18.19, 1.34, 17.19, 0),
			Vector4(17.97, 3.65, 16.97, 0),
			Vector4(17.43, 4.91, 16.43, 0),
			Vector4(16.51, 5.12, 15.51, 0),
			Vector4(15.6, 4.97, 14.6, 0)
		],
		felt.lightened(0.09),
		SIDES
	)
	for index in range(first, vertices.size()):
		var angle := TAU * ((index - first) % SIDES) / SIDES
		var rib := 0.5 + 0.5 * cos(RIBS * angle + vertices[index].y * 0.11)
		vertices[index] += normals[index] * (0.18 - 0.47 * rib)
		vertices[index].y += 0.49 * sin(2 * angle) + 0.33 * cos(3 * angle)
		colors[index] = colors[index].darkened(0.24 * rib)
	_smooth(first, (vertices.size() - first) / SIDES, SIDES)
	_welt(first + SIDES * 6, SIDES, Color("293e59"), Color("c19669"))
	pile(Vector3(3.21, 24.13, -1.45), Vector3(6.11, 5.47, 6.03), WOOL, Vector3.ZERO, 0.94, 1.13)


func _scout(felt: Color) -> void:
	lathe(
		Vector3.ZERO,
		[
			Vector4(0.1, -1.5, 0.1, 0),
			Vector4(15.2, -1.4, 14.7, 0),
			Vector4(18.4, 0, 17.4, 0),
			Vector4(19.2, 3, 18.3, -1),
			Vector4(19.7, 7, 18.5, -1.7),
			Vector4(18.4, 11.8, 17, -2.5),
			Vector4(15.3, 15.5, 14, -3.3),
			Vector4(10, 18.9, 10, -4),
			Vector4(0.1, 20.5, 0.1, -4.8)
		],
		felt,
		60
	)
	for index in range(120, 480):
		var stitch := (index % 10) - 5
		var tuck := 0.61 * exp(-2.51 * stitch * stitch)
		vertices[index] -= normals[index] * tuck
		colors[index] = felt.darkened(tuck * 0.54)
	_smooth(0, 9, 60)
	for panel in [15, 25, 35, 45]:
		_seam(panel, 3, 7, 60, felt.darkened(0.49), Color("86a972"))
	oval(Vector3(-4.8, 20.3, 0), Vector3(1.71, 0.91, 1.71), felt.darkened(0.24))
	var leather := Color("73462c7a")
	var band := vertices.size()
	lathe(
		Vector3.ZERO,
		[Vector4(15.2, -1.65, 14.7, 0), Vector4(18.36, -1.65, 17.42, 0), Vector4(19.23, 1.58, 18.52, -0.5), Vector4(18.23, 2.11, 17.39, -0.5)],
		leather,
		48
	)
	_welt(band + 96, 48, leather.darkened(0.32), FLAX)
	oval(Vector3(0, -0.26, 12), Vector3(14.92, 1.09, 10.1), felt.darkened(0.14), Vector3(0.09, 0, 0), 32)
	var pin := Vector3(11.68, 4.81, 13.71)
	var tilt := Vector3(0, 0.52, 0)
	oval(pin, Vector3(2.98, 3.06, 1.51), GOLD, tilt, 20)
	oval(pin + Vector3(0.55, 0, 1), Vector3(2.16, 2.24, 0.95), leather.darkened(0.29), tilt, 20)
	var first := vertices.size()
	var quill := PackedVector3Array()
	for row in 33:
		var t := row / 32.0
		var stem := pin + Vector3(12.45 * t + 0.81 * sin(t * PI), 20.03 * t + 1.32 * sin(t * PI), 0.91 - 10.84 * t * t)
		var width := 3.52 * pow(maxf(0.001, sin(t * PI)), 0.82)
		quill.append(stem + Vector3(0, 0, width * 0.18))
		for side in 10:
			var angle := TAU * side / 10
			var blade := cos(angle)
			var notch := (blade > 0 and row in [10, 20, 25]) or (blade < 0 and row in [6, 15, 23])
			var extension := width * blade * (0.32 if notch else 1.0)
			var offset := Vector3(0.92 * extension, -0.46 * extension + absf(extension) * 0.77, -0.51 * extension - width * sin(angle) * 0.19)
			vertices.append(stem + offset)
			var tint := Color("da5e28").lerp(Color("822328"), 0.46 * (1.0 - t) + 0.34 * maxf(0.0, blade))
			tint = tint.lerp(Color("ebbc78"), smoothstep(0.78, 0.97, t))
			colors.append(tint.darkened(0.22 * sin(t * 43.26)))
		if row > 0:
			_join(first + (row - 1) * 10, 10)
	_smooth(first, 33, 10)
	cord(quill.slice(0, 28), 0.18, Color("d39457"))


func _trapper(felt: Color) -> void:
	var hide := felt.darkened(0.09)
	hide.a = 0.48
	var lining := Color("bc956bcc")
	var crown: Array[Vector4] = [
		Vector4(0.1, -3, 0.1, 0),
		Vector4(15.77, -3.1, 15, 0),
		Vector4(17.31, -1.1, 16.64, 0),
		Vector4(17.65, 3.57, 16.8, 0),
		Vector4(17.98, 10.77, 16.86, 0),
		Vector4(17.19, 14.42, 16.46, 0),
		Vector4(14.55, 17.42, 14.14, 0),
		Vector4(10.21, 19.21, 10, 0),
		Vector4(5.41, 19.84, 5.1, 0),
		Vector4(0.1, 20.13, 0.1, 0)
	]
	lathe(Vector3(0, 0, -0.73), crown, hide, 48, Vector3.ZERO, 0.78)
	for panel in 4:
		_seam(panel * 12 + 6, 2, 8, 48, hide.darkened(0.41), Color("d49c59"))
	_welt(2 * 48, 48, hide.darkened(0.41), FLAX)
	var brim := vertices.size()
	oval(Vector3(0, 5.21, 15.2), Vector3(15.68, 6.35, 3.43), lining, Vector3(-0.15, 0, 0), 56, 0.63)
	for index in range(brim, vertices.size()):
		var wrap := vertices[index].x / 15.68
		vertices[index].z -= 5.98 * wrap * wrap
		vertices[index].y -= 1.16 * wrap * wrap
	fleece(brim, 56, 0.72)
	for edge in [-1, 1]:
		var tip := Vector3(edge * 17, -3.73, 0)
		var tilt := Vector3(0.18, 0, edge * 0.22)
		pile(tip, Vector3(3.17, 11.12, 9.17), lining, tilt, 0.66, 0.61)
		var shell := tip + Vector3(edge * 1.77, 2.18, 0)
		oval(shell, Vector3(2.53, 12.28, 8.16), hide, tilt, 24, 0.59)
		var tab := shell + Basis.from_euler(tilt) * Vector3(edge * 2.32, 0, 0)
		oval(tab, Vector3(0.56, 4.26, 1.87), hide.darkened(0.32), tilt, 16, 0.59)
		oval(tab + Vector3(edge * 0.54, -1.76, 0), Vector3(0.45, 0.92, 0.92), GOLD)


func _witch(felt: Color) -> void:
	_curled(
		[
			Vector4(0.1, -1.8, 0.1, 0),
			Vector4(20, -1.6, 20, 0),
			Vector4(24, -1.9, 23, 0),
			Vector4(25, -1.1, 24, 0),
			Vector4(24.6, 0, 23.5, 0),
			Vector4(20, 1.6, 19, 0),
			Vector4(16, 3, 15.5, 0),
			Vector4(14.5, 8, 14, 0),
			Vector4(11.6, 13, 11.2, 0.6),
			Vector4(10.3, 16, 10, 1.2),
			Vector4(7.5, 21, 7.8, 3.6),
			Vector4(5.2, 25, 5, 7.7),
			Vector4(3.5, 26.4, 4, 11),
			Vector4(2.3, 26.1, 2.8, 14),
			Vector4(1.4, 24.8, 1.4, 16),
			Vector4(0.1, 22.3, 0.1, 17.5)
		],
		felt,
		9
	)
	_roll(6, 2.82)
	_seam(19, 8, 13, 32, felt.darkened(0.5), Color("b895bd"))
	_welt(4 * 32, 32, felt.darkened(0.45), Color("d49860"))
	var trim := vertices.slice(3 * 32, 4 * 32)
	trim.append(trim[0])
	cord(trim, 0.43, felt.lightened(0.21))
	lathe(
		Vector3.ZERO,
		[Vector4(15.3, 2.85, 15.1, 0), Vector4(16.7, 3.1, 16.15, 0), Vector4(14.31, 10.54, 13.93, 0), Vector4(12.81, 10.62, 12.51, 0)],
		Color("4930417a"),
		32
	)
	rim(Vector3(0, 3.27, 0), 16.7, 16.05, 0.28, GOLD)
	rim(Vector3(0, 10.34, 0), 14.27, 13.87, 0.21, GOLD)
	var clasp := Vector3(0, 6.85, -15.21)
	var tilt := Vector3(0.29, 0, PI * 0.25)
	oval(clasp, Vector3(2.64, 2.64, 0.62), GOLD, tilt, 16, 0.35)
	oval(clasp + Vector3(0, 0.16, -0.57), Vector3(1.82, 1.82, 0.64), Color("3aa7a655"), tilt, 16, 0.51)
	for side: int in [-1, 1]:
		for stud in 3:
			var angle := side * (0.32 + stud * 0.18)
			var gem := Vector3(15.6 * sin(angle), 6.85, -15.07 * cos(angle))
			oval(gem, Vector3.ONE * (0.34 if stud == 1 else 0.51), GOLD, Vector3.ZERO, 8)
	var first := vertices.size()
	for arc in 25:
		var progress := arc / 24.0
		var angle := 0.79 + (TAU - 1.58) * progress
		var radius := 0.05 + sin(PI * progress)
		var radial := Vector3(cos(angle), sin(angle), -0.31 * sin(angle))
		var center := Vector3(1.15, 6.85, 15.17) + radial * 3.47
		center.z -= center.x * center.x * 0.032
		for side in 8:
			var section := TAU * side / 8
			vertices.append(center + radius * (radial * 1.44 * cos(section) + Vector3(0, -0.21, -0.68) * sin(section)))
			colors.append(GOLD)
		if arc > 0:
			_join(first + (arc - 1) * 8, 8)
	_smooth(first, 25, 8)
