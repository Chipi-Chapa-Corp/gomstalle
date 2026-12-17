extends Node3D

const Forest := preload("../forest/forest.gd")
const Clearing := preload("../clearing.gd")
const Night := preload("../night.gd")
enum Species { FESCUE, RUSH, SEDGE }
const VARIANTS := 3
const BLADES := 24
const BASAL_LEAVES := 5
const CELLS := 5
const SEGMENTS := 12
const TEXELS := 16
const RADIUS := 0.47

var _random := RandomNumberGenerator.new()
var _material := ShaderMaterial.new()
var _soil: ShaderMaterial
var _contacts := PackedVector4Array()
var _trails := PackedVector4Array()

func setup() -> void:
	_random.seed = 181244
	_contacts.resize(Night.TROLL)
	_trails.resize(Night.TROLL)
	_material.shader = preload("grass.gdshader")
	_material.set_shader_parameter(&"tuft_radius", RADIUS)
	_material.set_shader_parameter(&"contacts", _contacts)
	_material.set_shader_parameter(&"trails", _trails)
	for sibling in get_parent().get_children():
		if sibling is Forest:
			_plant(sibling)

func set_trail(texture: Texture2D) -> void:
	_material.set_shader_parameter(&"trodden", texture)

func bend(feet: PackedVector3Array, slot: int) -> void:
	var spring := exp(-get_physics_process_delta_time() * 6.7)
	for index in _contacts.size():
		var foot := feet[index]
		var current := Vector2(foot.x, foot.z)
		var last := _contacts[index]
		var drift := Vector2.ZERO
		var movement := current - Vector2(last.x, last.y)
		if last.z > 0.0 and movement.length_squared() < 1.0:
			var tail := Vector2(_trails[index].x, _trails[index].y)
			drift = ((tail - movement) * spring).limit_length(1.05)
		var pressure := 1.0 - smoothstep(0.025, 0.25, foot.y)
		_contacts[index] = Vector4(current.x, current.y, pressure, 1.0 / (RADIUS * RADIUS))
		_trails[index] = Vector4(drift.x, drift.y, 1.0 / (drift.length_squared() + 0.0001), 0.0)
	_material.set_shader_parameter(&"contacts", _contacts)
	_material.set_shader_parameter(&"trails", _trails)
	_soil.set_shader_parameter(&"player_contact", _contacts[slot] if slot != Night.TROLL else Vector4.ZERO)

func _plant(terrain: Forest) -> void:
	_soil = terrain.soil
	var patches := FastNoiseLite.new()
	patches.frequency = 0.46
	patches.fractal_octaves = 3
	var beds: Dictionary[Vector3i, Array] = {}
	var extent := Vector2i(Forest.FIELD) * CELLS
	var river := Forest.MILL_RUN.grow(0.52)
	var shade := Image.create_empty(int(Forest.FIELD.x * 2 * TEXELS), int(Forest.FIELD.y * 2 * TEXELS), false, Image.FORMAT_RGBA8)
	shade.fill(Color.WHITE)
	var root := _shadow()
	var stamp := Rect2i(Vector2i.ZERO, root.get_size())
	for row in range(-extent.y, extent.y):
		for column in range(-extent.x, extent.x):
			var jitter := Vector2(_random.randf(), _random.randf())
			var field := (Vector2(column, row) + jitter) / CELLS
			var patch := smoothstep(-0.32, 0.33, patches.get_noise_2dv(field))
			var edge := terrain._path(field.x, field.y) + (patch - 0.5) * 0.41
			if edge < 0.79 or _random.randf() > 0.28 + 0.8 * patch:
				continue
			if Clearing.rim(field) > -RADIUS or river.has_point(field) or not terrain._open_ground(field, RADIUS):
				continue
			var colony := patches.get_noise_2dv(field * 0.92 + Vector2(42, 91)) + _random.randf_range(-0.28, 0.28)
			var kind := Species.RUSH if colony > 0.21 else Species.SEDGE if colony < -0.24 else Species.FESCUE
			var width := _random.randf_range(0.57, 1.07)
			var height := _random.randf_range(0.53, 1.13) * (0.66 + 0.53 * patch)
			height *= lerpf(0.23, 1.0, smoothstep(0.79, 1.78, edge))
			var basis := Basis(Vector3.UP, _random.randf_range(0, TAU))
			var placement := Transform3D(basis.scaled_local(Vector3(width, height, width)), Clearing.point(field))
			var bed := Vector3i(floori(field.x / 5.0), floori(field.y / 5.0), kind)
			if not beds.has(bed):
				var bunches: Array[Transform3D] = []
				beds[bed] = bunches
			beds[bed].append(placement)
			var pixel := Vector2i((field + Forest.FIELD) * TEXELS)
			shade.blend_rect(root, stamp, pixel - stamp.get_center())
	shade.convert(Image.FORMAT_R8)
	shade.generate_mipmaps()
	_soil.set_shader_parameter(&"meadow_shade", ImageTexture.create_from_image(shade))
	_material.set_shader_parameter(&"fibres_map", _soil.get_shader_parameter(&"grain"))
	_random.seed = 154432
	var levels := {0.003: _ribbons(2), 0.009: _ribbons(4), 0.018: _ribbons(6)}
	var tufts: Array[ArrayMesh] = []
	for _variant in VARIANTS:
		for species in Species.values():
			tufts.append(_tuft(species, levels))
	for bed in beds:
		var variant := _random.randi_range(0, VARIANTS - 1)
		_batch(tufts[bed.z + Species.size() * variant], beds[bed], patches)

func _shadow() -> Image:
	var stamp := Image.create_empty(9, 9, false, Image.FORMAT_RGBA8)
	for row in stamp.get_height():
		for column in stamp.get_width():
			var distance := Vector2(column - 4, row - 4).length()
			stamp.set_pixel(column, row, Color(0, 0, 0, 0.38 * (1.0 - smoothstep(0.5, 4.5, distance))))
	return stamp

func _batch(mesh: ArrayMesh, bunches: Array[Transform3D], patches: FastNoiseLite) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = bunches.size()
	for index in bunches.size():
		batch.set_instance_transform(index, bunches[index])
		var point := bunches[index].origin
		var field := Vector2(point.x, point.z)
		var breeze := patches.get_noise_2dv(field * 0.57 + Vector2(31, 57))
		var dry := patches.get_noise_2dv(field * 0.85 - Vector2(2, 36))
		var drift := Vector2.from_angle(2.8 * breeze + _random.randf_range(-0.54, 0.54))
		drift *= _random.randf_range(0.09, 0.48)
		batch.set_instance_custom_data(index, Color(0.5 + drift.x, 0.5 + drift.y, 0.5 + dry, _random.randf()))
	var grass := MultiMeshInstance3D.new()
	grass.multimesh = batch
	grass.material_override = _material
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grass.extra_cull_margin = 0.45
	add_child(grass)

func _tuft(kind: Species, levels: Dictionary) -> ArrayMesh:
	var mesh := Forest.Shape.new()
	var veins := PackedVector2Array()
	var rush := kind == Species.RUSH
	var sedge := kind == Species.SEDGE
	var stalks := _random.randi_range(1, 3) if rush else 0
	for blade in BLADES:
		var heading := _random.randf_range(0, TAU)
		var radial := Vector3.RIGHT.rotated(Vector3.UP, heading)
		var side := radial.cross(Vector3.UP)
		var spread := _random.randf()
		var origin := radial * (0.015 + 0.105 * spread)
		var anchor := Vector2(origin.x, origin.z)
		var seed_head := blade < stalks
		var basal := blade >= BLADES - BASAL_LEAVES
		var height := _random.randf_range(0.16, 0.37) * (1.0 - spread * 0.29)
		var reach := _random.randf_range(0.034, 0.15) + spread * 0.06
		var arc := _random.randf_range(1.04, 2.12) + spread * 0.54
		var width := _random.randf_range(0.0065, 0.014)
		var shade := Color("547f48").lerp(Color("a5b361"), _random.randf())
		if sedge:
			height *= 0.68
			width *= 1.58
			arc = _random.randf_range(1.62, 2.61)
			shade = Color("417d59").lerp(Color("83a055"), _random.randf())
		elif rush:
			height *= 1.13
			reach *= 0.76
			width *= 0.78
			arc *= 0.79
			shade = Color("658449").lerp(Color("afae56"), _random.randf())
		if seed_head:
			height = _random.randf_range(0.34, 0.47)
			arc = _random.randf_range(1.02, 1.41)
			width = 0.0031
		elif basal:
			height = _random.randf_range(0.06, 0.146)
			reach = _random.randf_range(0.108, 0.183)
			arc = _random.randf_range(2.42, 2.93)
			width = _random.randf_range(0.012, 0.023)
			shade = Color("447342").lerp(Color("879f53"), _random.randf())
		var curl := _random.randf_range(-0.093, 0.093)
		var twist := _random.randf_range(-1.25, 1.25)
		var sag := _random.randf_range(0.07, 0.87)
		var tip := Color("cda859") if seed_head or _random.randf() < 0.08 else shade.lightened(0.11)
		var previous := origin - Vector3.UP * 0.022
		var length := 0.0
		for step in SEGMENTS + 1:
			var along := float(step) / SEGMENTS
			var curve := lerpf(along, along * along, sag)
			var center := origin + radial * reach * curve + side * curl * along * (1.0 - 0.62 * sin(PI * along))
			center.y = height * sin(arc * along) - 0.022 * (1.0 - along)
			length += center.distance_to(previous)
			previous = center
			var facing := side.rotated(Vector3.UP, along * twist)
			var normal := (Vector3.UP + radial * (0.75 - along)).normalized()
			if step == SEGMENTS:
				var end := mesh.points.size()
				mesh.point(center, normal, tip, 1.0, anchor)
				veins.append(Vector2(0, length))
				mesh.indices.append_array(PackedInt32Array([end - 3, end, end - 2, end - 2, end, end - 1]))
				continue
			var half := width * sin(PI * (0.28 + 0.72 * along)) * (1.0 - 0.19 * along)
			var paint := Color("3b5838").lerp(shade, smoothstep(0, 0.68, along))
			paint = paint.lerp(tip, smoothstep(0.48, 1.0, along))
			if seed_head:
				half = width * (0.87 + 2.23 * sin(PI * smoothstep(0.63, 1.0, along)))
				paint = paint.lerp(tip, smoothstep(0.66, 0.84, along))
			mesh.point(center - facing * half, normal - facing * 0.21, paint * 0.94, along, anchor)
			mesh.point(center + radial * half * 0.19, normal, paint * 1.04, along, anchor)
			mesh.point(center + facing * half, normal + facing * 0.21, paint * 0.98, along, anchor)
			veins.append_array(PackedVector2Array([Vector2(-1, length), Vector2(0, length), Vector2(1, length)]))
			if step > 0:
				mesh.strip(mesh.points.size() - 6, 3)
	var attributes := []
	attributes.resize(Mesh.ARRAY_MAX)
	attributes[Mesh.ARRAY_VERTEX] = mesh.points
	attributes[Mesh.ARRAY_NORMAL] = mesh.normals
	attributes[Mesh.ARRAY_COLOR] = mesh.colors
	attributes[Mesh.ARRAY_TEX_UV] = mesh.coordinates
	attributes[Mesh.ARRAY_TEX_UV2] = veins
	attributes[Mesh.ARRAY_INDEX] = mesh.indices
	var tuft := ArrayMesh.new()
	tuft.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, attributes, [], levels)
	return tuft

func _ribbons(stride: int) -> PackedInt32Array:
	var indices := PackedInt32Array()
	for blade in BLADES if stride == 2 else BLADES - BASAL_LEAVES:
		var first := blade * (SEGMENTS * 3 + 1)
		var tip := first + SEGMENTS * 3
		for left in range(first, tip, stride * 3):
			var next := left + stride * 3
			indices.append_array(PackedInt32Array([left, next, left + 2]))
			if next < tip:
				indices.append_array(PackedInt32Array([left + 2, next, next + 2]))
	return indices
