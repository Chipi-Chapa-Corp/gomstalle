extends RefCounted

const Joinery := preload("../village/joinery.gd")
const Current := preload("current.gd")
const Clearing := preload("../clearing.gd")
const CLAY := Color("98745bbd")
const TURF := Color("576437bd")
const SHALE := [Color("8b7c73"), Color("787d83"), Color("9b8769"), Color("6c706c"), Color("817873")]
const REEDS := [Color("97a94c"), Color("729441"), Color("47905e"), Color("b5ab5c")]

var _mesh: Joinery
var _random := RandomNumberGenerator.new()
var _stones: Dictionary[int, Joinery] = {}

func build(mill: Joinery, water: Current) -> void:
	_mesh = mill
	_random.seed = 5729
	_margin(water.left, water.right, water.levels, false)
	_margin(water.right, water.left, water.levels, true)
	for index in water.levels.size():
		var depth := water.levels[index]
		if depth < 0.019:
			continue
		for cluster in 2:
			var across := _random.randf_range(0.12, 0.88)
			var center := water.left[index].lerp(water.right[index], across)
			var radius := _random.randf_range(0.021, 0.075) + absf(across - 0.5) * 0.054
			_pebble(center, radius, minf(radius * 0.42, depth * 0.51))

func _margin(edge: PackedVector3Array, opposite: PackedVector3Array, levels: PackedFloat32Array, outer: bool) -> void:
	var terraces: Array[PackedVector2Array] = []
	for step in edge.size():
		var index := edge.size() - 1 - step if outer else step
		var shore := edge[index]
		var inland := opposite[index].direction_to(shore)
		var at := Vector2(shore.x, shore.z)
		var local := at + Clearing.MILL
		var inlet := 1.0 - smoothstep(0.35, 1.1, at.distance_to(Vector2(1.1, 1.71)))
		var shoal := 0.0
		if outer:
			var trunk := (local - Clearing.LOGS[3]).rotated(Clearing.ANGLES[3])
			shoal = 0.18 * (1.0 - smoothstep(0.89, 1.66, trunk.distance_to(trunk.clamp(Vector2(-1.92, 0), Vector2(1.92, 0)))))
		else:
			shoal = 0.63 * (1.0 - smoothstep(0.79, 1.57, local.distance_to(Clearing.CAPS[6])))
		var roll := sin(shore.x * 3.31 + shore.z * 4.77) * 0.041 + sin(shore.x * 6.46 - shore.z * 7.31) * 0.031
		var reach := 0.11 + roll + shoal
		var level := maxf(0.018, levels[index])
		var rise := level + 0.054 + 0.42 * roll
		var width := (0.53 + 0.091 * sin(shore.x * 6.27 + shore.z * 1.53) + 1.29 * roll) * (1.0 - 0.63 * inlet)
		var section := PackedVector2Array([
			Vector2(-reach - 0.21, -0.049),
			Vector2(-reach - 0.096, level * 0.58),
			Vector2(-reach, rise - 0.021),
			Vector2(-reach * 0.51, rise + 0.01),
			Vector2(0.054, rise * 0.93),
			Vector2(width * 0.56, rise * 0.38 + roll * 0.16),
			Vector2(width, -0.029)
		])
		for column in section.size():
			var offset := section[column]
			var span := section[mini(column + 1, section.size() - 1)] - section[maxi(column - 1, 0)]
			var normal := (Vector3.UP * span.x - inland * span.y).normalized()
			var point := shore + inland * offset.x + Vector3.UP * offset.y
			var tint := CLAY.lerp(TURF, smoothstep(1.1, 4.3, column + roll * 12.0))
			_mesh.vertex(point, normal, tint, Vector2(offset.x, level))
		if step > 0:
			_mesh.strip(section.size() - 1)
		terraces.append(section)
	var patch := 0.0
	for step in range(1, edge.size() - 1):
		var index := edge.size() - 1 - step if outer else step
		var section := terraces[step]
		var shore := edge[index]
		var inland := opposite[index].direction_to(shore)
		var ledge := _ground(shore, inland, section, section[2].x)
		if ledge.x < 2.08 and ledge.z < 1.78:
			continue
		patch += shore.distance_to(edge[index - 1])
		if patch < 0.077:
			continue
		patch = 0.0
		var bed := 0.5 + 0.32 * sin(ledge.x * 3.51 + ledge.z * 4.72) + 0.17 * cos(ledge.x * 5.67 - ledge.z * 2.19)
		var door := not outer and absf(ledge.x + 0.56) < 0.74
		var far := 1.0 + smoothstep(5.89, 8.31, -ledge.x)
		var center := _ground(shore, inland, section, section[2].x + _random.randf_range(-0.021, 0.092))
		var radius := _random.randf_range(0.055, 0.153) * (0.66 + bed) * far
		if door:
			radius *= 0.51
		var height := radius * _random.randf_range(0.47, 0.79)
		_pebble(center - Vector3.UP * height * 0.21, radius, height)
		for grain in _random.randi_range(1, 4):
			var pebble := _ground(shore, inland, section, _random.randf_range(section[2].x - 0.051, section[-1].x))
			var size := _random.randf_range(0.018, 0.061)
			_pebble(pebble, size, size * 0.68)
		if door or ledge.x < -9.32:
			continue
		var growth := _ground(shore, inland, section, _random.randf_range(section[3].x, section[5].x))
		if _random.randf() < 0.75 - 0.34 * bed:
			_sedge(growth, _random.randf_range(0.19, 0.42) * (1.07 - bed * 0.53))
		if bed < 0.34 and _random.randf() < 0.25:
			_rushes(ledge - inland * 0.092)
		if bed > 0.61 and _random.randf() < 0.33:
			_marigold(growth)
		if step % 3 == 1 and (outer or ledge.x < -2.04):
			var margin := _ground(shore, inland, section, section[-1].x * 0.78)
			for leaf in 9:
				var direction := Vector3.RIGHT.rotated(Vector3.UP, leaf * 2.4 + growth.z)
				var tip := margin + direction * _random.randf_range(0.09, 0.23) + Vector3.UP * _random.randf_range(0.069, 0.13)
				_mesh.leaf(margin - Vector3.UP * 0.032, tip, 0.048, Color("538547").darkened(_random.randf_range(-0.04, 0.27)), Vector3.UP)

func _ground(shore: Vector3, inland: Vector3, section: PackedVector2Array, offset: float) -> Vector3:
	var index := 1
	while index < section.size() - 1 and section[index].x < offset:
		index += 1
	var a := section[index - 1]
	var b := section[index]
	var height := remap(offset, a.x, b.x, a.y, b.y)
	return shore + inland * offset + Vector3.UP * maxf(0.0, height)

func _pebble(center: Vector3, radius: float, height: float) -> void:
	var shade := _random.randi() % SHALE.size()
	var sides := 10 if radius > 0.083 else 6
	var key := sides * SHALE.size() + shade
	if not _stones.has(key):
		var shape := Joinery.new()
		shape.oval(Vector3.ZERO, Vector3.ONE, SHALE[shade], Basis.IDENTITY, sides, Joinery.STONE)
		for index in shape.vertices.size():
			var point := shape.vertices[index]
			point.y = minf(point.y + point.x * 0.19, 0.87)
			shape.vertices[index] = point
		_stones[key] = shape
	var stone := _stones[key]
	var size := Vector3(radius, height, radius * _random.randf_range(0.57, 0.91))
	var turn := Basis(Vector3.UP, _random.randf() * PI)
	var first := _mesh.vertices.size()
	_mesh.vertices.append_array(Transform3D(turn.scaled_local(size), center) * stone.vertices)
	_mesh.normals.append_array(Transform3D(turn, Vector3.ZERO) * stone.normals)
	_mesh.coordinates.append_array(stone.coordinates)
	_mesh.colors.append_array(stone.colors)
	for index in stone.indices:
		_mesh.indices.append(first + index)

func _sedge(root: Vector3, size: float) -> void:
	var tint: Color = REEDS[_random.randi() % REEDS.size()]
	for blade in _random.randi_range(8, 14):
		var heading := Vector3.RIGHT.rotated(Vector3.UP, blade * 2.4 + _random.randf_range(-0.39, 0.39))
		var reach := _random.randf_range(0.61, 1.16)
		var height := size * reach
		var side := heading.cross(Vector3.UP)
		var lean := _random.randf_range(0.27, 0.97)
		var start := root + heading * height * 0.28
		start.y = -0.012
		var shade := Color(tint.lerp(Color("416436"), _random.randf_range(0.0, 0.64)), 0.14)
		for step in 5:
			var t := step * 0.25
			var lift := t * (1.94 - (0.68 + lean * 0.47) * t)
			var point := start + heading * (height * lean * t * t)
			point.y += root.y * t + height * lift
			var width := height * (0.116 - 0.113 * t * t)
			var normal := (Vector3.UP * t - heading * (1.12 - 1.26 * t)).normalized()
			for edge: int in [-1, 0, 1]:
				var offset := width * (side * edge + normal * (0.42 if edge == 0 else 0.0))
				var dye := shade.darkened(0.47 - 0.49 * t + absf(edge) * 0.061)
				_mesh.vertex(point + offset, (normal + side * edge * 0.39).normalized(), dye, Vector2(edge, t))
			if step > 0:
				_mesh.strip(2)

func _rushes(root: Vector3) -> void:
	_sedge(root, 0.49)
	for spike in _random.randi_range(2, 4):
		var outward := Vector3.RIGHT.rotated(Vector3.UP, spike * 2.4 + root.z)
		var base := root + outward * _random.randf_range(0.03, 0.12)
		var top := base + Vector3.UP * _random.randf_range(0.46, 0.78) + outward * 0.081
		base.y = -0.012
		var axis := base.direction_to(top)
		_mesh.rod(base, top, 0.011, Color("96a350"), 0.64, 5)
		_mesh.oval(top - axis * 0.09, Vector3(0.031, 0.076, 0.031), Color("985732"), Basis(Quaternion(Vector3.UP, axis)), 16)
		_mesh.rod(top - axis * 0.02, top + axis * 0.075, 0.006, Color("c48858"), 0.25, 6)

func _marigold(root: Vector3) -> void:
	var base := root - Vector3.UP * 0.043
	for leaf in 7:
		var direction := Vector3.RIGHT.rotated(Vector3.UP, leaf * 2.4 + base.x)
		var tip := base + direction * _random.randf_range(0.14, 0.26) + Vector3.UP * _random.randf_range(0.11, 0.21)
		_mesh.leaf(base, tip, 0.071, Color("568445"), Vector3.UP)
	for sprig in 3:
		var point := root + Vector3.RIGHT.rotated(Vector3.UP, sprig * 2.4) * 0.113
		point.y += _random.randf_range(0.18, 0.33)
		_mesh.rod(base, point, 0.007, Color("7a9944"), 0.84, 4)
		for petal in 5:
			var tip := point + Vector3.RIGHT.rotated(Vector3.UP, petal * TAU / 5) * 0.051 + Vector3.UP * 0.031
			_mesh.leaf(point, tip, 0.023, Color("f5c559"), Vector3.UP)
		_mesh.oval(point + Vector3.UP * 0.019, Vector3(0.018, 0.014, 0.018), Color("fed979"), Basis.IDENTITY, 6)
