extends Node3D

const GROUND := preload("res://scenes/dawn/forest/soil.gdshader")
const WOODLAND := preload("res://scenes/dawn/forest/woodland.gdshader")
const Clearing := preload("res://scenes/dawn/clearing.gd")
const Paths := preload("res://scenes/dawn/paths.gd")
const Bole := preload("res://scenes/dawn/forest/bole.gd")
const Shelter := preload("res://scenes/dawn/shelter/shelter.gd")
const Stains := preload("res://scenes/dawn/materials/stains.gd")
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
const FUNGUS := Color("8fe8d6")
const EMBER := Color("ffc278")
const NOTCHES: Array[Vector2] = [Vector2(-9.9, 22.2), Vector2(13.0, 22.0), Vector2(29.0, -11.0)]
const SHRINES: Array[Vector2] = [Vector2(-11.5, 22.0), Vector2(22.0, 16.0), Vector2(-24.0, -13.0), Vector2(15.0, -21.5), Vector2(26.0, 8.0)]
const WIND := 0.13
const FIELD := Clearing.LIMIT
const PLATEAU := 4.8
const SCARP := 2.9
const CLIFF_STEP := 0.34
const CLIFF_ROWS := 48
const CLIFF_CHUNK := 72
const CLIFF_TUCK := 2.9
const CLIFF_LIFT := 7.0
const BANK := 1.2
const LEDGE := 2.3
const PLINTH_ROWS := 20
const LIFT := Vector2(5, -21)
const WINDFALL := [Vector4(-6, 21, -0.08, 10.0), Vector4(9, 21, 2.95, 6.0)]
const MAPLE: Array[Vector2] = [
	Vector2(0.02, 0.0), Vector2(0.17, -0.07), Vector2(0.42, -0.1), Vector2(0.34, 0.06), Vector2(0.47, 0.12),
	Vector2(0.4, 0.2), Vector2(0.56, 0.27), Vector2(0.74, 0.5), Vector2(0.55, 0.49), Vector2(0.5, 0.63),
	Vector2(0.34, 0.52), Vector2(0.17, 0.47), Vector2(0.23, 0.66), Vector2(0.33, 0.74), Vector2(0.17, 0.83), Vector2(0.0, 1.12),
]
const BRIDGE_GROVE := [
	Vector3(-20.3, 1.91, -55), Vector3(-24.6, 1.46, -63), Vector3(-16.8, 1.86, -55),
	Vector3(-25.5, 1.37, -69), Vector3(-19.1, 1.59, -63), Vector3(-16.3, 1.32, -63),
]
const ANCIENT_TREES := [
	[Vector2(34.2, -13.3), Vector2(-31.6, 21.4), Vector2(8.7, 27.6), Vector2(-8.2, 27.2)],
	[Vector2(-34.0, -13.1), Vector2(33.6, 8.7), Vector2(-19.7, 27.0), Vector2(23.2, -25.6)],
	[Vector2(-24.9, -26.0), Vector2(34.0, -2.4), Vector2(0.8, 27.4), Vector2(22.6, 26.0)]
]

var _random := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _setback := FastNoiseLite.new()
var _material := ShaderMaterial.new()
var soil := ShaderMaterial.new()
var _duff := ShaderMaterial.new()
var _water := ShaderMaterial.new()
var _foliage := ShaderMaterial.new()
var banks: Dictionary[Vector2, float] = {}

class Shape:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var coordinates := PackedVector2Array()
	var round_mounds := false
	var hull := PackedVector3Array()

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

	func lobed(base: Vector3, tip: Vector3, width: float, color: Color) -> void:
		var along := tip - base
		var across := along.cross(Vector3.UP).normalized() * width
		var lift := across.cross(along).normalized()
		if lift.y < 0:
			lift = -lift
		var middle := points.size()
		point(base + along * 0.5 + lift * width * 0.3, lift, color * 1.08, 1.0, Vector2(0, 0.5))
		for corner in Bole.LEAF:
			point(base + along * corner.y + across * corner.x, (lift + across.normalized() * corner.x * 0.3).normalized(), color * (0.72 + 0.34 * corner.y), 1.0, corner)
		for corner in Bole.LEAF.size():
			indices.append_array(PackedInt32Array([middle, middle + 1 + corner, middle + 1 + (corner + 1) % Bole.LEAF.size()]))

	func mound(center: Vector3, size: Vector3, tint: Color, surface: float, sides := 7) -> void:
		var phase := center.x * 32.6 + center.z * 14.3
		var count := sides * 2 if round_mounds else sides
		for ring in 3:
			var level := -0.57 if ring == 0 else 0.17 if ring == 1 else 0.75
			var radius := 0.76 if ring == 0 else 1.0 if ring == 1 else 0.73
			var rim := PackedVector3Array()
			for side in sides:
				var angle := TAU * side / sides
				var direction := Vector3(sin(angle), 0, cos(angle))
				var facet := sin(phase + side * 2.8 + ring * 0.53)
				var point_height := level + 0.16 * facet
				var normal := (direction + Vector3.UP * point_height).normalized()
				var position := direction * radius * (1.0 + 0.16 * facet) + Vector3.UP * point_height
				if round_mounds:
					hull.append(center + size * position)
					rim.append(position)
				else:
					point(center + size * position, normal, tint * (0.86 + 0.18 * point_height + 0.11 * facet), surface)
			for corner in rim.size():
				var peak := rim[corner]
				var left := peak.lerp(rim[corner - 1], 0.5)
				var right := peak.lerp(rim[(corner + 1) % sides], 0.5)
				for arc: Vector3 in [left, (left + 2.0 * peak + right) * 0.25]:
					point(center + size * arc, arc.normalized(), tint * (0.77 + 0.31 * arc.y), surface)
			if ring > 0:
				strip(points.size() - 2 * count, count, true)
		crown(center + size * Vector3.UP, Vector3.UP, tint * 1.08, surface, count)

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
	_setback.seed = 5180
	_setback.frequency = 0.045
	var texture := ImageTexture.create_from_image(preload("grain.res"))
	_material.shader = WOODLAND
	_material.set_shader_parameter("grain", texture)
	Stains.soak(_material)
	_foliage = _material.duplicate()
	_foliage.set_shader_parameter("wind", WIND)
	soil.shader = GROUND
	soil.set_shader_parameter("grain", texture)
	Stains.soak(soil)
	var earth := MeshInstance3D.new()
	earth.mesh = _terrain()
	earth.material_override = soil
	earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(earth)
	_topsoil(texture)
	_puddles(texture)
	_trees()
	_stones()
	_scarp()
	_landmarks()
	_understory()
	_old_growth()
	_sedges()

func set_trail(texture: Texture2D) -> void:
	soil.set_shader_parameter(&"trodden", texture)
	_duff.set_shader_parameter(&"trodden", texture)
	_water.set_shader_parameter(&"trodden", texture)

func glaze(air: Color) -> void:
	_water.set_shader_parameter(&"air", air)

func _margin(east: float, south: float) -> float:
	return Clearing.rim(Vector2(east, south))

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
	var recess := _recess(Vector2(east, south))
	var rear := margin - recess
	var ridge := _noise.get_noise_2d(east * 0.38, south * 0.38)
	var valley := _valley(east, south) * smoothstep(9.0, 16.0, rear)
	var scarp := PLATEAU + 1.6 * ridge + smoothstep(3.0, 13.0, rear) * (2.2 + 5.2 * ridge - 14.0 * valley)
	var village := 1.0 - smoothstep(12.0, 18.0, Vector2(east, south).distance_to(Vector2(Clearing.DECK.x, Clearing.DECK.z)))
	var cut := 0.0
	for notch in NOTCHES:
		var axis := notch.normalized()
		cut = maxf(cut, (1.0 - smoothstep(0.35, 1.1, absf(axis.cross(Vector2(east, south))))) * float(axis.dot(Vector2(east, south)) > 0.0))
	var terrace := (LEDGE + 0.3 * ridge + 0.4 * _setback.get_noise_2d(east * 2.6, south * 2.6)) * (1.0 - 0.36 * cut) * smoothstep(0.0, BANK, margin) + 0.35 * smoothstep(BANK, recess, margin)
	var crest := lerpf(terrace, lerpf(scarp, PLATEAU, village), smoothstep(recess, recess + SCARP, margin))
	return crest + smoothstep(10.0, 84.0, rear) * (22.0 + 28.0 * ridge) * (1.0 - village)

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
	var columns := 211
	var cover := Image.create_empty(int(FIELD.x * 4) + 1, int(FIELD.y * 4) + 1, false, Image.FORMAT_RGB8)
	for row in columns:
		var south := _grid(105 - row)
		for column in columns:
			var east := _grid(column - 105)
			var height := _height(east, south)
			var normal := Vector3(height - _height(east + 0.3, south), 0.3, height - _height(east, south + 0.3)).normalized()
			var path := 1.0 - smoothstep(0.05, 2.1, _path(east, south))
			var margin := _margin(east, south)
			var tint := 1.0 - smoothstep(-3.0, 14.0, margin) * 0.48
			var shade := 0.0
			if margin < 3.0:
				for root: Vector2 in Clearing.ROOTS:
					shade = maxf(shade, 1.0 - smoothstep(0.55, 3.9, root.distance_to(Vector2(east, south))))
			var color := Color(path, tint, shade)
			ground.point(Vector3(east, height, south), normal, color)
			if absf(east) <= FIELD.x and absf(south) <= FIELD.y:
				cover.set_pixel(roundi((FIELD.x + east) * 2), roundi((FIELD.y + south) * 2), color)
			if row > 0 and column > 0 and _margin(east - 0.25, south + 0.25) > 0.0:
				var start := ground.points.size() - columns - 2
				ground.indices.append_array(PackedInt32Array([start, start + columns, start + 1, start + 1, start + columns, start + columns + 1]))
	soil.set_shader_parameter(&"cover_map", ImageTexture.create_from_image(cover))
	return ground.mesh()

func _topsoil(grain: Texture2D) -> void:
	const TILES := Vector2i(9, 6)
	const DENSITY := 24
	var tile := PlaneMesh.new()
	tile.size = FIELD * 2.0 / Vector2(TILES)
	tile.subdivide_width = roundi(tile.size.x * DENSITY) - 1
	tile.subdivide_depth = roundi(tile.size.y * DENSITY) - 1
	_duff.shader = preload("duff.gdshader")
	_duff.set_shader_parameter(&"grain", grain)
	Stains.soak(_duff)
	var random := RandomNumberGenerator.new()
	random.seed = 24631
	var scatter := [_debris(tile.size, random), _debris(tile.size, random)]
	for row in TILES.y:
		for column in TILES.x:
			var center := (Vector2(column, row) + Vector2.ONE * 0.5) * tile.size - FIELD
			var bed := MeshInstance3D.new()
			bed.position = Clearing.point(center)
			bed.mesh = tile
			bed.material_override = soil
			bed.extra_cull_margin = 0.15
			bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bed.add_to_group(&"thin")
			add_child(bed)
			var litter := MeshInstance3D.new()
			litter.add_to_group(&"thin")
			litter.mesh = scatter[random.randi() % scatter.size()]
			litter.rotation.y = PI if random.randf() < 0.5 else 0.0
			litter.material_override = _duff
			litter.extra_cull_margin = 0.15
			litter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bed.add_child(litter)

func _puddles(grain: Texture2D) -> void:
	var sheet := PlaneMesh.new()
	sheet.size = FIELD * 2.0
	sheet.subdivide_width = roundi(FIELD.x * 4.0) - 1
	sheet.subdivide_depth = roundi(FIELD.y * 4.0) - 1
	_water.shader = preload("puddle.gdshader")
	_water.set_shader_parameter(&"grain", grain)
	_water.set_shader_parameter(&"cover_map", soil.get_shader_parameter(&"cover_map"))
	var water := MeshInstance3D.new()
	water.mesh = sheet
	water.material_override = _water
	add_child(water)

func _debris(size: Vector2, random: RandomNumberGenerator) -> ArrayMesh:
	var loose := Shape.new()
	for patch in 190:
		var center := Clearing.point((Vector2(random.randf(), random.randf()) - Vector2.ONE * 0.5) * size)
		var clay := Color("3d2922").lerp(Color("7d5541"), random.randf())
		var radius := random.randf_range(0.021, 0.066)
		for piece in random.randi_range(2, 6):
			var position := center + Vector3.RIGHT.rotated(Vector3.UP, random.randf() * TAU) * radius * piece
			var width := radius * random.randf_range(0.83, 1.22) / (1.0 + 0.46 * piece)
			var mound := Vector3(width, width * random.randf_range(0.54, 0.97), width * random.randf_range(0.65, 1.31))
			loose.mound(position, mound, clay, 0.0, 5)
	for leaf in 136:
		var center := Clearing.point((Vector2(random.randf(), random.randf()) - Vector2.ONE * 0.5) * size)
		var axis := Vector3.FORWARD.rotated(Vector3.UP, random.randf() * TAU)
		var color := Color("7c2c20").lerp(Color("d9933f"), random.randf())
		_maple(loose, center + Vector3.UP * 0.006, axis, random.randf_range(0.05, 0.15), color, random)
	return loose.mesh()

func _grid(index: int) -> float:
	var step := absi(index)
	return signi(index) * (minf(step, 76.0) * 0.5 + maxf(0, step - 76) * 1.45 + maxf(0, step - 86) * 2.2)

func _batch(mesh: Mesh, transforms: Array[Transform3D], shadows: bool, material: ShaderMaterial = _material) -> void:
	if not shadows and mesh.surface_get_array_len(0) * transforms.size() < 50000:
		_instances(mesh, transforms, false, material)
		return
	var sectors: Dictionary[int, Array] = {}
	var divisions := 4.0 if shadows and mesh.get_aabb().size.y > 4.0 else 2.0
	for placement in transforms:
		var angle := atan2(placement.origin.x, placement.origin.z)
		var sector := floori(angle * divisions / PI)
		if not sectors.has(sector):
			var group: Array[Transform3D] = []
			sectors[sector] = group
		sectors[sector].append(placement)
	for group in sectors.values():
		_instances(mesh, group, shadows, material)

func _instances(mesh: Mesh, transforms: Array[Transform3D], shadows: bool, material: ShaderMaterial) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for index in transforms.size():
		batch.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = batch
	instance.material_override = material
	if material in [_foliage, _duff]:
		instance.add_to_group(&"thin")
	else:
		instance.set_meta(&"placements", transforms)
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
				if south < -23 and absf(east) < 14 and south > -49 or valley > 0.6 and radius < 34.0:
					continue
				var size := _random.randf_range(0.55, 1.52) * (1.0 - 0.4 * valley)
				var root := Vector3(east, _height(east, south) - 0.55, south)
				var placement := _placement(root, size, size * _random.randf_range(0.8, 1.1))
				var field := Vector2(east, south)
				if not _reserved(field, 2.14 * size) and not _under_oak(field, size) and not _on_scarp(field, size):
					trees.append(placement)
			if layer == 0 and variant == 2:
				for fir: Vector3 in BRIDGE_GROVE:
					var root := Vector3(fir.x, _height(fir.x, fir.z) - 0.5, fir.z)
					var basis := Basis(Vector3.UP, fir.x).scaled_local(Vector3(0.73, 1.0, 0.73) * fir.y)
					trees.append(Transform3D(basis, root))
			_batch(_fir(layer, variant), trees, layer == 0, null)

func _fir(layer: int, variant: int) -> ArrayMesh:
	var tree := Shape.new()
	var lean := _random.randf_range(-0.76, 0.76)
	var spine: Array[Vector4] = [Vector4(0, -0.5, 0, 1.0), Vector4(0.08, 1.1, 0, 0.6),
		Vector4(lean * 0.22, 3.8, 0.11, 0.45), Vector4(lean * 0.5, 8, 0, 0.33),
		Vector4(lean, 15.6, 0, 0.035)]
	var wood := Bole.new()
	if layer == 0:
		wood.tube(spine, 0.4, 24, PackedFloat32Array([0.6, 2.7, 4.9]))
	else:
		tree.timber(spine, GREENWOOD, 13 - layer * 4)
	var tint: Color = [Color("3c6247"), Color("2a5549"), Color("314c38")][variant]
	var branches: int = [86, 51, 35][layer]
	for branch in branches:
		var slope := float(branch) / branches
		var angle := 2.4 * branch + _random.randf_range(-0.31, 0.31)
		var axis := Vector3(sin(angle), 0, cos(angle))
		var height := lerpf(4.3 + 0.78 * variant, 15.2, slope) + _random.randf_range(-0.48, 0.48)
		var start := Vector3(lean * height / 15.6, height, 0)
		var span := (3.1 - 2.64 * pow(slope, 1.34)) * _random.randf_range(0.67, 1.17)
		var drop := _random.randf_range(0.12, 0.46) + span * (0.32 - slope * 0.58)
		var tip := start + axis * span - Vector3.UP * drop
		var shade := tint * (_random.randf_range(0.66, 1.04) + 0.26 * slope)
		var thickness := 0.13 + span * (0.16 + layer * 0.064)
		var elbow := start.lerp(tip, 0.5)
		if layer == 0:
			elbow.y -= span * 0.086
			tree.timber([Vector4(start.x, start.y, start.z, span * 0.042),
				Vector4(elbow.x, elbow.y, elbow.z, span * 0.024),
				Vector4(tip.x, tip.y, tip.z, 0.013)], GREENWOOD * 0.69, 6)
		else:
			_spray(tree, start, tip, thickness * 1.28, shade, 5 - layer)
		var sprays: int = [9, 4, 2][layer]
		for spray in sprays:
			var along := 0.18 + 0.78 * spray / sprays
			var stem := start.lerp(elbow, along * 2.0) if along < 0.5 else elbow.lerp(tip, along * 2.0 - 1.0)
			var lateral := 1.0 if spray % 2 == 0 else -1.0
			var direction := axis.rotated(Vector3.UP, lateral * _random.randf_range(0.34, 1.24))
			var width := thickness * (1.42 - along * 0.69)
			var end := stem + direction * width * 1.43 - Vector3.UP * width * _random.randf_range(0.33, 1.67)
			var teeth := 1 if layer > 0 else 4 if slope < 0.42 else 2
			_spray(tree, stem, end, width * (0.57 + layer * 0.13), shade * _random.randf_range(0.75, 1.16), teeth)
	var result := tree.mesh()
	result.surface_set_material(0, _material)
	if layer == 0:
		wood.commit(result, Shelter.material)
	return result

func _spray(tree: Shape, start: Vector3, tip: Vector3, width: float, shade: Color, teeth: int) -> void:
	var axis := tip - start
	var across := axis.cross(Vector3.UP).normalized()
	var needles := teeth + 3
	for needle in needles:
		var along := float(needle) / needles
		var ridge := start + axis * along
		var back := tree.points.size()
		tree.point(ridge - axis * 0.3 / needles, Vector3.UP, shade * 0.6, 1.0, Vector2(0, along))
		tree.point(ridge + axis * 1.25 / needles, Vector3.UP, shade * (0.71 + along * 0.47), 1.0, Vector2(0, along))
		for side: float in [-1.0, 1.0]:
			var curl := sin(start.x * 17.0 + needle * 4.1 + side)
			var flare := width * (1.3 - along * 0.8 + curl * 0.3)
			var point := ridge + across * side * flare + axis * (1.7 / needles) - Vector3.UP * flare * (0.55 + curl * 0.3)
			var normal := (Vector3.UP + across * side * 0.78).normalized()
			tree.point(point, normal, shade * (0.99 + curl * 0.24), 1.0, Vector2(side, along))
		tree.indices.append_array(PackedInt32Array([back, back + 1, back + 3, back, back + 2, back + 1]))

func _stones() -> void:
	for variant in 4:
		var rocks: Array[Transform3D] = []
		for index in 61:
			var east := _random.randf_range(-FIELD.x - 11.0, FIELD.x + 11.0)
			var south := _random.randf_range(-FIELD.y - 11.0, FIELD.y + 11.0)
			var size := _random.randf_range(0.65, 3.7)
			if _margin(east, south) < 1.15 * size or _reserved(Vector2(east, south), size) or _on_scarp(Vector2(east, south), size):
				continue
			var root := Vector3(east, _height(east, south) - size * 0.21, south)
			var placement := _placement(root, size, size * _random.randf_range(0.66, 1.18))
			if not _under_oak(Vector2(east, south), size):
				rocks.append(placement)
		_batch(_boulder(), rocks, true)

func _scarp() -> void:
	_random.seed = 61257
	var feet := PackedVector2Array()
	var outward := PackedVector2Array()
	var angle := 0.0
	while angle < TAU:
		var ray := Vector2.from_angle(angle)
		var near := 0.0
		var far := FIELD.length()
		for halving in 24:
			var middle := (near + far) * 0.5
			if Clearing.rim(ray * middle) < 0.0:
				near = middle
			else:
				far = middle
		var foot := ray * near
		feet.append(foot)
		outward.append(Vector2(Clearing.rim(foot + Vector2.RIGHT * 0.05) - Clearing.rim(foot + Vector2.LEFT * 0.05), Clearing.rim(foot + Vector2.DOWN * 0.05) - Clearing.rim(foot + Vector2.UP * 0.05)).normalized())
		angle += CLIFF_STEP / near
	var strata := FastNoiseLite.new()
	strata.seed = 3301
	strata.frequency = 0.05
	var cracks := FastNoiseLite.new()
	cracks.seed = 7719
	cracks.frequency = 0.38
	cracks.fractal_octaves = 3
	var plinth: Array[PackedVector3Array] = []
	var plinth_paints: Array[PackedColorArray] = []
	var plinth_beds: Array[PackedFloat32Array] = []
	var faces: Array[PackedVector3Array] = []
	var paints: Array[PackedColorArray] = []
	var beds: Array[PackedFloat32Array] = []
	var ledges: Array[Vector2i] = []
	var recesses := PackedFloat32Array()
	var travels := PackedFloat32Array()
	var travel := 0.0
	for column in feet.size():
		travel += feet[column].distance_to(feet[column - 1]) if column > 0 else 0.0
		travels.append(travel)
		var foot := feet[column]
		var normal := outward[column]
		var recess := _recess(foot)
		recesses.append(recess)
		var layer := 0.9 + 0.55 * strata.get_noise_1d(travel * 2.0)
		var tilt := 2.6 * strata.get_noise_1d(travel * 2.2 + 140.0) + 0.6 * strata.get_noise_1d(travel * 7.0 + 410.0)
		var buttress := 0.55 * strata.get_noise_1d(travel * 2.6 + 300.0)
		for band in 2:
			var cliff := band == 1
			var tuck := CLIFF_TUCK if cliff else BANK
			var rows := CLIFF_ROWS if cliff else PLINTH_ROWS
			var base := foot + normal * (recess if cliff else 0.0)
			var bottom := _height(base.x, base.y)
			var crest := _height(base.x + normal.x * tuck, base.y + normal.y * tuck) - bottom
			var slope := PackedFloat32Array()
			for step in 33:
				slope.append(_height(base.x + normal.x * step * 0.1, base.y + normal.y * step * 0.1) - bottom)
			var shelves := Vector2(crest * (0.36 + 0.07 * strata.get_noise_1d(travel * 0.7 + 520.0)), crest * (0.69 + 0.05 * strata.get_noise_1d(travel * 0.6 + 880.0)))
			var lower := smoothstep(-0.3, 0.2, strata.get_noise_1d(travel * 0.45 + 610.0)) * maxf(0.0, _reach(slope, shelves.x) - 0.3 - 0.08 - 0.12 * shelves.x) if cliff else 0.0
			var upper := smoothstep(-0.4, 0.1, strata.get_noise_1d(travel * 0.4 + 700.0)) * maxf(0.0, _reach(slope, shelves.y) - 0.3 - 0.08 - 0.12 * shelves.y - lower) if cliff else 0.0
			var face := PackedVector3Array()
			var paint := PackedColorArray()
			var bedding := PackedFloat32Array()
			for row in rows + 1:
				var rise := float(row) / rows
				var height := lerpf(-0.4, crest + 0.3, rise)
				var level := height + bottom
				var bed := level / layer + tilt + 0.35 * sin(level * 1.7 + travel * 0.21)
				var stratum := floorf(bed)
				var lip := bed - stratum
				var lean := 0.08 + (tuck - 0.7 if cliff else tuck - 0.35) * pow(clampf(height / crest, 0.0, 1.0), 1.7)
				var depth := maxf(lean, 0.08 + 0.12 * maxf(height, 0.0) + lower * smoothstep(shelves.x - 0.06, shelves.x + 0.06, height) + upper * smoothstep(shelves.y - 0.06, shelves.y + 0.06, height))
				depth -= (0.22 + 0.3 * absf(strata.get_noise_1d(stratum * 29.0))) * lip * lip * lip
				depth += buttress * smoothstep(0.3, 1.6, height)
				var spacing := 1.5 + 0.7 * absf(strata.get_noise_1d(stratum * 17.0))
				var seam := fposmod(travel / spacing + stratum * 0.37, 1.0)
				var joint := 1.0 - smoothstep(0.0, 0.07, minf(seam, 1.0 - seam))
				depth += 0.4 * smoothstep(0.3, 0.62, cracks.get_noise_2d(travel * 0.55, stratum * 4.3))
				depth += 0.18 * joint + 0.12 * cracks.get_noise_2d(travel * 0.8 + stratum * 9.1, level * 0.4) + 0.05 * cracks.get_noise_2d(travel * 3.1, level * 2.3)
				depth = maxf(minf(depth, _reach(slope, height) - 0.1), 0.03 if height < 0.8 else 0.32)
				if row == rows:
					depth = tuck + 0.3
					level = _height(base.x + normal.x * depth, base.y + normal.y * depth) - 0.2
				face.append(Vector3(base.x + normal.x * depth, level, base.y + normal.y * depth))
				var damp := 1.0 - 0.2 * smoothstep(0.2, 0.6, cracks.get_noise_2d(travel * 0.45, 77.0))
				paint.append(Color.WHITE * damp * (1.0 - 0.45 * joint))
				bedding.append(bed)
			if cliff:
				faces.append(face)
				paints.append(paint)
				beds.append(bedding)
				var steps := Vector2i(((shelves + Vector2(0.4, 0.4)) / (crest + 0.7) * CLIFF_ROWS).ceil())
				ledges.append(Vector2i(steps.x if lower > 0.3 else 0, steps.y if upper > 0.3 else 0))
			else:
				plinth.append(face)
				plinth_paints.append(paint)
				plinth_beds.append(bedding)
	var circuit := travel + feet[0].distance_to(feet[-1])
	_rock(plinth, plinth_paints, plinth_beds, outward, travels, circuit)
	_rock(faces, paints, beds, outward, travels, circuit)
	var roots := Shape.new()
	for band in 2:
		var wall := faces if band == 1 else plinth
		var column := _random.randi_range(0, 8)
		while column < feet.size():
			var normal := Vector3(outward[column].x, 0.0, outward[column].y)
			var face := wall[column]
			var rows := face.size() - 1
			var tops := [rows - 1, ledges[column].x - 1, ledges[column].y - 1].filter(func(top: int) -> bool: return top > 0) if band == 1 else [rows - 1]
			var top: int = tops[_random.randi() % tops.size()]
			var crown := top == rows - 1
			var length := minf(_random.randf_range(1.4, 3.6) if crown and band == 1 else _random.randf_range(0.5, 1.5), face[top].y - 0.15)
			var path: Array[Vector4] = []
			var sway := normal.cross(Vector3.UP) * _random.randf_range(-0.5, 0.5) * (1.0 if band == 1 else 2.2)
			for knot in 9:
				var share := knot / 8.0
				var row := int(round(lerpf(top, top - length / (face[rows].y - face[0].y) * rows, share)))
				var anchor := face[clampi(row, 0, rows)]
				var bulge := sway * sin(share * PI) + normal * (-0.07 - 0.05 * sin(share * 7.0))
				path.append(Vector4(anchor.x + bulge.x, anchor.y, anchor.z + bulge.z, lerpf(0.15 if crown else 0.07, 0.025, share) * _random.randf_range(0.8, 1.2)))
			roots.timber(path, GREENWOOD * _random.randf_range(0.7, 1.0), 6)
			column += _random.randi_range(4, 11) if band == 1 else _random.randi_range(5, 14)
	var tangle := MeshInstance3D.new()
	tangle.mesh = roots.mesh()
	tangle.material_override = _material
	add_child(tangle)
	var fern := _fern(Color("5f9450"))
	var bush := _bank()
	var fronds: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var bloom := RandomNumberGenerator.new()
	bloom.seed = 40417
	var brackets := Shape.new()
	var saplings: Array[Transform3D] = []
	var scree: Array[Transform3D] = []
	for index in feet.size():
		var foot := feet[index]
		var normal := outward[index]
		var recess := recesses[index]
		if _random.randf() < 0.45:
			var base := foot - normal * _random.randf_range(0.05, 0.45)
			var size := _random.randf_range(0.7, 1.25)
			fronds.append(_placement(Clearing.point(base), size, size * _random.randf_range(0.8, 1.2)))
		if _random.randf() < 0.16:
			var lip := foot + normal * (recess + CLIFF_TUCK + _random.randf_range(0.0, 0.9))
			var size := _random.randf_range(0.8, 1.5)
			crowns.append(_placement(Clearing.point(lip, _height(lip.x, lip.y) - 0.1), size, size * _random.randf_range(0.7, 1.1)))
		var terrace := foot + normal * (BANK + 0.2 + (recess - BANK - 0.5) * pow(bloom.randf(), 2.0))
		var roll := bloom.randf()
		if roll < 0.5:
			var size := bloom.randf_range(0.7, 1.2)
			fronds.append(_placement(Clearing.point(terrace, _height(terrace.x, terrace.y) - 0.05), size, size * bloom.randf_range(0.8, 1.3)))
		elif roll < 0.65:
			var size := bloom.randf_range(0.6, 1.1)
			crowns.append(_placement(Clearing.point(terrace, _height(terrace.x, terrace.y) - 0.08), size, size * bloom.randf_range(0.6, 0.9)))
		elif roll < 0.73:
			var size := bloom.randf_range(0.35, 0.8)
			scree.append(_placement(Clearing.point(terrace, _height(terrace.x, terrace.y) - size * 0.25), size, size * bloom.randf_range(0.6, 1.0)))
		var village := absf(foot.x - Clearing.DECK.x) < 4.0 and foot.y < -18.0
		if bloom.randf() < 0.13 and not village:
			var stand := foot + normal * bloom.randf_range(BANK + 0.8, recess - 0.5)
			var size := bloom.randf_range(0.26, 0.5)
			if not _reserved(stand, 2.14 * size) and not _under_oak(stand, size) and _valley(stand.x, stand.y) < 0.6:
				saplings.append(_placement(Clearing.point(stand, _height(stand.x, stand.y) - 0.2), size, size * bloom.randf_range(0.9, 1.25)))
		if bloom.randf() < 0.06:
			_cluster(brackets, plinth[index], PLINTH_ROWS - 3, normal, bloom)
		for row: int in [ledges[index].x, ledges[index].y]:
			if row == 0:
				continue
			var brink := faces[index][row - 1]
			var perch := faces[index][row + 1]
			var seat := brink.lerp(perch, bloom.randf_range(0.35, 0.75))
			seat.y = perch.y - 0.05
			var growth := bloom.randf()
			if growth < 0.45:
				var size := bloom.randf_range(0.5, 0.95)
				fronds.append(_placement(seat, size, size * bloom.randf_range(0.8, 1.3)))
			elif growth < 0.55:
				var size := bloom.randf_range(0.45, 0.8)
				crowns.append(_placement(seat, size, size * bloom.randf_range(0.6, 0.9)))
			if bloom.randf() < 0.15:
				_cluster(brackets, faces[index], row - 2, normal, bloom)
	_batch(fern.mesh(), fronds, false, _foliage)
	_batch(bush.mesh(), crowns, true, _foliage)
	_batch(_fir(1, 1), saplings, true, null)
	_batch(_boulder(), scree, true)
	var glow := MeshInstance3D.new()
	glow.mesh = brackets.mesh()
	glow.material_override = _material
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)

func _rock(faces: Array[PackedVector3Array], paints: Array[PackedColorArray], beds: Array[PackedFloat32Array], outward: PackedVector2Array, travels: PackedFloat32Array, circuit: float) -> void:
	var rows := faces[0].size() - 1
	for first in range(0, faces.size(), CLIFF_CHUNK):
		var last := mini(first + CLIFF_CHUNK, faces.size())
		var cliff := Shape.new()
		for row in rows + 1:
			for column in range(first, last + 1):
				var index := column % faces.size()
				var face := faces[index]
				var along := faces[(index + 1) % faces.size()][row] - faces[index - 1][row]
				var upward := face[mini(row + 1, rows)] - face[maxi(row - 1, 0)]
				var facing := upward.cross(along).normalized()
				if facing.dot(Vector3(outward[index].x, 0.0, outward[index].y)) > 0.0:
					facing = -facing
				var stretch := travels[index] + (circuit if column >= faces.size() else 0.0)
				cliff.point(face[row] * Vector3(1.0, 1.0 / CLIFF_LIFT, 1.0), (facing * Vector3(1.0, CLIFF_LIFT, 1.0)).normalized(), paints[index][row], 0.4, Vector2(stretch, beds[index][row]))
		var count := last - first + 1
		for row in rows:
			cliff.strip(row * count, count)
		var wall := MeshInstance3D.new()
		wall.mesh = cliff.mesh()
		wall.scale.y = CLIFF_LIFT
		wall.material_override = _material
		add_child(wall)

func _cluster(brackets: Shape, face: PackedVector3Array, top: int, outward: Vector2, bloom: RandomNumberGenerator) -> void:
	var deeper := Vector3(outward.x, 0.0, outward.y)
	var drop := top
	for bracket in bloom.randi_range(5, 10):
		if drop < 1 or face[drop].y < 0.7:
			break
		var radius := bloom.randf_range(0.08, 0.19) * (1.0 - 0.06 * bracket)
		var spot := face[drop] + deeper.cross(Vector3.UP) * bloom.randf_range(-0.5, 0.5)
		brackets.mound(spot + deeper * radius * 0.3, Vector3(radius, radius * 0.3, radius), FUNGUS * bloom.randf_range(0.75, 1.1), 0.9)
		drop -= bloom.randi_range(1, 2)
	if bloom.randf() < 0.5:
		var lamp := OmniLight3D.new()
		lamp.position = face[maxi(top - 3, 1)] - deeper * 0.45
		lamp.light_color = Color("5fe0d0")
		lamp.light_energy = 0.32
		lamp.omni_range = 1.7
		lamp.omni_attenuation = 1.2
		lamp.light_specular = 0.2
		lamp.light_volumetric_fog_energy = 0.0
		add_child(lamp)

func _recess(at: Vector2) -> float:
	var around := Vector2.from_angle(at.angle()) * 40.0
	var village := 1.0 - smoothstep(12.0, 18.0, at.distance_to(Vector2(Clearing.DECK.x, Clearing.DECK.z)))
	return lerpf(BANK + 1.4, BANK + 4.3, smoothstep(-0.35, 0.35, _setback.get_noise_2dv(around)) * (1.0 - 0.55 * village))

func _on_scarp(field: Vector2, radius: float) -> bool:
	var margin := _margin(field.x, field.y)
	var recess := _recess(field)
	return margin > -radius and margin < BANK + 0.3 + radius or margin > recess - radius and margin < recess + CLIFF_TUCK + 0.3 + radius

func _reach(slope: PackedFloat32Array, height: float) -> float:
	for step in range(1, slope.size()):
		if slope[step] > height:
			return 0.1 * (step - 1 + clampf(inverse_lerp(slope[step - 1], slope[step], height), 0.0, 1.0))
	return 0.1 * (slope.size() - 1)

func _foot(toward: Vector2) -> Vector2:
	var near := 0.0
	var far := FIELD.length()
	for halving in 24:
		var middle := (near + far) * 0.5
		if Clearing.rim(toward.normalized() * middle) < 0.0:
			near = middle
		else:
			far = middle
	return toward.normalized() * near

func _crest(toward: Vector2, setback: float) -> Vector3:
	var foot := _foot(toward)
	var ground := foot + toward.normalized() * (_recess(foot) + setback)
	return Clearing.point(ground, _height(ground.x, ground.y))

func _lantern(wood: Shape, glass: Shape, base: Vector3, facing: Vector3, height: float, size: float, energy: float, reach: float, haze: float) -> void:
	var top := base + Vector3.UP * height
	var hook := top + facing * 0.36 * size
	wood.timber([Vector4(base.x, base.y - 0.25, base.z, 0.05 * size), Vector4(top.x, top.y + 0.05 * size, top.z, 0.04 * size)] as Array[Vector4], Color("4f3526"), 6)
	wood.timber([Vector4(top.x, top.y, top.z, 0.03 * size), Vector4(hook.x, hook.y, hook.z, 0.025 * size)] as Array[Vector4], Color("4f3526"), 5)
	var center := hook + Vector3.DOWN * 0.2 * size
	wood.mound(center + Vector3.UP * 0.11 * size, Vector3(0.1, 0.045, 0.1) * size, Color("3b2a24"), 0.5, 6)
	wood.mound(center + Vector3.DOWN * 0.1 * size, Vector3(0.08, 0.03, 0.08) * size, Color("3b2a24"), 0.5, 6)
	glass.mound(center, Vector3(0.07, 0.1, 0.07) * size, EMBER, 0.97, 6)
	var light := OmniLight3D.new()
	light.position = center + facing * 0.15
	light.light_color = Color("ff9a45")
	light.light_energy = energy
	light.light_specular = 0.1
	light.omni_range = reach
	light.omni_attenuation = 1.3
	light.light_volumetric_fog_energy = haze
	add_child(light)

func _landmarks() -> void:
	_random.seed = 5521
	var wood := Shape.new()
	var post := _crest(LIFT, CLIFF_TUCK + 0.7)
	var edge := _crest(LIFT, 0.2)
	var reach := (edge - post) * Vector3(1, 0, 1)
	var jib := post + Vector3.UP * 3.1 + reach * 1.05
	var timber_tint := Color("6f4a32")
	wood.timber([Vector4(post.x, post.y - 0.3, post.z, 0.2), Vector4(post.x, post.y + 3.3, post.z, 0.16)] as Array[Vector4], timber_tint, 8)
	var brace := post + reach.normalized() * -1.3
	wood.timber([Vector4(brace.x, brace.y - 0.2, brace.z, 0.12), Vector4(post.x, post.y + 2.2, post.z, 0.1)] as Array[Vector4], timber_tint, 7)
	wood.timber([Vector4(post.x, post.y + 3.1, post.z, 0.13) - Vector4(reach.x, 0, reach.z, 0) * 0.25, Vector4(jib.x, jib.y, jib.z, 0.1)] as Array[Vector4], timber_tint, 7)
	var basket := jib + Vector3.DOWN * 1.15
	var rope: Array[Vector4] = []
	for knot in 5:
		var along := jib.lerp(basket + Vector3.UP * 0.55, knot / 4.0)
		rope.append(Vector4(along.x, along.y, along.z, 0.025))
	wood.timber(rope, Color("b49a6a"), 5)
	var coil := post + reach.normalized() * -0.6 + Vector3.UP * 0.3
	for turn in 3:
		var loop: Array[Vector4] = []
		for knot in 13:
			var around := Vector3.RIGHT.rotated(Vector3.UP, knot * TAU / 12) * (0.34 - turn * 0.05)
			loop.append(Vector4(coil.x + around.x, coil.y + turn * 0.06, coil.z + around.z, 0.03))
		wood.timber(loop, Color("a8905f"), 5)
	wood.mound(basket, Vector3(0.62, 0.5, 0.62), Color("8d6a3c"), 0.16, 9)
	wood.mound(basket + Vector3.UP * 0.32, Vector3(0.66, 0.14, 0.66), Color("6f5230"), 0.16, 9)
	for side in 4:
		var hoop := basket + Vector3.UP * 0.4 + Vector3.RIGHT.rotated(Vector3.UP, side * PI / 2 + 0.4) * 0.6
		wood.timber([Vector4(hoop.x, hoop.y, hoop.z, 0.018), Vector4(basket.x, basket.y + 1.0, basket.z, 0.018)] as Array[Vector4], Color("b49a6a"), 4)
	for fallen: Vector4 in WINDFALL:
		var foot := _crest(Vector2(fallen.x, fallen.y), CLIFF_TUCK + 0.5)
		var heading := Vector3.RIGHT.rotated(Vector3.UP, fallen.z)
		var trunk: Array[Vector4] = []
		for knot in 9:
			var share := knot / 8.0
			var along := foot + heading * fallen.w * share
			along.y = _height(along.x, along.z) + lerpf(1.1, 0.55, share) + 0.25 * sin(share * PI)
			trunk.append(Vector4(along.x, along.y, along.z, lerpf(1.05, 0.5, share) * _random.randf_range(0.95, 1.05)))
		wood.timber(trunk, Color("5b3d2c"), 14)
		var plate := foot + Vector3.UP * 1.1 - heading * 0.35
		wood.mound(plate - heading * 0.2, Vector3(0.7, 2.1, 2.1).rotated(Vector3.UP, fallen.z).abs(), Color("4a3a2c"), 0.5, 11)
		for spoke in 15:
			var angle := spoke * TAU / 15 + _random.randf_range(-0.15, 0.15)
			var outward := heading.cross(Vector3.UP).normalized() * cos(angle) + Vector3.UP * sin(angle)
			var length := _random.randf_range(1.9, 3.1)
			var root: Array[Vector4] = []
			for knot in 6:
				var share := knot / 5.0
				var along := plate + outward * length * share - heading * (0.4 * share + 0.5 * share * share)
				along.y = maxf(along.y - share * share * 0.6, _height(along.x, along.z) - 0.1)
				root.append(Vector4(along.x, along.y, along.z, lerpf(0.24, 0.035, share)))
			wood.timber(root, Color("5a4030"), 6)
	var props := MeshInstance3D.new()
	props.mesh = wood.mesh()
	props.material_override = _material
	add_child(props)
	var lamps := Shape.new()
	var glass := Shape.new()
	_lantern(lamps, glass, post + reach.normalized() * 0.25, reach.normalized(), 2.2, 1.6, 1.3, 6.0, 3.5)
	_lantern(lamps, glass, jib + Vector3.DOWN * 0.9, reach.normalized(), 0.6, 1.4, 1.2, 6.0, 3.5)
	for east in range(-4, 15, 3):
		var toward := Vector2(east + _random.randf_range(-0.6, 0.6), -22.0)
		var lip := _crest(toward, 0.35)
		_lantern(lamps, glass, lip, -Vector3(toward.x, 0.0, toward.y).normalized(), _random.randf_range(1.0, 1.5), 1.5, 1.2, 6.5, 3.5)
	for shrine in SHRINES:
		var foot := _foot(shrine)
		var ledge := foot + shrine.normalized() * (BANK + 0.25)
		_lantern(lamps, glass, Clearing.point(ledge, _height(ledge.x, ledge.y)), -Vector3(shrine.x, 0.0, shrine.y).normalized(), 0.55, 1.2, 2.4, 7.5, 0.8)
	var hearth := OmniLight3D.new()
	hearth.position = Clearing.DECK + Vector3(0.0, 0.6, 4.5)
	hearth.light_color = Color("ff8f3c")
	hearth.light_energy = 1.5
	hearth.light_specular = 0.0
	hearth.omni_range = 9.0
	hearth.omni_attenuation = 1.6
	hearth.light_volumetric_fog_energy = 8.0
	add_child(hearth)
	for shape: Shape in [lamps, glass]:
		var fixture := MeshInstance3D.new()
		fixture.mesh = shape.mesh()
		fixture.material_override = _material
		fixture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fixture)

func _old_growth() -> void:
	_random.seed = 91861
	for sites: Array in ANCIENT_TREES:
		var trees: Array[Transform3D] = []
		for site: Vector2 in sites:
			var root := Vector3(site.x, _height(site.x, site.y), site.y)
			trees.append(_placement(root, _random.randf_range(0.84, 1.09), _random.randf_range(0.85, 1.13)))
		var oak := Bole.levels(_ancient_tree())
		for placement in trees:
			var tree := MeshInstance3D.new()
			tree.mesh = oak
			tree.transform = placement
			add_child(tree)

func _ancient_tree() -> ArrayMesh:
	var oak := Shape.new()
	var wood := Bole.new()
	var bend := _random.randf_range(-1.5, 1.5)
	var buttresses := PackedFloat32Array()
	for root in 6:
		buttresses.append(root * TAU / 6 + _random.randf_range(-0.28, 0.28))
	var columns := 144
	var trunk := wood.tube([Vector4(0, -1.2, 0, 2.5), Vector4(0, 0.4, 0, 1.98), Vector4(0.15, 2.4, 0.15, 1.52),
		Vector4(bend * 0.6, 5.0, 0.25, 1.34), Vector4(bend, 8.2, -0.2, 1.17), Vector4(bend * 0.7, 12.4, -1.0, 0.99),
		Vector4(0.6, 17.8, -1.7, 0.73), Vector4(2.4, 25.0, -2.0, 0.26)], 0.09, columns, buttresses)
	for vine in 5:
		var column := (vine * 37 + int(absf(bend) * 40.0)) % columns
		var phase := vine * 4.6 + bend
		for bud in 70:
			var here := trunk + (bud / 2 + 6) * (columns + 1) + posmod(column + roundi(5.0 * sin(bud * 0.11 + phase)), columns)
			var radial := wood.normals[here]
			var across := radial.cross(Vector3.UP)
			var size := 0.13 + 0.05 * sin(bud * 7.82 + phase)
			var point := wood.points[here] + radial * 0.04
			var tip := point + (radial * 0.5 + across * (1.0 if bud % 2 else -1.0) - Vector3.UP * 0.8) * size * 1.5
			oak.lobed(point, tip, size * 0.62, LICHEN * (0.8 + 0.22 * sin(bud * 2.1 + phase)))
	for root in buttresses.size():
		var axis := Vector3(sin(buttresses[root]), 0, cos(buttresses[root]))
		var side := axis.cross(Vector3.UP)
		var reach := _random.randf_range(0.82, 1.14)
		var sweep := _random.randf_range(-0.55, 0.55)
		wood.tube([Vector4(axis.x * 0.9, 1.55, axis.z * 0.9, 0.66),
			Vector4(axis.x * 2.0 * reach, 0.62, axis.z * 2.0 * reach, 0.62),
			Vector4(axis.x * 3.0 * reach + side.x * sweep, 0.12, axis.z * 3.0 * reach + side.z * sweep, 0.44),
			Vector4(axis.x * 3.8 * reach - side.x * sweep * 0.4, -0.2, axis.z * 3.8 * reach - side.z * sweep * 0.4, 0.3),
			Vector4(axis.x * 4.5 * reach + side.x * sweep * 0.5, -0.6, axis.z * 4.5 * reach + side.z * sweep * 0.5, 0.17),
			Vector4(axis.x * 5.0 * reach + side.x * sweep * 0.8, -1.1, axis.z * 5.0 * reach + side.z * sweep * 0.8, 0.04)], 0.16, 32)
	for stub in 3:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, stub * 2.4 + bend)
		var start := Vector3(bend * 0.2, 3.1 + stub * 0.9, 0.2)
		var elbow := start + axis * 1.9 + Vector3.UP * 0.35
		var tip := start + axis * 2.4 + Vector3.UP * 0.75
		wood.tube([Vector4(start.x, start.y, start.z, 0.5), Vector4(elbow.x, elbow.y, elbow.z, 0.27), Vector4(tip.x, tip.y, tip.z, 0.16),
			Vector4(tip.x + axis.x * 0.07, tip.y + 0.1, tip.z + axis.z * 0.07, 0.02)], 0.1, 32)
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
		wood.tube(path, 0.32, 28)
	var result := oak.mesh()
	result.surface_set_material(0, _material)
	wood.commit(result, Shelter.material)
	return result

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
			Vector4(tip.x, tip.y, tip.z, 0.013)], GREENWOOD * 0.72, 6)
		var blades := 17 if center.y < 9.5 else 9
		for blade in blades:
			var along := float(blade) / (blades - 1)
			var root := fork.lerp(tip, along)
			var reach := direction.rotated(Vector3.UP, blade * 2.4)
			var curve := sin(blade * 1.6 + rise * 7.0)
			var end := root + reach * (0.4 + curve * 0.11) - Vector3.UP * (0.12 + curve * 0.3)
			shape.lobed(root + Vector3.UP * sin(blade * 4.3) * 0.2, end, 0.17 - along * 0.04, color * (0.93 + curve * 0.24))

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
	banks.clear()
	for variant in 3:
		var mounds: Array[Transform3D] = []
		var bank := _bank()
		var spread := _spread(bank)
		for index in 144:
			var field := Vector2(_random.randf_range(-FIELD.x - 3.0, FIELD.x + 3.0), _random.randf_range(-FIELD.y - 3.0, FIELD.y + 3.0))
			var size := _random.randf_range(0.61, 1.16)
			var radius := spread * size
			if _path(field.x, field.y) < 0.87 + radius or not _open_ground(field, radius):
				continue
			var margin := _margin(field.x, field.y)
			var height := size * (0.25 + 0.61 * smoothstep(-0.2, 1.53, margin))
			var root := Clearing.point(field, _height(field.x, field.y))
			mounds.append(_placement(root, size, height))
			banks[field] = radius
		_border(bank, mounds, false)
	for variant in 3:
		var pebbles: Array[Transform3D] = []
		var leaves: Array[Transform3D] = []
		for index in 1160:
			var field := Vector2(_random.randf_range(-FIELD.x, FIELD.x), _random.randf_range(-FIELD.y, FIELD.y))
			var size := _random.randf_range(0.68, 1.26)
			if _margin(field.x, field.y) > -0.3 or not _open_ground(field, 0.44 * size):
				continue
			var trail := _path(field.x, field.y)
			if trail < 1.13 and _random.randf() < 0.56:
				pebbles.append(_placement(Clearing.point(field), size, size))
			elif _noise.get_noise_2dv(field * 5.3) > -0.18 and trail > 0.28:
				leaves.append(_placement(Clearing.point(field), size, 1.0))
		_batch(_gravel(), pebbles, false, _duff)
		_batch(_litter(variant), leaves, false, _duff)
		var tint: Color = [Color("86ab52"), Color("52955c"), Color("92a847")][variant]
		_colonies(_rosette(tint), 280, 0.23, 9)
		_colonies(_fern(tint), 180, 0.58, 4)
		_colonies(_berries(variant), 150, 0.36, 5)
		_colonies(_flowers(variant), 150, 0.26, 8)

func _spread(shape: Shape, sway := true) -> float:
	var radius := 0.0
	for point in shape.points + shape.hull:
		var drift := absf(point.y) * WIND if sway else 0.0
		radius = maxf(radius, Vector2(point.x, point.z).length() + drift)
	return radius

func _open_ground(field: Vector2, radius: float) -> bool:
	var mill := field - Clearing.MILL
	if MILL_YARD.grow(radius).has_point(mill) or MILL_STREAM.grow(radius).has_point(mill):
		return false
	var lake := (field - MARSH) / (Vector2(4.14, 2.42) + Vector2.ONE * radius)
	if lake.length_squared() < 1.0 or _reserved(field, radius) or _in_tunnel(field, radius):
		return false
	for stone: Vector2 in Clearing.STONES:
		if field.distance_to(stone) < 1.12 + radius:
			return false
	for root: Vector2 in Clearing.ROOTS:
		if field.distance_to(root) < 1.25 + radius:
			return false
	for cap: Vector2 in Clearing.CAPS:
		if field.distance_to(cap) < 0.72 + radius:
			return false
	for center in banks:
		if field.distance_to(center) < banks[center] + radius:
			return false
	return true

func _colonies(plant: Shape, patches: int, spacing: float, count: int) -> void:
	var plants: Array[Transform3D] = []
	var spread := _spread(plant)
	for patch in patches:
		var center := Vector2(_random.randf_range(-FIELD.x, FIELD.x), _random.randf_range(-FIELD.y, FIELD.y))
		var cover := _noise.get_noise_2dv(center * 3.1)
		if cover < -0.24 and _margin(center.x, center.y) < -1.5:
			continue
		var axis := Vector2.from_angle(_random.randf_range(0.0, TAU))
		var vigor := _random.randf_range(0.84, 1.14) + cover * 0.32
		for shoot in _random.randi_range(2, count):
			var offset := Vector2.from_angle(shoot * 2.4 + _random.randf_range(-0.5, 0.5)) * sqrt(float(shoot)) * spacing
			var field := center + axis * offset.x * 1.4 + axis.orthogonal() * offset.y * 0.74
			var size := vigor * _random.randf_range(0.64, 1.14)
			var radius := spread * size
			if _margin(field.x, field.y) > 0.0 or _path(field.x, field.y) < 0.82 + radius:
				continue
			if not _open_ground(field, radius):
				continue
			var height := minf(1.17, size * _random.randf_range(0.78, 1.16))
			plants.append(_placement(Clearing.point(field), size, height))
	_batch(plant.mesh(), plants, false, _foliage)

func _border(shape: Shape, transforms: Array[Transform3D], sway := true) -> void:
	var radius := _spread(shape, sway)
	var cover: Array[Transform3D] = []
	for placement in transforms:
		var field := Vector2(placement.origin.x, placement.origin.z)
		var reach := radius * placement.basis.x.length()
		if _in_tunnel(field, reach):
			continue
		var edge := _path(field.x, field.y) - reach
		placement.basis.y *= lerpf(0.23, 1.0, smoothstep(0.5, 1.25, edge))
		cover.append(placement)
	_batch(shape.mesh(), cover, false, _foliage if sway else _material)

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
			var tuft_placement := _placement(Clearing.point(field), size, size)
			var hill := field * 1.47
			if _margin(hill.x, hill.y) > 3.0 and not _reserved(hill, 0.9) and _valley(hill.x, hill.y) < 0.3 and not _on_scarp(hill, 0.3):
				var bank := Clearing.point(hill, _height(hill.x, hill.y) - 0.08)
				blades.append(Transform3D(tuft_placement.basis.scaled(Vector3(4.6, 3.3, 4.6)), bank))
		_border(tuft, blades)

func _bank() -> Shape:
	var bank := Shape.new()
	bank.round_mounds = true
	for slab in 4:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, slab * 2.4)
		var center := axis * _random.randf_range(0.09, 0.49)
		var radius := _random.randf_range(0.21, 0.54)
		bank.mound(center, Vector3(radius, radius, radius * 0.84), LICHEN * 0.76, 0.71)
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
	var amber: Color = [Color("b8552c"), Color("d28a3c"), Color("a02f26")][variant]
	for needle in 7 + variant * 2:
		var point := Vector3(_random.randf_range(-0.2, 0.2), 0.004, _random.randf_range(-0.17, 0.17))
		var axis := Vector3.RIGHT.rotated(Vector3.UP, _random.randf_range(-1.9, 1.9))
		fallen.leaf(point, point + axis * _random.randf_range(0.06, 0.14), 0.003, 0.004, Color("a37b52") * _random.randf_range(0.51, 0.95))
	for blade in variant + 1:
		var origin := Vector3(_random.randf_range(-0.15, 0.15), 0.002 + blade * 0.001, _random.randf_range(-0.14, 0.14))
		var axis := Vector3.RIGHT.rotated(Vector3.UP, _random.randf_range(0, TAU))
		var size := _random.randf_range(0.11, 0.19)
		var tint := amber * _random.randf_range(0.72, 1.06)
		_stem(fallen, [origin - axis * size * 0.45, origin], 0.002, tint)
		_maple(fallen, origin, axis, size, tint, _random)
	return fallen.mesh()

func _maple(shape: Shape, origin: Vector3, axis: Vector3, size: float, tint: Color, random: RandomNumberGenerator) -> void:
	var side := axis.cross(Vector3.UP)
	var curl := random.randf_range(0.04, 0.16)
	var sag := random.randf_range(-0.12, 0.12)
	var heart := shape.points.size()
	shape.point(origin + axis * size * 0.3 + Vector3.UP * size * 0.05, Vector3.UP, tint * 1.1, 1.0, Vector2(0, 0.3))
	for corner in MAPLE.size() * 2:
		var mirrored := corner >= MAPLE.size()
		var edge: Vector2 = MAPLE[2 * MAPLE.size() - 1 - corner if mirrored else corner] * Vector2(-1.0 if mirrored else 1.0, 1.0)
		var reach := edge.distance_to(Vector2(0, 0.3))
		var lift := curl * reach * reach + sag * edge.x * reach + 0.03
		var normal := (Vector3.UP - (side * edge.x + axis * (edge.y - 0.3)) * curl * 2.0).normalized()
		shape.point(origin + (axis * edge.y + side * edge.x + Vector3.UP * maxf(0.01, lift)) * size, normal, tint * lerpf(0.74, 1.12, clampf(reach * 1.4, 0.0, 1.0)), 1.0, Vector2(edge.x * 1.2, edge.y))
	for corner in MAPLE.size() * 2:
		shape.indices.append_array(PackedInt32Array([heart, heart + 1 + (corner + 1) % (MAPLE.size() * 2), heart + 1 + corner]))

func _stem(shape: Shape, path: PackedVector3Array, radius: float, tint: Color) -> void:
	var axis := (path[-1] - path[0]).normalized()
	var side := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.FORWARD).normalized()
	for index in path.size():
		var along := float(index) / (path.size() - 1)
		var tangent := (path[mini(index + 1, path.size() - 1)] - path[maxi(index - 1, 0)]).normalized()
		side = side.slide(tangent).normalized()
		for edge in 3:
			var normal := side.rotated(tangent, TAU * edge / 3)
			shape.point(path[index] + normal * radius * (1.0 - 0.65 * along), normal, tint * (0.54 + along * 0.58))
		if index > 0:
			shape.strip(shape.points.size() - 6, 3, true)

func _blade(shape: Shape, base: Vector3, tip: Vector3, width: float, tint: Color, arch := 0.4) -> void:
	var forward := tip - base
	var across := forward.cross(Vector3.UP).normalized()
	var normal := across.cross(forward).normalized()
	var start := shape.points.size()
	shape.point(base, normal, tint * 0.53)
	for step in 2:
		var along := 0.36 if step == 0 else 0.71
		var center := base.lerp(tip, along) + Vector3.UP * width * arch
		var reach := width if step == 0 else width * 0.86
		var shade := tint * (0.83 if step == 0 else 1.02)
		shape.point(center - across * reach, normal - across * 0.42, shade, 1.0, Vector2(-1, along))
		shape.point(center + normal * width * 0.19, normal, shade * 1.12, 1.0, Vector2(0, along))
		shape.point(center + across * reach, normal + across * 0.35, shade * 0.85, 1.0, Vector2(1, along))
	shape.point(tip, normal, tint * 1.06, 1.0, Vector2(0, 1))
	shape.strip(start + 1, 3)
	for edge in 2:
		var left := start + 1 + edge
		shape.indices.append_array(PackedInt32Array([start, left, left + 1, left + 3, start + 7, left + 4]))

func _rosette(tint: Color) -> Shape:
	var leaves := Shape.new()
	var outline := [Vector2(0, 0), Vector2(-0.53, 0.48), Vector2(-0.59, 0.87), Vector2(-0.36, 1.08),
		Vector2(-0.14, 1.04), Vector2(0, 0.84), Vector2(0.21, 1.07), Vector2(0.46, 1.01), Vector2(0.58, 0.78), Vector2(0.46, 0.41)]
	for sprig in _random.randi_range(3, 5):
		var lean := Vector3.FORWARD.rotated(Vector3.UP, sprig * 2.4) * _random.randf_range(0.035, 0.17)
		var height := _random.randf_range(0.18, 0.25) - lean.length() * 0.48
		var joint := lean + Vector3.UP * height
		_stem(leaves, [Vector3.DOWN * 0.015, joint * 0.62 - lean * 0.22, joint], 0.0045, Color("958247"))
		var length := _random.randf_range(0.061, 0.094)
		var shade := tint * (0.58 + height * 2.0)
		for leaflet in 3:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, sprig + leaflet * TAU / 3.0)
			var side := axis.cross(Vector3.UP)
			var lift := _random.randf_range(-0.37, 0.34)
			for point: Vector2 in outline:
				var fold := absf(point.x) * 0.41 + point.y * lift
				var normal := (Vector3.UP - side * point.x * 0.8 - axis * lift).normalized()
				var offset := axis * point.y + side * point.x + Vector3.UP * fold
				leaves.point(joint + offset * length, normal, shade * (0.59 + 0.48 * point.y), 1.0, Vector2(point.x * 1.6, point.y))
			leaves.crown(joint + length * (axis + Vector3.UP * lift) * 0.51, Vector3.UP, shade * 1.23, 1.0, outline.size())
	return leaves

func _fern(tint: Color) -> Shape:
	var fern := Shape.new()
	for frond in _random.randi_range(5, 7):
		var axis := Vector3.FORWARD.rotated(Vector3.UP, frond * 2.4 + _random.randf_range(-0.42, 0.42))
		var lateral := axis.cross(Vector3.UP)
		var reach := _random.randf_range(0.27, 0.67)
		var rise := _random.randf_range(0.54, 0.67) - reach * 0.51
		var twist := _random.randf_range(-0.46, 0.46)
		var color := tint * _random.randf_range(0.61, 0.98)
		var spine := PackedVector3Array()
		var steps := _random.randi_range(10, 13)
		for step in steps + 1:
			var along := float(step) / steps
			var bend := axis * reach * pow(along, 1.42) + lateral * twist * along * along * 0.26
			spine.append(bend + Vector3.UP * (rise * sin(along * (1.66 + reach * 1.63)) - 0.014))
		_stem(fern, spine, 0.008, color.lerp(Color("c3bd60"), 0.45))
		for step in range(2, steps):
			var along := float(step) / steps
			var forward := spine[step].direction_to(spine[step + 1])
			var taper := sin((along + 0.04) * 2.86)
			for side: int in [-1, 1]:
				var start := spine[step].lerp(spine[step + 1], 0.32 if side == 1 else 0.0)
				var wing := lateral * side + Vector3.UP * (twist * side - 0.23)
				var tip := start + wing * (0.118 * taper) + forward * (0.037 + 0.049 * along)
				fern.leaf(start, tip, 0.012 * taper, 0.007 + 0.014 * taper, color * (0.64 + along * 0.57))
		_blade(fern, spine[-2], spine[-1] + spine[-2].direction_to(spine[-1]) * 0.054, 0.019, color * 1.16)
	return fern

func _berries(variant: int) -> Shape:
	var bush := Shape.new()
	var fruit: Color = [Color("e44732"), Color("786fa3"), Color("c43340")][variant]
	var foliage: Color = [Color("639244"), Color("618457"), Color("768d39")][variant]
	var bark := Color("99533a")
	for shoot in 2 + variant:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, shoot * 2.4)
		var lean := axis * _random.randf_range(0.09, 0.25)
		var height := _random.randf_range(0.25, 0.45)
		var twig := PackedVector3Array()
		for node in 7:
			var along := node / 6.0
			var elbow := axis.cross(Vector3.UP) * (0.014 if node % 2 else 0.0)
			twig.append(lean * along * along + Vector3.UP * (height * along - 0.016) + elbow)
		_stem(bush, twig, 0.009, bark)
		for node in range(2, 7):
			var facing := axis.rotated(Vector3.UP, node * 2.72)
			var tip := twig[node] + facing * _random.randf_range(0.09, 0.151)
			tip.y += _random.randf_range(-0.09, 0.045)
			_blade(bush, twig[node], tip, _random.randf_range(0.039, 0.059), foliage * (0.46 + node * 0.11))
		if shoot == 0 or _random.randf() < 0.61:
			var count := _random.randi_range(2, 4)
			for berry in count:
				var spur := axis.rotated(Vector3.UP, TAU * berry / count) * 0.049
				var center := twig[-1] + spur - Vector3.UP * _random.randf_range(0.004, 0.041)
				_stem(bush, [twig[-1], center], 0.0038, bark)
				var radius := _random.randf_range(0.024, 0.034)
				_berry(bush, center, radius, fruit * _random.randf_range(0.82, 1.15))
	return bush

func _berry(bush: Shape, center: Vector3, radius: float, color: Color) -> void:
	var base := bush.points.size()
	bush.point(center - Vector3.UP * radius, Vector3.DOWN, color * 0.47)
	for ring: Vector2 in [Vector2(0.79, -0.61), Vector2(1.0, 0.15), Vector2(0.69, 0.76), Vector2(0.27, 0.95)]:
		for side in 6:
			var normal := Vector3.RIGHT.rotated(Vector3.UP, TAU * side / 6) * ring.x + Vector3.UP * ring.y
			var tint := color * (0.86 + ring.y * 0.33)
			if side == 1 and ring.y > 0.5:
				tint = tint.lerp(Color("ffe9d0"), 0.38)
			bush.point(center + normal * radius, normal, tint)
			if ring.y < 0:
				bush.indices.append_array(PackedInt32Array([base, base + 1 + side, base + 1 + (side + 1) % 6]))
		if ring.y > 0:
			bush.strip(bush.points.size() - 12, 6, true)
	bush.crown(center + Vector3.UP * radius * 0.88, Vector3.UP, Color("361f32"), 1.0, 6)

func _flowers(variant: int) -> Shape:
	var plant := Shape.new()
	var tint: Color = [Color("fff3dc"), Color("ffb636"), Color("aa98ff")][variant]
	var green := Color("799847")
	var height: float = [0.31, 0.23, 0.44][variant]
	var lean := Vector3.RIGHT * _random.randf_range(0.06, 0.13)
	var knee := Vector3.UP * height * 0.51 - lean * 0.19
	var top := lean + Vector3.UP * height
	_stem(plant, [Vector3.DOWN * 0.012, knee, top], 0.0058, green)
	for blade in 5:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, blade * 2.4)
		var base := knee if blade < 2 else (Vector3.DOWN * 0.012).lerp(knee, 0.31)
		var tip := base + axis * _random.randf_range(0.089, 0.168) + Vector3.UP * _random.randf_range(-0.02, 0.062)
		_blade(plant, base, tip, 0.029 + 0.007 * variant, green * _random.randf_range(0.61, 0.94))
	if variant == 2:
		for bell in 4:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, bell * 2.4)
			var joint := top.lerp(knee, bell * 0.21)
			var bud := joint + axis * (0.041 + bell * 0.012)
			_stem(plant, [joint, joint.lerp(bud, 0.58) + Vector3.UP * 0.026, bud], 0.0038, green)
			var size := 0.69 + bell * 0.12
			for ring in range(1, -1, -1):
				var radius := 0.032 if ring == 0 else 0.044
				for edge in 10:
					var radial := axis.rotated(Vector3.UP, edge * TAU / 10)
					var length := 0.031 + ring * 0.033 + (0.019 if ring == 1 and edge % 2 else 0.0)
					var offset := radial * radius + (axis * 0.39 + Vector3.DOWN) * length
					var normal := (radial + Vector3.UP * (0.56 - ring * 0.5)).normalized()
					var color := tint.lerp(Color("f4cffc"), ring * 0.42) * (1.0 if edge % 2 else 0.83)
					plant.point(bud + offset * size, normal, color)
			plant.strip(plant.points.size() - 20, 10, true)
			plant.crown(bud, Vector3.UP, green, 1.0, 10)
	else:
		var petals := 8 if variant == 0 else 5
		for petal in petals:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, petal * TAU / petals)
			var tip := top + axis * _random.randf_range(0.056, 0.074)
			tip.y += 0.009 + 0.023 * variant + 0.02 * axis.z
			plant.leaf(top, tip, 0.013, 0.021 + 0.008 * variant, tint, true)
		plant.mound(top + Vector3.UP * 0.014, Vector3(0.026, 0.017, 0.026), Color("ffad30"), 1.0, 8)
	return plant
