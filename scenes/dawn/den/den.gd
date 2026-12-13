extends Node3D

const Joinery := preload("../village/joinery.gd")
const RADIUS := preload("../clearing.gd").PEN_RADIUS
const STAKES := 13
const OAK := Color("8a7357")
const WILLOW := Color("9a8158")
const TWINE := Color("c9ad7c")

var _random := RandomNumberGenerator.new()

func setup() -> void:
	_random.seed = 4117
	var pen := Joinery.new()
	for index in STAKES:
		var angle := _angle(index)
		var lean := _random.randf_range(0.04, 0.1)
		var height := _random.randf_range(0.92, 1.14)
		var foot := _ring(angle, RADIUS)
		var head := _ring(angle + _random.randf_range(-0.03, 0.03), RADIUS + lean)
		var girth := _random.randf_range(0.062, 0.078)
		pen.limb([
			Vector4(foot.x, -0.06, foot.z, girth * 1.12),
			Vector4(lerpf(foot.x, head.x, 0.45), height * 0.45, lerpf(foot.z, head.z, 0.45), girth),
			Vector4(lerpf(foot.x, head.x, 0.88), height * 0.88, lerpf(foot.z, head.z, 0.88), girth * 0.8),
			Vector4(head.x, height, head.z, 0.006)
		], OAK.darkened(_random.randf_range(0.0, 0.22)), 7)
	for band: float in [0.2, 0.43, 0.66]:
		var withy: Array[Vector4] = []
		var phase := _random.randi_range(0, 1)
		for step in STAKES * 2 + 1:
			var angle := _angle(0) + step * PI / STAKES
			var weave := 0.1 if ((step >> 1) + phase) % 2 == 0 else -0.1
			var point := _ring(angle, RADIUS + band * 0.07 + (weave if step % 2 == 0 else 0.0))
			withy.append(Vector4(point.x, band + 0.025 * sin(step * 1.7 + band * 9.0), point.z, 0.026))
		pen.limb(withy, WILLOW.darkened(_random.randf_range(0.0, 0.15)), 5)
	for index in [0, STAKES - 1]:
		var angle := _angle(index)
		for height: float in [0.34, 0.78]:
			for turn in 3:
				var level := height + turn * 0.03
				var center := _ring(angle, RADIUS + level * 0.06) + Vector3.UP * level
				pen.oval(center, Vector3(0.095, 0.02, 0.095), TWINE.darkened(turn * 0.08), Basis(Vector3.UP, -angle), 8, Joinery.BARK)
	var gate := _ring(_angle(0) - PI / STAKES, RADIUS + 0.05)
	pen.rod(gate + Vector3.UP * 0.34, gate + Vector3.UP * 0.78, 0.016, TWINE, 1.0, 6, Joinery.BARK)
	var mesh := MeshInstance3D.new()
	mesh.name = "Pen"
	mesh.mesh = pen.bake()
	var surface := ShaderMaterial.new()
	surface.shader = preload("../cave/weathering.gdshader")
	surface.set_shader_parameter(&"grain", ImageTexture.create_from_image(preload("../cave/grain.res")))
	surface.set_shader_parameter(&"firepit", Vector3.DOWN * 100.0)
	mesh.material_override = surface
	add_child(mesh)

func _angle(index: int) -> float:
	return (index + 0.5) * TAU / STAKES

func _ring(angle: float, radius: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle)) * radius
