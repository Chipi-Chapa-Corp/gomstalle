extends Node3D

const Map := preload("../clearing.gd")
const Harvest := preload("harvest.gd")
const Gnome := preload("../gnomes/gnome.gd")
const Bole := preload("../forest/bole.gd")
const SHARDS := 22
const GRAVITY := 11.0
const REST := 0.045
const PAINTS := [Color("a5382f"), Color("3d6f9c"), Color("3f7d4c"), Color("8a5a35"), Color("6b4a94")]
const TERRACOTTA := Color("a85f3f")

class Burst:
	var view := MultiMeshInstance3D.new()
	var spots := PackedVector3Array()
	var speeds := PackedVector3Array()
	var spins := PackedVector3Array()
	var turns: Array[Quaternion] = []
	var sizes := PackedVector3Array()
	var left := 2.4

var _figures: Array[Node3D] = []
var _whole := PackedByteArray()
var _bursts: Array[Burst] = []
var _shard := ArrayMesh.new()
var _surface := StandardMaterial3D.new()

func setup() -> void:
	var casts: Array[ArrayMesh] = []
	var faces: Array[Transform3D] = []
	var models: Array[Gnome] = []
	for variant in Gnome.FOLK.size():
		var model := Gnome.new()
		add_child(model)
		model.setup(variant)
		casts.append(Bole.levels(model.cast()))
		faces.append(model.global_transform.affine_inverse() * model.visage.global_transform)
		models.append(model)
	for index in Map.STATUES.size():
		var variant := index % models.size()
		var figure := Node3D.new()
		figure.position = Map.point(Map.STATUES[index], 0.05 if Map.STATUES[index].distance_to(Map.PLAZA) < Map.PLAZA_RADIUS else 0.0)
		figure.rotation.y = heading(index)
		var body := MeshInstance3D.new()
		body.mesh = casts[variant]
		body.transform = models[variant].global_transform.affine_inverse() * models[variant].figured.global_transform
		var face := MeshInstance3D.new()
		face.mesh = models[variant].visage.mesh
		face.transform = faces[variant]
		face.set_instance_shader_parameter(&"identity", variant)
		face.set_instance_shader_parameter(&"gaze", Vector2(0.0, 0.062))
		for part: MeshInstance3D in [body, face]:
			part.material_override = Gnome.Figure.cloth
			part.set_instance_shader_parameter(&"glaze", 1.0)
			part.visibility_range_end = 46.0
			figure.add_child(part)
		add_child(figure)
		_figures.append(figure)
	for model in models:
		model.queue_free()
	_whole.resize(_figures.size())
	_whole.fill(1)
	_surface.vertex_color_use_as_albedo = true
	_surface.vertex_color_is_srgb = true
	_surface.roughness = 0.35
	_surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shape_shard()

static func heading(index: int) -> float:
	var away := Map.STATUES[index] - Map.PLAZA
	return atan2(-away.x, -away.y) + 0.9 * sin(index * 2.4)

func reset() -> void:
	for burst in _bursts:
		burst.view.queue_free()
	_bursts.clear()
	_whole.fill(1)
	for figure in _figures:
		figure.show()

func show_state(harvest: Harvest) -> int:
	var broken := -1
	for index in _whole.size():
		if _whole[index] and not harvest.statues[index]:
			_whole[index] = 0
			_figures[index].hide()
			_shatter(_figures[index].position, index % PAINTS.size())
			broken = index
	return broken

func _shape_shard() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector3(-0.5, 0.1, -0.4), Vector3(0.55, 0.0, -0.3), Vector3(0.1, 0.14, 0.6), Vector3(-0.42, -0.12, -0.36), Vector3(0.45, -0.18, -0.24), Vector3(0.08, -0.08, 0.5)]
	for face: Array in [[0, 1, 2], [3, 5, 4], [0, 3, 1], [1, 3, 4], [1, 4, 2], [2, 4, 5], [2, 5, 0], [0, 5, 3]]:
		for corner: int in face:
			tool.add_vertex(corners[corner])
	tool.generate_normals()
	_shard = tool.commit()

func _shatter(at: Vector3, paint: int) -> void:
	var burst := Burst.new()
	var pile := MultiMesh.new()
	pile.transform_format = MultiMesh.TRANSFORM_3D
	pile.use_colors = true
	pile.mesh = _shard
	pile.instance_count = SHARDS
	burst.view.multimesh = pile
	burst.view.material_override = _surface
	for index in SHARDS:
		var height := randf_range(0.08, 1.05)
		var outward := Vector3.RIGHT.rotated(Vector3.UP, randf_range(0, TAU))
		burst.spots.append(at + outward * 0.13 + Vector3.UP * height)
		burst.speeds.append(outward * randf_range(0.8, 3.6) + Vector3.UP * randf_range(0.6, 4.4))
		burst.spins.append(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 16.0)
		burst.turns.append(Quaternion.from_euler(burst.spins[index]))
		burst.sizes.append(Vector3(randf_range(0.09, 0.26), randf_range(0.1, 0.2), randf_range(0.09, 0.24)))
		pile.set_instance_color(index, TERRACOTTA if index % 3 == 0 else PAINTS[paint].lightened(randf_range(0.0, 0.25)) if index % 3 == 1 else Color("d9bd93"))
	add_child(burst.view)
	_bursts.append(burst)

func _process(delta: float) -> void:
	for burst in _bursts:
		if burst.left <= 0.0:
			continue
		burst.left -= delta
		for index in SHARDS:
			burst.speeds[index] += Vector3.DOWN * GRAVITY * delta
			burst.spots[index] += burst.speeds[index] * delta
			if burst.spots[index].y < REST:
				burst.spots[index].y = REST
				burst.speeds[index] *= Vector3(0.52, -0.3, 0.52)
				burst.spins[index] *= 0.45
			burst.turns[index] = (Quaternion.from_euler(burst.spins[index] * delta) * burst.turns[index]).normalized()
			burst.view.multimesh.set_instance_transform(index, Transform3D(Basis(burst.turns[index]).scaled_local(burst.sizes[index]), burst.spots[index]))
