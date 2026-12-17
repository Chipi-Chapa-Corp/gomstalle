extends Node3D

const Stains := preload("res://scenes/dawn/materials/stains.gd")
const Joinery := preload("../village/joinery.gd")
const RADIUS := preload("../clearing.gd").PEN_RADIUS
const STAKES := 17
const OVERHANG := 0.26
const OAK := Color("b89d78")
const SLOE := Color("86614c")
const BLOSSOM := Color("ece4d4")
const THORN := Color("b39a78")
const TWINE := Color("c9ad7c")
const LICHEN := Color("7d8a4a")

var _random := RandomNumberGenerator.new()
var _pen := Joinery.new()

func setup() -> void:
	_random.seed = 4117
	for index in STAKES:
		var angle := _angle(index)
		var height := _random.randf_range(1.42, 1.66)
		var foot := _ring(angle, RADIUS)
		var head := _ring(angle + _random.randf_range(-0.03, 0.03), RADIUS - OVERHANG)
		var girth := _random.randf_range(0.066, 0.084)
		var bark := OAK.darkened(_random.randf_range(0.05, 0.3))
		var shoulder := foot.lerp(head, 0.9) + Vector3.UP * height * 0.9
		_pen.limb([
			Vector4(foot.x, -0.08, foot.z, girth * 1.15),
			Vector4(lerpf(foot.x, head.x, 0.4), height * 0.4, lerpf(foot.z, head.z, 0.4), girth),
			Vector4(shoulder.x, shoulder.y, shoulder.z, girth * 0.9),
			Vector4(head.x, height, head.z, 0.004)
		], bark, 7)
		for facet in 3:
			var cut := TAU * (facet + _random.randf()) / 3.0
			var dress := Vector3(cos(cut), 0.0, sin(cut)) * girth * 0.55
			_pen.rod(shoulder + dress, Vector3(head.x, height - 0.01, head.z), 0.018, OAK.lightened(0.22), 0.2, 4)
		if index % 3 == 1:
			_pen.oval(foot.lerp(head, 0.15) + Vector3.UP * 0.22, Vector3(0.085, 0.06, 0.085), LICHEN.darkened(_random.randf_range(0.0, 0.4)), Basis(Vector3.UP, angle), 6)
	for band: float in [0.36, 0.78, 1.18]:
		_thorns(band)
	var gate := _angle(0) - PI / STAKES
	for height: float in [0.34, 0.74, 1.12]:
		var post := _lean(_angle(0), height)
		for turn in 3:
			var level := height + turn * 0.032
			_pen.oval(_lean(_angle(0), level), Vector3(0.1, 0.022, 0.1), TWINE.darkened(turn * 0.08), Basis(Vector3.UP, -_angle(0)), 8, Joinery.BARK)
		_pen.rod(post, _lean(_angle(STAKES - 1), height), 0.013, TWINE, 1.0, 5, Joinery.BARK)
		var knot := _lean(gate, height) + _ring(gate, 0.06)
		_pen.oval(knot, Vector3(0.045, 0.04, 0.035), TWINE.darkened(0.1), Basis(Vector3.UP, -gate), 8, Joinery.BARK)
		_pen.rod(knot, knot + Vector3(0, -0.16, 0) + _ring(gate, 0.03), 0.009, TWINE, 0.6, 4, Joinery.BARK)
	var mesh := MeshInstance3D.new()
	mesh.name = "Pen"
	mesh.mesh = _pen.bake()
	var surface := ShaderMaterial.new()
	surface.shader = preload("../cave/weathering.gdshader")
	Stains.soak(surface)
	surface.set_shader_parameter(&"grain", ImageTexture.create_from_image(preload("../cave/grain.res")))
	surface.set_shader_parameter(&"firepit", Vector3.DOWN * 100.0)
	mesh.material_override = surface
	add_child(mesh)

func _thorns(band: float) -> void:
	var steps := STAKES * 2
	for strand in 3:
		var withy: Array[Vector4] = []
		var phase := _random.randf() * TAU
		for step in steps + 1:
			var angle := _angle(0) + step * PI / STAKES
			var sway := 0.06 * sin(step * 1.3 + phase) + (0.05 if (step + strand) % 2 == 0 else -0.05)
			var point := _lean(angle, band + 0.06 * sin(step * 0.9 + phase + strand * 2.1)) + _ring(angle, sway)
			withy.append(Vector4(point.x, point.y, point.z, 0.03 - strand * 0.006))
		_pen.limb(withy, SLOE.darkened(_random.randf_range(0.0, 0.25)), 5)
	for spur in steps * 4:
		var angle := _angle(0) + (spur + _random.randf()) * TAU / (steps * 4)
		var root := _lean(angle, band + _random.randf_range(-0.06, 0.06))
		var outward := 1.0 if spur % 2 == 0 else -1.0
		var reach := _ring(angle + _random.randf_range(-0.7, 0.7), _random.randf_range(0.12, 0.22) * outward)
		var twig := root + reach + Vector3.UP * _random.randf_range(-0.08, 0.12)
		_pen.rod(root, twig, 0.014, SLOE, 0.25, 4)
		for barb in 3:
			var base := root.lerp(twig, 0.25 + barb * 0.28)
			var tip := base + reach.normalized().rotated(Vector3.UP, 1.1 * (barb % 2 * 2 - 1)) * 0.06 + Vector3.UP * _random.randf_range(-0.03, 0.04)
			_pen.rod(base, tip, 0.006, THORN, 0.05, 3)
		if spur % 5 == 0:
			for petal in 5:
				var bloom := twig + Vector3(_random.randf_range(-0.03, 0.03), _random.randf_range(-0.02, 0.03), _random.randf_range(-0.03, 0.03))
				_pen.oval(bloom, Vector3(0.014, 0.008, 0.014), BLOSSOM.darkened(_random.randf_range(0.0, 0.15)), Basis(Vector3.UP, petal), 4)

func _lean(angle: float, height: float) -> Vector3:
	return _ring(angle, RADIUS - OVERHANG * height / 1.5) + Vector3.UP * height

func _angle(index: int) -> float:
	return (index + 0.5) * TAU / STAKES

func _ring(angle: float, radius: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle)) * radius
