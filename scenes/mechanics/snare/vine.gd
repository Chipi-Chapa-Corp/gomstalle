extends "res://scenes/actors/folk/sculpt.gd"

const BARK := Color("75452b", 0.0)
const WOOD := Color("ac7343", 0.0)
const RUSSET := Color("bb391b", 0.30)
const FLAX := Color("f5bd65", 0.30)
const HEARTH := Color("efa943", 0.20)
const LEAF := Color("617831", 0.10)
const SAGE := Color("98a842", 0.10)
const BRAID := [Color("d8954e", 0.80), Color("dfaa67", 0.90), Color("c9803d", 1.0)]

var _span: Vector2
var _guides := PackedFloat32Array()
var sockets := PackedVector3Array()

func build(span: Vector2) -> ArrayMesh:
	_span = span
	_loop()
	for side: int in [-1, 1]:
		var root := _rim(side * PI * 0.5)
		sockets.append(root)
		_bough(side, root)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_CUSTOM0] = _guides
	arrays[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return result

func _rim(angle: float) -> Vector3:
	var arch := pow(absf(sin(angle)), 6.0)
	var curl := 0.018 * sin(5.0 * angle) + 0.016 * cos(8.0 * angle)
	var height := 0.054 + 0.122 * arch + curl + 0.019 * sin(angle * 3.0 + 1.0)
	var x := sin(angle) * (_span.x + 0.23 * curl)
	var z := -cos(angle) * (_span.y + curl) + 0.028 * sin(4.0 * angle)
	return Vector3(x, maxf(0.037, height), z)

func _loop() -> void:
	const STEPS := 384
	for strand in 3:
		var trail := PackedVector3Array()
		for step in STEPS + 1:
			var angle := TAU * step / STEPS
			var center := _rim(angle)
			for point in 7:
				_guides.append_array([center.x, center.y, center.z, angle])
			var phase := angle * 34.0 + 6.92 * sin(angle * 2.0) + TAU * strand / 3.0
			var normal := Vector3(sin(angle) * _span.y, 0, -cos(angle) * _span.x).normalized()
			var curl := normal * cos(phase) + Vector3.UP * sin(phase)
			trail.append(center + curl * 0.022)
		cord(trail, 0.022, BRAID[strand], 7)

func _bough(side: int, root: Vector3) -> void:
	var handle := vertices.size()
	var mirror := Vector3(side, 1, side)
	var reach := 1.0 if side < 0 else 0.82
	var tip := root + mirror * Vector3(-0.125, 0.315 * reach, 0.117)
	var fork := root + mirror * Vector3(0.167, 0.175 * reach, -0.065)
	var base := Vector3(root.x, -0.021, root.z)
	var shaft := PackedVector3Array([base, root - Vector3.UP * 0.05, root + Vector3.UP * 0.08])
	cord(shaft, 0.026, BARK, 12)
	oval(shaft[2], Vector3(0.031, 0.011, 0.031), HEARTH)
	var wrap := PackedVector3Array()
	for step in 51:
		var along := step / 50.0
		var turn := TAU * along * 4.5
		var around := Vector3(cos(turn), 0, sin(turn)) * (0.035 - 0.005 * along)
		wrap.append(root + mirror * (Vector3(0, 0.093 * along - 0.031, 0) + around))
	cord(wrap, 0.011, RUSSET)
	cord(wrap.slice(0, 13), 0.012, FLAX)
	cord(wrap.slice(36, 51), 0.012, FLAX)
	var canopy := vertices.size()
	_branch(shaft[2], root + mirror * Vector3(0.026, 0.221 * reach, 0.0), tip, 0.023)
	_branch(root, root + mirror * Vector3(0.13, 0.064, 0.013), fork, 0.026)
	_branch(tip, tip + mirror * Vector3(-0.14, 0.036, 0.06), tip + mirror * Vector3(-0.34, -0.06, 0.09), 0.017)
	var lashes := PackedVector3Array()
	for step in 38:
		var phase := step / 37.0
		var turn := TAU * phase * 3
		var center := tip + mirror * Vector3(0.034 - 0.052 * phase, -0.032 + 0.041 * phase, -0.024 + 0.03 * phase)
		lashes.append(center + Vector3(cos(turn), sin(turn), sin(turn) * 0.5) * 0.022)
	cord(lashes, 0.008, FLAX, 6)
	oval(fork, Vector3(0.029, 0.042, 0.029), HEARTH, Vector3(0, 0, -side * 0.61), 9)
	var line := PackedVector3Array()
	for step in 22:
		var along := step / 21.0
		var bend := sin(PI * along)
		line.append(tip.lerp(root, along) + mirror * Vector3(-0.086, -0.067, 0.017) * bend)
	var first := vertices.size()
	cord(line, 0.014, FLAX)
	for index in range(first, vertices.size()):
		colors[index].a = 0.49 + 0.2 * ((index - first) / 7) / 21.0
	for index in 5:
		var turn := float(index - 2)
		_leaf(tip, mirror * Vector3(-0.26 + 0.046 * absf(turn), 0.14 * sin(turn * 2.3), 0.135 * turn), SAGE if index % 2 else LEAF)
	var foot := vertices.size()
	for index in 5:
		var turn := float(index - 2)
		_leaf(base + Vector3.UP * 0.047, mirror * Vector3(0.12 * turn, 0.091, 0.265 - 0.042 * index), LEAF)
	var runner := base + mirror * Vector3(-0.62, 0.05, 0.27)
	_branch(base, base + mirror * Vector3(-0.32, 0.16, 0.13), runner, 0.032)
	for index in 4:
		var along := index / 5.0 + 0.34
		var shoot := base.lerp(runner, along)
		shoot.y += 0.22 * along * (1.0 - along)
		var lateral := -0.18 if index % 2 else 0.19
		_leaf(shoot, mirror * Vector3(-0.14, 0.069, lateral), LEAF if index % 2 else SAGE)
	for index in range(handle, vertices.size()):
		var point := (vertices[index] - root) * mirror
		if index < canopy:
			point.y = maxf(point.y, -0.151)
		elif index < foot:
			point.x = clampf(0.35 * point.x + 0.045 * smoothstep(0.05, 0.21, point.y), -0.055, 0.071)
			point.z = 0.28 * point.z - 0.026 * smoothstep(0.05, 0.21, point.y)
			point.y = 0.41 * point.y
		else:
			var length := Vector2(point.x, point.z).length()
			point = Vector3(0.017 + 0.019 * cos(length * 19.0), -0.149 + 0.31 * length, 0.029 * sin(length * 19.0) + 0.041 * point.z)
		_guides.append_array([point.x * side, point.y, point.z * side, side])

func _branch(start: Vector3, bend: Vector3, end: Vector3, radius: float) -> void:
	var trail := PackedVector3Array()
	for index in 17:
		var along := index / 16.0
		trail.append(start.lerp(bend, along).lerp(bend.lerp(end, along), along))
	var first := vertices.size()
	cord(trail, radius, BARK, 10)
	for index in range(first, vertices.size()):
		var row := (index - first) / 10
		var ridge := 0.5 + 0.5 * sin(index * TAU * 0.3 + row * 0.38)
		var taper := 1.0 - 0.76 * pow(row / 16.0, 1.5)
		vertices[index] = trail[row] + normals[index] * radius * (0.88 + 0.18 * ridge) * taper
		colors[index] = BARK.lerp(WOOD, ridge * 0.74)
	oval(end, Vector3.ONE * (radius * 0.24), WOOD, Vector3.ZERO, 7)

func _leaf(start: Vector3, offset: Vector3, tint: Color) -> void:
	var width := offset.cross(Vector3.UP).normalized() * offset.length() * 0.24
	var ridge := PackedVector3Array()
	for index in 9:
		var along := index / 8.0
		var arch := sin(PI * along)
		var middle := start + offset * along + Vector3.UP * (0.037 * arch)
		ridge.append(middle)
		for side in range(-1, 2):
			var point := middle + width * (side * sin(PI * pow(along, 0.85)))
			point.y += arch * (-0.023 * absi(side) + 0.012 * side * along)
			vertices.append(point)
			normals.append((Vector3.UP + width.normalized() * 0.42 * side - offset.normalized() * 0.19 * cos(PI * along)).normalized())
			colors.append(tint.darkened(0.42 * (1.0 - along) + 0.11 * absi(side)))
			if index > 0 and side > -1:
				var k := vertices.size() - 1
				indices.append_array([k - 4, k - 1, k - 3, k - 3, k - 1, k])
	cord(ridge, 0.0032, Color("bbb45c", 0.10), 4)
