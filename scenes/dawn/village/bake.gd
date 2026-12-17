extends SceneTree

const Village := preload("res://scenes/dawn/village/village.gd")

func _initialize() -> void:
	await process_frame
	var village := Village.new()
	village.grow()
	var signature := village.geometry_key()
	village.set_script(null)
	var result := _bake(village, signature, "--check" in OS.get_cmdline_user_args())
	village.free()
	if root.has_node("CastleAudio"):
		await root.get_node("CastleAudio").shutdown()
	quit(result)

func _bake(source: Node3D, signature: String, check: bool) -> Error:
	source.name = "Village"
	for piece in source.get_children():
		piece.owner = source
		if piece is Light3D:
			piece.name = "Light%d" % piece.get_index()
		else:
			Village.Joinery.Stains.rinse(piece.mesh.surface_get_material(0))
	if not check:
		var packed := PackedScene.new()
		packed.resource_name = signature
		var result := packed.pack(source)
		if result == OK:
			result = ResourceSaver.save(packed, Village.SCENE, ResourceSaver.FLAG_COMPRESS)
		if result != OK:
			push_error(error_string(result))
			return result
	var scene := ResourceLoader.load(Village.SCENE, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if not scene or scene.resource_name != signature:
		push_error("Missing or stale village scene")
		return FAILED
	var baked := scene.instantiate()
	var valid := _matches(source, baked)
	baked.free()
	if not valid:
		push_error("Baked village differs from generated geometry or lighting")
		return FAILED
	print(Village.SCENE, " verified ", source.get_child_count(), " nodes")
	return OK

func _matches(source: Node, baked: Node) -> bool:
	if source.get_child_count() != baked.get_child_count():
		return false
	for index in source.get_child_count():
		var original: Node3D = source.get_child(index)
		var copy: Node3D = baked.get_child(index)
		if original.get_class() != copy.get_class() or original.transform != copy.transform:
			return false
		if original is MeshInstance3D:
			if original.mesh.surface_get_material(0).shader != copy.mesh.surface_get_material(0).shader:
				return false
			if var_to_bytes(original.mesh.surface_get_arrays(0)) != var_to_bytes(copy.mesh.surface_get_arrays(0)):
				return false
		else:
			for property in original.get_property_list():
				if property.usage & PROPERTY_USAGE_STORAGE and original.get(property.name) != copy.get(property.name):
					return false
	return true
