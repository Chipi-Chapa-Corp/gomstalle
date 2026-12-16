extends Node3D

const Stains := preload("res://scenes/dawn/materials/stains.gd")
const Carving := preload("carving.gd")

func setup(variant: int) -> void:
	var carving := Carving.new()
	carving.post(variant)
	for side: int in [-1, 1]:
		var high := side < 0 if variant == 1 else side > 0
		var glow := OmniLight3D.new()
		glow.position = carving.lantern(side, high, variant)
		glow.light_color = Color("ffac56")
		glow.light_energy = 2.4 if high else 1.5
		glow.omni_range = 3.4
		glow.omni_attenuation = 1.2
		glow.light_size = 0.12
		glow.light_volumetric_fog_energy = 2.0
		add_child(glow)
	var finish := ShaderMaterial.new()
	finish.shader = preload("enamel.gdshader")
	Stains.soak(finish)
	var wayside := MeshInstance3D.new()
	wayside.mesh = carving.bake()
	wayside.mesh.surface_set_material(0, finish)
	add_child(wayside)
