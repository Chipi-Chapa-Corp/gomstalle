extends "res://scripts/art/tracery_mesh.gd"

const WINE := Color("9b3240")
const INDIGO := Color("414379")
const JADE := Color("23675b")
const GLACIER := Color("94d6ff")
const OPAL := Color("74ffc8")
const AMETHYST := Color("c0aaff")
const QUARTZ := Color("9fcdd8")
const ELIXIRS := [Color("4bd279"), Color("946035"), Color("775088"), Color("41c6d6"), Color("b9a67d"), Color("9bda38"), Color("404d5c")]

var rng := RandomNumberGenerator.new()

func _scroll(position: Vector3, yaw: float, scale: float = 1.0) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), position + Vector3.UP * 0.079 * scale)
	rod(Vector3.LEFT * 0.347, Vector3.RIGHT * 0.347, 0.079, PARCHMENT, 9)
	rod(Vector3.LEFT * 0.071, Vector3.RIGHT * 0.071, 0.086, WINE, 9)
	shaft(Vector3.UP * 0.085, 0.048, 0.024, BRASS)
	for side in [-1, 1]:
		rod(Vector3.RIGHT * 0.346 * side, Vector3.RIGHT * 0.362 * side, 0.063, OAK)
		rod(Vector3.RIGHT * 0.363 * side, Vector3.RIGHT * 0.373 * side, 0.034, WALNUT)
	frame = saved

func _letter(position: Vector3, yaw: float, scale: float, sealed: bool) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), position)
	var parchment := PARCHMENT.darkened(rng.randf_range(0.063, 0.239))
	face([Vector3(-0.283, 0, -0.351), Vector3(-0.27, 0, 0.349), Vector3(0.265, 0, 0.364), Vector3(0.284, 0, -0.373)], parchment)
	face([Vector3(-0.283, 0, -0.351), Vector3(0.284, 0, -0.373), Vector3(0.277, 0.034, -0.414), Vector3(-0.267, 0.054, -0.406)], parchment.lightened(0.071))
	for line in 8:
		var left := -0.209 if line > 1 else -0.104
		var right := rng.randf_range(0.057, 0.214)
		var depth := -0.268 + line * 0.059
		face([Vector3(left, 0.003, depth), Vector3(left, 0.003, depth + 0.014), Vector3(right, 0.003, depth + 0.018), Vector3(right, 0.003, depth)], OAK)
	star(Vector3(-0.174, 0.005, -0.231), 0.069, 0.036, WINE, 5)
	if sealed:
		shaft(Vector3(0.162, 0.016, 0.234), 0.069, 0.029, WINE)
		star(Vector3(0.162, 0.032, 0.234), 0.043, 0.022, GOLD, 4)
	frame = saved

func _plume(ink: Vector3) -> void:
	var foot := ink + Vector3.UP * 0.14
	shaft(ink + Vector3.UP * 0.09, 0.136, 0.18, INDIGO, 8, 0.112)
	shaft(ink + Vector3.UP * 0.189, 0.106, 0.055, BRASS)
	shaft(ink + Vector3.UP * 0.218, 0.071, 0.012, LEAD)
	rod(foot, foot + Vector3(0.285, 0.619, -0.081), 0.014, PARCHMENT)
	for index in 9:
		var stem := foot + Vector3(0.022, 0.047, -0.006) * (index + 4)
		var width := 0.094 * sin((index + 1) * PI / 10.0)
		for side in [-1, 1]:
			var edge := stem + Vector3(side * width, 0.085 - side * 0.027, -0.015)
			face([stem, Vector3(stem.x + 0.023, stem.y + 0.046, stem.z - 0.006), edge + Vector3.UP * 0.031, edge], PARCHMENT)
			face([stem, edge, edge + Vector3.UP * 0.031, Vector3(stem.x + 0.023, stem.y + 0.046, stem.z - 0.006)], CHALK)

func _lantern(anchor: Vector3, west: bool, hue: Color) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Vector3.UP, PI / 2 if west else 0.0), anchor)
	box(Vector3(0, 0, -0.084), Vector3(0.21, 0.51, 0.289), IRON, 0.026)
	rod(Vector3(0, 0.186, 0), Vector3(0, 0.186, 0.664), 0.037, IRON)
	rod(Vector3(0, -0.212, 0), Vector3(0, 0.186, 0.409), 0.042, IRON)
	rod(Vector3(0, 0.197, 0.612), Vector3(0, -0.16, 0.612), 0.022, BRASS)
	var center := Vector3(0, -0.607, 0.612)
	shaft(center, 0.172, 0.54, hue, 6, 0.215, 2.273)
	shaft(center + Vector3.UP * 0.361, 0.287, 0.224, IRON, 6, 0.046)
	shaft(center + Vector3.UP * 0.243, 0.271, 0.044, BRASS, 6)
	shaft(center - Vector3.UP * 0.312, 0.095, 0.12, IRON, 6, 0.229)
	shaft(center - Vector3.UP * 0.249, 0.223, 0.052, BRASS, 6)
	shaft(center - Vector3.UP * 0.417, 0.016, 0.143, GOLD, 6, 0.086)
	for upright in 6:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, (upright + 0.5) * TAU / 6)
		rod(center - Vector3.UP * 0.26 + axis * 0.171, center + Vector3.UP * 0.26 + axis * 0.217, 0.022, LEAD, 4)
	frame = saved

func _web(corner: Vector3, yaw: float, length: float) -> void:
	var saved := frame
	var silk := Color("928e8c")
	frame *= Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * length), corner)
	var previous := Vector3.RIGHT
	for spoke in 7:
		var end := Vector3.RIGHT.rotated(Vector3.FORWARD, spoke * PI / 12.0)
		end *= 1.0 - 0.48 * sin(spoke * PI / 6.0)
		rod(Vector3.ZERO, end, 0.006, silk, 3)
		if spoke:
			for strand in range(1, 5):
				var radius := 0.229 * strand
				var slack := (end + previous) * radius * 0.463
				rod(end * radius, slack, 0.005, silk, 3)
				rod(slack, previous * radius, 0.005, silk, 3)
		previous = end
	frame = saved

func _rosette(center: Vector3, radius: float, count: int, petal: Color, rim: Color) -> void:
	var saved := frame
	var plane := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * radius), center)
	frame *= plane
	ring(Vector3.ZERO, 1.0, 0.048, rim, 48)
	ring(Vector3.ZERO, 0.908, 0.021, rim, 48)
	ring(Vector3.ZERO, 0.356, 0.031, rim, 36)
	for spoke in count:
		frame = saved * plane * Transform3D(Basis(Vector3.UP, (spoke + 0.5) * TAU / count), Vector3.ZERO)
		var width := 0.371 * sin(PI / count)
		face([Vector3(0.35, 0.004, 0), Vector3(0.611, 0.004, width), Vector3(0.875, 0.004, 0), Vector3(0.611, 0.004, -width)], rim)
		face([Vector3(0.396, 0.007, 0), Vector3(0.611, 0.007, width * 0.71), Vector3(0.81, 0.007, 0), Vector3(0.611, 0.007, -width * 0.71)], petal)
		star(Vector3(0.607, 0.009, 0), 0.061, 0.022, PARCHMENT, 4)
		var leaf := Vector3(0.779, 0.003, 0).rotated(Vector3.UP, PI / count)
		star(leaf, 0.096, 0.04, rim, 4)
		star(leaf + Vector3.UP * 0.005, 0.058, 0.021, petal, 4)
	frame = saved * plane
	star(Vector3.UP * 0.006, 0.291, 0.157, rim, count)
	star(Vector3.UP * 0.009, 0.231, 0.112, petal, count)
	frame = saved

func _effigy(center: Vector3, width: float, length: float, accent: Color) -> void:
	var saved := frame
	frame *= Transform3D(Basis.IDENTITY, center)
	for elevation in [0.367, 1.047]:
		box(Vector3(0, elevation, 0), Vector3(width + 0.043, 0.043, length + 0.043), BRASS)
	for side in [-1, 1]:
		var edge: float = width * 0.5 * side
		box(Vector3(edge, 1.328, 0), Vector3(0.041, 0.012, length - 0.08), BRASS)
		for end in [-1, 1]:
			var corner := Vector3(edge, 0.719, end * (length / 2 - 0.052))
			shaft(corner, 0.074, 0.773, STONE, 6)
			for stop in [-0.263, 0.263]:
				shaft(corner + Vector3.UP * stop, 0.085, 0.078, BRASS, 6)
			star(Vector3(edge * 0.9, 1.33, end * (length / 2 - 0.153)), 0.143, 0.062, BRASS, 6)
		var faceplate := Vector3(edge * 0.686, 0.725, length * 0.5 + 0.014)
		rod(faceplate, faceplate + Vector3.BACK * 0.047, 0.16, BRASS, 12)
		rod(faceplate, faceplate + Vector3.BACK * 0.071, 0.105, accent, 12)
		box(Vector3(0, 1.327, side * (length / 2 - 0.071)), Vector3(width, 0.011, 0.032), BRASS)
	for blossom in 5:
		var petal := Vector3(-width * 0.291 + blossom * 0.119, 1.355, length * 0.4 + rng.randf_range(-0.109, 0.092))
		rod(Vector3(-width * 0.35, 1.341, length * 0.34), petal, 0.013, JADE, 4)
		shaft(petal, 0.046, 0.063, WINE, 6, 0.086)
		star(petal + Vector3.UP * 0.035, 0.097, 0.041, Color("c9595e"), 5)
	frame = saved

func _flask(at: Vector3, style: int, scale: float = 1.0) -> void:
	var saved := frame
	frame *= Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale), at)
	var elixir: Color = ELIXIRS[style]
	var potent := style in [0, 3, 5]
	var height := rng.randf_range(0.135, 0.239) if potent else rng.randf_range(0.226, 0.353)
	var belly := 0.173 if potent else 0.134
	var top := 0.062 if potent else 0.106
	var neck := height + (rng.randf_range(0.058, 0.165) if potent else 0.036)
	var glass := elixir.lerp(QUARTZ, 0.38).darkened(0.46) if potent else elixir.darkened(0.22)
	shaft(Vector3.UP * 0.023, belly * 0.70, 0.046, elixir.darkened(0.34), 8, belly)
	shaft(Vector3.UP * (height * 0.5 + 0.023), belly, height - 0.046, elixir, 8, belly * 0.964, 0.73 if potent else 0.03)
	shaft(Vector3.UP * (height + 0.049), belly * 0.964, 0.098, glass, 8, top)
	shaft(Vector3.UP * (height + 0.097 + (neck - height) * 0.5), top, neck - height, glass, 8, top * 0.78)
	shaft(Vector3.UP * (neck + 0.085), top * 1.16, 0.043, glass if potent else BRASS)
	shaft(Vector3.UP * (neck + 0.128), top * 0.65, 0.06, OAK, 8, top * 0.81)
	if not potent:
		box(Vector3(0, height * 0.60, belly * 0.93), Vector3(0.12, 0.095, 0.013), PARCHMENT)
		box(Vector3(0, height * 0.60, belly * 0.99), Vector3(0.068, 0.021, 0.013), WINE)
	else:
		rod(Vector3(-0.066, height * 0.79, belly * 0.919), Vector3(-0.034, height + 0.071, (top + 0.024) * 0.93), 0.014, QUARTZ, 4, 0.65)
	frame = saved

func _distillates(at: Vector3, count: int, west: bool = false) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Vector3.UP, PI / 2 if west else 0.0), at)
	var length := count * 0.41 + 0.16
	box(Vector3.ZERO, Vector3(length, 0.12, 0.71), OAK, 0.025)
	box(Vector3(0, -0.003, 0.356), Vector3(length - 0.04, 0.043, 0.019), BRASS)
	for side in [-1, 1]:
		var foot := Vector3((length / 2 - 0.18) * side, 0, 0)
		rod(foot + Vector3(0, -0.44, -0.373), foot + Vector3(0, -0.04, 0.16), 0.051, IRON)
		box(foot + Vector3(0, -0.29, -0.356), Vector3(0.16, 0.44, 0.071), WALNUT)
	for vial in count:
		var place := Vector3((vial + 0.5 - count / 2.0) * 0.41, 0.06, rng.randf_range(-0.116, 0.124))
		if vial == count - 2:
			_scroll(place, 1.38, 0.648)
		else:
			_flask(place, rng.randi_range(0, ELIXIRS.size() - 1), rng.randf_range(0.66, 1.14))
	frame = saved

func _herbs(hook: Vector3, bloom: Color) -> void:
	rod(hook, hook + Vector3.DOWN * 0.17, 0.019, BRASS)
	for twig in 5:
		var angle := TAU * twig / 5.0
		var direction := Vector3.RIGHT.rotated(Vector3.UP, angle)
		var end := hook + direction * rng.randf_range(0.13, 0.22) + Vector3.DOWN * rng.randf_range(0.51, 0.85)
		rod(hook + Vector3.DOWN * 0.064, end, 0.013, JADE, 4)
		for step in 4:
			var start := hook.lerp(end, 0.32 + step * 0.166)
			var tip := start + direction.rotated(Vector3.UP, 0.92 if step % 2 else -0.92) * 0.163 + Vector3.DOWN * 0.156
			var middle := start.lerp(tip, 0.64)
			var width := start.direction_to(tip).cross(Vector3.UP).normalized() * 0.054
			face([start, middle - width, tip, middle + width], Color("71994c") if twig % 2 else Color("467c48"))
		shaft(end, 0.016, 0.214, bloom, 5, 0.064)
	shaft(hook + Vector3.DOWN * 0.135, 0.071, 0.061, PARCHMENT)

func _gauge(center: Vector3, radius: float, angle: float, yaw: float = 0.0) -> void:
	var saved := frame
	frame *= Transform3D((Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2)).scaled(Vector3.ONE * radius), center)
	shaft(Vector3.ZERO, 1.0, 0.54, COPPER, 16)
	shaft(Vector3.UP * 0.247, 0.907, 0.173, GOLD, 16)
	shaft(Vector3.UP * 0.343, 0.816, 0.03, PARCHMENT, 16, -1.0, 0.19)
	for tick in 11:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, PI * (tick - 1.0) / 8.0)
		rod(axis * (0.50 if tick % 2 else 0.59) + Vector3.UP * 0.371, axis * 0.762 + Vector3.UP * 0.371, 0.036, WINE if tick < 3 else IRON, 4)
	var needle := Vector3.RIGHT.rotated(Vector3.UP, angle)
	rod(Vector3.UP * 0.417 - needle * 0.17, Vector3.UP * 0.417 + needle * 0.664, 0.065, WINE, 4)
	shaft(Vector3.UP * 0.453, 0.141, 0.111, IRON)
	frame = saved

func _pipe(points: PackedVector3Array, radius: float) -> void:
	var previous := PackedVector3Array()
	var normal := Vector3.BACK
	for index in points.size():
		var before := points[maxi(index - 1, 0)]
		var after := points[mini(index + 1, points.size() - 1)]
		var direction := (before.direction_to(points[index]) + points[index].direction_to(after)).normalized()
		normal = normal.slide(direction).normalized()
		var section := PackedVector3Array()
		for step in 10:
			section.append(points[index] + radius * normal.rotated(direction, step * TAU / 10.0))
		if index:
			for step in 10:
				face([previous[step - 1], previous[step], section[step], section[step - 1]], COPPER)
		previous = section
		if before.distance_to(points[index]) > 0.358:
			var axis := before.direction_to(points[index])
			var union_position := before.lerp(points[index], 0.31)
			rod(union_position - axis * 0.064, union_position + axis * 0.064, radius * 1.22, IRON, 10)
			rod(union_position - axis * 0.026, union_position + axis * 0.026, radius * 1.28, GOLD, 10)

func _column_still(tank: Vector3) -> void:
	frame = Transform3D(Basis.IDENTITY, tank)
	for course in 4:
		var height := 0.493 + course * 0.465
		for side in [-1, 1]:
			for ashlar in 2:
				var stone := Color("505264").darkened(rng.randf_range(0.0, 0.27))
				box(Vector3(side * (0.944 + ashlar * 0.61), height, 1.168), Vector3(0.604, 0.455, 0.146), stone, 0.032)
			box(Vector3(1.857, height, side * 0.577), Vector3(0.146, 0.455, 1.133), Color("55505c"), 0.032)
	for height in [0.229, 2.132]:
		box(Vector3(0, height, 0), Vector3(3.92, 0.163, 2.54), SHADE, 0.041)
		box(Vector3(0, height + 0.041, 0), Vector3(3.93, 0.043, 2.56), BRASS)
	for side in [-1, 1]:
		for offset in [0.736, 1.769]:
			shaft(Vector3(side * offset, 1.19, 1.224), 0.095, 1.784, IRON)
			for level in [0.38, 1.311, 1.994]:
				shaft(Vector3(side * offset, level, 1.224), 0.12, 0.084, BRASS)
	box(Vector3(0, 1.15, 1.246), Vector3(1.487, 1.726, 0.207), IRON, 0.064)
	for vent in 2:
		var height := 0.783 + vent * 0.811
		box(Vector3(0, height, 1.355), Vector3(1.236, 0.77 - vent * 0.162, 0.054), COPPER, 0.02)
		var corner := Vector3(0.532, 0.302 - vent * 0.073, 0)
		var fire := Vector3(0, height, 1.385)
		face([fire - corner, fire + Vector3(corner.x, -corner.y, 0), fire + corner, fire + Vector3(-corner.x, corner.y, 0)], Color("ff5317"), 2.6)
		for bar in range(-3, 4):
			rod(fire + Vector3(bar * 0.15, -corner.y, 0.024), fire + Vector3(bar * 0.15, corner.y, 0.024), 0.041, LEAD)
		for coal in 12:
			var ember := fire + Vector3(-0.481 + coal * 0.087, -corner.y * 0.73, 0.011)
			shaft(ember, 0.056, rng.randf_range(0.113, 0.243), Color("ffcc55"), 5, 0.014, 4.0)
	shaft(Vector3.UP * 2.271, 1.026, 0.139, IRON, 16, 0.932)
	shaft(Vector3.UP * 2.668, 0.888, 0.742, COPPER, 20, 0.86)
	shaft(Vector3.UP * 3.16, 0.86, 0.312, COPPER, 20, 0.723)
	shaft(Vector3.UP * 3.423, 0.723, 0.218, COPPER, 20, 0.442)
	shaft(Vector3.UP * 3.581, 0.442, 0.111, GOLD, 20, 0.205)
	for level in [2.361, 2.987]:
		shaft(Vector3.UP * level, 0.923, 0.108, IRON, 20)
		shaft(Vector3.UP * (level + 0.051), 0.931, 0.033, BRASS, 20)
		for index in 16:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, TAU * index / 16)
			rod(axis * 0.902 + Vector3.UP * level, axis * 0.953 + Vector3.UP * level, 0.043, GOLD, 5)
	for index in 10:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, TAU * index / 10)
		rod(axis * 0.865 + Vector3.UP * 3.03, axis * 0.723 + Vector3.UP * 3.31, 0.034, BRASS)
		rod(axis * 0.723 + Vector3.UP * 3.31, axis * 0.44 + Vector3.UP * 3.54, 0.034, BRASS)
	_gauge(Vector3(0.41, 2.683, 0.782), 0.361, 0.95, 0.48)
	_pipe([
		Vector3(0, 3.544, 0), Vector3(0, 3.865, 0), Vector3(0.217, 3.897, -0.07),
		Vector3(0.423, 3.851, -0.087), Vector3(0.703, 3.764, -0.096), Vector3(0.903, 3.541, -0.10),
		Vector3(1.012, 3.184, -0.10), Vector3(1.058, 2.784, -0.10), Vector3(1.119, 2.651, -0.10),
		Vector3(1.526, 2.710, -0.10), Vector3(1.824, 2.712, -0.10), Vector3(2.137, 2.609, -0.10),
		Vector3(2.335, 2.435, -0.10), Vector3(2.516, 2.34, -0.10), Vector3(2.534, 2.195, -0.10)
	], 0.136)
	shaft(Vector3.UP * 3.754, 0.172, 0.278, BRASS, 10)
	_pipe([
		Vector3(-0.603, 2.709, 0.013), Vector3(-1.121, 2.709, 0.013), Vector3(-1.271, 2.773, 0.013),
		Vector3(-1.335, 2.923, 0.013), Vector3(-1.335, 3.971, 0.013), Vector3(-1.4, 4.121, 0.013),
		Vector3(-1.55, 4.185, 0.013), Vector3(-1.984, 4.185, 0.013), Vector3(-2.141, 4.185, -0.063),
		Vector3(-2.194, 4.185, -0.213), Vector3(-2.194, 4.185, -1.794)
	], 0.117)
	for side in [-1, 1]:
		for height in [2.255, 2.48, 3.094]:
			shaft(Vector3(1.489 * side, height, 0.781), 0.163, 0.086, BRASS)
		shaft(Vector3(1.489 * side, 2.657, 0.781), 0.113, 0.814, OPAL if side > 0 else Color("ff8638"), 8, -1.0, 0.83)
		var line: float = 1.489 * side
		_pipe([
			Vector3(line, 2.984, 0.781), Vector3(line, 3.187, 0.781), Vector3(line, 3.293, 0.741),
			Vector3(line, 3.341, 0.635), Vector3(line, 3.341, -0.182), Vector3(line, 3.293, -0.288),
			Vector3(line, 3.187, -0.328), Vector3(line, 2.183, -0.328)
		], 0.083)
		_gauge(Vector3(1.251 * side, 1.301, 1.239), 0.246, 2.1 + side * 0.64)
	frame = Transform3D.IDENTITY

func _condenser(center: Vector3) -> void:
	frame = Transform3D(Basis.IDENTITY, center)
	shaft(Vector3.UP * 0.681, 0.311, 1.362, OPAL, 12, 0.286, 0.53)
	shaft(Vector3.UP * 1.505, 0.368, 0.233, COPPER, 12, 0.14)
	shaft(Vector3.UP * 1.647, 0.15, 0.092, BRASS, 12)
	for level in [0.086, 1.346]:
		shaft(Vector3.UP * level, 0.402, 0.134, IRON, 12)
		shaft(Vector3.UP * (level + 0.063), 0.412, 0.038, GOLD, 12)
	var last := Vector3(0.359, 0.173, 0)
	for step in range(1, 49):
		var angle := TAU * step / 12.0
		var current := Vector3(0.359 * cos(angle), 0.173 + 0.0229 * step, 0.359 * sin(angle))
		var extension := last.direction_to(current) * 0.012
		rod(last - extension, current + extension, 0.046, COPPER)
		last = current
	for angle in [0.0, PI]:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, angle)
		rod(axis * 0.393, axis * 0.393 + Vector3.UP * 1.35, 0.041, BRASS)
	for level in [0.12, 0.636]:
		box(Vector3(0, -level, 0), Vector3(1.948, 0.094, 0.893), BRASS, 0.016)
	for post in range(-2, 3):
		box(Vector3(post * 0.401, -0.344, 0.44), Vector3(0.063, 0.56, 0.046), IRON)
	_flask(Vector3(0.626, 0, 0.115), 0)
	frame = Transform3D.IDENTITY
