extends "res://scenes/dawn/village/joinery.gd"

const WOOD := Color("754434")
const IVY := Color("748e3e")
const LICHEN := Color("a99d51")
const SAP := Color("b76c3d")
const BURL_PROFILE := [
	Vector2(1.11, -0.51), Vector2(0.94, 0.05), Vector2(0.72, 0.45), Vector2(0.64, 0.49),
	Vector2(0.52, 0.18), Vector2(0.47, 0.25), Vector2(0.39, 0.11), Vector2(0.3, 0.16),
	Vector2(0.23, -0.01), Vector2(0.16, 0.07), Vector2(0, -0.32)
]
const GROWTH := [0.61, 0.78, 1.01, 1.33, 0.64, 1.05, 0.56, 1.0, 0.46, 0.86, 0.13]

var rng := RandomNumberGenerator.new()

func roots() -> void:
	rng.seed = 198647
	_root([Vector4(3.12, 4.93, -3.08, 1.18), Vector4(4.56, 2.71, -2.72, 1.21),
		Vector4(5.61, 0.76, -2.36, 0.88), Vector4(5.98, -0.83, -0.85, 0.98),
		Vector4(7.4, -2.12, 0.28, 0.76), Vector4(9.54, -2.91, -0.31, 0.39), Vector4(10.64, -3.52, 1.07, 0.11)])
	_root([Vector4(3.2, 1.84, -2.04, 1.24), Vector4(4.1, -1.14, -0.55, 1.14),
		Vector4(4.56, -1.35, 0.96, 1.09), Vector4(4.28, -1.67, 2.73, 0.79),
		Vector4(4.76, -2.13, 4.37, 0.64), Vector4(4.08, -2.62, 5.38, 0.39), Vector4(2.81, -3.42, 5.91, 0.18)])
	_root([Vector4(1.44, 1.52, -1.27, 1.03), Vector4(1.43, -1.16, -0.58, 1.14),
		Vector4(0.94, -1.44, 0.91, 1.28), Vector4(-0.49, -1.52, 1.82, 1.01),
		Vector4(-2.87, -2.22, 2.91, 1.19), Vector4(-3.85, -2.65, 4.46, 0.72),
		Vector4(-5.37, -2.88, 5.23, 0.31), Vector4(-5.75, -3.32, 5.92, 0.17)])
	_root([Vector4(-0.49, 5.6, -2.47, 1.11), Vector4(-1.61, 3.2, -2.14, 0.98),
		Vector4(-2.58, 1.21, -1.96, 0.87), Vector4(-2.93, -1.12, -0.61, 1.02),
		Vector4(-4.18, -1.97, 0.32, 0.79), Vector4(-6.19, -2.43, 0.52, 0.54),
		Vector4(-8.04, -2.94, 0.71, 0.37), Vector4(-9.57, -3.47, -0.2, 0.19)])
	_root([Vector4(-0.86, -1.57, 1.97, 0.91), Vector4(-0.54, -2.14, 3.05, 0.65),
		Vector4(0.36, -2.72, 3.86, 0.42), Vector4(0.76, -2.85, 4.94, 0.27),
		Vector4(-0.08, -2.99, 5.48, 0.18), Vector4(-0.52, -3.31, 5.81, 0.07)])
	_root([Vector4(-1.78, -2.71, 2.81, 1.1), Vector4(0.44, -2.48, 2.22, 1.34),
		Vector4(1.67, -2.22, 2.13, 1.39), Vector4(3.21, -2.28, 2.21, 1.21),
		Vector4(4.85, -2.61, 2.85, 0.77), Vector4(5.5, -3.42, 4.01, 0.32)])
	_root([Vector4(0.47, -3.11, 3.59, 0.36), Vector4(0.71, -2.02, 3.48, 0.51),
		Vector4(1.44, -1.16, 3.25, 0.55), Vector4(2.42, -1.08, 3.09, 0.51),
		Vector4(3.31, -1.63, 3.64, 0.46), Vector4(3.22, -2.64, 4.11, 0.33),
		Vector4(2.84, -3.29, 4.57, 0.14)])
	_root([Vector4(5.08, -0.73, -0.72, 0.79), Vector4(5.68, -1.28, 0.82, 0.68),
		Vector4(5.32, -2.29, 2.64, 0.5), Vector4(5.23, -2.71, 4.39, 0.27), Vector4(5.69, -3.31, 5.59, 0.11)])
	_root([Vector4(-1.09, -1.19, 1.63, 0.55), Vector4(-1.76, -1.78, 2.71, 0.43),
		Vector4(-2.65, -2.49, 4.41, 0.36), Vector4(-2.19, -2.64, 5.2, 0.21), Vector4(-2.84, -3.35, 6, 0.09)])
	for side in [-1, 1]:
		var axes := Basis(Vector3.UP, side * 0.21)
		var offset := Vector3(side * 4.1, -2.46, 4.93)
		burl(offset, axes, 0.29)
		fungus(offset + Vector3(-0.18, 0.21, 0.1), 0.89)
		fungus(offset + Vector3(-0.03, 0.14, 0.22), 0.56)
	for curl in 17:
		var west := curl < 10
		var angle := rng.randf_range(-1.55, 1.55)
		var shore := Vector3(rng.randf_range(-3.41, 0.42) if west else rng.randf_range(3.42, 4.86), -2.59, rng.randf_range(3.1, 4.2))
		var path: Array[Vector4] = []
		for step in 6:
			var radius := 0.27 - step * 0.045
			path.append(Vector4(clampf(shore.x, -6.73, 5.79), -3.17 + 0.102 * sin(step * 2.7 + curl) + radius * 2.09, minf(shore.z, 5.81), radius))
			shore += Vector3(sin(angle) * 0.52, 0, cos(angle) * 0.44)
			angle += rng.randf_range(-1.24, 1.24)
		limb(path, WOOD.darkened(rng.randf_range(0, 0.22)), 8)
	for clump in 15:
		var west := clump < 8
		var anchor := Vector3(rng.randf_range(-4.38, 0.11) if west else rng.randf_range(3.17, 5.39), -2.69, rng.randf_range(4.24, 5.62))
		thicket(anchor, rng.randf_range(0.29, 0.66), 15)
	beard(Vector3(-2.12, -1.35, 3.47), 0.68, 0.88)
	beard(Vector3(0.83, -1.45, 3.86), 0.46, 0.98)
	beard(Vector3(3.03, -1.21, 3.87), 0.42, 0.99)
	beard(Vector3(4.43, -1.79, 4.32), 0.55, 0.7)

func _root(path: Array[Vector4]) -> void:
	limb(path, WOOD, 20)
	for direction in [-1, 1]:
		var twist := rng.randf_range(0, TAU)
		var runner: Array[Vector4] = []
		for index in path.size():
			var source := path[index]
			var point := Vector3(source.x, source.y, source.z)
			var before := path[maxi(index - 1, 0)]
			var after := path[mini(index + 1, path.size() - 1)]
			var axis := Vector3(after.x - before.x, after.y - before.y, after.z - before.z).normalized()
			var tangent := axis.cross(Vector3.RIGHT).normalized()
			var radial := tangent.rotated(axis, twist + index * 0.81 * direction)
			var ridge := point + radial * source.w * 0.88
			runner.append(Vector4(ridge.x, ridge.y, ridge.z, source.w * rng.randf_range(0.19, 0.32)))
			if direction > 0 and index > 1 and index < path.size() - 1:
				var moss := point + Vector3.UP * 0.86 * source.w
				moss.y = minf(moss.y, -0.61 * source.w)
				thicket(moss, source.w * 0.78, 20)
		limb(runner, WOOD.lightened(0.018), 10)

func burl(origin: Vector3, axes: Basis, size: float) -> void:
	var knot := rng.randf_range(-0.63, 0.63)
	for course in BURL_PROFILE.size():
		var profile: Vector2 = BURL_PROFILE[course]
		for segment in 21:
			var angle := TAU * segment / 20
			var radial := Vector3(sin(angle), cos(angle), 0)
			var ridge := 0.74 + 0.058 * sin(3.0 * angle) + 0.04 * cos(5 * angle)
			var point := Vector3(radial.x * ridge, radial.y, 0) * profile.x + Vector3.BACK * profile.y
			var normal := (Vector3.BACK * 0.85 + radial * (0.57 if course < 3 else -0.63)).normalized()
			var color: Color = WOOD * GROWTH[course]
			var pose := axes * Basis(Vector3.BACK, knot)
			vertex(origin + pose * point * size, pose * normal, Color(color, FINISH[TIMBER]), Vector2(course * size * 0.14, angle * size))
		if course > 0:
			strip(20)

func archway() -> void:
	limb([Vector4(0.71, -0.24, -0.14, 0.32), Vector4(0.98, 0.16, 0.072, 0.31),
		Vector4(1.05, 0.49, 0.08, 0.22), Vector4(0.93, 0.85, 0.108, 0.19),
		Vector4(0.86, 1.24, 0.071, 0.24), Vector4(0.52, 1.63, 0.068, 0.23),
		Vector4(0.27, 1.8, 0.074, 0.15), Vector4(-0.49, 1.83, -0.18, 0.13)], WOOD, 20)
	limb([Vector4(-1.4, -0.16, -0.082, 0.22), Vector4(-1.08, 0.33, -0.028, 0.23),
		Vector4(-0.93, 0.8, 0.064, 0.19), Vector4(-0.86, 1.32, 0.063, 0.22),
		Vector4(-0.67, 1.63, 0.075, 0.17), Vector4(-0.14, 1.84, 0.008, 0.2),
		Vector4(0.62, 1.71, -0.18, 0.11)], WOOD, 18)
	limb([Vector4(0.69, -0.04, 0.36, 0.039), Vector4(0.88, 0.17, 0.31, 0.123),
		Vector4(0.86, 0.39, 0.242, 0.107), Vector4(1.05, 0.58, 0.232, 0.073),
		Vector4(1.11, 0.91, 0.151, 0.068), Vector4(1.28, 1.14, 0.078, 0.091),
		Vector4(1.39, 1.43, -0.63, 0.16)], WOOD, 12)
	limb([Vector4(-1.24, 0.39, 0.03, 0.142), Vector4(-0.85, 0.62, 0.172, 0.096),
		Vector4(-0.77, 1.19, 0.209, 0.072), Vector4(-0.43, 1.62, 0.191, 0.11),
		Vector4(0.26, 1.79, 0.195, 0.053), Vector4(0.92, 1.48, -0.18, 0.074)], WOOD, 12)
	burl(Vector3(1.052, 0.408, 0.298), Basis(Vector3.UP, 0.18), 0.113)
	thicket(Vector3(1.014, 0.132, 0.323), 0.269, 29)
	thicket(Vector3(-0.69, 0.138, 0.266), 0.186, 13)
	beard(Vector3(0.764, 1.387, 0.248), 0.274, 0.411)
	beard(Vector3(-0.406, 1.716, 0.222), 0.232, 0.293)
	beard(Vector3(0.286, 1.753, 0.223), 0.181, 0.203)
	for bracket in 5:
		var point := Vector3(1.01 + sin(bracket * 1.84) * 0.084, 0.737 + bracket * 0.094, 0.229)
		fungus(point, 0.39 + 0.075 * bracket)
	for stalk in 7:
		var root := Vector3(rng.randf_range(0.811, 1.143), 0.143, rng.randf_range(0.372, 0.467))
		var cap := root + Vector3(rng.randf_range(-0.04, 0.04), rng.randf_range(0.045, 0.154), 0.016)
		rod(root, cap, 0.017, Color("f5cea0"), 0.61, 6)
		oval(cap, Vector3(0.052, 0.041, 0.052), Color("c76432"), Basis.IDENTITY, 6, STONE)

func ashlar(center: Vector3, size: Vector3, color: Color, axes: Basis, taper: float) -> void:
	var start := vertices.size()
	block(center, size, color, axes, taper, STONE)
	for index in range(start, vertices.size()):
		var point := vertices[index]
		var gouge := sin(point.x * 17.73 + point.y * 26.28 + point.z * 31.1)
		var offset := Vector3(cos(point.y * 29.4), sin(point.x * 18.28), gouge)
		vertices[index] += offset * 0.009
		normals[index] = (normals[index] + offset * 0.11).normalized()
		colors[index] = colors[index].darkened(0.095 - gouge * 0.137)
		coordinates[index] += Vector2(gouge, offset.x) * 0.024

func thicket(center: Vector3, size: float, count: int) -> void:
	var color := IVY.lerp(LICHEN, rng.randf_range(0.07, 0.79))
	for clump in 5:
		var offset := Vector3(rng.randf_range(-0.61, 0.61), rng.randf_range(0.02, 0.19), rng.randf_range(-0.38, 0.38))
		oval(center + offset * size, Vector3(0.49, 0.23, 0.44) * size, color.darkened(rng.randf_range(0.17, 0.56)), Basis.IDENTITY, 6)
	for blade in count:
		var base := center + Vector3(rng.randf_range(-0.9, 0.9), 0.21, rng.randf_range(-0.59, 0.59)) * size
		var tip := base + Vector3(rng.randf_range(-0.42, 0.42), rng.randf_range(0.11, 0.43), 0.25) * size
		leaf(base, tip, 0.093 * size, color.darkened(rng.randf_range(-0.1, 0.37)), Vector3.BACK)

func fungus(origin: Vector3, size: float) -> void:
	var axes := Basis(Vector3.BACK, rng.randf_range(-0.29, 0.29))
	oval(origin, Vector3(0.173, 0.047, 0.161) * size, Color("f5cd8a"), axes)
	oval(origin + axes.y * size * 0.028, Vector3(0.168, 0.041, 0.148) * size, SAP, axes)
	oval(origin + axes.y * size * 0.051, Vector3(0.129, 0.037, 0.112) * size, WOOD, axes)
	oval(origin + axes.y * size * 0.073, Vector3(0.086, 0.027, 0.081) * size, SAP, axes)

func beard(root: Vector3, size: float, drop: float) -> void:
	thicket(root, size, 19)
	for strand in 13:
		var origin := root + Vector3(rng.randf_range(-0.61, 0.61), 0.16, 0.31) * size
		var last := origin
		var length := rng.randf_range(0.44, 1.14) * drop
		var drift := rng.randf_range(-0.16, 0.16)
		var tint := IVY.lerp(LICHEN, rng.randf()).darkened(rng.randf_range(0.08, 0.48))
		for tier in 7:
			var phase := (tier + 1) / 7.0
			var outward := sin(phase * 2.32) * 0.33 + 0.22 * sin(phase * 7.14)
			var point := origin + Vector3(drift * phase + 0.041 * sin(strand + tier), 0.0, outward) * size + Vector3.DOWN * length * phase
			var width := size * (0.122 - 0.098 * phase)
			leaf(last, point + Vector3.DOWN * 0.079 * length, width, tint, Vector3(0.25, 0, 1))
			last = point
