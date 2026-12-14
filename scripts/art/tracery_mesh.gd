extends SceneTree

const GOLD := Color("edbd68")
const BRASS := Color("b58042")
const COPPER := Color("bc6a3c")
const IRON := Color("404454")
const LEAD := Color("242738")
const SHADE := Color("31313e")
const STONE := Color("8b8890")
const CHALK := Color("aaa199")
const OAK := Color("633831")
const WALNUT := Color("3c2529")
const PARCHMENT := Color("e4c898")
const ACCENTS := [GOLD, BRASS, COPPER, IRON]

var frame := Transform3D.IDENTITY
var surface := SurfaceTool.new()
var material := ShaderMaterial.new()
var tabletop := false

func _init() -> void:
	material.shader = preload("res://assets/castle/tracery/enamel.gdshader")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish(parent: Node3D, title: String, distance: float = 43.0) -> MeshInstance3D:
	surface.index()
	var arrays := surface.commit_to_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bounds := AABB(vertices[0], Vector3.ZERO)
	for vertex in vertices:
		bounds = bounds.expand(vertex)
	var center := bounds.get_center()
	for index in vertices.size():
		vertices[index] -= center
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	mesh.surface_set_material(0, material)
	var visual := MeshInstance3D.new()
	visual.name = title
	visual.mesh = mesh
	visual.position = center
	visual.visibility_range_end = distance
	visual.visibility_range_end_margin = 3.0
	visual.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(visual)
	surface.clear()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	frame = Transform3D.IDENTITY
	tabletop = false
	return visual

func face(points: PackedVector3Array, tint: Color, glow: float = 0.0) -> void:
	var normal := (points[1] - points[0]).cross(points[2] - points[0]).normalized()
	surface.set_normal((frame.basis * normal).normalized())
	var pigment := tint.srgb_to_linear()
	pigment.a = 0.0 if tabletop else 1.0
	surface.set_color(pigment)
	surface.set_uv(Vector2(0.86 if tint in ACCENTS else 0.0, glow))
	for index in range(2, points.size()):
		surface.add_vertex(frame * points[0])
		surface.add_vertex(frame * points[index])
		surface.add_vertex(frame * points[index - 1])

func panel(outline: PackedVector2Array, front: float, depth: float, tint: Color, bevel: float = 0.0) -> void:
	var outside := PackedVector3Array()
	var inset := PackedVector3Array()
	var back := PackedVector3Array()
	for index in outline.size():
		var point := outline[index]
		var across := point.direction_to(outline[index - 1]) + point.direction_to(outline[(index + 1) % outline.size()])
		var inner := point + across * bevel
		outside.append(Vector3(point.x, point.y, front - bevel))
		inset.append(Vector3(inner.x, inner.y, front))
		back.append(Vector3(point.x, point.y, front - depth))
	face(inset, tint)
	for index in outside.size():
		var previous := index - 1
		if bevel > 0.0:
			face([outside[previous], outside[index], inset[index], inset[previous]], tint.lightened(0.08))
		if depth > bevel:
			face([back[previous], back[index], outside[index], outside[previous]], tint)
	if depth > bevel:
		back.reverse()
		face(back, tint)

func box(center: Vector3, size: Vector3, tint: Color, bevel: float = 0.0) -> void:
	var low := center - size * 0.5
	var high := center + size * 0.5
	panel([Vector2(low.x, low.y), Vector2(high.x, low.y), Vector2(high.x, high.y), Vector2(low.x, high.y)], high.z, size.z, tint, bevel)

func shaft(center: Vector3, radius: float, height: float, tint: Color, sides: int = 8, top: float = -1.0, glow: float = 0.0) -> void:
	var bottom := PackedVector3Array()
	var crown := PackedVector3Array()
	for index in sides:
		var angle := (index + 0.5) * TAU / sides
		var direction := Vector3(cos(angle), 0, sin(angle))
		bottom.append(center + direction * radius - Vector3.UP * height * 0.5)
		crown.append(center + direction * (radius if top < 0.0 else top) + Vector3.UP * height * 0.5)
	for index in sides:
		face([bottom[index - 1], crown[index - 1], crown[index], bottom[index]], tint, glow)
	face(bottom, tint, glow)
	crown.reverse()
	face(crown, tint, glow)

func rod(start: Vector3, end: Vector3, radius: float, tint: Color, sides: int = 6, glow: float = 0.0) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Quaternion(Vector3.UP, start.direction_to(end))), (start + end) / 2.0)
	shaft(Vector3.ZERO, radius, start.distance_to(end), tint, sides, -1.0, glow)
	frame = saved

func ring(center: Vector3, radius: float, width: float, tint: Color, sides: int = 32, glow: float = 0.0, offset: float = 0.0) -> void:
	for index in sides:
		var first := Vector3(cos(index * TAU / sides + offset), 0, sin(index * TAU / sides + offset))
		var second := first.rotated(Vector3.UP, -TAU / sides)
		face([center + first * (radius - width), center + second * (radius - width), center + second * radius, center + first * radius], tint, glow)

func star(center: Vector3, radius: float, inner: float, tint: Color, points: int = 8, glow: float = 0.0) -> void:
	for index in points:
		var direction := Vector3.RIGHT.rotated(Vector3.UP, TAU * index / points)
		face([center, center + direction.rotated(Vector3.UP, -PI / points) * inner, center + direction * radius, center + direction.rotated(Vector3.UP, PI / points) * inner], tint, glow)
