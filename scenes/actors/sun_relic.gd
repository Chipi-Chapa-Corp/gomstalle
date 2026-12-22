extends RefCounted

const SIDES := 10
const LENGTH := 0.72
const HELD_SCALE := 0.22 / LENGTH
const AMBER := ["ffb530", "e2640e", "ffdc70", "eb8212", "ffbf49"]
const BRASS := Color("bc7931")
const RIDGE := Color("f6c469")
const SHADOW := Color("63361d")
const ENAMEL := Color("278b83")

static var _mesh: ArrayMesh

static func mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var jewel := SurfaceTool.new()
	jewel.begin(Mesh.PRIMITIVE_TRIANGLES)
	jewel.set_material(_material(true))
	var bezel := SurfaceTool.new()
	bezel.begin(Mesh.PRIMITIVE_TRIANGLES)
	bezel.set_material(_material(false))
	for side in SIDES:
		var facet := Color(AMBER[side % AMBER.size()])
		var offset := float(side) + 0.34
		var foot := _point(side, 0.146, -0.164)
		var adjacent := _point(side + 1, 0.146, -0.164)
		var shoulder := _point(offset, 0.210, 0.105)
		var rim := _point(offset + 1.0, 0.210, 0.105)
		var tip := Vector3.UP * LENGTH * 0.5
		_face(jewel, foot, adjacent, rim, facet.darkened(0.24))
		_face(jewel, foot, rim, shoulder, facet)
		_face(jewel, shoulder, rim, tip, Color(AMBER[(side + 2) % AMBER.size()]))
		if side % 2 == 0:
			_claw(bezel, side)
	_band(bezel, Vector2(0.0, -0.36), Vector2(0.138, -0.36), SHADOW)
	_band(bezel, Vector2(0.138, -0.36), Vector2(0.144, -0.332), RIDGE)
	_band(bezel, Vector2(0.144, -0.332), Vector2(0.118, -0.307), BRASS)
	_band(bezel, Vector2(0.118, -0.307), Vector2(0.144, -0.26), SHADOW)
	_band(bezel, Vector2(0.144, -0.26), Vector2(0.19, -0.225), BRASS)
	_band(bezel, Vector2(0.19, -0.225), Vector2(0.19, -0.208), RIDGE)
	_band(bezel, Vector2(0.19, -0.208), Vector2(0.183, -0.174), ENAMEL)
	_band(bezel, Vector2(0.183, -0.174), Vector2(0.192, -0.166), BRASS)
	_band(bezel, Vector2(0.192, -0.166), Vector2(0.192, -0.145), RIDGE)
	_band(bezel, Vector2(0.192, -0.145), Vector2(0.0, -0.145), SHADOW)
	_mesh = jewel.commit()
	bezel.commit(_mesh)
	return _mesh

static func _material(luminous: bool) -> StandardMaterial3D:
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.vertex_color_is_srgb = true
	finish.roughness = 0.26 if luminous else 0.38
	finish.metallic = 0.08 if luminous else 0.64
	finish.emission_enabled = true
	finish.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	finish.emission = Color("ffdb9c") if luminous else Color("ffedd7")
	finish.emission_energy_multiplier = 1.05 if luminous else 0.19
	return finish

static func _point(index: float, radius: float, height: float) -> Vector3:
	var angle := TAU * index / SIDES
	return Vector3(cos(angle) * radius, height, sin(angle) * radius)

static func _face(tool: SurfaceTool, first: Vector3, second: Vector3, third: Vector3, color: Color) -> void:
	tool.set_color(color)
	tool.set_normal((third - first).cross(second - first).normalized())
	tool.add_vertex(first)
	tool.add_vertex(second)
	tool.add_vertex(third)

static func _band(tool: SurfaceTool, lower: Vector2, upper: Vector2, color: Color) -> void:
	for side in SIDES:
		var start := _point(side, lower.x, lower.y)
		var end := _point(side + 1, upper.x, upper.y)
		if lower.x > 0.0:
			_face(tool, start, _point(side + 1, lower.x, lower.y), end, color)
		if upper.x > 0.0:
			_face(tool, start, end, _point(side, upper.x, upper.y), color)

static func _claw(tool: SurfaceTool, side: int) -> void:
	var left := _point(side - 0.33, 0.187, -0.154)
	var right := _point(side + 0.33, 0.187, -0.154)
	var keel := _point(side + 0.08, 0.207, -0.096)
	var crest := _point(side + 0.13, 0.185, -0.018)
	var root := _point(side, 0.13, -0.159)
	_face(tool, left, keel, crest, BRASS)
	_face(tool, keel, right, crest, RIDGE)
	_face(tool, left, right, keel, SHADOW)
	_face(tool, root, left, crest, SHADOW)
	_face(tool, right, root, crest, BRASS)
