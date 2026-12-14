extends Node3D

const Carving := preload("carving.gd")

func setup(variant: int) -> void:
	var carving := Carving.new()
	carving.post(variant)
	for side: int in [-1, 1]:
		var high := side < 0 if variant == 1 else side > 0
		var glow := OmniLight3D.new()
		glow.position = carving.lantern(side, high, variant)
		glow.light_color = Color("ffac56")
		glow.light_energy = 0.21 if high else 0.14
		glow.omni_range = 1.16
		glow.omni_attenuation = 0.91
		glow.light_size = 0.12
		glow.light_volumetric_fog_energy = 0.0
		add_child(glow)
	var finish := ShaderMaterial.new()
	finish.shader = preload("enamel.gdshader")
	var wayside := MeshInstance3D.new()
	wayside.mesh = carving.bake()
	wayside.mesh.surface_set_material(0, finish)
	add_child(wayside)
