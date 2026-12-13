extends RefCounted

enum { PLAIN, BARK, CAP, GILLS, MOSS, SKY_LEAVES, RUNE, ROCK, IVORY, VEIL, WART, CROWN, SPORE, SHELF }

const BARK_COLOR := Color("5b392f")
const LICHEN := Color("899543")

var random := RandomNumberGenerator.new()
var phase: float
var surface := SurfaceTool.new()
var count := 0

func build(key: Vector2i, material: ShaderMaterial) -> ArrayMesh:
	random.seed = key.x * 159 + key.y
	phase = random.randf() * TAU
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	match key.x:
		0: _grove()
		1: _log()
		2: _tree()
		3: _stone()
	surface.generate_normals()
	return surface.commit()

func _point(position: Vector3, color: Color, style: int = PLAIN, uv := Vector2.ZERO, light := 0.0) -> void:
	surface.set_color(color)
	surface.set_uv(uv)
	surface.set_uv2(Vector2(style, light))
	surface.add_vertex(position)
	count += 1

func _triangle(first: int, second: int, third: int) -> void:
	surface.add_index(first)
	surface.add_index(second)
	surface.add_index(third)

func _band(width: int, closed := true, loop := false) -> void:
	var start := count - width if loop else count - 2 * width
	var next := 0 if loop else start + width
	for column in range(width if closed else width - 1):
		var right := (column + 1) % width
		_triangle(start + column, next + column, start + right)
		_triangle(start + right, next + column, next + right)

func _radial(angle: float) -> Vector3:
	return Vector3(sin(angle), 0, cos(angle))

func _blob(center: Vector3, size: Vector3, color: Color, style: int = PLAIN, axis := Basis.IDENTITY) -> void:
	var offset := random.randf() * TAU
	var segments := 8 if style == SKY_LEAVES else 6
	var start := count
	_point(center - axis.y * size.y, color.darkened(0.43), style)
	for row in 2:
		for column in segments:
			var direction := _radial(column * TAU / segments + offset + row * 0.26)
			var point := direction * random.randf_range(0.82, 1.06) + Vector3.UP * (row - 0.5)
			_point(center + axis * (size * point), color.darkened(0.28 - 0.22 * row), style)
	_band(segments)
	var tip := count
	_point(center + axis.y * size.y, color, style)
	for column in segments:
		var right := (column + 1) % segments
		_triangle(start, start + 1 + column, start + 1 + right)
		_triangle(tip, tip - segments + right, tip - segments + column)

func _grove() -> void:
	_mushroom(Vector3.ZERO, 1.0, phase, true)
	for side in 2:
		var cluster := phase + side * 2.91
		for mushroom in 5:
			var size: float = [0.204, 0.101, 0.133, 0.08, 0.052][mushroom]
			var angle: float = cluster + [0.0, -0.36, 0.43, 0.29, -0.28][mushroom]
			var radial := _radial(angle)
			var depth: float = [0.87, 1.15, 0.88, 1.25, 0.73][mushroom]
			_mushroom(radial * depth, size * random.randf_range(0.83, 1.26), angle, false)
			_moss(radial * (depth - 0.135), Vector3(0.27, 0.081, 0.21))
		_sprouts(_radial(cluster + 0.28) * 0.79, 0.32)
	for patch in 11:
		var bend := phase + TAU * patch / 11.0
		var stone := _radial(bend) * 0.48
		_moss(stone, Vector3(0.21, random.randf_range(0.086, 0.157), 0.19))
		_tuft(stone + _radial(bend) * 0.11, random.randf_range(0.093, 0.236))
	for spore in 36:
		var bearing := _radial(random.randf() * TAU)
		var center := bearing * random.randf_range(0.63, 1.7) + Vector3.UP * random.randf_range(0.15, 1.24)
		_blob(center, Vector3.ONE * random.randf_range(0.0021, 0.0075), Color("ffbf64"), SPORE)

func _mushroom(base: Vector3, size: float, angle: float, large: bool) -> void:
	var steps := 104 if large else 17
	var lean := _radial(angle) * (0.24 if large else random.randf_range(0.11, 0.54))
	var width := 1.0 if large else random.randf_range(0.49, 0.89)
	var stalk := Color("ce9b66") if large else Color("ffc47a")
	var cap := Color("a93027").lerp(Color("dc5f2e"), random.randf() * 0.62)
	var trunk := [
		Vector2(0.55, -0.14), Vector2(0.55, 0.039), Vector2(0.502, 0.19), Vector2(0.414, 0.36),
		Vector2(0.365, 0.57), Vector2(0.337, 0.78), Vector2(0.297, 0.97), Vector2(0.268, 1.12),
		Vector2(0.276, 1.32), Vector2(0.301, 1.49), Vector2(0.454, 1.57)
	]
	for row in trunk.size():
		var radius_height: Vector2 = trunk[row]
		var height := radius_height.y
		var shade := stalk.lerp(Color("57402c"), clampf(1.0 - height * 2.30, 0, 1))
		shade = shade.lerp(Color("573221"), smoothstep(0.78, 1.09, height) * 0.72)
		shade = shade.lerp(Color("ffb757"), smoothstep(1.12, 1.49, height))
		for column in steps + 1:
			var turn := column * TAU / steps
			var twist := turn + 0.14 * sin(height * 3.1 + turn * 2)
			var ridge := 0.017 * sin(twist * 6 + height * 1.5) + 0.008 * sin(twist * 15)
			var point := _stalk(lean, height) + _radial(turn) * (radius_height.x + ridge) * width
			var light := smoothstep(0.94, 1.57, height) * 0.64 if large else 0.49
			_point(base + point * size, shade.darkened(-4.2 * ridge), IVORY, Vector2(float(column) / steps, height), light)
		if row:
			_band(steps + 1, false)
	if large:
		_collar(lean)
	var center := base + _stalk(lean, 1.54) * size
	var height_scale := random.randf_range(0.72, 0.97) if large else random.randf_range(0.63, 1.2)
	var gill_steps := 180 if large else steps
	var gill_rows := 10 if large else 3
	for row in gill_rows:
		var length := float(row) / (gill_rows - 1)
		var radius := 0.235 + 1.347 * length
		for column in gill_steps + 1:
			var fraction := float(column) / gill_steps
			var turn := fraction * TAU
			var flute := cos(turn * 36) * 0.5 + 0.5
			var rib := smoothstep(0.1, 1.0, flute) * (0.81 + 0.19 * cos(turn * 18))
			var arc := sin(length * PI)
			var height := -0.051 + 0.075 * arc - rib * arc * 0.107
			turn += arc * (0.028 * sin(turn * 13 + angle) + 0.034 * sin(length * TAU))
			var point := _cap_point(turn, radius, height, angle)
			var shade := Color("ffb452").lerp(Color("d47737"), rib * 0.49)
			var glow := lerpf(2.07, 0.67, length) * (1.0 - 0.64 * rib)
			_point(center + point * size * Vector3(width, 1, width), shade, GILLS, Vector2(fraction, length), glow)
		if row:
			_band(gill_steps + 1, false)
	var rows := 20 if large else 8
	for row in rows:
		var pitch := (row - 3.0) * PI * 0.5 / (rows - 4.0)
		var shade := cap.lerp(Color("5b1d1c"), 0.69 * (1.0 - smoothstep(-0.15, 0.61, pitch)))
		for column in steps + 1:
			var turn := column * TAU / steps
			var point := _pileus(turn, pitch, angle, height_scale)
			if row < 3:
				var radius: float = [1.53, 1.606, 1.654][row]
				var height: float = [-0.043, -0.067, -0.038][row]
				point = _cap_point(turn, radius, height, angle)
				shade = [Color("c27840"), Color("aa5831"), Color("7a3726")][row]
			var uv := Vector2(float(column) / steps + angle / TAU, pitch)
			_point(center + point * size * Vector3(width, 1, width), shade, CROWN if large else CAP, uv)
		if row:
			_band(steps + 1, false)
	if large:
		for ring in 4:
			var spots := 15 - ring * 3
			for index in spots:
				var turn := angle + ring * 2.4 + (index + random.randf_range(-0.29, 0.29)) * TAU / spots
				var pitch := 0.305 + ring * 0.328 + random.randf_range(-0.11, 0.11)
				var radius := random.randf_range(0.043, 0.162)
				_wart(center, turn, pitch, radius, height_scale)
				if index % 3 == 1:
					_wart(center, turn + 0.145, pitch - 0.08, radius * 0.37, height_scale)

func _stalk(lean: Vector3, height: float) -> Vector3:
	return Vector3.UP * height + lean * (height * 0.65 + 0.34 * sin(height * 3.5)) + lean.cross(Vector3.UP) * 0.52 * sin(height * 2.6)

func _collar(lean: Vector3) -> void:
	for row in 7:
		var radius: float = [0.27, 0.391, 0.471, 0.475, 0.417, 0.345, 0.25][row]
		var height: float = [1.046, 1.019, 0.927, 0.948, 1.047, 1.119, 1.18][row]
		var hem := smoothstep(0.26, 0.47, radius)
		for column in 121:
			var turn := column * TAU / 120
			var frill := sin(16 * turn + 1.05 * sin(turn * 6)) + 0.44 * sin(32 * turn + phase)
			var level := height + hem * (0.022 * frill + 0.041 * sin(turn * 3 + phase) + 0.027 * cos(turn * 7))
			var point := _stalk(lean, level) + _radial(turn) * (radius + 0.035 * hem * frill)
			var shade := Color("dda775").lerp(Color("ffe3a1"), 0.67 * hem).darkened(0.11 * frill + 0.21 * (1.0 - hem))
			_point(point, shade, VEIL, Vector2(column / 120.0, row / 6.0), hem * 0.091)
		if row:
			_band(121, false)

func _cap_point(turn: float, radius: float, height: float, angle: float) -> Vector3:
	var lip := sin(turn * 3 + angle) * 0.049 + 0.069 * sin(turn + angle) + 0.015 * cos(turn * 8 + angle)
	var width := radius * (1.0 + 0.03 * sin(turn * 5 + angle) + 0.013 * sin(turn * 11))
	return _radial(turn) * width + Vector3.UP * (height + lip * radius) + _radial(angle) * height * 0.21

func _pileus(turn: float, pitch: float, angle: float, scale: float) -> Vector3:
	var base := 1.67 * cos(pitch)
	var height := 0.036 + scale * sin(pitch) * (0.93 + 0.07 * sin(pitch * 5.2 + angle))
	return _cap_point(turn, base, height, angle)

func _wart(center: Vector3, turn: float, pitch: float, size: float, scale: float) -> void:
	var normal := (_radial(turn) * cos(pitch) + Vector3.UP * sin(pitch) * 1.67).normalized()
	var tint := Color("e6c794").lerp(Color("cba175"), random.randf())
	var distort := random.randf_range(0.67, 1.23)
	for row in 4:
		var radius: float = [1.0, 0.85, 0.53, 0.0][row]
		var lift: float = [-0.011, 0.009, 0.022, 0.027][row]
		for column in 10:
			var offset := column * TAU / 10
			var extent := radius * size * (1.0 + 0.18 * sin(offset * 3 + turn) + 0.07 * cos(offset * 5))
			var angle := turn + cos(offset) * extent / (1.67 * cos(pitch))
			var level := pitch + sin(offset) * extent * distort / (1.0 + 0.52 * sin(pitch))
			var point := _pileus(angle, level, phase, scale) + normal * lift
			_point(center + point, tint.darkened(0.31 * pow(radius, 5)), WART)
		if row:
			_band(10)

func _tuft(center: Vector3, height: float) -> void:
	for blade in 13:
		var axis := _radial(phase + blade * 2.4)
		var root := center + axis * height * random.randf_range(0.0, 0.46)
		var tip := root + height * (axis * random.randf_range(0.16, 0.91) + Vector3.UP * random.randf_range(0.63, 1.33))
		var shade := Color("729348").lerp(Color("b59749"), random.randf())
		_leaf(root, tip, Vector3.UP, height * 0.054, shade)

func _log() -> void:
	const RIBS := 15
	const FLUTES := [0.0, 0.085, 0.28, 0.72, 0.93]
	var lengths_left := PackedFloat32Array()
	var lengths_right := PackedFloat32Array()
	var ridges := PackedFloat32Array()
	for rib in RIBS:
		lengths_left.append(random.randf_range(-2.12, -1.77))
		lengths_right.append(random.randf_range(1.77, 2.12))
		ridges.append(random.randf_range(-0.04, 0.045))
	for row in 25:
		for rib in RIBS:
			for index in FLUTES.size():
				var turn: float = (rib + FLUTES[index]) / RIBS
				turn += sin(TAU * turn * 6 + phase) * 0.009
				var angle := turn * TAU
				var seam := float(index == 0)
				var ridge := ridges[rib] + 0.036 * sin(7 * angle + phase)
				var roughness := 0.093 * sin(4 * angle + 0.91 * phase)
				var left := lengths_left[rib] + roughness
				var right := lengths_right[rib] - roughness
				var radius := 0.749 + 0.01 * sin(angle * 4)
				var distance: float
				var ring := 0.0
				var color: Color
				if row <= 6:
					distance = lerpf(right - 0.085, left + 0.085, row / 6.0)
					color = Color("ac663e").darkened((1 - absf(distance) / 2.16) * 0.64)
					ring = 0.45 * smoothstep(0.5, 1.73, absf(distance)) * (0.57 + 0.43 * sin(angle))
					radius += 0.022 * seam
				elif row <= 10 or row >= 21:
					var bevel := row - 7 if row <= 10 else 24 - row
					var end: float = [0.0, 0.022, 0.02, -0.02][bevel] - 0.071 * seam
					distance = left - end if row <= 10 else right + end
					radius += [0.008, 0.03, 0.198, 0.211][bevel] + ridge * bevel / 4.0
					distance += 0.053 * sin(angle * 13 + phase) + 0.015 * sin(angle * 9 + bevel)
					color = Color("ae7950").darkened(0.12 * absf(bevel - 1.5) + 0.088 * sin(angle * 21))
					ring = -1.0
				else:
					var length := (row - 11.0) / 9.0
					distance = lerpf(left + 0.074, right - 0.074, length)
					angle += sin(length * PI) * sin(phase + 2.0 * angle + length * TAU) * 0.064
					var flute: float = [-0.093, -0.014, 0.022, 0.015, -0.026][index]
					radius = 1.049 + ridge + flute + 0.023 * sin(7 * angle + distance * 3)
					color = BARK_COLOR.darkened(ridges[rib] * 2.98 - flute * 1.68 - 0.06)
				var depth := sin(angle)
				var sink := lerpf(0.53, 0.073, smoothstep(0.775, 1.091, radius)) * smoothstep(0, 0.18, depth)
				var point := Vector3(distance, 0.74 - radius * depth - sink, radius * cos(angle))
				color = color.darkened(seam * 0.44 + 0.28 * clampf(0.64 - point.y, 0, 1))
				_point(point, color, BARK, Vector2(turn, distance), ring)
		if row:
			_band(RIBS * FLUTES.size())
	_band(RIBS * FLUTES.size(), true, true)
	for side: int in [-1, 1]:
		for patch in 2:
			var start := Vector3(random.randf_range(-1.59, 1.59), random.randf_range(0.4, 0.92), 0)
			if patch == 0:
				start.x = -side * 1.27
			for fungus in 5:
				var base := start + Vector3(0.25 * sin(3.9 * fungus + phase), 0.127 * fungus, 0)
				base.z = side * sqrt(1.1 - pow(base.y - 0.74, 2))
				_shelf(base, random.randf_range(0.113, 0.234))
		for patch in 5:
			var along := random.randf_range(-1.74, 1.68)
			if patch == 0:
				along = side * 1.57
			var width := random.randf_range(0.24, 0.67)
			var length := random.randi_range(4, 7)
			for step in length:
				var bend := side * (0.02 + step * 0.186)
				var radius := 1.045 + 0.03 * sin(7 * bend + along * 3)
				var center := Vector3(along + 0.09 * sin(bend * 5), 0.74 + radius * cos(bend), radius * sin(bend))
				var basis := Basis(Vector3.RIGHT, bend)
				_moss(center, Vector3(width, 0.12, 0.27) * (1.18 - step * 0.09), basis)
				if step == length - 1:
					_ivy(center + basis.y * 0.086, Vector3.BACK * side, random.randf_range(0.071, 0.121))
					_drape(center + basis.y * 0.079, Vector3.BACK * side, 0.23)
		_fern(Vector3(random.randf_range(-1.4, 1.4), 1.77, side * 0.24), Vector3.BACK * side, 0.49)
		_tuft(Vector3(side * 1.84, 0.02, -1.18), 0.32)
		_fern(Vector3(side * 1.62, 0.02, -1.09), Vector3.FORWARD, 0.53)
		for patch in 8:
			var point := Vector3(side * (1.72 + 0.46 * sin(patch * 1.17)), 0.02, -1.113 + 0.131 * cos(patch * 2.4))
			_moss(point, Vector3(0.25, 0.149, 0.231))
			_honey(point, random.randf_range(0.167, 0.391), patch * 2.4)
		var stub := Vector3(0.67 * side, 1.41, 0.54 * side)
		_limb([stub, stub + Vector3(0.13, 0.29, 0.21 * side), stub + Vector3(0.28, 0.58, 0.28 * side), stub + Vector3(0.29, 0.59, 0.28 * side)], [0.243, 0.183, 0.117, 0.0], 7, 2)

func _shelf(center: Vector3, size: float) -> void:
	var axis := Basis(Vector3.RIGHT, random.randf_range(-0.18, 0.18)) * Basis(Vector3.BACK, random.randf_range(-0.22, 0.22))
	var colors := [Color("753d28"), Color("ac7343"), Color("edcf8e"), Color("a55428"), Color("c07037"), Color("733d24"), Color("703b23")]
	for row in 7:
		var radius: float = [0.0, 0.86, 1.0, 0.91, 0.7, 0.43, 0.0][row]
		var height: float = [-0.49, -0.11, 0, 0.095, 0.168, 0.19, 0.23][row]
		for column in 19:
			var turn := column * TAU / 19
			var ridge := 0.056 * sin(turn * 5 + phase) + 0.063 * cos(turn * 3)
			var point := _radial(turn) * radius * (1.0 + ridge) + Vector3.UP * (height + ridge * radius * 0.47)
			_point(center + axis * point * size, colors[row], SHELF, Vector2(turn, radius))
		if row:
			_band(19)

func _moss(center: Vector3, size: Vector3, axis := Basis.IDENTITY) -> void:
	var color := LICHEN.lerp(Color("366338"), random.randf() * 0.85)
	_blob(center, size, color, MOSS, axis)
	for fleck in 3:
		var point := _radial(random.randf() * TAU) * 0.78 + Vector3.UP * 0.35
		_blob(center + axis * (point * size), size * random.randf_range(0.26, 0.5), color.lightened(0.043), MOSS, axis)

func _ivy(start: Vector3, outward: Vector3, size: float) -> void:
	var lateral := outward.cross(Vector3.UP)
	var shade := Color("587639").lerp(Color("acb342"), random.randf() * 0.6)
	var origin := start
	for node in random.randi_range(5, 9):
		var span := size * (1 - 0.068 * node)
		var skew := sin(node * 1.49 + phase) * 0.21
		for side: int in [-1, 1]:
			var tip := origin + span * (lateral * (0.59 * side + skew) + outward * 0.31 + Vector3.DOWN * 1.08)
			_leaf(origin, tip, outward, 0.32 * span, shade.darkened(random.randf_range(0, 0.21)), MOSS)
		origin += span * (Vector3.DOWN * 0.49 + lateral * skew + outward * 0.104)

func _sprouts(center: Vector3, size: float) -> void:
	for stem in 9:
		var direction := _radial(phase + 2.4 * stem)
		var height := random.randf_range(0.55, 1.22) * size
		var color := Color("668c44").lerp(Color("9ca947"), random.randf())
		var tip := center + (direction + Vector3.UP * random.randf_range(0.24, 0.81)) * height
		_leaf(center, tip, Vector3.UP, height * 0.16, color)

func _leaf(start: Vector3, tip: Vector3, normal: Vector3, width: float, color: Color, style := PLAIN) -> void:
	var lateral := (tip - start).cross(normal).normalized() * width
	var ridge := start.lerp(tip, 0.44) + normal * width * 0.56
	var base := count
	_point(start, color.darkened(0.41), style)
	_point(ridge - lateral, color, style)
	_point(ridge + normal * width * 0.36, color.lightened(0.08), style)
	_point(ridge + lateral, color.darkened(0.18), style)
	_point(tip, color, style)
	_triangle(base, base + 1, base + 2)
	_triangle(base, base + 2, base + 3)
	_triangle(base + 1, base + 4, base + 2)
	_triangle(base + 2, base + 4, base + 3)

func _drape(center: Vector3, outward: Vector3, size: float) -> void:
	var lateral := outward.cross(Vector3.UP)
	var shade := LICHEN.lerp(Color("3c632d"), random.randf() * 0.73)
	for strand in 13:
		var origin := center + size * (lateral * random.randf_range(-0.88, 0.88) + outward * random.randf_range(-0.26, 0.13))
		var length := size * random.randf_range(0.43, 1.71)
		var direction := lateral * random.randf_range(-0.27, 0.27) + outward * random.randf_range(0.19, 0.52)
		for row in 3:
			var end := origin + length * (direction + Vector3.DOWN * (row + 1)) * 0.17
			_leaf(origin, end, outward, (0.13 - 0.027 * row) * size, shade.darkened(random.randf_range(0.0, 0.22)), MOSS)
			origin = end

func _tree() -> void:
	var height := random.randf_range(8.7, 11.84)
	var lean := _radial(phase)
	var trunk: Array[Vector3] = []
	var widths: Array[float] = []
	for row in 14:
		var climb := row / 13.0
		var center := Vector3.UP * (height * climb - 0.3)
		center += lean * (0.87 * sin(7 * climb + 0.64) * climb)
		trunk.append(center)
		widths.append(1.13 + 0.13 * cos(climb * 10) - climb * climb * 0.91)
	_limb(trunk, widths, 22, 3, true)
	for root in 3:
		var rotation := Basis(Vector3.UP, root * TAU / 3)
		var path: Array[Vector3] = [
			Vector3(-0.14, 3.42, 0.11), Vector3(-0.26, 2.71, 0.94),
			Vector3(0.02, 2.24, 1.29), Vector3(0.49, 1.95, 1.65),
			Vector3(0.94, 1.29, 1.79), Vector3(1.11, 0.67, 1.99),
			Vector3(0.97, 0.31, 2.34), Vector3(0.77, 0.07, 2.76),
			Vector3(0.91, -0.21, 3.27)
		]
		for step in path.size():
			path[step] = rotation * path[step]
		_limb(path, [0.49, 0.62, 0.57, 0.55, 0.46, 0.48, 0.38, 0.24, 0.12], 13, 4)
		var spur: Array[Vector3] = [
			Vector3(0.26, 3.45, 0.46), Vector3(0.33, 2.67, 1.08),
			Vector3(-0.24, 2.07, 1.71), Vector3(-0.78, 1.58, 1.79),
			Vector3(-1.04, 0.91, 1.73), Vector3(-1.14, 0.52, 1.89),
			Vector3(-1.52, 0.27, 2.24), Vector3(-2.36, -0.22, 2.18)
		]
		for step in spur.size():
			spur[step] = rotation * spur[step]
		_limb(spur, [0.38, 0.43, 0.45, 0.43, 0.46, 0.42, 0.31, 0.13], 12, 4)
		_limb([path[4], path[5] + rotation * Vector3(0.31, 0.14, -0.09), rotation * Vector3(1.89, 0.31, 1.78), rotation * Vector3(2.24, 0.07, 2.04), rotation * Vector3(2.87, -0.16, 2.01)], [0.25, 0.31, 0.29, 0.15, 0.07], 6, 3)
		_limb([spur[4], rotation * Vector3(-0.95, 0.49, 2.06), rotation * Vector3(-0.82, 0.23, 2.44), rotation * Vector3(-0.93, 0.08, 2.7), rotation * Vector3(-0.78, -0.18, 3.27)], [0.25, 0.29, 0.24, 0.16, 0.08], 6, 3)
		_limb([spur[3], rotation * Vector3(-1.21, 1.52, 1.67), rotation * Vector3(-1.49, 0.98, 1.49), rotation * Vector3(-1.24, 0.61, 1.23), rotation * Vector3(-1.18, -0.26, 1.09)], [0.25, 0.28, 0.24, 0.21, 0.11], 7, 3)
		for side: int in [-1, 1]:
			var vine: Array[Vector3] = []
			var depth: Array[float] = []
			for step in 16:
				var sweep := step / 15.0
				var braid := sin(sweep * TAU * 1.42 + phase)
				var point := Vector3((0.23 + 0.86 * sin(sweep * 1.97)) * side + braid * 0.19, 2.48 - sweep * 2.64, 1.44 + 0.91 * sweep + 0.18 * cos(sweep * TAU * 1.42 + phase))
				vine.append(rotation * point)
				depth.append(0.136 + 0.035 * braid)
			_limb(vine, depth, 4)
			for step in 16:
				var sweep := (step + 1.0) / 17
				var angle := sweep * 1.89
				var point := Vector3(1.11 * side * sin(angle), 0.81 + 1.58 * cos(angle), 1.82 + 0.64 * sweep)
				point.x += sin(sweep * 10 + phase) * 0.098
				var center := rotation * point
				var scale := random.randf_range(0.8, 1.2)
				if side > 0 and step > 5 and step < 12:
					scale *= 0.41
				_moss(center, Vector3(0.237, 0.135, 0.17) * scale, rotation)
				if step % 2 == 0:
					_drape(center + rotation.z * 0.115 * scale, rotation.z, 0.25 * scale)
				if step % 3 == 0:
					_ivy(center + rotation.z * 0.134 * scale, rotation.z, random.randf_range(0.046, 0.085))
			var base := rotation * Vector3(side * 0.83, 0.03, 2.56)
			_tuft(base, 0.32)
			_fern(base + rotation.x * side * 0.19, rotation.z, 0.77)
			for patch in 6:
				var angle := patch * 2.4 + phase
				var point := rotation * Vector3(side * (0.65 + 0.22 * sin(angle)), 0, 1.76 + 0.26 * cos(angle))
				_moss(point, Vector3(0.154, 0.093, 0.13))
				_honey(point, random.randf_range(0.17, 0.4), angle)
		for step in 5:
			var center := rotation * Vector3(1.11 + 0.16 * sin(step * 2.38), 0.72 + step * 0.137, 2.33 - step * 0.048)
			_shelf(center, random.randf_range(0.169, 0.294))
		_fern(rotation * Vector3(-1.28, 0.82, 2.01), -rotation.x, 0.58)
		_fern(rotation * Vector3(0.59, 2.16, 2.02), rotation.x, 0.44)
		_moss(spur[6], Vector3(0.44, 0.26, 0.44))
		_moss(path[7], Vector3(0.37, 0.22, 0.34))
	for branch in 8:
		var origin := trunk[5 + branch % 5]
		var direction := _radial(phase + branch * 2.4)
		var twist := direction.cross(Vector3.UP) * random.randf_range(-1, 1)
		var stem := origin + direction * random.randf_range(2.31, 3.32) + Vector3.UP * 2.17 + twist
		var elbow := origin + direction * 1.45 + Vector3.UP * 0.74
		_limb([origin, origin + direction * 0.87 + Vector3.UP * 0.28, elbow, stem - Vector3.UP * 0.98, stem], [0.58, 0.48, 0.36, 0.25, 0.13], 8)
		var twig := stem - direction * 1.14 - twist + Vector3.UP * 0.76
		_limb([elbow, twig - Vector3.UP * 0.71, twig], [0.29, 0.24, 0.12], 5)
		_crown(stem, 1.87)
		_crown(twig, 1.41)
	_crown(trunk.back(), 2.18)

func _limb(path: Array[Vector3], radii: Array[float], ribs: int, precision := 1, hollow := false) -> void:
	var axis := Vector3.BACK
	var distance := 0.0
	var tint := Color("754b36").lerp(Color("5a4138"), random.randf())
	var last := path.size() - 1
	var previous := path.front() as Vector3
	for row in last * precision + 1:
		var progress := float(row) / precision
		var segment := mini(last - 1, floori(progress))
		var offset := progress - segment
		var before := path[maxi(0, segment - 1)]
		var after := path[mini(last, segment + 2)]
		var center := path[segment].cubic_interpolate(path[segment + 1], before, after, offset)
		var tangent := (path[segment + 1] - before).lerp(after - path[segment], offset).normalized()
		var right := tangent.cross(axis).normalized()
		axis = right.cross(tangent)
		distance += previous.distance_to(center)
		previous = center
		var girth := lerpf(radii[segment], radii[segment + 1], offset)
		for column in ribs * 4 + 1:
			var turn := float(column) / (ribs * 4)
			var angle := turn * TAU + 0.21 * sin(distance * 1.67 + phase) + 0.064 * sin(turn * 5 * TAU + distance * 3.12)
			var flute: float = [-0.11, 0.019, 0.051, 0.016][column % 4]
			var radius := girth * (1 + flute + 0.058 * sin(5 * angle + 1.2 * distance) + 0.021 * cos(13 * angle - distance))
			var cavity := smoothstep(0.25, 0.978, cos(angle * 3)) * (1.0 - smoothstep(0.84, 1.99, center.y)) if hollow else 0.0
			radius *= 1.0 - cavity * 0.68
			var point := center + (right * sin(angle) + axis * cos(angle)) * radius
			var shadow := 0.13 * clampf(1.1 - point.y, 0.0, 1.0) + 0.093 * sin(5 * angle) - flute * 2.61 + cavity * 0.46
			var glow := cavity * (1.0 - smoothstep(-0.12, 1.02, center.y)) * 1.78
			if not hollow and point.y < 1.54 and point.length_squared() > 1.28:
				var radial := Vector2(point.x, point.z).length()
				glow = (1.0 - smoothstep(0.3, 1.54, point.y)) * (1.0 - smoothstep(1.31, 2.09, radial)) * 0.68
			_point(point, tint.darkened(shadow), BARK, Vector2(turn * ribs / 15.0, distance), glow)
		if row:
			_band(ribs * 4 + 1, false)

func _honey(base: Vector3, size: float, angle: float) -> void:
	var profile := [Vector2(0.09, 0), Vector2(0.067, 0.44), Vector2(0.051, 0.86), Vector2(0.31, 0.81), Vector2(0.33, 0.87), Vector2(0.19, 1.022), Vector2(0, 1.055)]
	var colors := [Color("866340"), Color("d38c37"), Color("ffd070"), Color("ffae3e"), Color("ff8c24"), Color("c95c1a"), Color("963717")]
	for row in profile.size():
		var level: Vector2 = profile[row]
		for column in 11:
			var turn := column * TAU / 11.0
			var point := _radial(turn) * level.x + Vector3.UP * level.y + _radial(angle) * level.y * level.y * 0.19
			var glow: float = [0.01, 0.41, 2.07, 1.21, 0.68, 0.41, 0.19][row]
			_point(base + point * size, colors[row], SHELF, Vector2(turn, level.x), glow)
		if row:
			_band(11)

func _fern(base: Vector3, direction: Vector3, size: float) -> void:
	for stem in 5:
		var along := direction.rotated(Vector3.UP, (stem - 2) * 0.62)
		var across := along.cross(Vector3.UP)
		var height := random.randf_range(0.43, 0.85)
		var origin := base
		var tint := Color("94a840").lerp(Color("458052"), random.randf())
		for row in range(1, 10):
			var part := row / 9.0
			var tip := base + size * (along * part * (1.0 - 0.36 * height) + Vector3.UP * height * sin(part * 2.44))
			_leaf(origin, tip, Vector3.UP, 0.012 * size, tint)
			for side: int in [-1, 1]:
				var length := size * (1.04 - 0.84 * part)
				var end := tip + ((across * side + along * 0.56) * 0.22 - Vector3.UP * 0.083) * length
				_leaf(tip, end, Vector3.UP, 0.055 * length, tint.darkened(0.26 * (1.0 - part)))
			origin = tip

func _crown(center: Vector3, size: float) -> void:
	var color := Color("1f4937").lerp(Color("677639"), random.randf())
	var volume := Vector3(1, 0.62, 1) * size
	_blob(center, volume, color, SKY_LEAVES)
	for cluster in 8:
		var direction := _radial(cluster * 2.4)
		var tip := center + volume * (direction * 0.77 + Vector3.UP * random.randf_range(-0.62, 0.49))
		var width := random.randf_range(0.41, 0.66) * size
		var tilt := Basis(direction.cross(Vector3.UP), random.randf_range(-0.56, 0.36))
		_blob(tip, Vector3(1, 0.56, 1) * width, color.darkened(random.randf() * 0.27), SKY_LEAVES, tilt)
		for leaf in 18:
			var axis := direction.rotated(Vector3.UP, leaf * 2.4)
			var base := tip + tilt * (axis * 0.67 + Vector3.UP * random.randf_range(-0.24, 0.16)) * width
			var end := base + tilt * (axis * random.randf_range(0.36, 0.69) + Vector3.DOWN * random.randf_range(0.27, 0.84)) * width
			_leaf(base, end, axis, width * random.randf_range(0.093, 0.216), color.darkened(random.randf_range(-0.21, 0.23)), SKY_LEAVES)

func _stone() -> void:
	var tint := Color("61697d").lerp(Color("897d79"), random.randf() * 0.68)
	var contour := [
		Vector2(0, 0.53), Vector2(0.44, 0.53), Vector2(0.61, 0.37), Vector2(0.7, 0.11),
		Vector2(0.62, -0.39), Vector2(0.45, -0.53), Vector2(0, -0.53),
		Vector2(-0.44, -0.53), Vector2(-0.67, -0.27), Vector2(-0.65, 0.27), Vector2(-0.44, 0.53)
	]
	var height := random.randf_range(2.12, 2.32)
	for row in 7:
		var taper: float = [1.01, 1.12, 1.0, 0.95, 0.86, 0.67, 0.0][row]
		var level: float = [-0.17, 0.29, 0.76, 1.42, 1.77, height - 0.12, height][row]
		for column in contour.size():
			var outline: Vector2 = contour[column]
			var side := absf(outline.y) < 0.5
			var depth := outline.y * (taper if side or row > 4 else 1.0)
			var roughness := random.randf_range(-0.09, 0.09)
			var point := Vector3(outline.x * taper, level + roughness, depth)
			point.y += point.x * 0.24 * sin(phase)
			if side:
				point.x += roughness * taper
				point.z -= roughness * taper
			var shading := 0.48 * maxf(0, 1 - level * 1.7)
			_point(point, tint.darkened(shading + random.randf_range(-0.09, 0.19)), RUNE)
		if row:
			_band(contour.size())
	for side: int in [-1, 1]:
		for pebble in 4:
			var base := Vector3(side * random.randf_range(0.48, 0.77), 0.02, random.randf_range(-0.55, 0.57))
			_blob(base, Vector3(0.24, random.randf_range(0.19, 0.53), 0.27), tint.darkened(0.23), ROCK)
		_fern(Vector3(side * 0.66, 0.01, 0.59), Vector3.BACK, 0.46)
		_tuft(Vector3(side * 0.32, 0.02, 0.64), 0.27)
		_moss(Vector3(0.33 * side, 0.09, 0.54), Vector3(0.312, 0.18, 0.21))
		_limb([Vector3(side * 0.61, 0.99, -0.02), Vector3(side * 0.64, 0.71, 0.31), Vector3(side * 0.55, 0.33, 0.52), Vector3(side * 0.75, 0.11, 0.56), Vector3(side * 0.94, -0.14, 0.62)], [0.063, 0.047, 0.096, 0.066, 0.036], 4, 3)
		for patch in 4:
			_moss(Vector3(-0.529 * side, 0.42 + 0.122 * patch, side * 0.429), Vector3(0.127, 0.159, 0.085))
	for patch in 5:
		var crown := Vector3(-0.21 - 0.04 * patch, height - 0.058 - patch * 0.066, patch * 0.088)
		crown.y += crown.x * 0.24 * sin(phase)
		_moss(crown, Vector3(0.27, 0.128, 0.23))
		if patch == 4:
			_drape(crown + Vector3.BACK * 0.12, Vector3.BACK, 0.24)
			_ivy(crown + Vector3.BACK * 0.13, Vector3.BACK, 0.123)
