extends Node3D

func setup() -> void:
	var larder := preload("larder.glb").instantiate()
	var finish := ShaderMaterial.new()
	finish.shader = preload("pigment.gdshader")
	for piece: MeshInstance3D in larder.find_children("*", "MeshInstance3D"):
		piece.material_override = finish
		if piece.name != &"Worn oak":
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(larder)
	_pool(Vector3(-3.06, 1.94, 0.81), "ffad57", 2.55, 1.04)
	_pool(Vector3(2.31, 2.18, 1.46), "ffaf62", 2.32, 1.18)
	_pool(Vector3(-3.7, 3.62, -3.74), "71c4ff", 3.7, 2.32)
	_pool(Vector3(-1.82, 4.12, -1.6), "71bbff", 4.5, 5.14)
	_pool(Vector3(2.42, 3.61, 3.26), "ffbd83", 4.65, 3.42)

func _pool(center: Vector3, tint: Color, radius: float, intensity: float) -> void:
	var light := OmniLight3D.new()
	light.position = center
	light.light_color = tint
	light.omni_range = radius
	light.light_energy = intensity
	light.omni_attenuation = 1.48
	light.light_size = 0.25
	light.light_specular = 0.16
	add_child(light)
