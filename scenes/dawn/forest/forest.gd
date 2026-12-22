extends Node3D

const GROUND := preload("res://scenes/dawn/forest/soil.gdshader")
const WOODLAND := preload("res://scenes/dawn/forest/woodland.gdshader")
const Clearing := preload("res://scenes/dawn/clearing.gd")
const Paths := preload("res://scenes/dawn/paths.gd")
const Bole := preload("res://scenes/dawn/forest/bole.gd")
const Flora := preload("res://scenes/dawn/flora/flora.gd")
const MILL_YARD := Rect2(-2.05, -2.52, 6.25, 4.1)
const MILL_STREAM := Rect2(1.05, 1.58, 3.15, 4.74)
const CAVE := Rect2(-29, 0.6, 10.0, 10.8)
const LODGE := Rect2(20.5, -6.5, 5, 5)
const WILLOW := Rect2(-13.5, -21.5, 7.0, 7.0)
const MILL_RUN := Rect2(-25.5, -6.3, 14.5, 4)
const FOUNDATIONS := [CAVE, LODGE, WILLOW, MILL_RUN]
const MARSH := Vector2(14, -1)
const GREENWOOD := Color("684335")
const FUNGUS := Color("8fe8d6")
const EMBER := Color("ffc278")
const NOTCHES: Array[Vector2] = [Vector2(-9.9, 22.2), Vector2(13.0, 22.0), Vector2(29.0, -11.0)]
const SHRINES: Array[Vector2] = [Vector2(-11.5, 22.0), Vector2(22.0, 16.0), Vector2(-24.0, -13.0), Vector2(15.0, -21.5), Vector2(26.0, 8.0)]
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
const LIFT := Vector2(12, -21)
const WINDFALL := [Vector4(-6, 21, -0.08, 10.0), Vector4(9, 21, 2.95, 6.0)]
const BRIDGE_GROVE := [
	Vector3(-20.3, 1.91, -55), Vector3(-24.6, 1.46, -63), Vector3(-16.8, 1.86, -55),
	Vector3(-25.5, 1.37, -69), Vector3(-19.1, 1.59, -63), Vector3(-16.3, 1.32, -63),
]

var _random := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _setback := FastNoiseLite.new()
var _material := ShaderMaterial.new()
var soil := ShaderMaterial.new()
var _water := ShaderMaterial.new()
var perches: Array[Vector3] = []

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
	Flora.soak(_material, ["noise"])
	soil.shader = GROUND
	soil.set_shader_parameter("grain", texture)
	Flora.soak(soil, ["noise", "clay", "litter", "moss"])
	var earth := MeshInstance3D.new()
	earth.mesh = _terrain()
	earth.material_override = soil
	earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(earth)
	_topsoil()
	_puddles(texture)
	_scarp()
	_landmarks()

func set_trail(texture: Texture2D) -> void:
	soil.set_shader_parameter(&"trodden", texture)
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
	var plaza := Clearing.PLAZA.distance_to(Vector2(east, south)) - Clearing.PLAZA_RADIUS + 0.6
	return maxf(minf(plaza, minf(minf(crossroad, approach), minf(loop * 1.32, mill_lane))), edge)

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

func _topsoil() -> void:
	const TILES := Vector2i(9, 6)
	const DENSITY := 12
	var tile := PlaneMesh.new()
	tile.size = FIELD * 2.0 / Vector2(TILES)
	tile.subdivide_width = roundi(tile.size.x * DENSITY) - 1
	tile.subdivide_depth = roundi(tile.size.y * DENSITY) - 1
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

func _grid(index: int) -> float:
	var step := absi(index)
	return signi(index) * (minf(step, 76.0) * 0.5 + maxf(0, step - 76) * 1.45 + maxf(0, step - 86) * 2.2)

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
	var bloom := RandomNumberGenerator.new()
	bloom.seed = 40417
	var brackets := Shape.new()
	for index in feet.size():
		var foot := feet[index]
		var normal := outward[index]
		var recess := recesses[index]
		for spot: Vector2 in [
			foot - normal * _random.randf_range(0.05, 0.45),
			foot + normal * (recess + CLIFF_TUCK + _random.randf_range(0.0, 0.9)),
			foot + normal * (BANK + 0.2 + (recess - BANK - 0.5) * pow(bloom.randf(), 2.0)),
		]:
			perches.append(Clearing.point(spot, _height(spot.x, spot.y) - 0.05))
		if bloom.randf() < 0.06:
			_cluster(brackets, plinth[index], PLINTH_ROWS - 3, normal, bloom)
		for row: int in [ledges[index].x, ledges[index].y]:
			if row == 0:
				continue
			var perch := faces[index][row + 1]
			var seat := faces[index][row - 1].lerp(perch, bloom.randf_range(0.35, 0.75))
			seat.y = perch.y - 0.05
			perches.append(seat)
			if bloom.randf() < 0.15:
				_cluster(brackets, faces[index], row - 2, normal, bloom)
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
	return true

func _in_tunnel(field: Vector2, radius: float) -> bool:
	for index in Clearing.LOGS.size():
		var offset: Vector2 = (field - Clearing.LOGS[index]).rotated(Clearing.ANGLES[index]).abs()
		if offset.x < Paths.LOG_HALF.x + 0.35 + radius and offset.y < Paths.OPENING + radius:
			return true
	return false

