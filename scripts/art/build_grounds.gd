extends "res://scripts/art/tracery_detail.gd"

const WALLS: Array[Vector3] = [Vector3(48, 0, -12), Vector3(-36, 0, -12), Vector3(-36, 0, 92), Vector3(12, 0, 92), Vector3(12, 0, 68), Vector3(48, 0, 68)]
const QUAYS := ["Gate", "Vespers", "Archive", "Meridian", "Crown", "Feast"]
const ROAD_WIDTH := 5
const BELFRY_DEPTH := 8.85
const BRIDGE := Vector2(12, 4.36)
const COPING_HEIGHTS := [
	{0: 5.81, 36: 5.98, 60: 6.52},
	{0: 5.84, 16: 5.26, 32: 5.41, 56: 5.91, 80: 5.71}
]
const SKYLINE := Color("242e46")
const OXIDE := Color("355463")
const SLATE := Color("485063")
const GRANITE := Color("727888")
const MORTAR := Color("262738")
const LANTERN := Color("ffac51")
const BRONZE := Color("88603f")
const COPING := Color("858796")
const FOLIAGE := [Color("36564a"), Color("54724e"), Color("6c814d"), Color("477557"), Color("254342")]

var grounds := Node3D.new()
var haze := ShaderMaterial.new()

func _initialize() -> void:
	await process_frame
	grounds.name = "Grounds"
	rng.seed = 413
	_causeway()
	for index in WALLS.size():
		var start: Vector3 = WALLS[index]
		var end: Vector3 = WALLS[(index + 1) % WALLS.size()]
		var edge := Transform3D(Basis.looking_at(Vector3.UP.cross(start.direction_to(end))), start)
		var length := roundi(start.distance_to(end))
		var title: String = QUAYS[index]
		var top := 4.0
		for offset in range(0, length, 16):
			var count := mini(length - offset, 16)
			for bay in range(offset, offset + count, 4):
				if index < COPING_HEIGHTS.size() and COPING_HEIGHTS[index].has(bay):
					top = COPING_HEIGHTS[index][bay]
				frame = edge.translated_local(Vector3.RIGHT * bay)
				_parapet(bay, top)
			finish(grounds, title + str(offset), 55)
		var first := ROAD_WIDTH if index == 4 else -ROAD_WIDTH
		var last := length + (-ROAD_WIDTH if index == 3 else ROAD_WIDTH)
		for offset in range(first, last, 24):
			var span := mini(last - offset, 24)
			frame = edge.translated_local(Vector3(offset, -0.41, ROAD_WIDTH - 0.35))
			_quay(span)
			for tree in range(offset + 5, offset + span - 2, 12):
				frame = edge.translated_local(Vector3(tree, -0.41, ROAD_WIDTH - 1.31))
				_thorn()
			finish(grounds, title + "Quay" + str(offset), 55)
		_skyline(edge, length, index)
	var triangles := 0
	for node in grounds.get_children():
		node.owner = grounds
		if node is MeshInstance3D:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			triangles += node.mesh.surface_get_array_index_len(0) / 3
	var packed := PackedScene.new()
	var result := packed.pack(grounds)
	if result == OK:
		result = ResourceSaver.save(packed, "res://assets/castle/grounds/grounds.scn", ResourceSaver.FLAG_COMPRESS)
	print("Grounds ", triangles, " triangles in ", grounds.get_child_count(), " nodes. ", error_string(result))
	grounds.free()
	await root.get_node("CastleAudio").shutdown()
	quit(result)

func _causeway() -> void:
	for index in WALLS.size():
		var start: Vector3 = WALLS[index]
		var end: Vector3 = WALLS[(index + 1) % WALLS.size()]
		var along := start.direction_to(end)
		var outward := along.cross(Vector3.UP)
		var near := outward + WALLS[index - 1].direction_to(start).cross(Vector3.UP)
		var far := outward + end.direction_to(WALLS[(index + 2) % WALLS.size()]).cross(Vector3.UP)
		frame.origin = Vector3.DOWN * 0.41
		face([start, start + near * ROAD_WIDTH, end + far * ROAD_WIDTH, end], SLATE, absf(along.z))
	frame.origin = Vector3.DOWN * 1.98
	for extent: Rect2 in [Rect2(-106, -82, 70, 244), Rect2(48, -82, 70, 244), Rect2(-36, -82, 84, 70), Rect2(-36, 92, 48, 70), Rect2(12, 68, 36, 94)]:
		var first := Vector3(extent.position.x, 0, extent.position.y)
		var last := Vector3(extent.end.x, 0, extent.end.y)
		face([first, Vector3(first.x, 0, last.z), last, Vector3(last.x, 0, first.z)], SLATE)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.036
	noise.fractal_octaves = 5
	var clouds := noise.get_seamless_image(256, 256)
	clouds.generate_mipmaps()
	var pavement := ShaderMaterial.new()
	pavement.shader = preload("res://assets/castle/grounds/causeway.gdshader")
	var weather := ImageTexture.create_from_image(clouds)
	pavement.set_shader_parameter(&"clouds", weather)
	haze.shader = preload("res://assets/castle/grounds/belfries.gdshader")
	haze.set_shader_parameter(&"clouds", weather)
	var road := finish(grounds, "Causeway", 180)
	road.mesh.surface_set_material(0, pavement)

func _parapet(bay: int, top: float) -> void:
	var saved := frame
	var exterior := top == 4.0
	box(Vector3(2, top * 0.5 - 0.22, 0.47), Vector3(4, top + 0.38, 0.16), MORTAR)
	_buttress(top)
	if exterior:
		_facade(bay)
		_gutter()
	box(Vector3(2, top - 0.113, 0.16), Vector3(4, 0.195, 1.21), GRANITE, 0.032)
	box(Vector3(2, top - 0.262, 0.64), Vector3(4, 0.11, 0.22), SLATE, 0.023)
	frame *= Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * top)
	for stone in 4:
		var tint := COPING.darkened(rng.randf_range(0.01, 0.29))
		var chip := rng.randf_range(0.045, 0.19)
		var lip := rng.randf_range(0.67, 0.75)
		var left := stone + 0.013
		var right := stone + 0.987
		var rise := rng.randf_range(0.134, 0.185)
		panel([Vector2(left, -lip + chip), Vector2(left + chip, -lip), Vector2(right - 0.054, -lip), Vector2(right, -lip + 0.052), Vector2(right, 0.59), Vector2(left, 0.59)], rise, 0.224, tint, 0.04)
		if rng.randf() < 0.45:
			var start := Vector3(left + rng.randf_range(0.23, 0.86), -lip, rise + 0.006)
			for crack in 3:
				var next := start + Vector3(rng.randf_range(-0.093, 0.093), rng.randf_range(0.072, 0.198), 0)
				var width := Vector3.RIGHT * (0.011 - crack * 0.003)
				face([start - width, start + width, next + width, next - width], SLATE)
				start = next
	frame = saved
	if bay % 12 == 4:
		_beacon(Vector3(0, top, 0.37), LANTERN)
	else:
		_finial(Vector3(0, top, 0.46))
	if bay % 12 != 4 or rng.randf() > 0.42:
		_ivy(Vector3(rng.randf_range(0.95, 3.06), top + 0.153, 0), 1 if exterior else -1)

func _facade(bay: int) -> void:
	for course in 8:
		var left := 0.0
		while left < 4.0:
			var right := left + rng.randf_range(0.9, 1.49)
			if left == 0 and course % 2:
				right *= 0.56
			if right > 3.46:
				right = 4.0
			var front := rng.randf_range(0.565, 0.63)
			var tint := GRANITE.darkened(rng.randf_range(0.03, 0.34))
			box(Vector3((left + right) * 0.5, 0.24 + 0.46 * course, front - 0.04), Vector3(right - left - 0.02, 0.45, 0.1), tint, 0.034)
			left = right
	var glass := Color("ff9c46") if bay % 12 == 0 else Color("86c0f6")
	for offset in [-0.38, 0.38]:
		_lancet(Vector3(2 + offset, 1.49, 0.68), glass, 0.82)
		var point := Vector3(2 + offset, 2.616, 0.837)
		for side in [-1, 1]:
			rod(point + Vector3.RIGHT * 0.208 * side, point + Vector3.UP * 0.32, 0.031, BRONZE, 4)
			rod(point + Vector3.RIGHT * 0.208 * side, point - Vector3.UP * 0.21, 0.027, BRONZE, 4)
	box(Vector3(2, 1.4, 0.746), Vector3(1.93, 0.21, 0.57), GRANITE, 0.045)
	if bay % 12 == 0:
		_light(Vector3(2, 1.37, 1.14), glass, 0.87, 3.24)

func _lancet(sill: Vector3, glass: Color, glow: float) -> void:
	var saved := frame
	frame.origin = frame * sill
	var spring := 1.08
	var crown := Vector3(0, 1.64, 0.08)
	var outer := PackedVector2Array([Vector2(-0.37, 0), Vector2(0.37, 0), Vector2(0.37, spring), Vector2(0.28, 1.45), Vector2(0, 1.79), Vector2(-0.28, 1.45), Vector2(-0.37, spring)])
	panel(outer, 0.05, 0.13, GRANITE, 0.032)
	face([Vector3(-0.25, 0, 0.08), Vector3(0.25, 0, 0.08), Vector3(0.25, spring, 0.08), Vector3(0.183, 1.35, 0.08), crown, Vector3(-0.183, 1.35, 0.08), Vector3(-0.25, spring, 0.08)], glass, glow)
	box(Vector3(0, 0.795, 0.11), Vector3(0.055, 1.59, 0.064), LEAD)
	for height in [0.43, 0.945]:
		box(Vector3(0, height, 0.11), Vector3(0.51, 0.049, 0.047), LEAD)
	frame = saved

func _finial(foot: Vector3) -> void:
	shaft(foot + Vector3.UP * 0.204, 0.374, 0.176, SLATE, 8, 0.289)
	shaft(foot + Vector3.UP * 0.324, 0.305, 0.067, BRONZE)
	shaft(foot + Vector3.UP * 0.421, 0.231, 0.173, IRON, 8, 0.122)
	shaft(foot + Vector3.UP * 0.593, 0.139, 0.174, BRASS, 6, 0.219)
	shaft(foot + Vector3.UP * 0.98, 0.216, 0.621, IRON, 6, 0.01)

func _gutter() -> void:
	for block in 4:
		box(Vector3(block + 0.5, -0.375, 0.987), Vector3(0.986, 0.184, 1.065), SLATE.darkened(rng.randf_range(0.01, 0.27)), 0.04)
	box(Vector3(2, -0.395, 1.708), Vector3(4, 0.045, 0.444), LEAD)
	for offset in 7:
		box(Vector3(1.55 + offset * 0.145, -0.352, 1.713), Vector3(0.072, 0.032, 0.461), IRON)
	for leaf in rng.randi_range(10, 23):
		var depth := rng.randf_range(1.16, 2.71)
		var height := -0.266 if depth < 1.56 else -0.392
		if depth >= 1.56 and depth < 1.96:
			height = -0.336
		_autumn_leaf(Vector3(rng.randf_range(0.1, 3.9), height, depth), 0.11)

func _autumn_leaf(center: Vector3, size: float) -> void:
	var span := Vector3.RIGHT.rotated(Vector3.UP, rng.randf_range(0, TAU)) * rng.randf_range(0.56, 1.1) * size
	var across := span.cross(Vector3.UP) * 0.59
	var color := Color("944132").lerp(Color("d19442"), rng.randf())
	var tip := center + span + Vector3.UP * 0.029
	face([center - span, center + across, tip], color)
	face([center - span, tip, center - across], color.darkened(0.29))

func _buttress(height: float) -> void:
	for level in [0.09, height - 0.29]:
		box(Vector3(0, level, 0.77), Vector3(1.02, 0.257, 0.88), GRANITE, 0.053)
		box(Vector3(0, level - 0.166, 0.79), Vector3(0.92, 0.084, 0.91), COPING, 0.023)
	box(Vector3(0, height * 0.5, 0.77), Vector3(0.71, height - 0.22, 0.69), SLATE, 0.069)
	for side in [-1, 1]:
		shaft(Vector3(side * 0.32, height * 0.5, 1.075), 0.121, height - 0.67, GRANITE)
		shaft(Vector3(side * 0.32, height - 0.695, 1.075), 0.125, 0.34, COPING, 8, 0.194)
	box(Vector3(0, height - 0.039, 0.92), Vector3(1.12, 0.312, 0.79), GRANITE, 0.062)

func _beacon(foot: Vector3, color: Color) -> void:
	shaft(foot + Vector3.UP * 0.174, 0.48, 0.17, LEAD, 8, 0.399)
	shaft(foot + Vector3.UP * 0.292, 0.385, 0.09, BRASS)
	shaft(foot + Vector3.UP * 0.42, 0.236, 0.24, IRON, 6, 0.32)
	shaft(foot + Vector3.UP * 0.784, 0.261, 0.585, color, 6, 0.325, 3.7)
	for side in 6:
		var direction := Vector3.RIGHT.rotated(Vector3.UP, (side + 0.5) * TAU / 6)
		rod(foot + direction * 0.27 + Vector3.UP * 0.5, foot + direction * 0.338 + Vector3.UP * 1.067, 0.035, LEAD, 4)
	shaft(foot + Vector3.UP * 1.083, 0.418, 0.069, BRASS, 6)
	shaft(foot + Vector3.UP * 1.211, 0.418, 0.212, IRON, 6, 0.135)
	shaft(foot + Vector3.UP * 1.364, 0.111, 0.156, BRONZE, 6, 0.057)
	shaft(foot + Vector3.UP * 1.526, 0.082, 0.246, GOLD, 6, 0.007)
	_light(foot + Vector3.UP * 0.839, color, 1.69, 4.68)

func _light(center: Vector3, color: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = frame * center
	light.light_color = color
	light.light_energy = energy
	light.light_bake_mode = Light3D.BAKE_DISABLED
	light.omni_range = reach
	light.omni_attenuation = 0.83
	light.distance_fade_enabled = true
	light.distance_fade_begin = 26
	light.distance_fade_length = 11
	grounds.add_child(light)

func _ivy(origin: Vector3, side: int) -> void:
	var lip := 0.81 if side > 0 else 0.75
	for strand in rng.randi_range(4, 7):
		var left := rng.randf_range(-0.74, 0.74)
		var length := rng.randi_range(9, 20)
		var phase := rng.randf_range(0, TAU)
		var previous := origin
		for step in length:
			var drop := maxf(0.0, step * 0.135 - lip)
			var center := origin + Vector3(left + 0.12 * sin(step * 0.67 + phase), 0.057 - drop, side * minf(step * 0.135, lip))
			var facing := Vector3.RIGHT * -side
			var rootward := Vector3.BACK * side if drop == 0 else Vector3.DOWN
			var normal := facing.cross(rootward)
			center += normal * rng.randf_range(0.039, 0.123)
			var edge := facing * 0.015
			if step > 0:
				face([previous - edge, previous + edge, center + edge, center - edge], Color("374734"))
			previous = center
			var scale := rng.randf_range(0.125, 0.208) * (1.0 - 0.47 * step / length)
			var leaf := rootward.rotated(normal, (-1.0 if step % 2 else 1.0) * rng.randf_range(0.46, 1.42)) * scale
			var span := leaf.cross(normal)
			var tip := center + leaf * 1.45
			var vein := center + leaf * 0.49 + normal * 0.047
			var tint: Color = FOLIAGE[rng.randi_range(0, FOLIAGE.size() - 1)]
			face([center, center + span * 0.86 + leaf * 0.22, vein], tint)
			face([vein, center + span * 0.86 + leaf * 0.22, tip], tint)
			face([center, vein, center - span * 0.86 + leaf * 0.22], tint.darkened(0.27))
			face([vein, tip, center - span * 0.86 + leaf * 0.22], tint.darkened(0.27))

func _quay(span: int) -> void:
	box(Vector3(span * 0.5, -0.83, 0), Vector3(span, 1.79, 0.73), SLATE)
	for block in span:
		box(Vector3(block + 0.5, 0.144, 0), Vector3(0.982, 0.24, 0.81), GRANITE.darkened(rng.randf_range(0.0, 0.34)), 0.035)
	for course in [0.47, 1.03]:
		box(Vector3(span * 0.5, course, 0), Vector3(span, 0.061, 0.072), IRON)
	for picket in span * 3:
		var foot := Vector3(picket / 3.0, 0, 0)
		if picket % 12 == 0:
			box(foot + Vector3.UP * 0.72, Vector3(0.57, 0.99, 0.55), GRANITE, 0.044)
			box(foot + Vector3.UP * 1.23, Vector3(0.7, 0.13, 0.7), SLATE, 0.036)
			if picket % 24 == 0:
				_beacon(foot + Vector3.UP * 1.21, LANTERN)
			else:
				_finial(foot + Vector3.UP * 1.14)
		else:
			box(foot + Vector3.UP * 0.698, Vector3(0.046, 0.86, 0.051), IRON)
			shaft(foot + Vector3.UP * 1.21, 0.085, 0.225, BRONZE if picket % 3 == 0 else IRON, 4, 0.007)

func _skyline(edge: Transform3D, length: int, index: int) -> void:
	var first := 14 if index == 4 else 3
	var last := length - (12 if index == 3 else 0)
	for offset in range(first, last, 12):
		var radius := rng.randf_range(1.63, 2.37)
		var height := rng.randf_range(1.0, 2.87)
		var rear := offset % 24 > 11
		var deep := BELFRY_DEPTH + BRIDGE.y if rear else BELFRY_DEPTH
		frame = edge.translated_local(Vector3(offset, height, deep))
		_spire(radius)
		if offset + 12 < last:
			frame = edge.translated_local(Vector3(offset, 0, deep))
			frame.basis *= Basis(Vector3.UP, BRIDGE.angle() if rear else -BRIDGE.angle())
			_aqueduct()
		if index < 2:
			for row in 2:
				var lane := Vector3(offset + row * 6 - 4, rng.randf_range(-0.5, 1.35), rng.randf_range(18.34, 20.19))
				frame = edge.translated_local(lane).rotated_local(Vector3.UP, PI)
				_tenement()
		if offset + 12 >= last or (offset - first) % 24 == 12:
			var distant := finish(grounds, QUAYS[index] + "Belfries" + str(offset), 64)
			distant.mesh.surface_set_material(0, haze)

func _tenement() -> void:
	var saved := frame
	var roof := SKYLINE.lerp(OXIDE, rng.randf_range(0.01, 0.81))
	var height := rng.randf_range(2.18, 4.1)
	box(Vector3(0, -1.87, 0), Vector3(5.96, 3.85, 5.45), SLATE, 0.12)
	panel([Vector2(-2.98, 0), Vector2(2.98, 0), Vector2(0, height)], 2.72, 5.44, SLATE)
	for column in range(-2, 3):
		_lancet(Vector3(column * 1.11, -1.72, 2.77), LANTERN, 0.78 if rng.randf() < 0.52 else 0.0)
	_lancet(Vector3(0, 0.192, 2.78), GLACIER, 0.38)
	for side in [-1, 1]:
		frame = saved.rotated_local(Vector3.BACK, -side * atan2(height, 3.0))
		frame.origin = saved * Vector3(side * 1.5, height * 0.5 + 0.061, 0)
		box(Vector3.ZERO, Vector3(Vector2(3.0, height).length() + 0.44, 0.17, 6), roof)
		box(Vector3(0, 0, 2.97), Vector3(Vector2(3.0, height).length() + 0.44, 0.32, 0.26), GRANITE)
	frame = saved
	box(Vector3(0, height + 0.132, 0), Vector3(0.38, 0.31, 6.1), BRONZE)
	box(Vector3(1.98, height * 0.52, -1.19), Vector3(0.78, height, 0.681), SLATE)
	box(Vector3(1.98, height, -1.19), Vector3(0.94, 0.24, 0.84), GRANITE)

func _spire(radius: float) -> void:
	var saved := frame
	var top := frame.origin.y
	var height := radius * rng.randf_range(1.54, 2.24)
	var slate := SKYLINE.lerp(OXIDE, rng.randf_range(0.02, 0.63))
	var ashlar := SLATE.darkened(rng.randf_range(0.1, 0.33))
	shaft(Vector3.DOWN * (top + 2.4) * 0.5, radius, top + 2.4, ashlar, 8)
	for level in [-2.04, -0.24]:
		shaft(Vector3.UP * level, radius * 1.033, 0.14, GRANITE)
	for side in 8:
		frame = saved.rotated_local(Vector3.UP, side * PI / 4.0)
		if frame.basis.z.dot(Vector3(1, 0, 1)) > -0.1:
			var candle := LANTERN if rng.randf() > 0.3 else GLACIER
			_lancet(Vector3(0, -2.0, radius * 0.924), candle, 1.46 if rng.randf() > 0.29 else 0.03)
	frame = saved
	shaft(Vector3.DOWN * 0.072, radius * 1.047, 0.279, GRANITE, 8, radius * 1.18)
	shaft(Vector3.UP * 0.131, radius * 1.23, 0.155, BRONZE)
	var previous := Vector2(radius * 1.26, 0.21)
	for step in 5:
		var weight := (step + 1.0) / 5.0
		var next := Vector2(radius * (0.054 + 1.04 * pow(1.0 - weight, 1.54)), 0.21 + weight * height)
		var center := Vector3.UP * (previous.y + next.y) * 0.5
		shaft(center, previous.x + 0.077, next.y - previous.y, slate, 8, next.x)
		shaft(Vector3.UP * previous.y, previous.x + 0.08, 0.067, IRON)
		previous = next
	var apex := Vector3.UP * (0.21 + height)
	shaft(apex, radius * 0.088, 0.167, BRASS)
	shaft(apex + Vector3.UP * 0.31, 0.081, 1.24, IRON, 6, 0.019)
	shaft(apex + Vector3.UP * 0.91, 0.141, 0.179, GOLD, 6, 0.06)
	if radius > 1.85:
		frame.basis = Basis(Vector3.UP, PI / 4.0)
		var last := apex
		for fold in 8:
			var point := apex + Vector3((fold + 1) * 0.212, sin(fold * 1.1) * 0.12, sin(fold * 0.91) * 0.218)
			var flag := Color("be3d3a") if fold % 3 else WINE
			var width := Vector3.UP * (0.77 - fold * 0.087)
			face([last, point, point + width, last + width + Vector3.UP * 0.087], flag)
			last = point
	frame = saved

func _aqueduct() -> void:
	var span := BRIDGE.length()
	box(Vector3(span * 0.5, 0.84, 0), Vector3(span, 0.42, 1.732), SLATE, 0.073)
	for arch in 3:
		var middle := span * (arch + 0.5) / 3.0
		var radius := span / 6.0
		shaft(Vector3(middle - radius, -0.72, 0), 0.71, 2.754, SLATE)
		for stone in 10:
			var left := stone * PI / 10.0
			var right := (stone + 1) * PI / 10.0
			var first := Vector2(middle - radius * cos(left), -1.37 + 1.79 * sin(left))
			var next := Vector2(middle - radius * cos(right), -1.37 + 1.79 * sin(right))
			panel([first, next, Vector2(next.x, 0.654), Vector2(first.x, 0.654)], 0.78, 1.56, GRANITE.darkened(rng.randf_range(0.08, 0.26)), 0.029)
		for side in [-1, 1]:
			box(Vector3(middle, 1.29, side * 0.71), Vector3(radius * 2.0, 0.51, 0.25), SLATE)
			box(Vector3(middle - radius, 1.39, side * 0.71), Vector3(0.426, 0.69, 0.41), GRANITE)

func _thorn() -> void:
	shaft(Vector3.UP * 0.054, 0.75, 0.16, LEAD, 8)
	shaft(Vector3.UP * 0.22, 0.651, 0.28, GRANITE, 8, 0.776)
	shaft(Vector3.UP * 0.35, 0.707, 0.07, MORTAR, 8)
	for root in 7:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, TAU * root / 7)
		rod(Vector3.UP * 0.58, Vector3.UP * 0.35 + axis * 0.58, 0.072, WALNUT, 5)
	for leaf in 21:
		var position := Vector3.RIGHT.rotated(Vector3.UP, rng.randf_range(0, TAU)) * rng.randf_range(0.25, 0.68)
		_autumn_leaf(position + Vector3.UP * rng.randf_range(0.397, 0.46), 0.154)
	_branch(Vector3.UP * 0.37, Vector3(rng.randf_range(-0.5, 0.51), 1.45, 0.089), 0.21, 4)

func _branch(foot: Vector3, growth: Vector3, radius: float, depth: int) -> void:
	var next := foot + growth
	var saved := frame
	frame *= Transform3D(Basis(Quaternion(Vector3.UP, growth.normalized())), (foot + next) * 0.5)
	shaft(Vector3.ZERO, radius, growth.length(), Color("382735"), 5, radius * 0.67)
	frame = saved
	if depth > 0:
		var turn := rng.randf_range(0, TAU)
		for side in [-1, 1]:
			var outward := Vector3.RIGHT.rotated(Vector3.UP, turn + side * rng.randf_range(0.75, 1.63))
			var child := growth * rng.randf_range(0.31, 0.63) + outward * rng.randf_range(0.11, 0.246) * depth
			child.y += rng.randf_range(-0.19, 0.32)
			_branch(next, child, radius * 0.609, depth - 1)
	elif rng.randf() > 0.51:
		for leaf in 9:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, rng.randf_range(0, TAU))
			var center := next.lerp(foot, rng.randf()) + axis * rng.randf_range(0.026, 0.178)
			_autumn_leaf(center + Vector3.UP * rng.randf_range(-0.21, 0.196), 0.16)
