extends RefCounted

const Shape := preload("../forest/forest.gd").Shape
const RUSHES := [
	Vector3(-2.87, 0.79, 0.75), Vector3(-2.4, 1.1, 1.16),
	Vector3(-0.74, 0.62, 1.82), Vector3(1.38, 0.78, 1.58),
	Vector3(2.56, 1.13, 1.03), Vector3(3.21, 0.68, 0.57),
	Vector3(2.92, 0.89, -0.78), Vector3(1.77, 0.54, -1.57),
	Vector3(0.31, 1.08, -1.97), Vector3(-0.43, 0.58, -1.78),
	Vector3(-2.13, 0.94, -1.4), Vector3(-3.04, 0.57, -0.79),
]
const PADS := [
	Vector3(-2.09, 0.31, 0.62), Vector3(-1.64, 0.19, 0.91),
	Vector3(-1.45, 0.245, 0.41), Vector3(-0.89, 0.15, 0.76),
	Vector3(-0.41, 0.21, 1.22), Vector3(0.08, 0.105, 1.33),
	Vector3(1.42, 0.21, 0.98), Vector3(2.01, 0.295, 0.56),
	Vector3(2.44, 0.14, 0.28), Vector3(1.89, 0.115, 0.04),
	Vector3(1.68, 0.24, -0.73), Vector3(1.21, 0.16, -0.98),
	Vector3(0.82, 0.31, -1.28), Vector3(0.31, 0.2, -1.1),
	Vector3(-0.28, 0.155, -1.31), Vector3(-1.73, 0.25, -0.93),
	Vector3(-2.12, 0.135, -0.71), Vector3(-2.58, 0.14, -0.46),
]

var _random := RandomNumberGenerator.new()
var _shape := Shape.new()

func build(surface: float) -> ArrayMesh:
	_random.seed = 1924
	for patch: Vector3 in RUSHES:
		var center := Vector3(patch.x, 0.0, patch.z)
		for stem in 5:
			var root := center + _direction(stem * 2.4) * sqrt(float(stem)) * 0.17
			var size := patch.y * _random.randf_range(0.61, 1.08)
			var tint := Color("516b3d").lerp(Color("ac9b4a"), _random.randf())
			if stem < 3:
				_catkin(root, size, tint)
			for blade in 9:
				_ribbon(root, _direction(blade * 2.4 + size), size, tint)
		if patch.y > 0.7:
			_orchid(center * 0.81, _direction(patch.x), surface)
	for pad: Vector3 in PADS:
		var center := Vector3(pad.x, surface + 0.006, pad.z)
		_pad(center, pad.y, 52)
		for leaf in 8:
			var offset := _direction(_random.randf_range(0.0, TAU)) * (pad.y + _random.randf_range(0.042, 0.18))
			_pad(center + offset - Vector3.UP * 0.002, _random.randf_range(0.013, 0.048), 10)
	for patch: Vector3 in RUSHES:
		var bank := Vector3(patch.x, 0, patch.z) * 1.11
		for stone in 14:
			var offset := _direction(stone * 2.4) * _random.randf_range(0.07, 0.46)
			var size := _random.randf_range(0.034, 0.12)
			var tint := Color("555766").lerp(Color("69644b"), _random.randf())
			_shape.mound(bank + offset, Vector3(size, size * 0.76, size * 0.84), tint, 0.72, 10)
	return _shape.mesh()

func _direction(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle))

func _catkin(root: Vector3, height: float, tint: Color) -> void:
	var lean := _direction(_random.randf_range(0.0, TAU)) * _random.randf_range(0.025, 0.19)
	var stalk := tint * 0.86
	var velvet := Color("844834").lerp(Color("572e23"), _random.randf())
	var radius := _random.randf_range(0.021, 0.03) * sqrt(height)
	var profile := PackedVector2Array([
		Vector2(0, 0.45), Vector2(0.35, 0.38), Vector2(0.7, 0.29),
		Vector2(0.71, 0.78), Vector2(0.735, 0.97), Vector2(0.81, 1.0),
		Vector2(0.91, 0.93), Vector2(0.928, 0.72), Vector2(0.936, 0.14), Vector2(1.0, 0.018)
	])
	for ring in profile.size():
		var along := profile[ring].x
		var center := root + (lean * along + Vector3.UP) * along * height
		var paint := velvet if ring >= 3 and ring < 8 else stalk
		for side in 10:
			var normal := _direction(TAU * side / 10.0)
			var point := center + normal * radius * profile[ring].y
			_shape.point(point, normal, paint, 0.28, Vector2(side / 10.0, along))
		if ring > 0:
			_shape.strip(_shape.points.size() - 20, 10, true)

func _ribbon(root: Vector3, outward: Vector3, size: float, tint: Color) -> void:
	var height := size * _random.randf_range(0.57, 0.92)
	var spread := _random.randf_range(0.12, 0.62)
	var droop := spread * _random.randf_range(0.6, 1.47)
	var width := _random.randf_range(0.017, 0.035)
	var turn := _random.randf_range(-1.9, 1.9)
	for step in 10:
		var along := step / 9.0
		var center := root + outward * (0.033 + spread * size * along * along)
		center.y = height * (along - droop * pow(along, 3.2))
		var tangent := Vector3.UP * height * (1.0 - 3.2 * droop * pow(along, 2.2)) + outward * (2.0 * spread * size * along)
		var crosswise := outward.cross(Vector3.UP).rotated(tangent.normalized(), turn * along)
		var normal := crosswise.cross(tangent).normalized()
		var breadth := width * (1.0 - pow(along, 2.65))
		var paint := tint * (0.47 + 0.66 * smoothstep(0.0, 0.83, along))
		for side in range(-1, 2):
			var point := center + crosswise * side * breadth
			if side == 0:
				point += normal * breadth * 0.26
			_shape.point(point, (normal + crosswise * side * 0.48).normalized(), paint, 0.08, Vector2(side, along))
		if step > 0:
			_shape.strip(_shape.points.size() - 6, 3)

func _pad(center: Vector3, size: float, sides: int) -> void:
	var start := _random.randf_range(0, TAU)
	var tint := Color("426740").lerp(Color("849239"), _random.randf())
	for radius: float in [0.0, 0.32, 0.83, 0.98, 1.0, 0.995]:
		for side in sides + 1:
			var along := float(side) / sides
			var angle := start + along * (TAU - 0.38)
			var axis := _direction(angle)
			var fold := sin(angle * 4.0 + start) + cos(angle * 7.0 - start) * 0.61
			var point := center + axis * size * radius * (1.0 + fold * 0.028 + 0.012 * sin(angle * 19.0))
			point.y += size * radius * (0.013 + fold * 0.012 + smoothstep(0.84, 1.0, radius) * 0.011)
			var normal := (Vector3.UP - axis * (radius * 0.12 + fold * 0.09)).normalized()
			if radius == 0.995:
				point.y = center.y - 0.008
				normal = axis
			_shape.point(point, normal, tint, 0.55, Vector2(along, radius))
		if radius > 0.0:
			_shape.strip(_shape.points.size() - 2 * (sides + 1), sides + 1)

func _orchid(root: Vector3, outward: Vector3, surface: float) -> void:
	for sprig in 3:
		var direction := outward.rotated(Vector3.UP, 2.4 * sprig)
		var reach := _random.randf_range(0.14, 0.29)
		var end := root + Vector3.UP * (surface + reach) + direction * 0.12
		for bloom in 2:
			var center := end - Vector3.UP * (bloom * 0.055) - direction * (bloom * 0.045)
			_shape.leaf(root, center, 0.044, 0.007, Color("689949"))
			var facing := direction.rotated(Vector3.UP, bloom * 1.68)
			var side := facing.cross(Vector3.UP)
			for petal in 5:
				var angle := TAU * petal / 5.0
				var axis := side * sin(angle) + Vector3.UP * cos(angle)
				var length := 0.036 if petal == 0 else 0.048
				var tip := center + axis * length + facing * 0.019
				if petal == 2 or petal == 3:
					tip -= Vector3.UP * 0.024
				for row in 5:
					var along := row * 0.25
					var spread := 0.011 * sin(along * PI)
					var point := center.lerp(tip, along) - facing * spread * 0.66
					var tint := Color("99f8ff").lerp(Color("363bdd"), sqrt(along))
					for border in [-1, 1]:
						_shape.point(point + axis.cross(facing) * spread * border, facing, tint, 0.83, Vector2(0, along))
					if row > 0:
						_shape.strip(_shape.points.size() - 4, 2)
			_shape.mound(center + facing * 0.008, Vector3(0.008, 0.012, 0.008), Color("8effff"), 0.83)
