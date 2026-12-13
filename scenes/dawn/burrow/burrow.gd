extends Node3D

const Joinery := preload("res://scenes/dawn/village/joinery.gd")
const BARK := Color("674736")
const OAK := Color("aa633a")
const WALNUT := Color("502b23")
const IRON := Color("403039")
const COPPER := Color("c67f42")
const COB := Color("b18c71")
const MOSS := Color("768b36")
const LEAF := Color("4b752b")
const GLASS := Color("c15c0e")

var art := Joinery.new()
var random := RandomNumberGenerator.new()

func setup() -> void:
	random.seed = 15298
	_stump()
	_chimney()
	_door()
	_hood()
	_lantern()
	_garden()
	for side: int in [-1, 1]:
		var turn := Basis(Vector3.UP, side * 1.03)
		art.frame = Transform3D(turn, turn.z * 1.39 + Vector3.UP * (1.21 + side * 0.08))
		_window()
	for index in art.vertices.size():
		if is_equal_approx(art.colors[index].a, Joinery.FINISH[Joinery.STONE]):
			var point := art.vertices[index]
			art.coordinates[index] = Vector2(point.x + point.z * 0.63, point.y - point.z * 0.84)
	var tree := MeshInstance3D.new()
	tree.name = "RowanHollow"
	tree.mesh = art.bake()
	art = null
	add_child(tree)

func _pool(center: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = art.frame * center
	light.light_color = Color("ff9e43")
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.32
	light.light_specular = 0.32
	add_child(light)

func _rim(angle: float) -> float:
	return 2.92 - 0.33 * sin(angle) + 0.14 * cos(4.0 * angle) + 0.07 * sin(7.0 * angle)

func _stump() -> void:
	const SIDES := 96
	for row in 14:
		var rise := row / 13.0
		for side in SIDES + 1:
			var phase := side * TAU / SIDES
			var angle := phase + 0.18 * rise + 0.072 * sin(rise * 5.2 + 3.0 * phase)
			var radial := Vector3(sin(angle), 0, cos(angle))
			var split := 0.6 * sin(phase * 17.0 + rise * 2.0) + 0.4 * cos(phase * 29.0) + 0.32 * sin(phase * 9.0)
			var radius := 1.25 + 0.09 * split + 0.08 * cos(phase * 5.0 + 1.1) - 0.14 * rise
			var height := lerpf(-0.38, _rim(angle) + 0.07 * split - 0.078, rise)
			var point := radial * (radius + 0.22 * pow(1.0 - rise, 6.0)) + Vector3(-0.13 * rise * rise, height, 0)
			var normal := radial.rotated(Vector3.UP, -0.5 * cos(phase * 17.0 + rise * 2.0))
			var tint := BARK.darkened(0.13 - 0.24 * split + 0.23 * pow(1.0 - rise, 4.0))
			art.vertex(point, normal, Color(tint, Joinery.FINISH[Joinery.BARK]), Vector2(phase * 1.13, height))
		if row > 0:
			art.strip(SIDES)
	for root in 9:
		var yaw := 0.66 + root * 0.62
		art.frame = Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO)
		var high := random.randf_range(1.7, 2.48)
		art.limb([Vector4(0, high, 0.87, 0.22), Vector4(0.04, high * 0.48, 1.06, 0.34), Vector4(-0.07, 0.46, 1.41, 0.37), Vector4(0.13, 0.13, 1.82, 0.25), Vector4(0.22, -0.16, 2.20, 0.09)], BARK, 14)
		_moss(Vector3(-0.04, 0.44, 1.73), 0.31, Basis(Vector3.RIGHT, 0.71))
	art.frame = Transform3D.IDENTITY
	art.oval(Vector3(-0.09, 2.68, 0), Vector3(1.11, 0.42, 1.08), MOSS.darkened(0.34), Basis(Vector3.BACK, -0.29), 16, Joinery.STONE)
	for index in 27:
		var angle := TAU * index / 27.0
		var radial := Vector3(sin(angle), 0, cos(angle))
		var center := Vector3(-0.13, _rim(angle), 0) + radial * 0.95
		_moss(center, random.randf_range(0.32, 0.49), Basis(Vector3.UP, angle))
		if index % 4 == 2:
			_ivy(center + radial * 0.27, radial, random.randi_range(5, 11))
	for bracket: Vector4 in [Vector4(-1.26, 2.33, 0.296, 0.26), Vector4(-1.126, 2.21, 0.59, 0.205), Vector4(-1.207, 2.07, 0.413, 0.154)]:
		var foot := Vector3(bracket.x, bracket.y, bracket.z)
		var axes := Basis(Vector3.BACK, -0.17)
		var extent := Vector3(1.0, 0.23, 1.19) * bracket.w
		art.oval(foot, extent, Color("f5bb76"), axes, 10, Joinery.STONE)
		art.oval(foot + Vector3.UP * bracket.w * 0.104, extent * Vector3(0.978, 1.29, 0.946), Color("b65526"), axes, 10, Joinery.STONE)
	_sprouts(Vector3(-0.72, 3.31, 0.38), 0.29)
	_sprouts(Vector3(0.72, 2.79, 0.21), 0.23)

func _moss(center: Vector3, size: float, axes: Basis) -> void:
	for tuft in 5:
		var angle := tuft * 2.4
		var reach := 0.0 if tuft == 0 else random.randf_range(0.45, 0.84)
		var offset := Vector3(sin(angle), 0.1, cos(angle)) * reach
		var extent := size * (1.0 - reach * 0.8)
		var shade := MOSS.darkened(random.randf_range(-0.09, 0.32))
		art.oval(center + axes * offset * size, Vector3(1.0, 0.56, 0.91) * extent, shade, axes, 8 if tuft == 0 else 5, Joinery.STONE)

func _chimney() -> void:
	art.frame = Transform3D(Basis(Vector3.BACK, -0.13), Vector3(0.26, 2.74, -0.24))
	for row in 4:
		for side in 2:
			var pose := Basis(Vector3.UP, PI * 0.5 * row)
			var center := pose * Vector3(0.105 * (2 * side - 1), row * 0.15, 0)
			art.block(center, Vector3(0.21, 0.158, 0.43), BARK.lightened(random.randf_range(0.08, 0.33)), pose, 0.94, Joinery.STONE)
	art.block(Vector3.UP * 0.55, Vector3(0.53, 0.12, 0.51), COB, Basis.IDENTITY, 1.04, Joinery.STONE)
	var elbow := Vector3(0, 0.77, 0)
	var bend := Vector3(0.21, 0.96, 0)
	var crown := Vector3(0.21, 1.29, 0)
	art.rod(Vector3.UP * 0.58, elbow, 0.13, IRON, 1.0, 12, Joinery.METAL)
	art.rod(elbow, bend, 0.13, IRON, 1.0, 12, Joinery.METAL)
	art.rod(bend, crown, 0.13, IRON, 1.0, 12, Joinery.METAL)
	for joint: Vector3 in [elbow, bend]:
		art.oval(joint, Vector3.ONE * 0.135, IRON, Basis.IDENTITY, 12, Joinery.METAL)
	for height: float in [1.01, 1.22]:
		var band := Vector3(0.21, height, 0)
		art.rod(band, band + Vector3.UP * 0.044, 0.147, COPPER, 1.0, 12, Joinery.METAL)
	for index in 4:
		var brace := crown + Vector3.BACK.rotated(Vector3.UP, PI * index * 0.5) * 0.109
		art.rod(brace, brace + Vector3.UP * 0.13, 0.013, IRON)
	art.rod(crown + Vector3.UP * 0.12, crown + Vector3.UP * 0.27, 0.245, Color("965032"), 0.15, 12, Joinery.METAL)
	art.oval(crown + Vector3.UP * 0.28, Vector3.ONE * 0.045, COPPER, Basis.IDENTITY, 8, Joinery.METAL)
	art.frame = Transform3D.IDENTITY

func _ring(center: Vector3, radius: float, gauge: float, tint: Color, finish: int, arch := false) -> void:
	var sections := 16 if arch or radius < 0.11 else 32
	for section in sections + 1:
		var angle := PI * (section / float(sections) - 0.5) if arch else TAU * section / sections
		var radial := Vector3(sin(angle), cos(angle), 0)
		for side in 9:
			var turn := TAU * side / 8.0
			var normal := Vector3.BACK * cos(turn) - radial * sin(turn)
			var point := center + radial * radius + normal * gauge
			art.vertex(point, normal, Color(tint, Joinery.FINISH[finish]), Vector2(turn * gauge, angle * radius))
		if section > 0:
			art.strip(8)

func _glass(center: Vector3, radius: float) -> void:
	art.rod(center + Vector3.FORWARD * 0.07, center, radius * 1.23, WALNUT, 1.0, 32, Joinery.TIMBER)
	_ring(center, radius * 1.11, radius * 0.14, OAK, Joinery.TIMBER)
	_ring(center + Vector3.BACK * 0.023, radius, radius * 0.043, COPPER, Joinery.METAL)
	for ring in 3:
		var reach: float = radius * [0.0, 0.73, 1.0][ring]
		for side in 33:
			var angle := TAU * side / 32.0
			var radial := Vector3(sin(angle), cos(angle), 0)
			var glass := GLASS.lerp(Color("ffb735"), 1.0 - 0.41 * ring - 0.09 * radial.y * ring)
			var offset := radial * reach
			art.vertex(center + offset + Vector3.BACK * 0.014, Vector3.BACK, glass, Vector2(offset.x, offset.y))
		if ring > 0:
			art.strip(32)
	for axis: Vector3 in [Vector3.RIGHT, Vector3.UP]:
		var hub := center + Vector3.BACK * 0.03
		art.beam(hub - axis * radius, hub + axis * radius, radius * 0.14, 0.029, WALNUT)

func _door() -> void:
	var arch := Vector3(0, 1.04, 1.39)
	art.rod(arch + Vector3.FORWARD * 0.56, arch, 0.73, WALNUT, 1.0, 36)
	art.block(Vector3(0, 0.54, 1.12), Vector3(1.48, 1.06, 0.54), WALNUT)
	for plank in range(-3, 4):
		var tone := Color("8c3928").darkened(random.randf_range(-0.02, 0.17))
		for row in 11:
			var rise := row * 0.1
			for offset: float in [-0.069, -0.06, 0.0, 0.06, 0.069]:
				var edge := absf(offset) > 0.065
				var across := plank * 0.14 + offset
				var height := lerpf(0.23, 1.04 + sqrt(0.25 - across * across), rise)
				var bend := sin(height * 4.2 + across * 1.75) * 0.016
				var depth := 1.485 - across * across * 0.061 + 0.014 * sin(height * 2.45)
				var normal := Vector3(offset * (12.0 if edge else 1.6), 0, 1)
				var point := Vector3(across + bend, height, depth - (0.024 if edge else 0.0))
				var color := tone.darkened(0.34 if edge else 0.0)
				art.vertex(point, normal, Color(color, Joinery.FINISH[Joinery.TIMBER]), Vector2(across + plank, height))
			if row > 0:
				art.strip(4)
	for side: int in [-1, 1]:
		for course in 4:
			var center := Vector3(0.66 * side, 0.13 + 0.26 * course, 1.23)
			var tint := COB.darkened(random.randf_range(0.04, 0.29))
			art.block(center, Vector3(0.239, 0.256, 0.64), tint, Basis(Vector3.BACK, random.randf_range(-0.03, 0.03)), 0.98, Joinery.STONE)
		art.block(Vector3(side * 0.53, 0.61, 1.485), Vector3(0.094, 0.86, 0.139), OAK)
	for section in range(-5, 6):
		var axes := Basis(Vector3.BACK, section * PI / 11.0)
		var center := arch + axes.y * 0.664 + Vector3.FORWARD * 0.146
		var tint := COB.darkened(random.randf_range(0.04, 0.24))
		art.block(center, Vector3(0.159, 0.234, 0.63), tint, axes, 1.4, Joinery.STONE)
	_ring(arch + Vector3.BACK * 0.099, 0.53, 0.058, OAK, Joinery.TIMBER, true)
	_pine_mark(Vector3(0, 1.703, 1.562))
	_glass(Vector3(0, 1.19, 1.545), 0.182)
	for height: float in [0.44, 0.924]:
		var center := Vector3(-0.34, height, 1.514)
		art.block(center, Vector3(0.089, 0.343, 0.039), IRON, Basis(Vector3.BACK, -PI * 0.5), 0.61, Joinery.METAL)
		art.block(center + Vector3.RIGHT * 0.159, Vector3(0.081, 0.081, 0.037), IRON, Basis(Vector3.BACK, PI * 0.25), 1.0, Joinery.METAL)
		art.rod(center + Vector3(-0.16, -0.07, 0.019), center + Vector3(-0.16, 0.07, 0.019), 0.028, IRON, 1.0, 8, Joinery.METAL)
		for offset: float in [-0.09, 0.04, 0.16]:
			art.oval(center + Vector3(offset, 0, 0.02), Vector3.ONE * 0.015, COPPER, Basis.IDENTITY, 6, Joinery.METAL)
	var clasp := Vector3(0.313, 0.751, 1.518)
	art.block(clasp, Vector3(0.143, 0.143, 0.056), IRON, Basis(Vector3.BACK, PI * 0.25), 1.0, Joinery.METAL)
	art.rod(clasp, clasp + Vector3.BACK * 0.084, 0.042, COPPER, 0.89, 10, Joinery.METAL)
	_ring(clasp + Vector3(0, -0.075, 0.076), 0.084, 0.018, Color("d79850"), Joinery.METAL)
	for step in 3:
		var center := Vector3(0.036 * sin(step * 4.0), 0.1 - step * 0.042, 1.533 + step * 0.268)
		art.block(center, Vector3(1.29 - step * 0.108, 0.295 - step * 0.083, 0.36), Color("998173"), Basis(Vector3.UP, 0.038 - step * 0.027), 0.97, Joinery.STONE)

func _pine_mark(center: Vector3) -> void:
	art.beam(center + Vector3.DOWN * 0.07, center + Vector3.UP * 0.076, 0.015, 0.012, WALNUT)
	for side: int in [-1, 1]:
		for row in 3:
			var top := center + Vector3.UP * (0.072 - 0.035 * row)
			art.beam(top, top + Vector3(side * (0.031 + 0.012 * row), -0.039, 0), 0.014, 0.013, WALNUT)

func _window() -> void:
	art.rod(Vector3.FORWARD * 0.62, Vector3.ZERO, 0.58, WALNUT, 0.87, 28)
	for index in 14:
		var pose := Basis(Vector3.BACK, index * TAU / 14.0)
		var center := pose.y * 0.447 + Vector3.FORWARD * 0.161
		art.block(center, Vector3(0.165, 0.179, 0.453), COB.darkened(random.randf_range(0.0, 0.18)), pose, 1.46, Joinery.STONE)
	_glass(Vector3.BACK * 0.095, 0.308)
	for side: int in [-1, 1]:
		var offset := Vector3(0.157 * side, 0, 0.12)
		art.beam(offset + Vector3.DOWN * 0.262, offset + Vector3.UP * 0.262, 0.019, 0.025, WALNUT)
	art.beam(Vector3(-0.55, -0.443, 0.021), Vector3(0.55, -0.443, 0.021), 0.109, 0.46, OAK)
	for index in 5:
		_sprouts(Vector3((index - 2) * 0.19, -0.39, 0.133), random.randf_range(0.119, 0.23))
	_ivy(Vector3(0.37, -0.33, 0.253), Vector3.BACK, 6)
	_pool(Vector3(0, 0.04, 0.46), 0.36, 1.43)

func _hood() -> void:
	var center := Vector3(0, 1.12, 1.795)
	_ring(center, 0.944, 0.061, OAK, Joinery.TIMBER, true)
	_ring(center + Vector3.BACK * 0.044, 0.94, 0.019, Color("d19353"), Joinery.TIMBER, true)
	for direction: int in [-1, 1]:
		for row in 4:
			for tile in 5:
				var depth := 0.856 + tile * 0.236 + random.randf_range(-0.012, 0.012)
				var start := art.vertices.size()
				var color := Color("65423b").lerp(Color("a65733"), random.randf())
				var length := random.randf_range(0.444, 0.476)
				art.block(Vector3.ZERO, Vector3(0.239, length, 0.079), color, Basis.IDENTITY, 1.04)
				for index in range(start, art.vertices.size()):
					var point := art.vertices[index]
					var progress := point.y / length + 0.5
					var angle := direction * (row * 0.359 + length * progress - 0.041)
					var axes := Basis(Vector3.BACK, -angle)
					var radius := 1.044 - 0.031 * row + 0.054 * progress + point.z
					var curl := 0.07 * pow(depth + direction * point.x - 1.18, 2.0)
					var local := Vector3(0, 1.12 + curl, depth + direction * point.x)
					art.vertices[index] = local + axes.y * radius
					art.coordinates[index] += Vector2(depth, row + direction * 0.68)
					var normal := art.normals[index]
					art.normals[index] = axes * Vector3(direction * normal.y, normal.z, direction * normal.x)
		var edge := Vector3(0.933 * direction, 1.19, 1.765)
		art.beam(edge + Vector3.FORWARD * 0.94, edge + Vector3.BACK * 0.095, 0.142, 0.153, BARK, Vector3.UP)
		art.beam(edge + Vector3(-0.24 * direction, -0.371, -0.54), edge, 0.114, 0.116, OAK)
		art.rod(edge, edge + Vector3.BACK * 0.112, 0.04, COPPER, 0.93, 8, Joinery.METAL)
	art.beam(Vector3(0, 2.18, 0.81), Vector3(0, 2.241, 1.98), 0.175, 0.165, BARK, Vector3.UP)
	art.block(Vector3(0, 2.243, 1.981), Vector3(0.089, 0.089, 0.027), COPPER, Basis(Vector3.BACK, PI * 0.25), 1.0, Joinery.METAL)
	for tuft in 7:
		var angle := -0.86 + tuft * 0.222
		var spot := Vector3(0, 1.135, 1.195) + Vector3(sin(angle), cos(angle), 0) * 1.156
		_moss(spot, random.randf_range(0.17, 0.272), Basis(Vector3.BACK, -angle))
	_ivy(Vector3(0.828, 1.819, 1.927), Vector3.BACK, 9)

func _lantern() -> void:
	var center := Vector3(-0.856, 1.117, 1.878)
	art.rod(center + Vector3(0.16, 0.595, -0.081), center + Vector3(0.0, 0.407, 0), 0.023, IRON, 0.87, 8, Joinery.METAL)
	art.rod(center + Vector3.UP * 0.412, center + Vector3.UP * 0.209, 0.017, IRON)
	_ring(center + Vector3.UP * 0.284, 0.058, 0.012, COPPER, Joinery.METAL)
	var base := center + Vector3.DOWN * 0.126
	var top := center + Vector3.UP * 0.107
	art.rod(base, top, 0.104, Color("ffaf3d"), 1.16, 6, Joinery.GLOW)
	art.rod(base + Vector3.DOWN * 0.072, base, 0.069, IRON, 1.95, 6, Joinery.METAL)
	art.rod(base, base + Vector3.UP * 0.027, 0.125, COPPER, 1.0, 6, Joinery.METAL)
	art.rod(top, top + Vector3.UP * 0.122, 0.161, IRON, 0.23, 6, Joinery.METAL)
	art.rod(top, top + Vector3.DOWN * 0.018, 0.158, COPPER, 1.0, 6, Joinery.METAL)
	for side in 6:
		var axis := Vector3.BACK.rotated(Vector3.UP, TAU * side / 6.0)
		art.rod(base + axis * 0.104, top + axis * 0.122, 0.012, IRON)
	_pool(center + Vector3(0.246, 0.024, 0.124), 1.22, 2.31)

func _ivy(origin: Vector3, outward: Vector3, count: int) -> void:
	var along := Vector3.UP.cross(outward)
	var stem := origin
	for index in count:
		var size := 0.164 - 0.071 * index / count
		var next := stem + Vector3.DOWN * 0.086 + along * (0.036 * cos(index * 0.74))
		art.rod(stem, next, 0.009, LEAF.darkened(0.42), 1.0, 5)
		var direction := along * (1 if index % 2 == 0 else -1)
		var tip := stem + (Vector3.DOWN + direction * 0.89 + outward * 0.26) * size
		art.leaf(stem, tip, size * 0.57, LEAF.lightened(random.randf_range(-0.14, 0.22)), outward)
		stem = next

func _sprouts(base: Vector3, size: float) -> void:
	for index in 11:
		var axis := Vector3.BACK.rotated(Vector3.UP, index * 2.4)
		var spread := random.randf_range(0.22, 1.0)
		var tip := base + (axis * spread + Vector3.UP * (1.0 - spread * 0.82)) * size
		art.leaf(base, tip, 0.179 * size, LEAF.lerp(MOSS, random.randf()), Vector3.UP - axis * 0.47)
	var center := base + Vector3.UP * size * 0.83
	art.rod(base, center, size * 0.029, LEAF, 0.87, 5)
	var bloom := Color("ffc33b") if random.randf() > 0.65 else Color("fff3d4")
	var tilt := Basis(Vector3.RIGHT, -0.536)
	for petal in 6:
		var pose := tilt * Basis(Vector3.BACK, TAU * petal / 6.0)
		art.oval(center + pose.y * size * 0.148, Vector3(0.085, 0.128, 0.049) * size, bloom, pose, 6)
	art.oval(center, Vector3.ONE * size * 0.096, Color("efa22e"), tilt, 6)

func _garden() -> void:
	for side: int in [-1, 1]:
		for tuft in 8:
			var angle := 0.36 + tuft * 0.155
			var radial := Vector3(sin(angle) * side, 0, cos(angle))
			var root := radial * random.randf_range(1.71, 1.94)
			_moss(root, 0.257, Basis.IDENTITY)
			_sprouts(root + Vector3.UP * 0.083, random.randf_range(0.16, 0.362))
		var pot := Vector3(0.847 * side, 0.0, 1.721)
		art.rod(pot, pot + Vector3.UP * 0.295, 0.138, Color("a5492c"), 1.38, 12, Joinery.STONE)
		art.rod(pot + Vector3.UP * 0.245, pot + Vector3.UP * 0.31, 0.207, Color("bb5631"), 1.04, 12, Joinery.STONE)
		for index in 5:
			var point := pot + Vector3.UP * 0.305 + Vector3.BACK.rotated(Vector3.UP, index * 2.4) * 0.115
			_sprouts(point, random.randf_range(0.145, 0.296))
