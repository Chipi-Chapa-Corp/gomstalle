extends Node3D

const GROUND := preload("res://scenes/dawn/forest/soil.gdshader")
const WOODLAND := preload("res://scenes/dawn/forest/woodland.gdshader")
const Clearing := preload("res://scenes/dawn/clearing.gd")
const Paths := preload("res://scenes/dawn/paths.gd")
const MILL_YARD := Rect2(-2.05, -2.52, 6.25, 4.1)
const MILL_STREAM := Rect2(1.05, 1.58, 3.15, 4.74)
const CAVE := Rect2(-29, 0.6, 10.0, 10.8)
const LODGE := Rect2(20.5, -6.5, 5, 5)
const WILLOW := Rect2(-13.5, -21.5, 7.0, 7.0)
const MILL_RUN := Rect2(-25.5, -6.3, 14.5, 4)
const FOUNDATIONS := [CAVE, LODGE, WILLOW, MILL_RUN]
const MARSH := Vector2(14, -1)
const GREENWOOD := Color("684335")
const BEDROCK := Color("575760")
const LICHEN := Color("66763a")
const WIND := 0.13
const FIELD := Vector2(21.0, 16.0)
const BRIDGE_GROVE := [
	Vector3(-20.3, 1.91, -38), Vector3(-24.6, 1.46, -46), Vector3(-16.8, 1.86, -38),
	Vector3(-25.5, 1.37, -52), Vector3(-19.1, 1.59, -46), Vector3(-16.3, 1.32, -46),
]
const ANCIENT_TREES := [
	[Vector2(26.4, -13.3), Vector2(-25.4, 17.8), Vector2(8.7, 20.9), Vector2(-8.2, 20.5)],
	[Vector2(-26.2, -13.1), Vector2(25.4, 8.7), Vector2(-17.7, 20.7), Vector2(17.2, -20.8)],
	[Vector2(-19.9, -20.9), Vector2(26.0, 3.6), Vector2(0.8, 20.7), Vector2(18.6, 20.9)]
]

var _random := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _material := ShaderMaterial.new()
var _foliage := ShaderMaterial.new()

class Shape:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var coordinates := PackedVector2Array()

	func point(position: Vector3, normal: Vector3, color: Color, surface := 1.0, uv := Vector2.ZERO) -> void:
		points.append(position)
		normals.append(normal)
		colors.append(Color(color, surface))
		coordinates.append(uv)

	func strip(start: int, count: int, wrap := false) -> void:
		for side in count if wrap else count - 1:
			var left := start + side
			var right := start + (side + 1) % count
			indices.append_array(PackedInt32Array([left, left + count, right, right, left + count, right + count]))

	func crown(center: Vector3, normal: Vector3, tint: Color, surface: float, count: int) -> void:
		var peak := points.size()
		point(center, normal, tint, surface)
		for side in count:
			indices.append_array(PackedInt32Array([peak - count + side, peak, peak - count + (side + 1) % count]))

	func timber(path: Array[Vector4], tint: Color, sides: int) -> void:
		var radial := Vector3.ZERO
		var along := 0.0
		var radius := 0.0
		for ring in path:
			radius = maxf(ring.w, radius)
		for index in path.size():
			var ring := path[index]
			var delta := path[mini(index + 1, path.size() - 1)] - path[maxi(index - 1, 0)]
			var axis := Vector3(delta.x, delta.y, delta.z).normalized()
			if index == 0:
				radial = axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
			else:
				along += ring.distance_to(path[index - 1])
			var lateral := axis.cross(radial).normalized()
			radial = lateral.cross(axis)
			for side in sides + 1:
				var angle := TAU * side / sides
				var direction := radial * cos(angle) + lateral * sin(angle)
				var rib := 0.09 * sin(angle * 5 + along * 0.7) + 0.046 * cos(angle * 11 - along)
				var position := Vector3(ring.x, ring.y, ring.z) + direction * ring.w * (1.0 + rib)
				var uv := Vector2(angle * radius * 0.56, along)
				point(position, direction, tint * (0.92 + 1.45 * rib), 0.16, uv)
			if index > 0:
				strip(points.size() - 2 * (sides + 1), sides + 1)

	func mound(center: Vector3, size: Vector3, tint: Color, surface: float, sides := 7) -> void:
		var phase := center.x * 32.6 + center.z * 14.3
		for ring in 3:
			var level := -0.57 if ring == 0 else 0.17 if ring == 1 else 0.75
			var radius := 0.76 if ring == 0 else 1.0 if ring == 1 else 0.73
			for side in sides:
				var angle := TAU * side / sides
				var direction := Vector3(sin(angle), 0, cos(angle))
				var facet := sin(phase + side * 2.8 + ring * 0.53)
				var point_height := level + 0.16 * facet
				var normal := (direction + Vector3.UP * point_height).normalized()
				var position := direction * radius * (1.0 + 0.16 * facet) + Vector3.UP * point_height
				point(center + size * position, normal, tint * (0.86 + 0.18 * point_height + 0.11 * facet), surface)
			if ring > 0:
				strip(points.size() - 2 * sides, sides, true)
		crown(center + size * Vector3.UP, Vector3.UP, tint * 1.08, surface, sides)

	func leaf(base: Vector3, tip: Vector3, arch: float, width: float, color: Color, petal := false) -> void:
		var start := points.size()
		var across := (tip - base).cross(Vector3.UP).normalized()
		var shoulder := base.lerp(tip, 0.43) + Vector3.UP * arch
		var crest := base.lerp(tip, 0.89 if petal else 0.75) + Vector3.UP * arch * 0.67
		var taper := width * (0.72 if petal else 0.55)
		point(base, Vector3.UP, color * 0.52)
		point(shoulder - across * width, Vector3.UP - across * 0.32, color * 0.97, 1.0, Vector2(-1, 0.43))
		point(shoulder + across * width, Vector3.UP + across * 0.32, color * 0.83, 1.0, Vector2(1, 0.43))
		point(crest - across * taper, Vector3.UP - across * 0.24, color * 1.08, 1.0, Vector2(-0.65, 0.79))
		point(crest + across * taper, Vector3.UP + across * 0.24, color * 0.96, 1.0, Vector2(0.65, 0.79))
		point(tip, Vector3.UP, color * 1.17, 1.0, Vector2(0, 1))
		indices.append_array(PackedInt32Array([start, start + 1, start + 2, start + 1, start + 3, start + 2, start + 2, start + 3, start + 4, start + 3, start + 5, start + 4]))

	func mesh() -> ArrayMesh:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = colors
		data[Mesh.ARRAY_TEX_UV] = coordinates
		data[Mesh.ARRAY_INDEX] = indices
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		return result

func setup() -> void:
	_random.seed = 72654
	_noise.frequency = 0.046
	_noise.fractal_octaves = 4
	var grain := _noise.get_seamless_image(256, 256)
	grain.generate_mipmaps()
	var texture := ImageTexture.create_from_image(grain)
	var cells := FastNoiseLite.new()
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	cells.frequency = 0.048
	var lines := cells.get_seamless_image(256, 256)
	lines.generate_mipmaps()
	var faults := ImageTexture.create_from_image(lines)
	_material.shader = WOODLAND
	_material.set_shader_parameter("grain", texture)
	_material.set_shader_parameter("faults", faults)
	_foliage = _material.duplicate()
	_foliage.set_shader_parameter("wind", WIND)
	var soil := ShaderMaterial.new()
	soil.shader = GROUND
	soil.set_shader_parameter("grain", texture)
	soil.set_shader_parameter("faults", faults)
	var earth := MeshInstance3D.new()
	earth.mesh = _terrain()
	earth.material_override = soil
	earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(earth)
	_trees()
	_stones()
	_understory()
	_old_growth()
	_sedges()

func _margin(east: float, south: float) -> float:
	return maxf(absf(east) - FIELD.x, absf(south) - FIELD.y)

func _reserved(point: Vector2, width: float) -> bool:
	for site: Rect2 in FOUNDATIONS:
		if site.grow(width).has_point(point):
			return true
	return false

func _under_oak(point: Vector2, radius: float) -> bool:
	for sites: Array in ANCIENT_TREES:
		for tree: Vector2 in sites:
			if tree.distance_to(point) < 2.56 + radius:
				return true
	return false

func _valley(east: float, south: float) -> float:
	var sight := Vector2(east, south + 11.0).normalized()
	return smoothstep(0.52, 0.84, sight.dot(Vector2(-0.4, -0.916)))

func _height(east: float, south: float) -> float:
	var margin := _margin(east, south)
	if margin <= 0.0:
		return 0.0
	var field := Vector2(east, south)
	var drop := 1.0
	for site: Rect2 in FOUNDATIONS:
		var delta := (field - site.get_center()).abs() - site.size * 0.5
		drop *= smoothstep(0.0, 3.0, maxf(delta.x, delta.y))
	var ridge := _noise.get_noise_2d(east * 0.38, south * 0.38)
	var valley := _valley(east, south)
	var banks := smoothstep(0.0, 13.0, margin) * (4.2 + 5.2 * ridge - 21.0 * valley * smoothstep(2.0, 12.0, margin))
	return drop * (banks + smoothstep(10.0, 84.0, margin) * (22.0 + 28.0 * ridge))

func _path(east: float, south: float) -> float:
	var crossroad := absf(south - sin(east * 0.36) * 2.4)
	var approach := absf(east - sin(south * 0.43) * 2.2)
	var loop := absf(Vector2(east * 0.72, south + 0.5).length() - 9.8 + sin(east * 0.6) * 0.67)
	var mill := Vector2(east, south) - Clearing.MILL
	var mill_lane := maxf(absf(mill.x + 0.56 - 0.47 * sin(mill.y * 0.67)), absf(mill.y - 5.8) - 4.5)
	var edge := _margin(east, south) + 2.0
	return maxf(minf(minf(crossroad, approach), minf(loop * 1.32, mill_lane)), edge)

func _terrain() -> ArrayMesh:
	var ground := Shape.new()
	var columns := 185
	for row in columns:
		var south := _grid(92 - row)
		for column in columns:
			var east := _grid(column - 92)
			var height := _height(east, south)
			var normal := Vector3(height - _height(east + 0.3, south), 0.3, height - _height(east, south + 0.3)).normalized()
			var path := 1.0 - smoothstep(0.05, 2.1, _path(east, south))
			var margin := _margin(east, south)
			var tint := 1.0 - smoothstep(-3.0, 14.0, margin) * 0.48
			var shade := 0.0
			if margin < 3.0:
				for root: Vector2 in Clearing.ROOTS:
					shade = maxf(shade, 1.0 - smoothstep(0.55, 3.9, root.distance_to(Vector2(east, south))))
			ground.point(Vector3(east, height, south), normal, Color(path, tint, shade))
		if row > 0:
			ground.strip((row - 1) * columns, columns)
	return ground.mesh()

func _grid(index: int) -> float:
	var step := absi(index)
	return signi(index) * (minf(step, 52.0) * 0.5 + maxf(0, step - 52) * 1.45 + maxf(0, step - 72) * 2.2)

func _batch(mesh: Mesh, transforms: Array[Transform3D], shadows: bool, sway := false) -> void:
	if not shadows and mesh.surface_get_array_len(0) * transforms.size() < 50000:
		_instances(mesh, transforms, false, sway)
		return
	var sectors: Dictionary[int, Array] = {}
	for placement in transforms:
		var angle := atan2(placement.origin.x, placement.origin.z)
		var sector := floori(angle * (4.0 if shadows else 2.0) / PI)
		if not sectors.has(sector):
			var group: Array[Transform3D] = []
			sectors[sector] = group
		sectors[sector].append(placement)
	for group in sectors.values():
		_instances(mesh, group, shadows, sway)

func _instances(mesh: Mesh, transforms: Array[Transform3D], shadows: bool, sway: bool) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for index in transforms.size():
		batch.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = _foliage if sway else _material
	if not shadows:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)

func _placement(position: Vector3, width: float, height: float) -> Transform3D:
	var basis := Basis(Vector3.UP, _random.randf_range(0, TAU))
	return Transform3D(basis.scaled_local(Vector3(width, height, width)), position)

func _trees() -> void:
	for layer in 3:
		for variant in 3:
			var trees: Array[Transform3D] = []
			for index in [29, 74, 160][layer]:
				var angle := _random.randf_range(0, TAU)
				var side := sin(angle)
				var front := cos(angle)
				var radius := 1.0 / maxf(absf(side) / FIELD.x, absf(front) / FIELD.y)
				radius += _random.randf_range([2.8, 12, 35][layer], [12, 35, 83][layer])
				var east := side * radius
				var south := front * radius
				var valley := _valley(east, south)
				if south < -15 and absf(east) < 14 and south > -32 or valley > 0.6 and radius < 34.0:
					continue
				var size := _random.randf_range(0.55, 1.52) * (1.0 - 0.4 * valley)
				var root := Vector3(east, _height(east, south) - 0.55, south)
				var placement := _placement(root, size, size * _random.randf_range(0.8, 1.1))
				var field := Vector2(east, south)
				if not _reserved(field, 2.14 * size) and not _under_oak(field, size):
					trees.append(placement)
			if layer == 0 and variant == 2:
				for fir: Vector3 in BRIDGE_GROVE:
					var root := Vector3(fir.x, _height(fir.x, fir.z) - 0.5, fir.z)
					var basis := Basis(Vector3.UP, fir.x).scaled_local(Vector3(0.73, 1.0, 0.73) * fir.y)
					trees.append(Transform3D(basis, root))
			_batch(_fir(layer, variant), trees, layer == 0)

func _fir(layer: int, variant: int) -> ArrayMesh:
	var tree := Shape.new()
	var lean := _random.randf_range(-0.76, 0.76)
	tree.timber([Vector4(0, -0.5, 0, 1.08), Vector4(0.08, 1.1, 0, 0.58),
		Vector4(lean * 0.22, 3.8, 0.11, 0.43), Vector4(lean * 0.5, 8, 0, 0.33),
		Vector4(lean, 14.85, 0, 0.035)], GREENWOOD, 13 - layer * 4)
	var tint: Color = [Color("3c6247"), Color("2a5549"), Color("314c38")][variant]
	var branches: int = [86, 51, 35][layer]
	for branch in branches:
		var slope := float(branch) / branches
		var angle := 2.4 * branch + _random.randf_range(-0.31, 0.31)
		var axis := Vector3(sin(angle), 0, cos(angle))
		var height := lerpf(4.3 + 0.78 * variant, 15.2, slope) + _random.randf_range(-0.48, 0.48)
		var start := Vector3(lean * height / 15.0, height, 0)
		var span := (3.1 - 2.64 * pow(slope, 1.34)) * _random.randf_range(0.67, 1.17)
		var drop := _random.randf_range(0.12, 0.46) + span * (0.32 - slope * 0.58)
		var tip := start + axis * span - Vector3.UP * drop
		var shade := tint * (_random.randf_range(0.66, 1.04) + 0.26 * slope)
		var thickness := 0.13 + span * (0.16 + layer * 0.064)
		var elbow := start.lerp(tip, 0.48) - Vector3.UP * span * 0.086
		if layer == 0:
			tree.timber([Vector4(start.x, start.y, start.z, span * 0.042),
				Vector4(elbow.x, elbow.y, elbow.z, span * 0.024),
				Vector4(tip.x, tip.y, tip.z, 0.013)], GREENWOOD * 0.69, 3)
		else:
			_spray(tree, start, tip, thickness * 1.28, shade, 5 - layer)
		var sprays: int = [9, 4, 2][layer]
		for spray in sprays:
			var along := 0.18 + 0.78 * spray / sprays
			var stem := start.lerp(elbow, along / 0.48) if along < 0.48 else elbow.lerp(tip, (along - 0.48) / 0.52)
			var lateral := 1.0 if spray % 2 == 0 else -1.0
			var direction := axis.rotated(Vector3.UP, lateral * _random.randf_range(0.34, 1.24))
			var width := thickness * (1.42 - along * 0.69)
			var end := stem + direction * width * 1.43 - Vector3.UP * width * _random.randf_range(0.33, 1.67)
			var teeth := 1 if layer > 0 else 4 if slope < 0.42 else 2
			_spray(tree, stem, end, width * (0.57 + layer * 0.13), shade * _random.randf_range(0.75, 1.16), teeth)
	return tree.mesh()

func _spray(tree: Shape, start: Vector3, tip: Vector3, width: float, shade: Color, teeth: int) -> void:
	var axis := tip - start
	var across := axis.cross(Vector3.UP).normalized()
	var middle := tree.points.size()
	tree.point(start, Vector3.UP, shade * 0.48)
	for tooth in teeth:
		var along := float(tooth + 1) / teeth
		var ridge := start + axis * along + Vector3.UP * width * sin(along * PI) * 0.35
		var next := tree.points.size()
		tree.point(ridge, Vector3.UP, shade * (0.71 + along * 0.47), 1.0, Vector2(0, along))
		for side: float in [-1.0, 1.0]:
			var curl := sin(start.x * 17.0 + tooth * 4.1 + side)
			var flare := width * (1.23 - along * 0.65 + curl * 0.21)
			var point := ridge + across * side * flare + axis * (0.57 / teeth) - Vector3.UP * flare * (0.52 + curl * 0.42)
			var normal := (Vector3.UP + across * side * 0.78).normalized()
			tree.point(point, normal, shade * (0.99 + curl * 0.24), 1.0, Vector2(side, along))
		tree.indices.append_array(PackedInt32Array([middle, next, next + 1, middle, next + 2, next]))
		middle = next

func _stones() -> void:
	for variant in 4:
		var rocks: Array[Transform3D] = []
		for index in 61:
			var east := _random.randf_range(-32.0, 32.0)
			var south := _random.randf_range(-27.0, 27.0)
			var size := _random.randf_range(0.65, 3.7)
			if _margin(east, south) < 1.15 * size or _reserved(Vector2(east, south), size):
				continue
			var root := Vector3(east, _height(east, south) - size * 0.21, south)
			var placement := _placement(root, size, size * _random.randf_range(0.66, 1.18))
			if not _under_oak(Vector2(east, south), size):
				rocks.append(placement)
		_batch(_boulder(), rocks, true)

func _old_growth() -> void:
	_random.seed = 91861
	for sites: Array in ANCIENT_TREES:
		var trees: Array[Transform3D] = []
		for site: Vector2 in sites:
			var root := Vector3(site.x, minf(0.0, _height(site.x, site.y)), site.y)
			trees.append(_placement(root, _random.randf_range(0.84, 1.09), _random.randf_range(0.85, 1.13)))
		_batch(_ancient_tree(), trees, true)

func _ancient_tree() -> ArrayMesh:
	var oak := Shape.new()
	var bend := _random.randf_range(-1.5, 1.5)
	var sides := 38
	oak.timber([Vector4(0, -1.6, 0, 3.1), Vector4(0, 0.6, 0, 2.48),
		Vector4(0.25, 2.9, 0.24, 1.89), Vector4(bend, 5.2, 0.36, 1.72),
		Vector4(bend * 1.45, 7.7, 0, 1.61), Vector4(bend, 9.5, -0.5, 1.45),
		Vector4(0, 12.4, -1.13, 1.32), Vector4(0.6, 17.8, -1.76, 1.04),
		Vector4(2.46, 26.0, -2.0, 0.34)], GREENWOOD, sides)
	for vine in 9:
		var column := (vine * 13 + int(absf(bend) * 7.0)) % sides
		var phase := vine * 4.6 + bend
		for bud in 28:
			var climb := bud * (0.084 + 0.042 * sin(phase)) + 1.0
			var ring := floori(climb) * (sides + 1) + column
			var point := oak.points[ring].lerp(oak.points[ring + sides + 1], fmod(climb, 1.0))
			var radial := oak.normals[ring]
			var across := radial.cross(Vector3.UP)
			var wave := sin(phase + climb * 6.0)
			point += across * wave * 0.14
			var size := 0.19 + 0.095 * sin(bud * 7.82 + phase)
			var tip := point + (radial * 0.63 + across * (1 if bud % 2 else -1) - Vector3.UP) * size
			oak.leaf(point - radial * 0.084, tip, size * 0.45, size * 0.57, LICHEN * (0.76 + wave * 0.24))
	for root in 11:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, root * 2.4)
		var side := axis.cross(Vector3.UP)
		var path: Array[Vector4] = []
		var reach := _random.randf_range(4.5, 7.25)
		for step in 13:
			var along := step / 12.0
			var width := pow(1.0 - along, 2.2)
			var point := axis * (0.8 + reach * along) + side * sin(along * 7.9 + root) * (0.2 + along * 0.75)
			point = Vector3(bend * 0.42, 0, 0.24).lerp(point, smoothstep(0.0, 0.13, along))
			point.y = (3.8 + 0.96 * sin(root * 4.1)) * pow(1.0 - along, 6.0) + 0.19 * width - 0.04 + 0.09 * sin(step * 1.13)
			point.y -= 0.2 * smoothstep(0.63, 1.0, along)
			var radius := (1.42 + 0.17 * cos(root * 1.24)) * (0.48 + 0.52 * smoothstep(0.0, 0.12, along))
			path.append(Vector4(point.x, point.y, point.z, 0.034 + radius * width))
			if step in [2, 4, 6]:
				point.y += 1.37 * width
				_moss(oak, point, 0.18 + width * 0.63)
		oak.timber(path, GREENWOOD * _random.randf_range(0.75, 1.18), 13)
		var curl: Array[Vector4] = []
		for index in 9:
			var point := path[index + 1]
			var twist := side * cos(root + index * 0.6) + Vector3.UP * sin(root + index * 0.6)
			var runner := Vector3(point.x, point.y, point.z) + twist * point.w * 0.96
			curl.append(Vector4(runner.x, runner.y, runner.z, point.w * 0.21))
		oak.timber(curl, GREENWOOD * 1.14, 7)
	for branch in 10:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, branch * 2.4)
		var side := axis.cross(Vector3.UP)
		var lift := 5.5 + branch * 0.96
		var start := Vector3(bend * maxf(0.0, 1.0 - branch * 0.1), lift, -0.16 * branch)
		var reach := _random.randf_range(5.8, 9.5)
		var path: Array[Vector4] = []
		for step in 8:
			var along := step / 7.0
			var limb := start + axis * reach * along + side * (0.48 * sin(step * 1.49))
			limb.y += 1.5 * along + 1.4 * along * along + sin(step * 1.2) * 0.44
			var width := 1.07 * pow(1.0 - along, 1.35) + 0.045
			path.append(Vector4(limb.x, limb.y, limb.z, width))
			if step in [2, 3]:
				_moss(oak, limb + Vector3.UP * width, width)
			if step >= 4:
				_bough(oak, limb, axis, side)
		oak.timber(path, GREENWOOD * 0.87, 11)
	return oak.mesh()

func _moss(shape: Shape, center: Vector3, radius: float) -> void:
	for tuft in 4:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, tuft * 2.4)
		var place := center + axis * radius * _random.randf_range(0.05, 0.57)
		var size := radius * _random.randf_range(0.4, 0.7)
		var tint := LICHEN * _random.randf_range(0.72, 1.14)
		shape.mound(place, Vector3(size, size * 0.47, size), tint, 0.71, 6)
		for fringe in 3:
			var tip := place + axis.rotated(Vector3.UP, 0.51 * (fringe - 1)) * size
			tip.y -= size * _random.randf_range(0.48, 1.26)
			shape.leaf(place + Vector3.UP * size * 0.23, tip, size * 0.28, size * 0.29, tint)

func _bough(shape: Shape, center: Vector3, axis: Vector3, side: Vector3) -> void:
	var color := Color("45623c") * _random.randf_range(0.62, 1.12)
	var width := _random.randf_range(1.16, 2.13)
	for twig in 9:
		var direction := axis * sin(twig * 2.4) + side * cos(twig * 2.4)
		var rise := _random.randf_range(-0.85, 0.86)
		var fork := center + direction * width * 0.58 + Vector3.UP * (rise + 0.28)
		var tip := fork + direction * width * 0.49 + Vector3.UP * (rise * 0.69 - 0.36)
		shape.timber([Vector4(center.x, center.y, center.z, 0.105), Vector4(fork.x, fork.y, fork.z, 0.059),
			Vector4(tip.x, tip.y, tip.z, 0.013)], GREENWOOD * 0.72, 3)
		for blade in 10:
			var along := blade / 9.0
			var root := fork.lerp(tip, along)
			var reach := direction.rotated(Vector3.UP, blade * 2.4)
			var curve := sin(blade * 1.6 + rise * 7.0)
			var end := root + reach * (0.53 + curve * 0.15) - Vector3.UP * (0.27 + curve * 0.42)
			shape.leaf(root, end, 0.16, 0.19 - along * 0.075, color * (0.93 + curve * 0.24))

func _boulder() -> ArrayMesh:
	var stone := Shape.new()
	var scale := _random.randf_range(0.6, 0.92)
	var sides := 11
	var color := BEDROCK * _random.randf_range(0.81, 1.17)
	for ring: Vector3 in [Vector3(-1, 0.7, -0.4), Vector3(0.13, 1, 0.0), Vector3(0.76, 0.86, 0.44), Vector3(0.9, 0.64, 1.1)]:
		for side in sides:
			var angle := TAU * side / sides
			var direction := Vector3(sin(angle), 0, cos(angle))
			var normal := (direction + Vector3.UP * ring.z).normalized()
			var point := direction * ring.y * _random.randf_range(0.84, 1.16)
			point.y = ring.x + _random.randf_range(-0.1, 0.1) * ring.y - 0.18 * point.x
			point.z *= scale
			var shade := lerpf(0.38, 1.0, smoothstep(0.0, 0.84, point.y))
			stone.point(point, normal, color * shade * _random.randf_range(0.73, 1.14), 0.5)
		if ring.x > -1:
			stone.strip(stone.points.size() - 2 * sides, sides, true)
	stone.crown(Vector3.UP, Vector3.UP, color, 0.5, sides)
	for seam in 6:
		var angle := seam * 2.4
		var axis := Vector3(sin(angle), 0, scale * cos(angle))
		var radius := _random.randf_range(0.19, 0.46)
		var shelf := axis * 0.82
		stone.mound(shelf, Vector3(radius, radius * 1.16, radius), color * 0.54, 0.5)
		_moss(stone, shelf + Vector3.UP * radius * 0.86, radius * 0.78)
		_moss(stone, axis * 0.56 + Vector3.UP * (0.86 - 0.1 * axis.x), radius * 0.78)
	return stone.mesh()

func _understory() -> void:
	_random.seed = 24682
	for variant in 3:
		var grass: Array[Transform3D] = []
		var ferns: Array[Transform3D] = []
		var flowers: Array[Transform3D] = []
		var pebbles: Array[Transform3D] = []
		var leaves: Array[Transform3D] = []
		var mounds: Array[Transform3D] = []
		for index in 1760:
			var east := _random.randf_range(-25.0, 25.0)
			var south := _random.randf_range(-20.0, 20.0)
			var field := Vector2(east, south)
			if _sheltered(field):
				continue
			var distance := _path(east, south)
			var margin := _margin(east, south)
			var root := Vector3(east, _height(east, south), south)
			var roll := _random.randf()
			var cluster := _noise.get_noise_2d(east * 3.64, south * 3.64)
			var size := _random.randf_range(0.73, 1.32)
			if distance < 1.28:
				if roll < 0.29:
					pebbles.append(_placement(root, size, size))
				elif roll < 0.56:
					leaves.append(_placement(root, size, 1.0))
				continue
			var fringe := smoothstep(-3.3, 1.5, margin)
			if roll < 0.093 and cluster > -0.13:
				var stone_height := size * (0.25 + 0.61 * smoothstep(-0.2, 1.53, margin))
				var placement := _placement(root, size, stone_height)
				if not _reserved(field, size):
					mounds.append(placement)
			elif roll < 0.21 and cluster > 0.08:
				ferns.append(_placement(root, size * (1.0 + fringe), size * (0.79 + smoothstep(0.96, 2.0, margin))))
			elif roll > 0.94 and cluster > 0.0:
				for bloom in 3:
					var offset := Vector3.RIGHT.rotated(Vector3.UP, bloom * 2.4) * 0.16
					flowers.append(_placement(root + offset, size, size * _random.randf_range(0.7, 1.07)))
			elif cluster > 0.1 - fringe * 0.25:
				grass.append(_placement(root, size * (1.0 + fringe), size * (0.84 + fringe)))
			elif roll < 0.5 and margin < 0:
				leaves.append(_placement(root, size * 1.4, 1.0))
		var tint: Color = [Color("628747"), Color("457350"), Color("70813e")][variant]
		_border(_rosette(tint), grass)
		_border(_fern(tint), ferns)
		_border(_flowers(variant), flowers)
		_batch(_gravel(), pebbles, false)
		_batch(_litter(variant), leaves, false)
		_border(_bank(), mounds, false)

func _border(shape: Shape, transforms: Array[Transform3D], sway := true) -> void:
	var radius := 0.0
	for point in shape.points:
		var drift := absf(point.y) * WIND if sway else 0.0
		radius = maxf(radius, Vector2(point.x, point.z).length() + drift)
	var cover: Array[Transform3D] = []
	for placement in transforms:
		var field := Vector2(placement.origin.x, placement.origin.z)
		var reach := radius * placement.basis.x.length()
		if _in_tunnel(field, reach):
			continue
		var edge := _path(field.x, field.y) - reach
		placement.basis.y *= lerpf(0.23, 1.0, smoothstep(0.5, 1.25, edge))
		cover.append(placement)
	_batch(shape.mesh(), cover, false, sway)

func _in_tunnel(field: Vector2, radius: float) -> bool:
	for index in Clearing.LOGS.size():
		var offset: Vector2 = (field - Clearing.LOGS[index]).rotated(Clearing.ANGLES[index]).abs()
		if offset.x < Paths.LOG_HALF.x + 0.35 + radius and offset.y < Paths.OPENING + radius:
			return true
	return false

func _sheltered(field: Vector2) -> bool:
	var mill := field - Clearing.MILL
	var lake := (field - MARSH) / Vector2(3.7, 2.2)
	return MILL_YARD.has_point(mill) or MILL_STREAM.has_point(mill) or _reserved(field, 0.2) or lake.length_squared() < 1.0

func _sedges() -> void:
	_random.seed = 4193
	for tint: Color in [Color("638049"), Color("7c873c")]:
		var tuft := Shape.new()
		var blades: Array[Transform3D] = []
		for blade in 8:
			var axis := Vector3.FORWARD.rotated(Vector3.UP, blade * 2.4)
			var root := axis * _random.randf_range(0.01, 0.09) - Vector3.UP * 0.016
			var tip := root + axis * _random.randf_range(0.053, 0.165) + Vector3.UP * _random.randf_range(0.067, 0.17)
			tuft.leaf(root, tip, 0.034, _random.randf_range(0.012, 0.023), tint * _random.randf_range(0.68, 1.08))
		for index in 1800:
			var field := Vector2(_random.randf_range(-21, 21), _random.randf_range(-16, 16))
			if _sheltered(field) or _path(field.x, field.y) < 0.91:
				continue
			var patch := _noise.get_noise_2dv(field * 6.0)
			if patch < -0.02 and field.y > -10:
				continue
			var size := _random.randf_range(0.57, 1.24) + patch * 0.38
			blades.append(_placement(Clearing.point(field), size, size))
		_border(tuft, blades)

func _bank() -> Shape:
	var bank := Shape.new()
	for slab in 4:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, slab * 2.4)
		var center := axis * _random.randf_range(0.09, 0.49)
		var radius := _random.randf_range(0.21, 0.54)
		bank.mound(center, Vector3(radius, radius, radius * 0.84), BEDROCK, 0.5)
		_moss(bank, center + Vector3.UP * radius * 0.84, radius * 0.89)
	return bank

func _gravel() -> ArrayMesh:
	var stones := Shape.new()
	for chip in 7:
		var direction := Vector3.RIGHT.rotated(Vector3.UP, chip * 2.4)
		var center := direction * _random.randf_range(0.02, 0.27)
		var width := _random.randf_range(0.012, 0.028) + (0.066 if chip == 0 else 0.0)
		var size := Vector3(width, width * _random.randf_range(0.32, 0.53), width * 0.7)
		stones.mound(center, size, BEDROCK * _random.randf_range(0.62, 1.32), 0.5, 5)
	return stones.mesh()

func _litter(variant: int) -> ArrayMesh:
	var fallen := Shape.new()
	var amber: Color = [Color("975531"), Color("ad7941"), Color("913b2b")][variant]
	for blade in 18:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, blade * 2.4)
		var point := axis * _random.randf_range(0.05, 0.43) + Vector3.UP * 0.005
		var tip := point + axis.rotated(Vector3.UP, _random.randf_range(-1.6, 1.6)) * _random.randf_range(0.08, 0.21)
		fallen.leaf(point, tip, 0.006, _random.randf_range(0.004, 0.009), Color("9d724a") * _random.randf_range(0.54, 1.02))
	for blade in 3:
		var angle := _random.randf_range(0, TAU)
		var origin := Vector3.RIGHT.rotated(Vector3.UP, blade * 2.4) * blade * 0.12 + Vector3.UP * 0.009
		var tint := amber * _random.randf_range(0.54, 1.07)
		for lobe in range(-2, 3):
			var axis := Vector3.RIGHT.rotated(Vector3.UP, angle + lobe * 0.72)
			var tip := origin + axis * (0.123 - absf(lobe) * 0.026) + Vector3.UP * (0.002 * lobe)
			fallen.leaf(origin, tip, 0.013 - 0.003 * lobe, 0.029, tint)
	return fallen.mesh()

func _rosette(tint: Color) -> Shape:
	var leaves := Shape.new()
	for blade in 12:
		var axis := Vector3.FORWARD.rotated(Vector3.UP, blade * 2.4)
		var side := axis.cross(Vector3.UP)
		var span := _random.randf_range(0.21, 0.44)
		var rise := 0.43 - span * 0.72
		var width := span * _random.randf_range(0.13, 0.28)
		var shade := tint * _random.randf_range(0.47, 0.92)
		for step in 5:
			var along := step * 0.25
			var center := axis * span * along + Vector3.UP * (rise * sin(along * 2.34) - 0.016)
			var flare := width * (0.04 + sin(along * PI))
			var paint := shade * (0.56 + 0.6 * along)
			leaves.point(center - side * flare, Vector3.UP - side * 0.42, paint, 1.0, Vector2(-1, along))
			leaves.point(center + Vector3.UP * flare * 0.36, Vector3.UP, paint * 1.19, 1.0, Vector2(0, along))
			leaves.point(center + side * flare, Vector3.UP + side * 0.42, paint * 0.89, 1.0, Vector2(1, along))
			if step > 0:
				leaves.strip(leaves.points.size() - 6, 3)
	return leaves

func _fern(tint: Color) -> Shape:
	var fern := Shape.new()
	for frond in 9:
		var axis := Vector3.FORWARD.rotated(Vector3.UP, frond * 2.4)
		var lateral := axis.cross(Vector3.UP)
		var reach := axis * _random.randf_range(0.49, 0.8)
		var rise := _random.randf_range(0.32, 0.54)
		var color := tint * _random.randf_range(0.72, 1.12)
		for step in 11:
			var along := step / 10.0
			var stem := reach * along + Vector3.UP * rise * sin(along * 2.44)
			var rib := lateral * 0.012 * (1.1 - along)
			fern.point(stem - rib, Vector3.UP, color)
			fern.point(stem + rib, Vector3.UP, color * 1.29)
			if step > 0:
				fern.strip(fern.points.size() - 4, 2)
		for step in range(2, 11):
			var along := step / 10.0
			var stem := reach * along + Vector3.UP * rise * sin(along * 2.44)
			var taper := 1.12 - along * 0.7
			for side: float in [-1.0, 1.0]:
				var spread := lateral * side * 0.155 * taper
				var tip := stem + spread + axis * 0.091 + Vector3.UP * (0.027 - along * 0.096)
				fern.leaf(stem, tip, 0.023, 0.036 * taper, color * (0.63 + along * 0.62), true)
	return fern

func _flowers(variant: int) -> Shape:
	var bouquet := Shape.new()
	var tint: Color = [Color("ffecca"), Color("fdb658"), Color("cda3fb")][variant]
	for bloom in 3:
		var angle := bloom * 2.4
		var axis := Vector3.FORWARD.rotated(Vector3.UP, angle)
		var root := axis * _random.randf_range(0.05, 0.18)
		var core := root + axis * 0.052 + Vector3.UP * _random.randf_range(0.13, 0.23)
		bouquet.leaf(root, core, 0.0, 0.011, Color("65843c"))
		bouquet.leaf(root, root + axis * 0.12 + Vector3.UP * 0.07, 0.047, 0.043, Color("829544"))
		for petal in 5:
			var radial := Vector3.FORWARD.rotated(Vector3.UP, angle + TAU * petal / 5.0)
			bouquet.leaf(core, core + radial * 0.053 + Vector3.UP * 0.027, 0.011, 0.024, tint, true)
			bouquet.leaf(core, core + radial * 0.017 + Vector3.UP * 0.02, 0.013, 0.012, Color("ffac3a"))
	return bouquet
