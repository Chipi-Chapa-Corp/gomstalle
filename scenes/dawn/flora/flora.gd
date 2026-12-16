extends RefCounted

const HOME := "res://scenes/dawn/flora/"

static var _sheets: Dictionary[String, Texture2D] = {}


static func soak(material: ShaderMaterial, sheets: Array[String]) -> void:
	for sheet in sheets:
		if not _sheets.has(sheet):
			var image: Image = load(HOME + sheet + ".res")
			_sheets[sheet] = ImageTexture.create_from_image(image)
		material.set_shader_parameter(sheet, _sheets[sheet])


static func dyed(shader: Shader, sheets: Array[String], settings: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	soak(material, sheets)
	for setting: StringName in settings:
		material.set_shader_parameter(setting, settings[setting])
	return material


static func strain(kind: String, count: int) -> Array[ArrayMesh]:
	var meshes: Array[ArrayMesh] = []
	for variant in count:
		meshes.append(load(HOME + "%s_%d.res" % [kind, variant]))
	return meshes


static func plant(home: Node3D, mesh: ArrayMesh, places: Array[Transform3D], material: ShaderMaterial, shadows: bool) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = places.size()
	for index in places.size():
		batch.set_instance_transform(index, places[index])
	var stand := MultiMeshInstance3D.new()
	stand.multimesh = batch
	stand.material_override = material
	stand.add_to_group(&"thin")
	stand.extra_cull_margin = 0.5
	if not shadows:
		stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	home.add_child(stand)
