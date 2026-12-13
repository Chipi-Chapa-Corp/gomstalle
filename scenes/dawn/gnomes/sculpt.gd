extends RefCounted

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var fiber := 1.0


func bake() -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return mesh


func _join(first: int, sides: int) -> void:
	for side in sides:
		var left := first + side
		var right := first + (side + 1) % sides
		indices.append_array(PackedInt32Array([left, left + sides, right, right, left + sides, right + sides]))


func lathe(center: Vector3, profile: Array[Vector4], color: Color, sides := 24, rotation := Vector3.ZERO, exponent := 1.0) -> void:
	color.a = minf(color.a, fiber)
	var basis := Basis.from_euler(rotation)
	var first := vertices.size()
	for row in profile.size():
		var ring := profile[row]
		var delta := profile[mini(row + 1, profile.size() - 1)] - profile[maxi(row - 1, 0)]
		for side in sides:
			var angle := TAU * side / sides
			var lateral := sin(angle)
			var forward := cos(angle)
			var point := Vector2(signf(lateral) * pow(absf(lateral), exponent), signf(forward) * pow(absf(forward), exponent))
			var tangent := Vector3(
				ring.x * signf(forward) * pow(absf(forward), 2.0 - exponent), 0, -ring.z * signf(lateral) * pow(absf(lateral), 2.0 - exponent)
			)
			var along := Vector3(delta.x * point.x + delta.w, delta.y, delta.z * point.y)
			var normal := basis * tangent.cross(along).normalized()
			vertices.append(center + basis * Vector3(ring.x * point.x + ring.w, ring.y, ring.z * point.y))
			normals.append(normal)
			colors.append(color.darkened(0.13 * maxf(0, -normal.y)))
		if row > 0:
			_join(first + (row - 1) * sides, sides)


func oval(center: Vector3, size: Vector3, color: Color, rotation := Vector3.ZERO, sides := 12, exponent := 1.0) -> void:
	var profile: Array[Vector4] = []
	var rows := maxi(6, sides / 2)
	for row in rows + 1:
		var angle := PI * (float(row) / rows - 0.5)
		var radius := pow(maxf(0.00001, cos(angle)), exponent)
		profile.append(Vector4(size.x * radius, size.y * signf(angle) * pow(absf(sin(angle)), exponent), size.z * radius, 0))
	lathe(center, profile, color, sides, rotation, exponent)


func fleece(first: int, sides: int, nap: float) -> void:
	var rows := (vertices.size() - first) / sides
	for index in range(first, vertices.size()):
		var point := vertices[index]
		var crimp := sin(point.x * 2.71 + point.z * 1.52) * sin(point.y * 1.74 + point.z * 2.37)
		var curl := cos(point.x * 1.33 - point.y * 2.46 + point.z * 1.19)
		vertices[index] += normals[index] * nap * (0.25 * crimp + 0.14 * curl)
		colors[index] = colors[index].darkened(0.073 * (1.0 - crimp - curl * 0.61))
	_smooth(first, rows, sides)
	for root in range(first + sides, first + (rows - 1) * sides):
		var toss := sin(root * 3.781)
		var length := nap * (0.76 + 0.29 * cos(root * 93.15))
		var normal := normals[root]
		var right := root + 1 if (root + 1 - first) % sides else root + 1 - sides
		var tip := vertices[root].lerp(vertices[right], 0.48) + (normal + Vector3(toss * 0.62, -0.56, 0.15)) * length
		var outer := vertices.size()
		vertices.append(tip)
		normals.append((normal + normals[right]).normalized())
		colors.append(colors[root].lightened(0.056))
		indices.append_array(PackedInt32Array([root, outer, right, right, outer, root]))


func pile(center: Vector3, size: Vector3, color: Color, rotation: Vector3, exponent: float, nap: float) -> void:
	var first := vertices.size()
	oval(center, size, color, rotation, 40, exponent)
	fleece(first, 40, nap)


func cord(path: PackedVector3Array, radius: float, color: Color, sides := 7) -> void:
	color.a = minf(color.a, fiber)
	var radial := Vector3.ZERO
	var closed := path[0].is_equal_approx(path[-1])
	for step in path.size():
		var before := path[step - 1] if step > 0 else (path[-2] if closed else path[0])
		var after := path[step + 1] if step < path.size() - 1 else (path[1] if closed else path[-1])
		var direction := (after - before).normalized()
		if step == 0:
			radial = direction.cross(Vector3.UP if absf(direction.y) < 0.9 else Vector3.RIGHT).normalized()
		var lateral := direction.cross(radial).normalized()
		radial = lateral.cross(direction)
		for side in sides:
			var angle := TAU * side / sides
			var normal := radial * cos(angle) + lateral * sin(angle)
			vertices.append(path[step] + normal * radius)
			normals.append(normal)
			colors.append(color)
		if step > 0:
			_join(vertices.size() - 2 * sides, sides)


func rim(center: Vector3, width: float, depth: float, radius: float, color: Color) -> void:
	var path := PackedVector3Array()
	for side in 33:
		var angle := TAU * side / 32 + PI
		path.append(center + Vector3(width * sin(angle), 0, depth * cos(angle)))
	cord(path, radius, color, 8)


func lock(start: Vector3, bend: Vector3, end: Vector3, width: float, depth: float, color: Color, rows := 9, taper := 0.0) -> void:
	const SIDES := 10
	var first := vertices.size()
	color.a = minf(color.a, fiber)
	for row in rows + 1:
		var phase := float(row) / rows
		var left := start.lerp(bend, phase)
		var right := bend.lerp(end, phase)
		var point := left.lerp(right, phase)
		var axis := (right - left).normalized()
		var lateral := axis.cross(Vector3.BACK).normalized()
		var front := axis.cross(lateral)
		var spindle := pow(maxf(0.001, sin(PI * pow(phase, 0.72))), 0.76)
		var radius := lerpf(spindle, sqrt(smoothstep(0.0, 0.14, phase)) * pow(maxf(0.001, 1.0 - phase), 0.62), taper)
		for side in SIDES:
			var angle := TAU * side / SIDES
			var offset := width * cos(angle) * lateral + depth * sin(angle) * front
			vertices.append(point + offset * radius)
			colors.append(color.darkened(0.18 * (1.0 - phase) * (1.0 - phase)))
		if row > 0:
			_join(first + (row - 1) * SIDES, SIDES)
	_smooth(first, rows + 1, SIDES)


func _smooth(first: int, rows: int, sides: int) -> void:
	normals.resize(vertices.size())
	for row in rows:
		for side in sides:
			var base := first + row * sides
			var across := vertices[base + (side + 1) % sides] - vertices[base + (side + sides - 1) % sides]
			var along := vertices[first + mini(row + 1, rows - 1) * sides + side] - vertices[first + maxi(row - 1, 0) * sides + side]
			normals[base + side] = across.cross(along).normalized()


func drape(profile: Array[Vector4], color: Color, folds: int, depth: float, piping: Color, waist := 0.93) -> void:
	var first := vertices.size()
	var sides := folds * 6
	lathe(Vector3.ZERO, profile, color, sides)
	for row in profile.size():
		var ring := profile[row]
		var level := inverse_lerp(profile[0].y, profile[-1].y, ring.y)
		var weight := depth * (1.0 - smoothstep(0.06, waist, level))
		for side in sides:
			var index := first + row * sides + side
			var angle := TAU * side / sides
			var phase := angle * folds + level * 1.3 + 0.38 * sin(3.0 * angle)
			var tuck := sin(phase) * 0.66 + 0.24 * cos(2 * phase)
			var crest := weight * tuck
			vertices[index] += Vector3(
				crest * sin(angle), weight * (0.47 * sin(3.0 * angle) + 0.4 * cos(2 * angle) + 0.24 * tuck), crest * cos(angle)
			)
			var dye := piping if row == 2 else color
			colors[index] = dye.darkened(0.24 * maxf(0.0, -tuck) + 0.08 * level)
	_smooth(first, profile.size(), sides)
