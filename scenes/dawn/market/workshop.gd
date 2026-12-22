extends RefCounted

const Grain := preload("res://scenes/dawn/market/grain.gdshader")
const WOOD := 0.0
const LINEN := 0.2
const BRASS := 0.4
const MATTE := 0.6
const GLASS := 0.8
const TAPESTRY := 1.0

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _edges := PackedVector2Array()
var _indices := PackedInt32Array()
var _random := RandomNumberGenerator.new()


func _init() -> void:
	_random.seed = 9341


func finish(parent: Node3D, label: String, layers := 1) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_TEX_UV2] = _edges
	arrays[Mesh.ARRAY_INDEX] = _indices
	var material := ShaderMaterial.new()
	material.shader = Grain
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var model := MeshInstance3D.new()
	model.name = label
	model.layers = layers
	model.mesh = mesh
	model.material_override = material
	parent.add_child(model)


func _tone(color: Color, spread := 0.09) -> Color:
	return color.lightened(_random.randf_range(0.0, spread)) if _random.randf() > 0.5 else color.darkened(_random.randf_range(0.0, spread * 1.6))

func _sheet(columns: int, rows: int, from: float, to: float, shape: Callable, tint: Color, finish_type := LINEN) -> void:
	const NUDGE := 0.004
	var first := _points.size()
	for row in rows + 1:
		for column in columns + 1:
			var across := lerpf(from, to, column / float(columns))
			var along := row / float(rows)
			var point: Vector3 = shape.call(across, along)
			var right: Vector3 = shape.call(across + NUDGE, along) - shape.call(across - NUDGE, along)
			var down: Vector3 = shape.call(across, minf(along + NUDGE, 1.0)) - shape.call(across, maxf(along - NUDGE, 0.0))
			_vertex(point, down.cross(right).normalized(), Color(tint, finish_type), Vector2(point.x, point.z + point.y))
	for row in rows:
		for column in columns:
			var corner := first + row * (columns + 1) + column
			_indices.append_array(PackedInt32Array([corner, corner + columns + 1, corner + 1, corner + 1, corner + columns + 1, corner + columns + 2]))

func _bow(from: Vector3, to: Vector3, belly: Vector3, thick: float, tint: Color) -> void:
	var path := PackedVector3Array()
	for step in 11:
		var share := step / 10.0
		path.append(from.lerp(to, share) + belly * sin(PI * share))
	cord(path, thick, tint, WOOD, 9)


func _vertex(
	point: Vector3, normal: Vector3, tint: Color, uv: Vector2, edge := Vector2.ZERO
) -> void:
	_points.append(point)
	_normals.append(normal)
	_colors.append(tint)
	_uvs.append(uv)
	_edges.append(edge)


func _join(first: int, count: int) -> void:
	for side in count:
		var current := first + side
		var next := first + (side + 1) % count
		_indices.append(current)
		_indices.append(current + count)
		_indices.append(next)
		_indices.append(next)
		_indices.append(current + count)
		_indices.append(next + count)


func panel(
	corner: Vector3,
	across: Vector3,
	down: Vector3,
	opposite: Vector3,
	color: Color,
	finish_type := LINEN
) -> void:
	var first := _points.size()
	var normal := (opposite - corner).cross(down - across).normalized()
	var tint := Color(color, finish_type)
	var size := Vector2(corner.distance_to(across), corner.distance_to(down))
	_vertex(corner, normal, tint, Vector2.ZERO)
	_vertex(across, normal, tint, Vector2(size.x, 0))
	_vertex(down, normal, tint, Vector2(0, size.y))
	_vertex(opposite, normal, tint, size)
	_indices.append_array(
		PackedInt32Array([first, first + 2, first + 1, first + 1, first + 2, first + 3])
	)


func board(
	center: Vector3,
	size: Vector3,
	color: Color,
	bevel := 0.014,
	pose := Basis.IDENTITY,
	finish_type := WOOD
) -> void:
	var axis := size.max_axis_index()
	var width := (axis + 1) % 3
	var depth := (axis + 2) % 3
	var extent := size[axis] * 0.5
	var cross_section := Vector2(size[width], size[depth]) * 0.5
	var rim := minf(bevel, minf(cross_section.x, cross_section.y) * 0.84)
	var shoulder := cross_section - Vector2.ONE * rim
	var direction := pose[axis]
	var offset := _random.randf_range(0.0, 100.0)
	var count := 12
	var first := _points.size()
	for section in 4:
		var outer := section == 0 or section == 3
		var scale_factor := 0.36 if outer else 1.0
		var side := -1.0 if section < 2 else 1.0
		var distance := side * (extent - (0.0 if outer else rim))
		var tip := direction * side
		for index in count:
			var quadrant := floorf(index / 3.0)
			var angle := (quadrant + float(index % 3) * 0.5) * PI * 0.5
			var plane := Vector2.from_angle(angle)
			var corner := Vector2.from_angle((quadrant + 0.5) * PI * 0.5).sign()
			var radial := pose[width] * plane.x + pose[depth] * plane.y
			var normal := (radial * 0.42 + tip).normalized() if outer else radial
			var wear := 0.84 + 0.22 * sin(offset + quadrant + side)
			var vertex := corner * shoulder + plane * rim * scale_factor * wear
			var location := (
				center + distance * direction + vertex.x * pose[width] + vertex.y * pose[depth]
			)
			var tint := color.lightened(0.074) if outer or index % 3 == 1 else color
			var uv := Vector2(distance + offset * 0.34, vertex.x + vertex.y + offset)
			var edge := Vector2(distance / extent, cos(quadrant * PI))
			_vertex(location, normal, Color(tint, finish_type), uv, edge)
		if section > 0:
			_join(first + (section - 1) * count, count)
	for index in range(1, count - 1):
		var end := first + count * 3
		_indices.append_array(
			PackedInt32Array(
				[first, first + index, first + index + 1, end, end + index + 1, end + index]
			)
		)


func lathe(
	center: Vector3,
	profile: Array[Vector3],
	color: Color,
	pose := Basis.IDENTITY,
	finish_type := MATTE,
	sides := 16
) -> void:
	var first := _points.size()
	var tint := Color(color, finish_type)
	var normal_pose := pose.inverse().transposed()
	for section in profile.size():
		var lower := profile[maxi(section - 1, 0)]
		var upper := profile[mini(section + 1, profile.size() - 1)]
		var slope := Vector2(upper.y - lower.y, lower.x - upper.x).normalized()
		var point := profile[section]
		for step in sides:
			var angle := TAU * step / sides
			var radial := Vector3(sin(angle), 0.0, cos(angle))
			var vertex := radial * point.x + Vector3(point.z, point.y, 0)
			var normal := radial * slope.x + Vector3.UP * slope.y
			_vertex(
				center + pose * vertex,
				(normal_pose * normal).normalized(),
				tint,
				Vector2(point.y, point.x * angle)
			)
		if section > 0:
			_join(first + (section - 1) * sides, sides)


func spindle(
	center: Vector3,
	radius: float,
	height: float,
	color: Color,
	pose := Basis.IDENTITY,
	finish_type := MATTE,
	sides := 12
) -> void:
	var half := height * 0.5
	var edge := minf(radius * 0.18, half * 0.36)
	lathe(
		center,
		[
			Vector3(0, -half, 0),
			Vector3(radius - edge, -half, 0),
			Vector3(radius, -half + edge, 0),
			Vector3(radius, half - edge, 0),
			Vector3(radius - edge, half, 0),
			Vector3(0, half, 0)
		],
		color,
		pose,
		finish_type,
		sides
	)


func rod(
	start: Vector3, end: Vector3, radius: float, color: Color, finish_type := MATTE, sides := 8
) -> void:
	var alignment := Basis(Quaternion(Vector3.UP, start.direction_to(end)))
	spindle(
		(start + end) * 0.5, radius, start.distance_to(end), color, alignment, finish_type, sides
	)


func cord(
	path: PackedVector3Array, radius: float, color: Color, finish_type := LINEN, sides := 6
) -> void:
	var first := _points.size()
	var forward := path[0].direction_to(path[1])
	var frame := Basis(Quaternion(Vector3.UP, forward))
	var length := 0.0
	for index in path.size():
		var before := path[maxi(index - 1, 0)]
		var after := path[mini(index + 1, path.size() - 1)]
		var tangent := before.direction_to(after)
		frame = Basis(Quaternion(forward, tangent)) * frame
		forward = tangent
		length += path[index].distance_to(before)
		for face in sides:
			var angle := TAU * face / sides
			var normal := frame * Vector3(sin(angle), 0.0, cos(angle))
			_vertex(
				path[index] + radius * normal,
				normal,
				Color(color, finish_type),
				Vector2(length, angle * radius)
			)
		if index > 0:
			_join(first + (index - 1) * sides, sides)


func ring(
	center: Vector3,
	radius: float,
	gauge: float,
	color: Color,
	pose := Basis.IDENTITY,
	finish_type := BRASS,
	sides := 16
) -> void:
	var path := PackedVector3Array()
	for index in sides + 1:
		var angle := TAU * index / sides
		path.append(center + pose * Vector3(sin(angle), 0, cos(angle)) * radius)
	cord(path, gauge, color, finish_type)


func oval(
	center: Vector3,
	radii: Vector3,
	color: Color,
	pose := Basis.IDENTITY,
	finish_type := MATTE,
	sides := 12
) -> void:
	var profile: Array[Vector3] = []
	for step in 9:
		var angle := -PI * 0.5 + PI * step / 8.0
		profile.append(Vector3(cos(angle) * radii.x, sin(angle) * radii.y, 0))
	lathe(
		center,
		profile,
		color,
		pose.scaled_local(Vector3(1, 1, radii.z / radii.x)),
		finish_type,
		sides
	)
