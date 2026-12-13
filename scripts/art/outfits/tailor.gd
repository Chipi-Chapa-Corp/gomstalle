extends RefCounted

const INK := "211a2b"
const LINING := "301f36"
const BOOT := "563339"
const LEATHER := "995336"
const CARAMEL := "d48b4e"
const BONE := "e8c599"
const IVORY := "ffedc5"
const GOLD := "ffbe5480"
const BRASS := "c47a3880"
const IRON := "40445a80"
const STEEL_BLUE := "4b5c7980"
const STEEL := "8599af80"
const SILVER := "c6dce680"
const EMBER := "ff560c00"
const FIRE := "ffda5c00"
const AQUA := "47f5ef00"
const SIDES := [-1, 1]

var rig: Skeleton3D
var surface := SurfaceTool.new()
var frame := Transform3D.IDENTITY
var cloth := false
var softness := 0.74
var head_scale := Vector3(0.86, 0.84, 0.87)
var complexion := false
var lid_motion: Callable
var expression_motion: Callable
var pupil := Rect2()
var _bones := PackedInt32Array([0, 0, 0, 0])
var _weights := PackedFloat32Array([1, 0, 0, 0])
var _torso := false
var _head := false

func start(skeleton: Skeleton3D) -> void:
	rig = skeleton
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_HALF)

func finish() -> ArrayMesh:
	surface.index()
	var raw := surface.commit()
	var occluders := raw.generate_triangle_mesh()
	var arrays := raw.surface_get_arrays(0)
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var directions := PackedVector3Array()
	for sample in 20:
		var phase := sample * 2.39996323
		var radius := sqrt((sample + 0.5) / 20.0)
		directions.append(Vector3(cos(phase) * radius, sin(phase) * radius, sqrt(1.0 - radius * radius)))
	for index in positions.size():
		var pigment := colors[index]
		if pigment.a < 0.4:
			continue
		var start := positions[index] + normals[index] * 0.003
		var axis := Basis(Quaternion(Vector3.BACK, normals[index]))
		var occlusion := 0.0
		for direction in directions:
			var hit := occluders.intersect_segment(start, start + axis * direction * 0.18)
			if not hit.is_empty():
				occlusion += 1.0 - smoothstep(0.015, 0.18, start.distance_to(hit.position))
		var weight := occlusion / directions.size()
		if is_equal_approx(pigment.a, 191.0 / 255.0):
			weight *= 0.64
		colors[index] = pigment * Color(1.0 - weight * 0.45, 1.0 - weight * 0.53, 1.0 - weight * 0.39)
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh

func bind(bone: String, local := false) -> void:
	_bones[0] = rig.find_bone(bone)
	assert(_bones[0] >= 0)
	_torso = bone == "spine"
	_head = bone == "head"
	cloth = false
	_bones[1] = rig.find_bone("chest") if _torso else 0
	_weights[0] = 1.0
	_weights[1] = 0.0
	frame = Transform3D.IDENTITY
	if local:
		frame = rig.get_bone_global_rest(_bones[0])
		frame.origin *= 100.0

func _vertex(point: Vector3, normal: Vector3, shade: float, dye: Color) -> void:
	var position := frame * point
	if complexion and position.z > 0.0:
		var offset := Vector2(absf(position.x) - 17.4, (position.y - 141) * 1.36)
		var warmth := exp(-offset.length_squared() / 58.0)
		var nose := exp(-Vector2(position.x, (position.y - 139.7) * 1.4).length_squared() / 22.0)
		var shadow := exp(-Vector2(absf(position.x) - 12, (position.y - 153) * 1.38).length_squared() / 97.0)
		dye *= Color(1.0 + 0.08 * warmth - 0.17 * shadow, 1.0 - 0.23 * warmth - 0.13 * nose - 0.27 * shadow, 1.0 - 0.14 * warmth - 0.09 * nose - 0.21 * shadow)
	var facing := (frame.basis * normal).normalized()
	var across := facing.cross(Vector3.UP if absf(facing.y) < 0.975 else Vector3.RIGHT).normalized()
	var motion := Vector2.ZERO
	var gaze := Vector2.ZERO
	var response := expression_motion.is_valid()
	if response or lid_motion.is_valid():
		var deform := expression_motion if response else lid_motion
		var shift: Vector3 = deform.call(position) * head_scale * 0.01
		var tangent := shift.slide(facing)
		if not tangent.is_zero_approx():
			across = tangent.normalized()
		var offset := Vector2(tangent.length(), shift.dot(facing))
		if response:
			gaze = offset
		else:
			motion = offset
		if pupil.has_area():
			gaze = (Vector2(position.x, position.y) - pupil.get_center()) / (pupil.size * 0.5)
	if _head:
		position = Vector3(0, 126, 3) + (position - Vector3(0, 124, 0)) * head_scale
	if _torso:
		_weights[1] = smoothstep(68.0, 103.0, position.y)
		_weights[0] = 1.0 - _weights[1]
	surface.set_bones(_bones)
	surface.set_weights(_weights)
	surface.set_normal(facing)
	surface.set_tangent(Plane(across, 1.0))
	surface.set_custom(0, Color(motion.x, motion.y, gaze.x, gaze.y))
	surface.set_color(Color(dye.r * shade, dye.g * shade, dye.b * shade, dye.a))
	var drape := 0.0
	if cloth:
		drape = smoothstep(115.0, 32.0, position.y)
	elif _torso:
		drape = -smoothstep(65.0, 32.0, position.y) * smoothstep(0.0, -24.0, position.z)
	surface.set_uv(Vector2(drape, position.y * 0.01))
	surface.set_uv2(Vector2(position.x, position.z) * 0.01)
	surface.add_vertex(position * 0.01)

func _triangle(first: Vector3, second: Vector3, third: Vector3, dye: Color, shade := 1.0) -> void:
	var normal := (third - first).cross(second - first).normalized()
	for point in [first, second, third]:
		_vertex(point, normal, shade, dye)

func _quad(first: Vector3, second: Vector3, third: Vector3, fourth: Vector3, dye: Color, lower: float, upper: float, nearby := PackedVector3Array()) -> void:
	var normal := (fourth - second).cross(third - first).normalized()
	var normals := PackedVector3Array([normal, normal, normal, normal])
	for corner in nearby.size():
		if normal.dot(nearby[corner]) > 0.63:
			normals[corner] = normal.lerp(nearby[corner], softness).normalized()
	_vertex(first, normals[0], lower, dye)
	_vertex(second, normals[1], upper, dye)
	_vertex(third, normals[2], upper, dye)
	_vertex(first, normals[0], lower, dye)
	_vertex(third, normals[2], upper, dye)
	_vertex(fourth, normals[3], lower, dye)

func _loft(dye: String, rows: Array[PackedVector3Array], closed: bool, cap: bool) -> void:
	var color := Color(dye)
	var count := rows[0].size()
	var last := rows.size() - 1
	var normals: Array[PackedVector3Array] = []
	for section in rows.size():
		var ring := rows[section]
		var before := rows[maxi(0, section - 1)]
		var after := rows[mini(last, section + 1)]
		var shading := PackedVector3Array()
		for side in count:
			var next := (side + 1) % count if closed else mini(count - 1, side + 1)
			var previous := side - 1 if closed else maxi(0, side - 1)
			shading.append((ring[next] - ring[previous]).cross(after[side] - before[side]).normalized())
		normals.append(shading)
	for section in last:
		var lower := rows[section]
		var upper := rows[section + 1]
		var start := 0.86 + 0.17 * section / last
		var end := 0.86 + 0.17 * (section + 1) / last
		for side in count if closed else count - 1:
			var next := (side + 1) % count
			var corners := PackedVector3Array([normals[section][side], normals[section + 1][side], normals[section + 1][next], normals[section][next]])
			_quad(lower[side], upper[side], upper[next], lower[next], color, start, end, corners)
	if closed and cap:
		for side in range(1, count - 1):
			_triangle(rows[0][0], rows[0][side], rows[0][side + 1], color, 0.78)
			_triangle(rows[last][0], rows[last][side + 1], rows[last][side], color, 1.02)

func turn(dye: String, profile: Array, steps := 14, gap := 0.0, warp := Callable(), cap := true) -> void:
	var rows: Array[PackedVector3Array] = []
	for level: Array in profile:
		var ring := PackedVector3Array()
		var width: float = level[1]
		var depth: float = level[2] if level.size() > 2 else width
		var offset: float = level[3] if level.size() > 3 else 0.0
		var forward: float = level[4] if level.size() > 4 else 0.0
		for side in steps if gap == 0.0 else steps + 1:
			var angle := gap + (TAU - 2.0 * gap) * side / steps
			var point := Vector3(offset + sin(angle) * width, level[0], forward + cos(angle) * depth)
			if warp.is_valid():
				point = warp.call(point, angle)
			ring.append(point)
		rows.append(ring)
	_loft(dye, rows, gap == 0.0, cap)

func oval(dye: String, center: Vector3, radii: Vector3, steps := 10, rings := 6, tilt := 0.0) -> void:
	var profile: Array = []
	for layer in rings + 1:
		var angle := lerpf(-1.43, 1.43, float(layer) / rings)
		profile.append([sin(angle) * radii.y, cos(angle) * radii.x, cos(angle) * radii.z])
	var original := frame
	frame *= Transform3D(Basis(Vector3.BACK, tilt), center)
	turn(dye, profile, steps)
	frame = original

func sweep(dye: String, path: Array, steps := 8, depth := 1.0) -> void:
	var rows: Array[PackedVector3Array] = []
	var points := PackedVector3Array()
	for knot: Array in path:
		points.append(Vector3(knot[0], knot[1], knot[2]))
	var reference := Vector3.BACK
	for index in points.size():
		var axis := (points[mini(index + 1, points.size() - 1)] - points[maxi(index - 1, 0)]).normalized()
		if absf(axis.dot(reference)) > 0.99:
			reference = Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP
		var right := axis.cross(reference).normalized()
		reference = right.cross(axis).normalized()
		var ring := PackedVector3Array()
		for side in steps:
			var angle := TAU * side / steps
			ring.append(points[index] + (right * sin(angle) + reference * cos(angle) * depth) * path[index][3])
		rows.append(ring)
	_loft(dye, rows, true, true)

func flow(dye: String, path: Array, steps := 10, depth := 1.0) -> void:
	var curve: Array = []
	for section in path.size() - 1:
		var before: Array = path[maxi(0, section - 1)]
		var start: Array = path[section]
		var end: Array = path[section + 1]
		var after: Array = path[mini(path.size() - 1, section + 2)]
		for division in 4:
			var point := []
			for axis in 4:
				point.append(cubic_interpolate(start[axis], end[axis], before[axis], after[axis], division * 0.25))
			curve.append(point)
	curve.append(path.back())
	sweep(dye, curve, steps, depth)

func star(center: Vector3, radius: float, jewel: String) -> void:
	var outline: Array = []
	for index in 16:
		var angle := TAU * index / 16
		var reach: float = radius * [1.0, 0.29, 0.53, 0.29][index % 4]
		outline.append([center.x + cos(angle) * reach, center.y + sin(angle) * reach * 1.12])
	plate(GOLD, outline, center.z, radius * 0.48, 0.25)
	gem(jewel, center, radius * 0.28, radius * 0.4)

func plate(dye: String, outline: Array, front: float, thickness: float, bevel := 0.09) -> void:
	var path := PackedVector2Array()
	var center := Vector2.ZERO
	for corner: Array in outline:
		var point := Vector2(corner[0], corner[1])
		path.append(point)
		center += point
	if Geometry2D.is_polygon_clockwise(path):
		path.reverse()
	center /= path.size()
	var faces := Geometry2D.triangulate_polygon(path)
	assert(not faces.is_empty(), "Invalid outline " + str(outline))
	var outside := PackedVector3Array()
	var inset := PackedVector3Array()
	var rear := PackedVector3Array()
	for corner in path:
		var edge := corner.lerp(center, bevel)
		rear.append(Vector3(corner.x, corner.y, front - thickness))
		outside.append(Vector3(corner.x, corner.y, front - thickness * 0.32))
		inset.append(Vector3(edge.x, edge.y, front))
	var color := Color(dye)
	for index in path.size():
		var next := (index + 1) % path.size()
		_quad(rear[index], outside[index], outside[next], rear[next], color, 0.66, 0.91)
		_quad(outside[index], inset[index], inset[next], outside[next], color, 0.91, 1.08)
	for index in range(0, faces.size(), 3):
		var first := faces[index]
		var second := faces[index + 1]
		var third := faces[index + 2]
		_triangle(inset[first], inset[third], inset[second], color)
		_triangle(rear[first], rear[second], rear[third], color, 0.75)

func gem(dye: String, center: Vector3, width: float, height: float) -> void:
	turn(dye, [[center.y - height, 0.2, 0.2, center.x, center.z], [center.y, width, width * 0.7, center.x, center.z], [center.y + height, 0.2, 0.2, center.x, center.z]], 6)
