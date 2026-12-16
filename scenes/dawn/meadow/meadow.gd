extends Node3D

const Forest := preload("../forest/forest.gd")
const Clearing := preload("../clearing.gd")
const Night := preload("../night.gd")
const Flora := preload("../flora/flora.gd")
const TUFTS := 8
const STUBBLE := 7
const CELLS := 5
const BED := 5.0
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
	Flora.soak(_material, ["noise"])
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
			var patch := patches.get_noise_2dv(field)
			var edge := terrain._path(field.x, field.y) - 0.92 + 0.34 * patches.get_noise_2dv(field * 2.6) + 0.16 * patches.get_noise_2dv(field * 8.2)
			var vigor := clampf(0.72 + 1.1 * patch, 0.0, 1.0)
			if edge < 0.02 or _random.randf() > vigor * 1.5:
				continue
			if Clearing.rim(field) > -RADIUS or river.has_point(field) or not terrain._open_ground(field, 0.12):
				continue
			var lot := _random.randf()
			var kind := STUBBLE if edge < 0.35 and lot < 0.6 else int(clampf(0.5 + 0.9 * patches.get_noise_2dv(field * 0.8 + Vector2(42, 91)) + 0.7 * (lot - 0.5), 0.0, 0.999) * STUBBLE)
			var size := lerpf(0.5, 1.25, _random.randf()) * (0.6 + 0.62 * vigor) * lerpf(0.35, 1.0, clampf(edge * 1.6, 0.0, 1.0))
			var basis := Basis(Vector3.UP, _random.randf_range(0, TAU))
			var placement := Transform3D(basis.scaled_local(Vector3.ONE * size), Clearing.point(field))
			var bed := Vector3i(floori(field.x / BED), floori(field.y / BED), kind)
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
	var tufts := Flora.strain("grass", TUFTS)
	for bed in beds:
		_batch(tufts[bed.z], beds[bed], patches)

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
