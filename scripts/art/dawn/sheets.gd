extends SceneTree

const SOURCE := "res://scripts/art/clay/out/%s.rgba"
const PATH := "res://scenes/dawn/flora/%s.res"


func _initialize() -> void:
	for sheet: String in ["foliage", "clay", "litter", "moss", "noise"]:
		var bytes := FileAccess.get_file_as_bytes(SOURCE % sheet)
		var side := roundi(sqrt(bytes.size() / 4.0))
		var image := Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, bytes)
		image.generate_mipmaps()
		if sheet != "noise":
			var packed := image.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_SRGB)
			assert(packed == OK)
		var saved := ResourceSaver.save(image, PATH % sheet, ResourceSaver.FLAG_COMPRESS)
		assert(saved == OK)
		print("%s %d %.2f MB" % [sheet, side, FileAccess.open(PATH % sheet, FileAccess.READ).get_length() / 1e6])
	quit()
