extends SceneTree

func _initialize() -> void:
	await process_frame
	var result := _bake("--check" in OS.get_cmdline_user_args())
	if root.has_node("CastleAudio"):
		await root.get_node("CastleAudio").shutdown()
	quit(result)

func _field(side: int, frequency: float, octaves: int, cellular := false) -> Image:
	var noise := FastNoiseLite.new()
	if cellular:
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	var image := noise.get_seamless_image(side, side)
	image.generate_mipmaps()
	return image

func _bake(check: bool) -> Error:
	var fields: Dictionary[String, Image] = {
		"cave/grain": _field(512, 0.0275, 6),
		"cathedral/grain": _field(512, 0.0395, 5),
		"marsh/grain": _field(512, 0.038, 5),
		"mill/grain": _field(384, 0.037, 6),
		"forest/grain": _field(512, 0.023, 5),
		"forest/faults": _field(512, 0.024, 6, true),
	}
	for field in fields:
		var path := "res://scenes/dawn/%s.res" % field
		var source := fields[field]
		if not check:
			var result := ResourceSaver.save(source, path, ResourceSaver.FLAG_COMPRESS)
			if result != OK:
				push_error("%s: %s" % [path, error_string(result)])
				return result
		var baked := ResourceLoader.load(path, "Image", ResourceLoader.CACHE_MODE_IGNORE) as Image
		if (
			not baked or baked.get_size() != source.get_size() or baked.get_format() != source.get_format()
			or baked.get_mipmap_count() != source.get_mipmap_count() or baked.get_data() != source.get_data()
		):
			push_error("Missing or stale texture: " + path)
			return FAILED
		print(path, " verified ", baked.get_size(), " mips ", baked.get_mipmap_count())
	return OK
