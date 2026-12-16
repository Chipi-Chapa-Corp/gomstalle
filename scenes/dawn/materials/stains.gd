extends RefCounted

const LAYERS: Array[String] = ["bark", "wood", "moss", "rock", "stroke", "earth", "leaf", "frond"]
const SHEETS: Array[String] = ["pigment", "relief"]
const PATH := "res://scenes/dawn/materials/%s_%s.res"

static var sheets: Array[Texture2DArray] = []


static func soak(material: ShaderMaterial) -> void:
	if sheets.is_empty():
		for sheet in SHEETS:
			var images: Array[Image] = []
			for layer in LAYERS:
				images.append(load(PATH % [layer, sheet]))
			var texture := Texture2DArray.new()
			texture.create_from_images(images)
			sheets.append(texture)
	for index in SHEETS.size():
		material.set_shader_parameter(SHEETS[index] + "s", sheets[index])


static func rinse(material: ShaderMaterial) -> void:
	for sheet in SHEETS:
		material.set_shader_parameter(sheet + "s", null)
