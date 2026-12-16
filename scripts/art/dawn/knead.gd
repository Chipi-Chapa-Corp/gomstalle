extends SceneTree

const SOURCE := "res://scripts/art/clay/out/"


func _initialize() -> void:
	var order: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE + OS.get_environment("ORDER") + ".json"))
	for name: String in order:
		_knead(name, order[name])
	quit()


func _knead(name: String, plan: Dictionary) -> void:
	var header: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE + name + ".json"))
	var body := FileAccess.get_file_as_bytes(SOURCE + name + ".bin")
	var slice := func(key: String) -> PackedByteArray:
		return body.slice(int(header.at[key][0]), int(header.at[key][0] + header.at[key][1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = slice.call("position").to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = slice.call("normal").to_vector3_array()
	var pigments: PackedByteArray = slice.call("color")
	var colors := PackedColorArray()
	colors.resize(pigments.size() / 4)
	for index in colors.size():
		colors[index] = Color8(pigments[index * 4], pigments[index * 4 + 1], pigments[index * 4 + 2], pigments[index * 4 + 3])
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = slice.call("uv").to_vector2_array()
	arrays[Mesh.ARRAY_CUSTOM0] = slice.call("rest").to_float32_array()
	var levels := {}
	for level in header.errors.size():
		levels[float(header.errors[level])] = slice.call("index%d" % level).to_int32_array()
	arrays[Mesh.ARRAY_INDEX] = levels[0.0]
	levels.erase(0.0)
	if plan.skinned:
		arrays[Mesh.ARRAY_BONES] = slice.call("bones").to_int32_array()
		arrays[Mesh.ARRAY_WEIGHTS] = slice.call("weights").to_float32_array()
	var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var clay := ImporterMesh.new()
	clay.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED)
	var shapes: Array[Array] = []
	for index in header.shapes:
		clay.add_blend_shape("Mood%d" % index)
		var shape := []
		shape.resize(Mesh.ARRAY_MAX)
		shape[Mesh.ARRAY_VERTEX] = slice.call("shape%d" % index).to_vector3_array()
		shape[Mesh.ARRAY_NORMAL] = slice.call("lean%d" % index).to_vector3_array()
		shapes.append(shape)
	clay.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes, levels, null, name, flags)
	var mesh := clay.get_mesh()
	if plan.has("meta"):
		var rig: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE + plan.meta + ".json"))
		mesh.set_meta(&"joints", PackedVector3Array(rig.joints.map(_spot)))
		mesh.set_meta(&"shapes", rig.shapes.map(_settle))
		mesh.set_meta(&"links", rig.links.map(_settle))
	var path: String = plan.path
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var saved := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	assert(saved == OK)
	print("%s: %d vertices, %d levels, %.1f MB" % [path, header.count, levels.size() + 1, FileAccess.open(path, FileAccess.READ).get_length() / 1e6])


func _spot(point: Array) -> Vector3:
	return Vector3(point[0], point[1], point[2])


func _settle(entry: Dictionary) -> Dictionary:
	for key: String in ["center", "size", "arm"]:
		if entry.has(key):
			entry[key] = _spot(entry[key])
	return entry
