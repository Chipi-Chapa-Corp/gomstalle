extends SceneTree

const Stains := preload("res://scenes/dawn/materials/stains.gd")
const SIDE := 1024


func _initialize() -> void:
	for layer in Stains.LAYERS:
		for sheet in Stains.SHEETS:
			var bytes := FileAccess.get_file_as_bytes(OS.get_environment("STAINS").path_join("%s_%s.bin" % [layer, sheet]))
			var image := Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, bytes)
			image.generate_mipmaps()
			var packed := image.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_SRGB if sheet == "pigment" else Image.COMPRESS_SOURCE_GENERIC)
			assert(packed == OK)
			var path := Stains.PATH % [layer, sheet]
			var saved := ResourceSaver.save(image, path, ResourceSaver.FLAG_COMPRESS)
			assert(saved == OK)
			print("%s %.2f MB" % [path, FileAccess.open(path, FileAccess.READ).get_length() / 1e6])
	quit()
