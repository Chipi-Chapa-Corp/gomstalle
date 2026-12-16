extends RefCounted

enum { PLAIN, BARK, CAP, GILLS, MOSS, SKY_LEAVES, RUNE, ROCK, IVORY, VEIL, WART, CROWN, SPORE, SHELF, FOLIAGE }

const Bole := preload("res://scenes/dawn/forest/bole.gd")
const BARK_COLOR := Color("5b392f")
const LICHEN := Color("899543")
const IVY: Array[Vector3] = [
	Vector3(-0.09, 0.53, 0.04), Vector3(-0.048, 0.83, 0.1), Vector3(0.11, 0.91, 0.18),
	Vector3(0.23, 0.78, 0.26), Vector3(0.34, 1.1, 0.33), Vector3(0.42, 0.68, 0.43), Vector3(0.65, 0.39, 0.67)
]
const PLANTAIN: Array[Vector3] = [Vector3(0.22, 0.43, 0.26), Vector3(0.44, 0.95, 0.49), Vector3(0.68, 1, 0.72), Vector3(0.86, 0.67, 0.9)]
const SORREL: Array[Vector3] = [Vector3(0.16, 0.32, 0.14), Vector3(0.48, 0.87, 0.48), Vector3(0.73, 1.0, 0.71), Vector3(0.97, 0.75, 0.89), Vector3(1.11, 0.38, 0.96)]
const PINNA: Array[Vector3] = [Vector3(0.31, 1, 0.37), Vector3(0.76, 0.64, 0.79)]

var random := RandomNumberGenerator.new()
var growth := FastNoiseLite.new()
var phase: float
var maturity: float
var surface := SurfaceTool.new()
var count := 0

func build(key: Vector2i, material: ShaderMaterial) -> ArrayMesh:
	random.seed = key.x * 159 + key.y
	growth.seed = random.seed
	growth.frequency = 2.6
	growth.fractal_octaves = 3
	phase = random.randf() * TAU
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	match key.x:
		0: _grove(key.y)
		1: _log()
		2: _tree()
		3: _stone()
	surface.generate_normals()
	return Bole.levels(surface.commit())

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

func _grove(variant: int) -> void:
	maturity = variant / 3.0
	_mushroom(Vector3.ZERO, 1.0, phase, true)
	var cluster := phase
	for patch in random.randi_range(2, 4):
		var radial := _radial(cluster)
		var center := radial * random.randf_range(0.68, 0.89)
		var size := random.randf_range(0.122, 0.144) if patch < 2 else 0.087
		_moss(center, Vector3(random.randf_range(0.34, 0.54), 0.138, 0.42), Basis(Vector3.UP, cluster))
		for mushroom in random.randi_range(2, 5):
			var angle := cluster + 2.4 * mushroom
			var base := center + _radial(angle) * (0.19 + 0.063 * mushroom)
			_mushroom(base, size, angle, false)
			size *= random.randf_range(0.57, 0.86)
		_rosette(center + radial.cross(Vector3.UP) * 0.29, radial, random.randf_range(0.18, 0.33))
		cluster += random.randf_range(1.38, 2.89)
	for patch in 6:
		var bend := phase + patch * TAU / 6.0
		var center := _radial(bend) * 0.51
		_moss(center, Vector3(0.38, random.randf_range(0.083, 0.161), 0.26), Basis(Vector3.UP, bend))
	for colony in random.randi_range(2, 4):
		var bend := phase + colony * 2.4 + random.randf_range(-0.49, 0.49)
		var radial := _radial(bend)
		var center := radial * random.randf_range(0.63, 0.88)
		_rosette(center, radial, random.randf_range(0.19, 0.31))
		for sprout in random.randi_range(3, 7):
			var runner := _radial(bend + sprout * 2.4)
			_sprouts(center + runner * random.randf_range(0.07, 0.25), random.randf_range(0.104, 0.222))
	for spore in 36:
		var bearing := _radial(random.randf() * TAU)
		var center := bearing * random.randf_range(0.63, 1.7) + Vector3.UP * random.randf_range(0.15, 1.24)
		_blob(center, Vector3.ONE * random.randf_range(0.0021, 0.0075), Color("ffbf64"), SPORE)

func _mushroom(base: Vector3, size: float, angle: float, large: bool) -> void:
	if not large:
		maturity = random.randf()
	var steps := 104 if large else 17
	var lean := _radial(angle) * (0.239 - 0.09 * maturity if large else random.randf_range(0.11, 0.54))
	var width := 1.0 if large else random.randf_range(0.49, 0.89)
	var stalk := Color("ce9b66") if large else Color("ffc47a")
	var cap := Color("9d1c1e").lerp(Color("db6029"), 0.65 * maturity + 0.32 * random.randf())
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
	var height_scale := lerpf(0.777, 0.58, maturity) if large else lerpf(1.12, 0.61, maturity)
	var gill_steps := 180 if large else steps
	var gill_rows := 10 if large else 3
	for row in gill_rows:
		var length := float(row) / (gill_rows - 1)
		var radius := 0.235 + 1.37 * length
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
	var freckles := 0.5 + 0.5 * sin(angle * 4.93 + size * 11.6)
	for row in rows:
		var pitch := (row - 3.0) * PI * 0.5 / (rows - 4.0)
		var shade := cap.lerp(Color("5b1d1c"), 0.69 * (1.0 - smoothstep(-0.15, 0.61, pitch)))
		for column in steps + 1:
			var turn := column * TAU / steps
			var point := _pileus(turn, pitch, angle, height_scale)
			if row < 3:
				var radius: float = [1.56, 1.606, 1.654][row]
				var height: float = [0.0, -0.067, -0.038][row]
				point = _cap_point(turn, radius, height, angle)
				shade = [Color("c27840"), Color("aa5831"), Color("7a3726")][row]
			var uv := Vector2(float(column) / steps + angle / TAU, pitch)
			shade.a = freckles
			_point(center + point * size * Vector3(width, 1, width), shade, CROWN if large else CAP, uv)
		if row:
			_band(steps + 1, false)
	if large:
		var scars: Array[Vector3] = []
		for attempt in 72:
			var turn := random.randf() * TAU
			var pitch := asin(random.randf_range(0.096, 0.993))
			var site := _pileus(turn, pitch, angle, height_scale)
			var weather := growth.get_noise_3dv(site * 0.41)
			if weather < -0.31 + 0.38 * maturity:
				continue
			var radius := random.randf_range(0.054, 0.196) * (1.0 - 0.24 * maturity)
			var overlap := false
			for scar in scars:
				if scar.distance_squared_to(site) < pow(radius + 0.164, 2):
					overlap = true
					break
			if overlap:
				continue
			scars.append(site)
			_wart(center, turn, pitch, radius, height_scale)
			for chip in random.randi_range(0, 3):
				var offset := random.randf() * TAU
				var reach := radius * random.randf_range(1.31, 1.93)
				var bearing := turn + sin(offset) * reach / (1.67 * cos(pitch))
				var level := pitch + cos(offset) * reach / (height_scale + sin(pitch))
				if level > 0.077 and level < 1.48:
					_wart(center, bearing, level, radius * random.randf_range(0.18, 0.49), height_scale)

func _stalk(lean: Vector3, height: float) -> Vector3:
	return Vector3.UP * height + lean * (height * 0.65 + 0.34 * sin(height * 3.5)) + lean.cross(Vector3.UP) * 0.52 * sin(height * 2.6)

func _collar(lean: Vector3) -> void:
	for row in 7:
		var radius: float = [0.27, 0.391, 0.471, 0.475, 0.417, 0.345, 0.25][row]
		var height: float = [1.046, 1.019, 0.927, 0.948, 1.047, 1.119, 1.18][row]
		var hem := smoothstep(0.26, 0.47, radius)
		for column in 121:
			var turn := column * TAU / 120
			var folds := turn * (13 + roundi(6 * maturity))
			var frill := sin(folds + 1.05 * sin(turn * 6)) + 0.44 * sin(2 * folds + phase)
			var level := height + hem * (0.022 * frill + 0.041 * sin(turn * 3 + phase) + 0.027 * cos(turn * 7))
			level += hem * (0.073 - 0.15 * maturity)
			var point := _stalk(lean, level) + _radial(turn) * (radius + hem * (0.035 * frill - 0.071 * (1 - maturity)))
			var shade := Color("dda775").lerp(Color("ffe3a1"), 0.67 * hem).darkened(0.11 * frill + 0.21 * (1.0 - hem))
			_point(point, shade, VEIL, Vector2(column / 120.0, row / 6.0), hem * 0.091)
		if row:
			_band(121, false)

func _cap_point(turn: float, radius: float, height: float, angle: float) -> Vector3:
	var lip := sin(turn * 3 + angle) * 0.046 + 0.065 * sin(turn + angle) + 0.021 * cos(turn * 8 + angle)
	var oval := 0.037 * sin(turn * 2 - angle) + 0.028 * sin(turn * 5 + angle) + 0.014 * sin(turn * 11)
	var width := radius * lerpf(0.8, 0.966, maturity) * (1.0 + oval)
	var sweep := lip * radius * (0.47 + 0.6 * maturity) + 0.022 * maturity * radius * radius
	return _radial(turn) * width + Vector3.UP * (height + sweep) + _radial(angle) * height * 0.21

func _pileus(turn: float, pitch: float, angle: float, scale: float) -> Vector3:
	var rise := sin(pitch)
	var base := 1.67 * cos(pitch) * (1.0 + 0.16 * rise * (1.0 - maturity))
	var height := 0.036 + scale * rise * (1.0 - 0.21 * maturity * pow(rise, 7) + 0.047 * sin(pitch * 5.2 + angle))
	return _cap_point(turn, base, height, angle)

func _wart(center: Vector3, turn: float, pitch: float, size: float, scale: float) -> void:
	var normal := (_radial(turn) * cos(pitch) + Vector3.UP * sin(pitch) * 1.67).normalized()
	var tint := Color("f5dba7").lerp(Color("bf915c"), random.randf() * 0.74 + maturity * 0.21)
	var distort := random.randf_range(0.48, 1.17)
	var twist := random.randf() * TAU
	for row in 5:
		var radius: float = [1.0, 0.98, 0.86, 0.5, 0.0][row]
		var lift: float = [-0.02, 0.014, 0.032, 0.04, 0.043][row]
		for column in 14:
			var offset := column * TAU / 14
			var extent := radius * size * (1.0 + 0.21 * sin(offset * 3 + twist) + 0.093 * cos(offset * 5))
			var angle := turn + (cos(offset) + 0.32 * sin(offset) * cos(twist)) * extent / (1.67 * cos(pitch))
			var level := pitch + sin(offset) * extent * distort / (1.0 + 0.52 * sin(pitch))
			var point := _pileus(angle, level, phase, scale) + normal * lift * (0.61 + 3.67 * size)
			_point(center + point, tint.darkened(0.31 * pow(radius, 5)), WART)
		if row:
			_band(14)

func _log() -> void:
	const RIBS := 15
	const FLUTES := [0.0, 0.085, 0.28, 0.72, 0.93]
	var lengths_left := PackedFloat32Array()
	var lengths_right := PackedFloat32Array()
	for rib in RIBS:
		lengths_left.append(random.randf_range(-2.04, -1.9))
		lengths_right.append(random.randf_range(1.9, 2.04))
	var splinters := PackedVector2Array()
	for column in RIBS * FLUTES.size():
		splinters.append(Vector2(pow(random.randf(), 2.4), pow(random.randf(), 2.4)) * 0.12)
	for row in 25:
		for rib in RIBS:
			for index in FLUTES.size():
				var turn: float = (rib + FLUTES[index]) / RIBS
				turn += sin(TAU * turn * 6 + phase) * 0.009
				var angle := turn * TAU
				var seam := float(index == 0)
				var ridge := 0.03 * sin(3 * angle + phase) + 0.021 * sin(5 * angle - phase) + 0.013 * sin(7 * angle + phase)
				var roughness := 0.093 * sin(4 * angle + 0.91 * phase)
				var tooth := splinters[rib * FLUTES.size() + index]
				var left := lengths_left[rib] + roughness + tooth.x
				var right := lengths_right[rib] - roughness - tooth.y
				var radius := 0.749 + 0.01 * sin(angle * 4)
				var distance: float
				var flare := 0.0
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
					flare = (radius - 0.749) * 2.6
				else:
					var length := (row - 11.0) / 9.0
					distance = lerpf(left + 0.074, right - 0.074, length)
					angle += sin(length * PI) * sin(phase + 2.0 * angle + length * TAU) * 0.064
					var flute: float = [-0.034, -0.006, 0.016, 0.012, -0.014][index]
					radius = 1.049 + ridge + flute + 0.023 * sin(7 * angle + distance * 3)
					color = BARK_COLOR.darkened(-ridge * 1.4 - flute * 2.4 - 0.06)
				var depth := sin(angle)
				var sink := lerpf(0.53, 0.073, smoothstep(0.775, 1.091, radius)) * smoothstep(0, 0.18, depth)
				var point := Vector3(distance, 0.74 - radius * depth - sink, radius * cos(angle))
				var outside := row >= 11 and row <= 20
				color = color.darkened(seam * (0.12 if outside else 0.44) + 0.28 * clampf(0.64 - point.y, 0, 1))
				color.a = float(outside)
				_point(point, color, BARK, Vector2(turn, distance + signf(distance) * flare), ring)
		if row:
			_band(RIBS * FLUTES.size())
	_band(RIBS * FLUTES.size(), true, true)
	var mantle: Array[Transform3D] = []
	for row in 55:
		mantle.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.05), Vector3((row - 27) * 0.061, 0.74, 0)))
	_drape(mantle)
	for side: int in [-1, 1]:
		var outward := Vector3.BACK * side
		for patch in random.randi_range(1, 3):
			var along := side * random.randf_range(-1.53, -0.61) + patch * side * 1.05
			var height := random.randf_range(0.81, 0.98)
			for fungus in random.randi_range(2, 6):
				var depth := sqrt(1.108 - pow(height - 0.74, 2))
				_shelf(Vector3(along, height, side * depth), random.randf_range(0.123, 0.226))
				along = clampf(along + random.randf_range(-0.27, 0.27), -1.52, 1.52)
				height += random.randf_range(0.078, 0.132)
		var crest := Vector3(side * random.randf_range(0.73, 1.49), 1.66, side * 0.37)
		_fern(crest, outward, random.randf_range(0.41, 0.69))
		_rosette(Vector3(random.randf_range(-1.37, 1.37), 1.49, side * 0.51), outward, 0.32)
		for runner in random.randi_range(1, 3):
			var start := Vector3(side * random.randf_range(-1.43, 1.43), 1.49, side * 0.56)
			var tip := start + Vector3(random.randf_range(-0.46, 0.46), -random.randf_range(0.38, 0.69), side * 0.59)
			_ivy(start, tip, outward, random.randf_range(0.089, 0.152))
		var base := Vector3(side * random.randf_range(1.33, 1.81), 0, side * 1.19)
		_rosette(base, outward, 0.34)
		_fern(Vector3(base.x, 0, -base.z), -outward, random.randf_range(0.31, 0.46))
		_moss(base, Vector3(0.56, 0.158, 0.242))
		for patch in random.randi_range(3, 7):
			var point := base + Vector3(random.randf_range(-0.41, 0.41), 0, random.randf_range(-0.12, 0.12))
			_honey(point, random.randf_range(0.162, 0.364), patch * 2.4)
		var stub := Vector3(0.67 * side, 1.41, 0.54 * side)
		_limb([stub, stub + Vector3(0.13, 0.29, 0.21 * side), stub + Vector3(0.28, 0.58, 0.28 * side), stub + Vector3(0.29, 0.59, 0.28 * side)], [0.243, 0.183, 0.117, 0.0], 7, 2)

func _shelf(center: Vector3, size: float) -> void:
	var axis := Basis(Vector3.RIGHT, random.randf_range(-0.18, 0.18)) * Basis(Vector3.BACK, random.randf_range(-0.22, 0.22))
	var curl := random.randf() * TAU
	var breadth := random.randf_range(0.87, 1.28)
	var weathering := 0.24 * sin(curl * 3.0)
	var colors := [Color("5e3424"), Color("9a6a44"), Color("e2c690"), Color("b07746"), Color("93552e"), Color("713e25"), Color("66361f")]
	for row in 7:
		var radius: float = [0.0, 0.86, 1.0, 0.91, 0.7, 0.43, 0.0][row]
		var height: float = [-0.49, -0.11, 0, 0.095, 0.168, 0.19, 0.23][row]
		var color: Color = colors[row].darkened(weathering) if weathering > 0 else colors[row].lightened(-weathering)
		for column in 36:
			var turn := column * TAU / 36
			var ridge := 0.063 * sin(turn * 5 + curl) + 0.092 * cos(turn * 3 - curl) + 0.018 * sin(turn * 11 + 2 * curl)
			var point := _radial(turn) * radius * (1.0 + ridge) + Vector3.UP * (height + ridge * radius * 0.47)
			point.x *= breadth
			_point(center + axis * point * size, color, SHELF, Vector2(turn, radius))
		if row:
			_band(36)

func _drape(spine: Array[Transform3D]) -> void:
	var radius := spine[0].basis.y.length()
	var steps := ceili(radius * 43)
	var drift := random.randf() * TAU
	var shoots: Array[Vector3] = []
	var fringe: Array[Transform3D] = []
	var density := random.randf_range(0.43, 0.97)
	for row in spine.size():
		var frame := spine[row]
		var along := float(row) / (spine.size() - 1)
		var bend := sin(along * 7.3 + drift)
		var reach := density + 0.41 * sin(along * 10.1 - drift) + 0.32 * cos(along * 21.0 + drift)
		var taper := smoothstep(0, 0.12, minf(along, 1.0 - along))
		for column in steps + 1:
			var across := 2.0 * column / steps - 1.0
			var angle := across * 1.52 + 0.64 * bend
			var radial := frame.basis.y * cos(angle) + frame.basis.z * sin(angle)
			var normal := radial.normalized()
			var point := frame.origin + radial
			var cushion := growth.get_noise_3dv(point)
			var moisture := 0.43 + 0.23 * normal.y - 0.16 * normal.z + 0.29 * cushion
			var spread := reach - absf(across) * 1.61 + cushion * 0.83 + 0.18 * normal.y
			var cover := taper * smoothstep(-0.23, 0.39, spread) * (1.0 - pow(across, 8))
			var lift := lerpf(-0.144, 0.047 + 0.098 * cushion + 0.043 * moisture, cover)
			point += radial * lift
			var tint := Color("b0ae50").lerp(Color("386544"), moisture).darkened(0.48 - 0.42 * cover - 0.24 * cushion)
			_point(point, tint, MOSS)
			if cover > 0.78 and point.y > 0.76 and random.randf() < 0.081:
				shoots.append(point)
			if lift > 0.083 and normal.y < 0.6 and point.y > 1.0 and cushion > 0.21:
				fringe.append(Transform3D(Basis.looking_at(normal), point))
		if row:
			_band(steps + 1, false)
	for shoot in shoots:
		_sprouts(shoot, random.randf_range(0.048, 0.149))
	for sprig in fringe:
		var bend := growth.get_noise_3dv(sprig.origin * 3.0)
		var outward := -sprig.basis.z
		var side := sprig.basis.x
		var tint := Color("58753c").lerp(LICHEN, 0.5 + bend)
		for plume in 2 + roundi(2 * bend):
			var length := 0.106 + 0.093 * bend + 0.024 * sin(plume * 2.4 + phase)
			var axis := Vector3.DOWN + side * (0.48 * sin(plume * 2.4 + bend) + bend)
			var joint := sprig.origin + (outward * 0.38 + axis * 0.48) * length
			_leaf(sprig.origin, joint, outward, length * 0.116, tint)
			_leaf(joint, joint + axis * length * 0.57, outward, length * 0.082, tint.darkened(0.14))

func _moss(center: Vector3, size: Vector3, axis := Basis.IDENTITY) -> void:
	var shift := random.randf() * TAU
	var tint := LICHEN.lerp(Color("386544"), random.randf())
	var shoot := center
	for row in 5:
		var radius := 1.0 - 0.19 * row
		for column in 17:
			var angle := column * TAU / 17
			var ripple := 0.14 * sin(3 * angle + shift) + 0.095 * cos(5 * angle - phase)
			var offset := _radial(angle) * radius * (1.0 + ripple)
			var point := center + axis * (offset * size)
			var nap := growth.get_noise_3dv(point * 2.4)
			var height := -0.51 if row == 0 else 0.97 - radius * radius + nap * 0.37 + ripple
			point += axis.y * size.y * height
			_point(point, tint.darkened(0.42 * radius - 0.32 * nap), MOSS)
			if point.y > shoot.y:
				shoot = point
		if row:
			_band(17)
	var tip := count
	_point(center + axis.y * size.y * 0.93, tint, MOSS)
	for column in 17:
		_triangle(tip, tip - 17 + (column + 1) % 17, tip - 17 + column)
	if random.randf() < 0.61:
		_sprouts(shoot, size.y * random.randf_range(0.37, 0.97))

func _stem(start: Vector3, tip: Vector3, rim: Vector3, color: Color) -> void:
	_point(start - rim, color.darkened(0.24))
	_point(start + rim, color)
	_point(tip - rim * 0.86, color)
	_point(tip + rim * 0.86, color.lightened(0.12))
	_band(2, false)

func _ivy(start: Vector3, tip: Vector3, outward: Vector3, size: float) -> void:
	var lateral := outward.cross(Vector3.UP)
	var shade := Color("32634e").lerp(Color("728339"), random.randf())
	var curve := outward * 0.174 + lateral * random.randf_range(-0.18, 0.18)
	var nodes := ceili(start.distance_to(tip) / (size * random.randf_range(0.51, 0.79)))
	var drift := random.randf() * TAU
	var origin := start
	for node in nodes:
		var part := (node + random.randf_range(0.68, 1.0)) / nodes
		var joint := start.lerp(tip, part) + curve * (4.0 * part * (1.0 - part))
		joint += lateral * sin(part * 9.2 + drift) * size * 0.43
		var side := 1.0 if node % 2 == 0 else -1.0
		var span := size * (1.39 - 0.81 * part) * random.randf_range(0.69, 1.17)
		var base := joint + (lateral * side * 0.27 + outward * 0.31) * span
		_stem(origin, joint, lateral * 0.006, Color("7a7236"))
		_stem(joint, base, Vector3.UP * 0.004, shade)
		var turn := drift + node * 1.83
		var axis := (Vector3.DOWN + lateral * side * random.randf_range(0.21, 1.48) + outward * (0.38 + 0.23 * cos(turn))).normalized()
		var normal := outward.rotated(axis, sin(turn) * 0.61)
		var color := shade.lerp(Color("b4bd53"), part * part * 0.48)
		_blade(base, base + axis * span, normal, span * (0.46 + 0.06 * cos(turn)), color, IVY)
		origin = joint

func _sprouts(center: Vector3, size: float) -> void:
	var bend := _radial(random.randf() * TAU)
	var tint := Color("719441").lerp(Color("c3bd60"), random.randf())
	for stem in random.randi_range(3, 7):
		var direction := bend.rotated(Vector3.UP, random.randf_range(-1.94, 1.94))
		var length := size * random.randf_range(0.41, 1.03)
		var tip := center + (direction * 0.63 + Vector3.UP * random.randf_range(0.16, 0.93)) * length
		_blade(center, tip, Vector3.UP, length * random.randf_range(0.12, 0.28), tint, PINNA)
	if random.randf() < 0.34:
		var tip := center + (Vector3.UP * 1.27 + bend * 0.27) * size
		_stem(center, tip, bend.cross(Vector3.UP) * 0.0026, Color("a9672f"))
		_blade(tip, tip + (Vector3.UP + bend) * 0.018, Vector3.UP, 0.007, Color("f5bb5d"), PINNA)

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
	_limb(trunk, widths, 26, 6, true, Vector3.ZERO, 0.15)
	for root in 3:
		var rotation := Basis(Vector3.UP, root * TAU / 3)
		var fern_side := -1 if (root + int(phase)) % 2 else 1
		var path: Array[Vector3] = [
			Vector3(-0.14, 3.42, 0.11), Vector3(-0.26, 2.71, 0.94),
			Vector3(0.02, 2.24, 1.29), Vector3(0.49, 1.95, 1.65),
			Vector3(0.94, 1.29, 1.79), Vector3(1.11, 0.67, 1.99),
			Vector3(0.97, 0.31, 2.34), Vector3(0.77, 0.07, 2.76),
			Vector3(0.91, -0.21, 3.27)
		]
		for step in path.size():
			path[step] = rotation * path[step]
		_limb(path, [0.49, 0.62, 0.57, 0.55, 0.46, 0.48, 0.38, 0.24, 0.12], 13, 6, false, rotation.z, 0.16)
		var spur: Array[Vector3] = [
			Vector3(0.26, 3.45, 0.46), Vector3(0.33, 2.67, 1.08),
			Vector3(-0.24, 2.07, 1.71), Vector3(-0.78, 1.58, 1.79),
			Vector3(-1.04, 0.91, 1.73), Vector3(-1.14, 0.52, 1.89),
			Vector3(-1.52, 0.27, 2.24), Vector3(-2.36, -0.22, 2.18)
		]
		for step in spur.size():
			spur[step] = rotation * spur[step]
		_limb(spur, [0.38, 0.43, 0.45, 0.43, 0.46, 0.42, 0.31, 0.13], 12, 6, false, rotation.z, 0.16)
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
			var shoulder := path[3] if side > 0 else spur[3]
			var face := shoulder + rotation.z * (0.47 if side > 0 else 0.36)
			for runner in random.randi_range(0, 3):
				var start := face + rotation.x * random.randf_range(-0.117, 0.117)
				var tip := start + rotation * Vector3(side * random.randf_range(-0.16, 0.42), -random.randf_range(0.33, 0.76), 0.231)
				_ivy(start, tip, rotation.z, random.randf_range(0.089, 0.164))
			var base := rotation * Vector3(side * random.randf_range(1.09, 1.34), 0, 2.56)
			var outward := rotation * Vector3(side * 0.46, 0, 0.89)
			if side == fern_side:
				_fern(base, outward, random.randf_range(0.36, 0.47))
			else:
				_rosette(base, outward, random.randf_range(0.26, 0.36))
			var colony := rotation * Vector3(side * 0.67, 0, random.randf_range(1.69, 2.06))
			_moss(colony, Vector3(0.31, 0.125, 0.41), rotation)
			for patch in random.randi_range(3, 7):
				var angle := random.randf() * TAU
				var point := colony + _radial(angle) * random.randf_range(0.09, 0.236)
				_honey(point, random.randf_range(0.17, 0.371), angle)
		var shelf_height := random.randf_range(0.91, 1.03)
		for step in random.randi_range(2, 6):
			var center := rotation * Vector3(1.05 + random.randf_range(-0.164, 0.176), shelf_height, 2.34 - (shelf_height - 0.72) * 0.32)
			_shelf(center, random.randf_range(0.136, 0.23))
			shelf_height += random.randf_range(0.08, 0.128)
		if random.randf() < 0.67:
			_rosette(path[3] + rotation * Vector3(0.21, 0.32, 0.28), rotation.z, 0.34)
	for branch in 8:
		var origin := trunk[5 + branch % 5]
		var direction := _radial(phase + branch * 2.4)
		var twist := direction.cross(Vector3.UP) * random.randf_range(-1, 1)
		var stem := origin + direction * random.randf_range(2.31, 3.32) + Vector3.UP * 2.17 + twist
		var elbow := origin + direction * 1.45 + Vector3.UP * 0.74
		_limb([origin, origin + direction * 0.87 + Vector3.UP * 0.28, elbow, stem - Vector3.UP * 0.98, stem], [0.58, 0.48, 0.36, 0.25, 0.13], 8, 4, false, Vector3.ZERO, 0.14)
		var twig := stem - direction * 1.14 - twist + Vector3.UP * 0.76
		_limb([elbow, twig - Vector3.UP * 0.71, twig], [0.29, 0.24, 0.12], 5)
		_crown(stem, 1.87)
		_crown(twig, 1.41)
	_crown(trunk.back(), 2.18)

func _limb(path: Array[Vector3], radii: Array[float], ribs: int, precision := 1, hollow := false, facing := Vector3.ZERO, carve := 0.0) -> void:
	var axis := Vector3.BACK
	var mantle: Array[Transform3D] = []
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
		if facing != Vector3.ZERO and center.y < 2.84 and center.y > 1.07:
			var outward := (facing + Vector3.UP * 0.58).slide(tangent).normalized()
			mantle.append(Transform3D(Basis(tangent, outward, tangent.cross(outward)).scaled(Vector3.ONE * girth), center))
		for column in ribs * 4 + 1:
			var turn := float(column) / (ribs * 4)
			var angle := turn * TAU + 0.21 * sin(distance * 1.67 + phase) + 0.064 * sin(turn * 5 * TAU + distance * 3.12)
			var flute: float = [-0.11, 0.019, 0.051, 0.016][column % 4]
			var radius := girth * (1 + flute + 0.058 * sin(5 * angle + 1.2 * distance) + 0.021 * cos(13 * angle - distance))
			var cavity := smoothstep(0.25, 0.978, cos(angle * 3)) * (1.0 - smoothstep(0.84, 1.99, center.y)) if hollow else 0.0
			var wood := Bole.relief(Vector3(sin(turn * TAU), 0, cos(turn * TAU)) * radii[0], distance) if carve > 0.0 else Vector2.ZERO
			radius += girth * carve * wood.x
			radius *= 1.0 - cavity * 0.68
			var point := center + (right * sin(angle) + axis * cos(angle)) * radius
			var shadow := 0.13 * clampf(1.1 - point.y, 0.0, 1.0) + 0.093 * sin(5 * angle) - flute * 2.61 + cavity * 0.46 + wood.y * 0.3
			var glow := cavity * (1.0 - smoothstep(-0.12, 1.02, center.y)) * 1.78
			if not hollow and point.y < 1.54 and point.length_squared() > 1.28:
				var radial := Vector2(point.x, point.z).length()
				glow = (1.0 - smoothstep(0.3, 1.54, point.y)) * (1.0 - smoothstep(1.31, 2.09, radial)) * 0.68
			var color := tint
			if carve > 0.0:
				var lichen := smoothstep(0.06, 0.2, growth.get_noise_3dv(point * 0.75)) * (1.0 - wood.y)
				color = Bole.SHADED.lerp(Bole.BARK, clampf(wood.x + 0.45, 0.0, 1.0)).lerp(Bole.LICHEN, lichen * 0.9)
			_point(point, color.darkened(shadow), BARK, Vector2(turn * maxi(1, roundi(ribs * 0.156)), distance), glow)
		if row:
			_band(ribs * 4 + 1, false)
	if mantle:
		_drape(mantle)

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

func _blade(base: Vector3, tip: Vector3, normal: Vector3, width: float, color: Color, profile: Array[Vector3]) -> void:
	var wing := (tip - base).cross(normal).normalized() * width
	var ridge := wing.cross((tip - base).normalized())
	var start := count
	var twist := random.randf_range(-0.83, 0.83)
	_point(base, color.darkened(0.34), FOLIAGE)
	for index in profile.size():
		var row := profile[index]
		var edge := base.lerp(tip, row.x) + ridge * (1.42 * row.x * (1.0 - row.x))
		var mid := base.lerp(tip, row.z) + ridge * (2.37 * row.z * (1.0 - row.z))
		var spread := (wing + ridge * twist * row.x) * row.y
		var shade := color.darkened(0.21 - 0.34 * row.z)
		_point(edge - spread, shade, FOLIAGE, Vector2(-row.y, row.x))
		_point(mid, shade.lightened(0.076), FOLIAGE, Vector2(0, row.z))
		_point(edge + spread * 0.93, shade.darkened(0.15), FOLIAGE, Vector2(row.y, row.x))
		if index:
			_band(3, false)
	var end := count
	_point(tip, color.lightened(0.14), FOLIAGE, Vector2(0, 1))
	for column in 2:
		_triangle(start, start + 1 + column, start + 2 + column)
		_triangle(end - 3 + column, end, end - 2 + column)

func _rosette(base: Vector3, outward: Vector3, size: float) -> void:
	var shade := Color("3e7254").lerp(Color("76863a"), random.randf())
	var angle := random.randf() * TAU
	var leaves := random.randi_range(5, 10)
	if random.randf() < 0.54:
		for stem in leaves - 2:
			var axis := _radial(angle + stem * 2.4)
			var joint := base + (Vector3.UP * random.randf_range(0.34, 0.92) + axis * random.randf_range(0.17, 0.58)) * size
			_stem(base, joint, axis.cross(Vector3.UP) * size * 0.014, shade)
			var span := size * random.randf_range(0.179, 0.313)
			for leaflet in 3:
				var direction := axis.rotated(Vector3.UP, leaflet * TAU / 3)
				var tip := joint + (direction + Vector3.UP * random.randf_range(-0.37, 0.32)) * span
				_blade(joint, tip, Vector3.UP, span * 0.54, shade.lerp(LICHEN, random.randf() * 0.74), SORREL)
		return
	for blade in leaves:
		var young := float(blade) / leaves
		var axis := _radial(angle + blade * 2.4 + random.randf_range(-0.33, 0.33))
		var reach := axis * (0.86 - 0.58 * young) + outward * 0.33
		var tip := base + (reach + Vector3.UP * (0.19 + young * 0.69)) * size * random.randf_range(0.72, 1.04)
		_blade(base, tip, Vector3.UP, size * (0.18 - 0.08 * young), shade.lerp(LICHEN, young * young * 0.78), PLANTAIN)

func _fern(base: Vector3, direction: Vector3, size: float) -> void:
	var stems := random.randi_range(3, 6)
	var drift := random.randf_range(-0.49, 0.49)
	for stem in stems:
		var spread := (stem - (stems - 1) * 0.5) * 0.54 + random.randf_range(-0.21, 0.21)
		var along := direction.rotated(Vector3.UP, spread)
		var across := along.cross(Vector3.UP)
		var height := random.randf_range(0.57, 0.86) - 0.23 * absf(spread)
		var tint := Color("3e7054").lerp(Color("a2b849"), height)
		var origin := base
		var rows := random.randi_range(7, 12)
		var length := size * random.randf_range(0.63, 1.07)
		for row in range(2, rows):
			var part := float(row) / rows
			var arch := Vector3.UP * height * (2.59 - 2.31 * part)
			var joint := base + (along * (0.54 + 0.38 * part) + arch + across * drift * part) * part * length
			var tangent := (joint - origin).normalized()
			var wing := across.rotated(tangent, sin(spread * 4 + part * 3) * 0.39)
			var normal := wing.cross(tangent)
			var color := tint.darkened(0.29 - 0.46 * part)
			_stem(origin, joint, wing * size * (0.012 - 0.008 * part), color)
			var span := length * (1.08 - part * part) * smoothstep(0.0, 0.42, part)
			for side: int in [-1, 1]:
				var start := joint.lerp(origin, 0.21 if side < 0 else 0.0)
				var tip := start + (wing * side * 0.19 + tangent * (0.039 + 0.12 * part) - normal * 0.044) * span
				_blade(start, tip, normal, 0.046 * span, color, PINNA)
			origin = joint
		_blade(origin, origin + (along - Vector3.UP * height) * length * 0.16, Vector3.UP, length * 0.028, tint, PINNA)

func _crown(center: Vector3, size: float) -> void:
	var color := Color("2c5138").lerp(Color("77813a"), random.randf())
	var volume := Vector3(1, 0.62, 1) * size
	for cluster in roundi(size * 15.0):
		var direction := Vector3(random.randfn(), random.randfn(), random.randfn()).normalized()
		var heart := center + volume * direction * random.randf_range(0.45, 1.0)
		var shade := color.darkened(random.randf_range(0.0, 0.3) - 0.14 * direction.y)
		if random.randf() < 0.045:
			shade = Color("9a6a2c")
		for leaf in 9:
			var axis := _radial(leaf * 2.4 + cluster) + Vector3.UP * random.randf_range(-0.7, 0.25) + direction * 0.5
			var base := heart + axis * random.randf_range(0.02, 0.16)
			_lobed(base, base + axis.normalized() * random.randf_range(0.25, 0.42), random.randf_range(0.11, 0.17), shade)

func _lobed(base: Vector3, tip: Vector3, width: float, color: Color) -> void:
	var along := tip - base
	var across := along.cross(Vector3.UP).normalized() * width
	var lift := across.cross(along).normalized() * width * 0.3
	var middle := count
	_point(base + along * 0.5 + lift, color.lightened(0.08), SKY_LEAVES)
	for corner in Bole.LEAF:
		_point(base + along * corner.y + across * corner.x, color.darkened(0.28 - 0.34 * corner.y), SKY_LEAVES, corner)
	for corner in Bole.LEAF.size():
		_triangle(middle, middle + 1 + corner, middle + 1 + (corner + 1) % Bole.LEAF.size())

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
		var bed := Vector3(side * random.randf_range(0.39, 0.66), 0, 0.59)
		if side * sin(phase) > 0:
			_fern(bed, Vector3.BACK, random.randf_range(0.39, 0.61))
		else:
			_rosette(bed, Vector3.BACK, random.randf_range(0.21, 0.35))
		_moss(bed, Vector3(random.randf_range(0.33, 0.53), random.randf_range(0.13, 0.24), 0.27))
		_limb([Vector3(side * 0.61, 0.99, -0.02), Vector3(side * 0.64, 0.71, 0.31), Vector3(side * 0.55, 0.33, 0.52), Vector3(side * 0.75, 0.11, 0.56), Vector3(side * 0.94, -0.14, 0.62)], [0.063, 0.047, 0.096, 0.066, 0.036], 4, 3)
	var corner := signf(cos(phase))
	var crown := Vector3(corner * 0.23, height - 0.112 + corner * 0.054 * sin(phase), 0.16)
	_moss(crown, Vector3(0.36, 0.215, 0.33), Basis(Vector3.RIGHT, 0.49))
	_ivy(crown, crown + Vector3(corner * 0.33, -random.randf_range(0.46, 0.89), 0.41), Vector3.BACK, 0.123)
