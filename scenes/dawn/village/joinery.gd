extends RefCounted

const Stains := preload("res://scenes/dawn/materials/stains.gd")

enum { MATTE, TIMBER, BARK, GLOW, METAL, STONE, LINEN, LEAF, PLANK, CABLE, ENAMEL }
const FINISH := [0.0, 1.0 / 3.0, 2.0 / 3.0, 1.0, 0.49, 0.84, 0.22, 0.1, 0.28, 0.155, 0.425]
const EDGES := [
	Vector3(0.2, 0, 1), Vector3(1, 0, 0.2), Vector3(1, 0, -0.2), Vector3(0.2, 0, -1),
	Vector3(-0.2, 0, -1), Vector3(-1, 0, -0.2), Vector3(-1, 0, 0.2), Vector3(-0.2, 0, 1)
]
const LEAF_FACES: Array[int] = [0, 1, 5, 1, 2, 5, 2, 6, 5, 0, 5, 3, 3, 5, 4, 4, 5, 6]

var frame := Transform3D.IDENTITY
var board_finish := TIMBER
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var coordinates := PackedVector2Array()
var growth := PackedVector2Array()
var indices := PackedInt32Array()

func bake() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = coordinates
	if not growth.is_empty():
		arrays[Mesh.ARRAY_TEX_UV2] = growth
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := ShaderMaterial.new()
	material.shader = preload("res://scenes/dawn/village/grain.gdshader")
	Stains.soak(material)
	mesh.surface_set_material(0, material)
	return mesh

func vertex(point: Vector3, normal: Vector3, tint: Color, uv: Vector2, axis := Vector2.ZERO) -> void:
	vertices.append(frame * point)
	normals.append((frame.basis * normal).normalized())
	colors.append(tint)
	coordinates.append(uv)
	if board_finish == PLANK:
		growth.append(axis)

func strip(segments: int, from_pole := false, to_pole := false) -> void:
	var last := vertices.size() - segments - 1
	for index in range(last, last + segments):
		var first := index - segments - 1
		if not to_pole:
			indices.append(first)
			indices.append(index)
			indices.append(index + 1)
		if not from_pole:
			indices.append(first)
			indices.append(index + 1)
			indices.append(first + 1)

func _caps(first: int, last: int, sides: int) -> void:
	for index in range(1, sides - 1):
		indices.append(first)
		indices.append(first + index)
		indices.append(first + index + 1)
		indices.append(last)
		indices.append(last + index + 1)
		indices.append(last + index)

func block(center: Vector3, size: Vector3, color: Color, axes := Basis.IDENTITY, top_scale := 1.0, finish := TIMBER) -> void:
	var half := size * 0.5
	var bevel := minf(0.028, minf(minf(half.x, half.y), half.z) * 0.3)
	var corners: Array[Vector2] = [
		Vector2(half.x - bevel, half.z), Vector2(half.x, half.z - bevel),
		Vector2(half.x, -half.z + bevel), Vector2(half.x - bevel, -half.z),
		Vector2(-half.x + bevel, -half.z), Vector2(-half.x, -half.z + bevel),
		Vector2(-half.x, half.z - bevel), Vector2(-half.x + bevel, half.z)
	]
	var start := vertices.size()
	var surface := board_finish if finish == TIMBER else finish
	var tint := Color(color, FINISH[surface])
	var seed := center.dot(Vector3(4.7, 1.3, 5.1))
	var length_axis := size.max_axis_index()
	var width_axis := (length_axis + 1) % 3
	var depth_axis := (length_axis + 2) % 3
	if size[depth_axis] > size[width_axis]:
		width_axis = depth_axis
		depth_axis = (length_axis + 1) % 3
	var distances := PackedFloat64Array([seed])
	if surface != PLANK:
		for index in range(1, 9):
			distances.append(distances[index - 1] + corners[index % 8].distance_to(corners[index - 1]))
	for row in 4:
		var side := -1.0 if row < 2 else 1.0
		var cap := row == 0 or row == 3
		var height := side * (half.y if cap else half.y - bevel)
		var shade := tint.lightened(0.06) if cap else tint
		var scale := top_scale if row > 1 else 1.0
		for index in 9:
			var corner: Vector2 = corners[index % 8]
			var point := Vector3(corner.x * scale, height, corner.y)
			var normal: Vector3 = EDGES[index % 8]
			if cap:
				point -= normal.sign() * bevel * 0.66
				normal = Vector3.UP * side
			if surface == PLANK:
				var section := Vector2(point[width_axis], point[depth_axis])
				vertex(center + axes * point, axes * normal, shade, section, Vector2(point[length_axis], seed))
			else:
				vertex(center + axes * point, axes * normal, shade, Vector2(distances[index], height + seed))
		if row > 0:
			strip(8)
	_caps(start, start + 27, 8)

func beam(start: Vector3, end: Vector3, width: float, depth: float, color: Color, front := Vector3.BACK, finish := TIMBER) -> void:
	var axis := (end - start).normalized()
	var right := axis.cross(front).normalized()
	block((start + end) * 0.5, Vector3(width, start.distance_to(end), depth), color, Basis(right, axis, right.cross(axis)), 1.0, finish)

func rod(start: Vector3, end: Vector3, radius: float, color: Color, taper := 1.0, sides := 8, finish := MATTE) -> void:
	var axis := (end - start).normalized()
	var right := axis.cross(Vector3.BACK if absf(axis.z) < 0.95 else Vector3.UP).normalized()
	var front := right.cross(axis)
	var first := vertices.size()
	var tint := Color(color, FINISH[finish])
	var length := start.distance_to(end)
	for row in 2:
		for index in sides + 1:
			var angle := TAU * index / sides
			var normal := right * sin(angle) + front * cos(angle)
			var point := start + normal * radius if row == 0 else end + normal * radius * taper
			vertex(point, normal, tint, Vector2(angle * radius, row * length))
	strip(sides)
	_caps(first, first + sides + 1, sides)

func oval(center: Vector3, scale: Vector3, color: Color, axes := Basis.IDENTITY, segments := 8, finish := MATTE) -> void:
	var rows := segments >> 1
	for row in rows + 1:
		var arc := PI * (float(row) / rows - 0.5)
		var tint := Color(color.darkened(0.19 * (1.0 - sin(arc))), FINISH[finish])
		for index in segments + 1:
			var angle := TAU * index / segments
			var normal := Vector3(cos(arc) * sin(angle), sin(arc), cos(arc) * cos(angle))
			vertex(center + axes * (normal * scale), axes * normal, tint, Vector2(angle, arc))
		if row > 0:
			strip(segments, row == 1, row == rows)

func leaf(root: Vector3, tip: Vector3, width: float, color: Color, outward: Vector3) -> void:
	var first := vertices.size()
	var length := tip - root
	var side := length.cross(outward).normalized()
	var normal := side.cross(length).normalized()
	var shade := Color(color, FINISH[LEAF])
	vertex(root, normal, shade.darkened(0.35), Vector2.ZERO)
	for direction: int in [-1, 1]:
		var edge := side * direction
		vertex(root + length * 0.32 + edge * width, (normal + edge * 0.55).normalized(), shade, Vector2(direction, 0.32))
		vertex(root + length * 0.73 + edge * width * 0.8, (normal + edge * 0.36).normalized(), shade, Vector2(direction, 0.73))
	vertex(root + length * 0.51 + normal * width * 0.6, normal, shade.lightened(0.12), Vector2(0, 0.51))
	vertex(tip, normal, shade.lightened(0.05), Vector2.DOWN)
	for index in LEAF_FACES:
		indices.append(first + index)

func limb(points: Array[Vector4], color: Color, segments: int, finish := BARK) -> void:
	var right := Vector3.RIGHT if absf(points[0].x - points[1].x) < absf(points[0].y - points[1].y) else Vector3.UP
	var distance := 0.0
	var previous := Vector3(points[0].x, points[0].y, points[0].z)
	for row in (points.size() - 1) * 4 + 1:
		var index := mini(row >> 2, points.size() - 2)
		var progress := row * 0.25 - index
		var before := points[maxi(index - 1, 0)]
		var after := points[mini(index + 2, points.size() - 1)]
		var point := points[index].cubic_interpolate(points[index + 1], before, after, progress)
		var next := points[index].cubic_interpolate(points[index + 1], before, after, progress + 0.01)
		var center := Vector3(point.x, point.y, point.z)
		var axis := (Vector3(next.x, next.y, next.z) - center).normalized()
		var front := right.cross(axis).normalized()
		right = axis.cross(front)
		distance += center.distance_to(previous)
		previous = center
		for corner in segments + 1:
			var angle := TAU * corner / segments
			var twist := angle + row * 0.023 + sin(0.14 * row + angle * 3.0) * 0.045
			var normal := right * sin(twist) + front * cos(twist)
			var flute := sin(angle * 7.0) + cos(angle * 5.0 + row * 0.1) + sin(angle * 11.0 + 1.4)
			var ridge := 0.03 * flute + (0.022 if corner % 2 == 0 else -0.022)
			var tint := Color(color.darkened(0.09 - 2.0 * ridge), FINISH[finish])
			var grain := Vector2(angle * points[0].w * 0.8, distance)
			var surface := center + normal * point.w * (1.0 + ridge)
			if finish == PLANK:
				vertex(surface, normal, tint, Vector2(grain.x, 0), Vector2(distance, points[0].x))
			else:
				vertex(surface, normal, tint, grain)
		if row > 0:
			strip(segments)
