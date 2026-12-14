extends MultiMeshInstance3D

const Map := preload("../clearing.gd")
const Night := preload("../night.gd")
const Audio := preload("../sound/sound.gd")
const Joinery := preload("../village/joinery.gd")

const MOTHS := 15

var _wings := ShaderMaterial.new()
var _perches: Array[PackedVector3Array] = []
var _patch := -1
var _flight := 0.0

func setup(leaves: Node3D) -> void:
	var midribs: Dictionary[Mesh, PackedVector3Array] = {}
	for patch: MeshInstance3D in leaves.get_children():
		if not midribs.has(patch.mesh):
			midribs[patch.mesh] = _midribs(patch.mesh)
		_perches.append(patch.transform * midribs[patch.mesh])

func _ready() -> void:
	hide()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wings.shader = preload("moths.gdshader")
	material_override = _wings
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _moth()
	multimesh.instance_count = MOTHS
	multimesh.custom_aabb = AABB(Vector3(-3.5, 0, -3.5), Vector3(7, 4, 7))

func brush(night: Night, slot: int, delta: float, audio: Audio) -> void:
	var actor := night.actors[slot]
	var patch := Map.thicket_at(actor.pos)
	if delta == 0.0 or night.outcome:
		hide()
	elif not visible and slot != Night.TROLL and patch >= 0 and patch != _patch and night.thicket_intact(patch) and not actor.captive and actor.action != &"jump":
		_perch(patch, actor.pos, actor.face)
		_flight = 0.0
		show()
		audio.play(&"rustle")
	_patch = patch
	if visible:
		_flight += delta
		_wings.set_shader_parameter(&"flight", _flight)
		visible = _flight < 3.5

func _perch(patch: int, from: Vector2, face: Vector2) -> void:
	position = Map.point(Map.THICKETS[patch])
	rotation.y = atan2(-face.x, -face.y)
	var leaves := leaves_near(patch, from, face)
	for index in leaves.size():
		var away := basis.inverse() * (leaves[index] - Map.point(from, leaves[index].y))
		multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, transform.affine_inverse() * leaves[index]))
		multimesh.set_instance_custom_data(index, Color(away.x, away.z, away.length() * 0.2, 0.0))
	multimesh.visible_instance_count = leaves.size()

func leaves_near(patch: int, from: Vector2, face: Vector2) -> PackedVector3Array:
	var ahead := Map.point(from + face * 0.9, 0.75)
	var nearest: Array[Vector3] = []
	for point in _perches[patch]:
		if point.distance_squared_to(ahead) < 1.2:
			nearest.append(point)
	nearest.sort_custom(func(first: Vector3, second: Vector3) -> bool: return first.distance_squared_to(ahead) < second.distance_squared_to(ahead))
	var taken := PackedVector3Array()
	for point in nearest:
		if taken.size() < MOTHS and Array(taken).all(func(other: Vector3) -> bool: return other.distance_squared_to(point) > 0.05):
			taken.append(point)
	return taken

func _midribs(leaf: Mesh) -> PackedVector3Array:
	var surface := leaf.surface_get_arrays(0)
	var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = surface[Mesh.ARRAY_NORMAL]
	var across: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV]
	var cells: Dictionary[Vector3i, Vector3] = {}
	for index in points.size():
		if across[index].x == 0.0 and normals[index].y > 0.7 and points[index].y > 0.4 and points[index].y < 1.15:
			cells[Vector3i(points[index] * 9.0)] = points[index]
	return PackedVector3Array(cells.values())

func _moth() -> ArrayMesh:
	var moth := Joinery.new()
	for side: int in [-1, 1]:
		for upper in [true, false]:
			for row in 13:
				var reach := row / 12.0
				var span := pow(maxf(0.0, sin(PI * pow(reach, 1.21))), 0.67)
				for column in 4:
					var across := column / 1.5 - 1.0
					var edge := span * across
					var width := reach * (0.105 if upper else 0.059) - edge * 0.009
					var height := reach * (0.055 if upper else -0.056) + edge * (0.036 if upper else 0.024)
					var point := Vector3(side * width, height, span * (0.012 - 0.008 * across * across))
					moth.vertex(point, Vector3.BACK, Color(1, 1, 1, 1.0 if upper else 0.66), Vector2(reach, across))
				if row:
					moth.strip(3)
		moth.rod(Vector3.UP * 0.018, Vector3(side * 0.022, 0.052, 0.01), 0.0016, Color.WHITE, 0.42, 4)
	moth.oval(Vector3.ZERO, Vector3(0.008, 0.035, 0.01), Color.WHITE, Basis.IDENTITY, 6)
	for row in 2:
		for column in 2:
			var corner := Vector2(column * 2 - 1, row * 2 - 1)
			moth.vertex(Vector3(corner.x, corner.y, 0.0) * 0.24, Vector3.BACK, Color(1, 1, 1, 0.33), corner)
	moth.strip(1)
	return moth.bake()
