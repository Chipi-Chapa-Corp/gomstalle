extends RefCounted

enum Style { RED_CAP, FOREST_SCOUT, ROYAL_BLUE, OCHRE_TRAPPER, VIOLET_WITCH }

const BRIM := Vector3(0.0, 1.76007, -0.02632)
const TIP := Vector3(0.065, 2.18207, -0.22132)
const STYLES: Array[Dictionary] = [
	{"name": "Red Cap", "hat": Color("d93232"), "band": Color("f0d7a8"), "pompom": Color("fff4dc"), "puff": 1.0, "coat": Color("9cd79c")},
	{"name": "Forest Green Scout", "hat": Color("299857"), "band": Color("d6a447"), "pompom": Color("c7e89e"), "puff": 0.82, "coat": Color("84c49d")},
	{"name": "Royal Blue Pompom", "hat": Color("306dda"), "band": Color("ffd452"), "pompom": Color("ffe175"), "puff": 1.95, "coat": Color("8eafe9")},
	{"name": "Ochre Trapper", "hat": Color("e09c2e"), "band": Color("804826"), "pompom": Color("f5d293"), "puff": 1.05, "coat": Color("e6ad76")},
	{"name": "Violet Witch", "hat": Color("8740d6"), "band": Color("66329b"), "pompom": Color("d8a6ff"), "puff": 0.80, "coat": Color("bd98dd")},
]

static var _variants: Dictionary[int, Array] = {}

var _crown: MeshInstance3D
var _trim: MeshInstance3D
var _coat: MeshInstance3D
var _base_crown: ArrayMesh
var _base_trim: ArrayMesh

func _init(skeleton: Skeleton3D) -> void:
	_crown = skeleton.get_node("Gnome_Hat")
	_trim = skeleton.get_node("Gnome_HatTrim")
	_coat = skeleton.get_node("Male_Peasant_Body")
	_base_crown = _crown.mesh
	_base_trim = _trim.mesh

func fit(index: int) -> void:
	if not _variants.has(index):
		var coat := _coat.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		coat.albedo_color = STYLES[index]["coat"]
		_variants[index] = [_shape(_base_crown, index, false), _shape(_base_trim, index, true), coat]
	var outfit: Array = _variants[index]
	_crown.mesh = outfit[0]
	_trim.mesh = outfit[1]
	_coat.material_override = outfit[2]

func _shape(source: ArrayMesh, index: int, trim: bool) -> ArrayMesh:
	var arrays := source.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors := PackedColorArray()
	var style: Dictionary = STYLES[index]
	var tip := _profile(TIP, index)
	for vertex_index in vertices.size():
		var vertex := vertices[vertex_index]
		var color: Color = style["hat"]
		if not trim:
			vertices[vertex_index] = _profile(vertex, index)
		elif vertex.y > 2.0:
			vertices[vertex_index] = tip + (vertex - TIP) * float(style["puff"])
			color = style["pompom"]
		else:
			var offset := vertex - BRIM
			var edge := smoothstep(0.145, 0.18, Vector2(offset.x, offset.z).length())
			color = style["band"]
			if index == Style.VIOLET_WITCH:
				vertex += Vector3(offset.x, 0.0, offset.z) * edge * 0.38
				vertex.y += edge * (offset.x * 0.09 + offset.z * 0.19 + 0.005) + 0.035 * smoothstep(-0.04, 0.16, offset.z)
				var seam := smoothstep(0.86, 1.0, edge) * smoothstep(-0.01, 0.01, offset.y)
				color = color.lerp(style["pompom"], seam * 0.78)
			elif index == Style.OCHRE_TRAPPER:
				var flap := smoothstep(0.115, 0.16, absf(offset.x)) * (1.0 - smoothstep(-0.02, 0.02, offset.y))
				flap *= 1.0 - smoothstep(0.0, 0.11, offset.z)
				vertex.y += offset.y * 0.82 - flap * 0.14 + 0.033 * smoothstep(-0.04, 0.16, offset.z)
				vertex.x *= 1.0 + flap * 0.16
				color = color.lerp(style["pompom"], smoothstep(0.008, 0.02, offset.y) * 0.62)
			vertices[vertex_index] = vertex
		colors.append(color.srgb_to_linear())
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	var shaped := ArrayMesh.new()
	shaped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var surface := SurfaceTool.new()
	surface.create_from(shaped, 0)
	surface.generate_normals()
	var felt := StandardMaterial3D.new()
	felt.vertex_color_use_as_albedo = true
	felt.roughness = 0.86
	surface.set_material(felt)
	return surface.commit()

func _profile(vertex: Vector3, index: int) -> Vector3:
	var height := clampf(inverse_lerp(BRIM.y, TIP.y, vertex.y), 0.0, 1.0)
	var bend := height * height
	var center := BRIM.lerp(TIP, bend)
	var radial := Vector3(vertex.x - center.x, 0.0, vertex.z - center.z)
	match index:
		Style.FOREST_SCOUT:
			vertex += Vector3(-0.315, -0.185, -0.025) * bend
		Style.ROYAL_BLUE:
			vertex += radial * sin(height * PI) * 0.46
			vertex += Vector3(0.08, -0.12, 0.14) * bend
		Style.OCHRE_TRAPPER:
			vertex += radial * height * 1.28
			vertex += Vector3(-0.065 * bend, -0.21 * height, 0.175 * bend)
		Style.VIOLET_WITCH:
			vertex += radial * height * 0.5
			vertex.x += 0.125 * bend - 0.07 * sin(PI * height)
			vertex.y -= 0.095 * height
			vertex.z += 0.11 * bend
	return vertex
