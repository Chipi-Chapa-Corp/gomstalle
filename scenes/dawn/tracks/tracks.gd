extends Node3D

const Shape := preload("../forest/forest.gd").Shape
const AUTUMN := [Color("de943d"), Color("c2502b"), Color("eab652"), Color("a5442c"), Color("c78034")]
const EARTH := [Color("714636"), Color("885740"), Color("54352f"), Color("a47953")]

var _stomp := _scatter(true)
var _dash := _scatter(false)

func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.082
	var grain := noise.get_seamless_image(128, 128)
	grain.generate_mipmaps()
	var loam := ShaderMaterial.new()
	loam.shader = preload("loam.gdshader")
	loam.set_shader_parameter(&"grain", ImageTexture.create_from_image(grain))
	var sole := PlaneMesh.new()
	sole.size = Vector2(1.3, 1.64)
	_stomp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sole.get_mesh_arrays())
	_stomp.surface_set_material(1, loam)

func step(at: Vector3, forward: Vector3, giant: bool) -> void:
	var mark := MeshInstance3D.new()
	mark.mesh = _stomp if giant else _dash
	mark.position = Vector3(at.x, 0.003, at.z)
	mark.rotation.y = atan2(forward.x, forward.z)
	add_child(mark)
	var lifetime := 3.6 if giant else 1.4
	var fade := mark.create_tween()
	fade.tween_method(func(age: float) -> void: mark.set_instance_shader_parameter(&"age", age), 0.0, lifetime, lifetime)
	fade.tween_callback(mark.queue_free)

func _scatter(giant: bool) -> ArrayMesh:
	var shape := Shape.new()
	for index in 23 if giant else 6:
		var start := shape.points.size()
		if index < (5 if giant else 2):
			var amber: Color = AUTUMN[index]
			var stem := Vector3(0, 0.004, -0.049)
			shape.leaf(Vector3(-0.013, 0, -0.11), stem, 0.007, 0.005, amber * 0.79)
			for lobe in range(-2, 3):
				var axis := Vector3.BACK.rotated(Vector3.UP, 0.68 * lobe)
				var tip := stem + axis * (0.17 - absf(lobe) * 0.038)
				tip.y += 0.008 + 0.004 * lobe
				shape.leaf(stem, tip, 0.024 - 0.005 * lobe, 0.038, amber)
		else:
			shape.mound(Vector3(0, 0.014, 0), Vector3(0.041, 0.032, 0.055), EARTH[index % 4], 0.5, 5)
		for vertex in range(start, shape.points.size()):
			shape.coordinates[vertex] = Vector2(index, float(giant))
	var debris := ShaderMaterial.new()
	debris.shader = preload("scatter.gdshader")
	var mesh := shape.mesh()
	mesh.surface_set_material(0, debris)
	mesh.custom_aabb = AABB(Vector3(-2, -0.1, -2), Vector3(4, 1, 4))
	return mesh
