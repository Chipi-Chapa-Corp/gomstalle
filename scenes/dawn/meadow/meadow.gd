extends Node3D

const Forest := preload("../forest/forest.gd")
const Clearing := preload("../clearing.gd")
const Night := preload("../night.gd")
const BLADES := 17
const CELLS := 3
const DECK := Rect2(-2.2, -16.0, 13.45, 5.4)

var _random := RandomNumberGenerator.new()
var _material := ShaderMaterial.new()
var _contacts := PackedVector4Array()
var _trails := PackedVector4Array()

func setup() -> void:
	_random.seed = 181244
	_contacts.resize(Night.TROLL + 1)
	_trails.resize(Night.TROLL + 1)
	_material.shader = preload("grass.gdshader")
	_material.set_shader_parameter(&"contacts", _contacts)
	_material.set_shader_parameter(&"trails", _trails)
	for sibling in get_parent().get_children():
		if sibling is Forest:
			_plant(sibling)

func bend(feet: PackedVector3Array) -> void:
	var spring := exp(-get_physics_process_delta_time() * 6.7)
	for index in feet.size():
		var foot := feet[index]
		var current := Vector2(foot.x, foot.z)
		var last := _contacts[index]
		var drift := Vector2.ZERO
		if last.z > 0.0:
			var tail := Vector2(last.x, last.y) + Vector2(_trails[index].x, _trails[index].y)
			drift = ((tail - current) * spring).limit_length(1.05)
		var radius := 1.06 if index == Night.TROLL else 0.47
		var pressure := 1.0 - smoothstep(0.025, 0.25, foot.y)
		_contacts[index] = Vector4(current.x, current.y, pressure, 1.0 / (radius * radius))
		_trails[index] = Vector4(drift.x, drift.y, 1.0 / (drift.length_squared() + 0.0001), 0.0)
	_material.set_shader_parameter(&"contacts", _contacts)
	_material.set_shader_parameter(&"trails", _trails)

func _plant(terrain: Forest) -> void:
	var stones := _footprints(terrain)
	var patches := FastNoiseLite.new()
	patches.frequency = 0.51
	patches.fractal_octaves = 3
	var beds: Dictionary[Vector2i, Array] = {}
	var extent := Vector2i(Forest.FIELD) * CELLS
	for row in range(-extent.y, extent.y):
		for column in range(-extent.x, extent.x):
			var cell := Vector2i(column, row)
			if stones.has(cell):
				continue
			var jitter := Vector2(_random.randf(), _random.randf())
			var field := (Vector2(cell) + jitter) / CELLS
			var patch := smoothstep(-0.48, 0.4, patches.get_noise_2dv(field))
			var edge := terrain._path(field.x, field.y) + (patch - 0.5) * 0.48
			if edge < 0.86 or _random.randf() > 0.27 + 0.72 * patch:
				continue
			if _occupied(terrain, field):
				continue
			var width := _random.randf_range(0.72, 1.17)
			var height := _random.randf_range(0.72, 1.19) * (0.62 + 0.65 * patch)
			height *= lerpf(0.33, 1.0, smoothstep(0.86, 1.68, edge))
			var basis := Basis(Vector3.UP, _random.randf_range(0, TAU))
			var placement := Transform3D(basis.scaled_local(Vector3(width, height, width)), Clearing.point(field))
			var bed := Vector2i((field / 6.0).floor())
			if not beds.has(bed):
				var bunches: Array[Transform3D] = []
				beds[bed] = bunches
			beds[bed].append(placement)
	var tuft := _tuft()
	for bed in beds.values():
		_batch(tuft, bed)

func _footprints(terrain: Forest) -> Dictionary[Vector2i, bool]:
	var rocks: Dictionary[Vector2i, bool] = {}
	for child in terrain.get_children():
		if not child is MultiMeshInstance3D or child.material_override != terrain._material:
			continue
		var batch: MultiMesh = child.multimesh
		var bounds := batch.mesh.get_aabb()
		if bounds.size.y < 0.3 or bounds.size.y > 1.5:
			continue
		for index in batch.instance_count:
			var stone := (batch.get_instance_transform(index) * bounds).grow(0.13)
			var start := (stone.position * CELLS).floor()
			var finish := (stone.end * CELLS).ceil()
			for row in range(int(start.z), int(finish.z)):
				for column in range(int(start.x), int(finish.x)):
					rocks[Vector2i(column, row)] = true
	return rocks

func _occupied(terrain: Forest, field: Vector2) -> bool:
	if DECK.has_point(field) or terrain._sheltered(field) or terrain._in_tunnel(field, 0.54):
		return true
	if ((field - Forest.MARSH) / Vector2(4.32, 2.77)).length_squared() < 1.0:
		return true
	if Forest.MILL_RUN.grow(0.52).has_point(field) or Forest.MILL_YARD.grow(0.42).has_point(field - Clearing.MILL):
		return true
	for stone: Vector2 in Clearing.STONES:
		if stone.distance_to(field) < 1.39:
			return true
	for tree: Vector2 in Clearing.ROOTS:
		if tree.distance_to(field) < 1.86:
			return true
	for cap: Vector2 in Clearing.CAPS:
		if cap.distance_to(field) < 0.97:
			return true
	return false

func _batch(mesh: ArrayMesh, bunches: Array[Transform3D]) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = bunches.size()
	for index in bunches.size():
		batch.set_instance_transform(index, bunches[index])
		batch.set_instance_custom_data(index, Color(_random.randf(), _random.randf(), _random.randf()))
	var grass := MultiMeshInstance3D.new()
	grass.multimesh = batch
	grass.material_override = _material
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grass.extra_cull_margin = 0.45
	add_child(grass)

func _tuft() -> ArrayMesh:
	var mesh := Forest.Shape.new()
	for blade in BLADES:
		var heading := blade * 2.4 + _random.randf_range(-0.44, 0.44)
		var radial := Vector3.RIGHT.rotated(Vector3.UP, heading)
		var side := radial.cross(Vector3.UP)
		var spread := _random.randf()
		var origin := radial * (0.013 + 0.122 * spread)
		var anchor := Vector2(origin.x, origin.z)
		var height := _random.randf_range(0.21, 0.37) * (1.0 - spread * 0.39)
		var reach := _random.randf_range(0.04, 0.101) + spread * 0.104
		var arc := 1.16 + 1.25 * spread + _random.randf_range(-0.2, 0.22)
		var curl := _random.randf_range(-0.072, 0.072)
		var width := _random.randf_range(0.012, 0.024)
		var shade := Color("597d4c").lerp(Color("aabb58"), _random.randf())
		var tip := Color("dfb65e") if blade % 7 == 0 else shade.lightened(0.16)
		for step in 5:
			var along := step / 4.0
			var center := origin + radial * reach * along * along + side * curl * along * along * along
			center.y = height * sin(arc * along) - 0.008
			var facing := side.rotated(Vector3.UP, along * (0.35 + curl * 11))
			var normal := (Vector3.UP + radial * (0.74 - along)).normalized()
			if step == 4:
				var end := mesh.points.size()
				mesh.point(center, normal, tip, 1.0, anchor)
				mesh.indices.append_array(PackedInt32Array([end - 3, end, end - 2, end - 2, end, end - 1]))
				continue
			var half := width * (0.66 + 0.39 * sin(4.26 * along) - 0.18 * along)
			var paint := Color("34552e").lerp(shade, along * 1.12)
			paint = paint.lerp(tip, along * along * 0.64)
			mesh.point(center - facing * half, normal - facing * 0.31, paint * 0.81, along, anchor)
			mesh.point(center + radial * half * 0.31, normal, paint * 1.09, along, anchor)
			mesh.point(center + facing * half, normal + facing * 0.31, paint * 0.96, along, anchor)
			if step > 0:
				mesh.strip(mesh.points.size() - 6, 3)
	return mesh.mesh()
