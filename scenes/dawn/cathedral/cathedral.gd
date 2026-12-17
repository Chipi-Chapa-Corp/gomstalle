extends Node3D

const Stains := preload("res://scenes/dawn/materials/stains.gd")
const Sculpt := preload("sculpt.gd")

func setup() -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("spruce.gdshader")
	Stains.soak(material)
	material.set_shader_parameter(&"grain", ImageTexture.create_from_image(preload("grain.res")))
	var tree := MeshInstance3D.new()
	tree.mesh = Sculpt.new().build()
	tree.material_override = material
	add_child(tree)
	var carving := preload("../beacon/carving.gd").new()
	var wick := carving.lantern(1, true, 0)
	var lantern := MeshInstance3D.new()
	lantern.mesh = carving.bake()
	var enamel := ShaderMaterial.new()
	enamel.shader = preload("../beacon/enamel.gdshader")
	Stains.soak(enamel)
	lantern.material_override = enamel
	lantern.position = Vector3(-0.85, -0.90, 0.39)
	lantern.scale = Vector3.ONE * 1.32
	add_child(lantern)
	_glow(lantern.transform * wick, Color("ffb365"), 3.04, 3.48)
	_glow(Sculpt.LOWER_SHELF + Vector3(0.07, -0.13, 0.28), Color("ffdba4"), 0.67, 2.16)
	_glow(Sculpt.UPPER_SHELF + Vector3(0.02, -0.17, 0.43), Color("ffb782"), 1.16, 2.88)

func _glow(at: Vector3, tint: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 0.96
	light.light_specular = 0.0
	add_child(light)
