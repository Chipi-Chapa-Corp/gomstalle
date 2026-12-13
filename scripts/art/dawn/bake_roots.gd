extends SceneTree

const Shelter := preload("res://scenes/dawn/shelter/shelter.gd")

func _initialize() -> void:
	await process_frame
	var result := _bake("--check" in OS.get_cmdline_user_args())
	if root.has_node("CastleAudio"):
		await root.get_node("CastleAudio").shutdown()
	quit(result)

func _bake(check: bool) -> Error:
	for variant in Shelter.VARIANTS:
		var path := Shelter.ROOT_PATH % variant
		var mesh := Shelter.Sculpt.new().build(Vector2i(Shelter.ROOT, variant), Shelter.material)
		mesh.surface_set_material(0, null)
		mesh.resource_name = Shelter.sculpt_hash
		if not check:
			var result := ResourceSaver.save(mesh, path)
			if result != OK:
				push_error("%s: %s" % [path, error_string(result)])
				return result
		var baked := ResourceLoader.load(path, "ArrayMesh", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
		if (
			not baked or baked.resource_name != mesh.resource_name
			or baked.get_surface_count() != 1 or baked.surface_get_material(0) != null
			or baked.get_aabb() != mesh.get_aabb()
			or baked.surface_get_primitive_type(0) != mesh.surface_get_primitive_type(0)
			or var_to_bytes(baked.surface_get_arrays(0)) != var_to_bytes(mesh.surface_get_arrays(0))
		):
			push_error("Missing or stale root mesh: " + path)
			return FAILED
		print(path, " verified ", mesh.surface_get_array_len(0), " vertices")
	return OK
