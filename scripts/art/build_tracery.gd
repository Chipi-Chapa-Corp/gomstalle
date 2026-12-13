extends "res://scripts/art/tracery_detail.gd"

const STONE_PATH := "res://assets/castle/tracery/cloister.scn"
const CANDLELIGHT := Color("ffbf64")

var castle := Node3D.new()
var windows := Node3D.new()
var inlays := Node3D.new()
var masonry := Node3D.new()
var casements: Dictionary[Color, MeshInstance3D] = {}
var limestone := ShaderMaterial.new()

func _initialize() -> void:
	await process_frame
	rng.seed = 7331
	limestone.shader = material.shader
	limestone.set_shader_parameter(&"limestone", true)
	castle.name = "Cloister"
	windows.name = "Lancets"
	inlays.name = "Inlays"
	masonry.name = "Stonework"
	castle.add_child(windows)
	castle.add_child(inlays)
	castle.add_child(masonry)
	_library()
	_gatehouse()
	_alchemy()
	_wings()
	_fallen_letters()
	var triangles := 0
	for node in castle.find_children("*", "", true, false):
		node.owner = castle
		if node is MeshInstance3D:
			triangles += node.mesh.get_faces().size() / 3
	var scene := PackedScene.new()
	var result := scene.pack(castle)
	if result == OK:
		result = ResourceSaver.save(scene, STONE_PATH, ResourceSaver.FLAG_COMPRESS)
	print("Cloister ", triangles, " triangles in ", castle.find_children("*", "MeshInstance3D", true, false).size(), " batches. ", error_string(result))
	castle.free()
	await root.get_node("CastleAudio").shutdown()
	quit(result)

func _arch(center: Vector3, radius: float, rise: float, width: float, tint: Color, segments: int = 7, bevel: float = 0.018) -> void:
	var spring := acos(0.45 / 1.45)
	for side in [-1.0, 1.0]:
		for index in segments:
			var outline := PackedVector2Array()
			for corner in [0, 1, 2, 3]:
				var step := index + (1.0 if corner == 1 or corner == 2 else 0.0)
				var angle := spring * step / segments
				var border := width if corner >= 2 else 0.0
				var offset: float = side * (radius + border) * (1.45 * cos(angle) - 0.45)
				var lift := (rise + border) * sin(angle) / sin(spring)
				outline.append(Vector2(center.x + offset, center.y + lift))
			if side > 0:
				outline.reverse()
			panel(outline, center.z, width * 0.77, tint, bevel)

func _pier(horizontal: float, height: float) -> void:
	var base := Vector3(horizontal, 0, 0.37)
	box(base + Vector3.UP * 0.24, Vector3(0.88, 0.48, 0.72), STONE, 0.05)
	shaft(base + Vector3.UP * 0.54, 0.45, 0.18, CHALK, 8, 0.34)
	shaft(base + Vector3.UP * (height * 0.5 - 0.04), 0.33, height - 1.28, STONE)
	for side in [-1, 1]:
		shaft(base + Vector3(side * 0.209, height * 0.5 - 0.03, 0.18), 0.105, height - 1.24, CHALK)
	for lift in [0.71, height - 0.82]:
		shaft(base + Vector3.UP * lift, 0.393, 0.13, CHALK)
		shaft(base + Vector3.UP * (lift + 0.072), 0.378, 0.042, BRASS)
	shaft(base + Vector3.UP * (height - 0.62), 0.35, 0.21, STONE, 8, 0.51)
	box(base + Vector3.UP * (height - 0.39), Vector3(0.99, 0.22, 0.88), CHALK, 0.045)
	box(base + Vector3.UP * (height - 0.19), Vector3(0.88, 0.22, 0.77), STONE, 0.026)

func _wall(title: String, axis: float, start: float, end: float, west: bool, piers: Array, height: float = 4.14) -> void:
	var length := end - start
	var origin := Vector3(axis, 0, end) if west else Vector3(start, 0, axis)
	frame = Transform3D(Basis(Vector3.UP, PI / 2.0 if west else 0.0), origin)
	box(Vector3(length / 2, height / 2, 0.15), Vector3(length, height - 0.2, 0.44), SHADE)
	var courses := roundi((height - 0.84) / 0.46)
	var stride := (height - 0.84) / courses
	for course in courses:
		var left := 0.0
		var elevation := 0.44 + (course + 0.5) * stride
		while left < length:
			var span := rng.randf_range(0.82, 1.29)
			if left == 0.0 and course % 2:
				span *= 0.51
			if length - left < span + 0.44:
				span = length - left
			var inset := rng.randf_range(0.0, 0.025)
			var front := (0.532 if elevation + stride / 2 > 3.2 else 0.444) + inset
			var tint := STONE.darkened(rng.randf_range(0.10, 0.31) + (0.12 if course == 0 else 0.0))
			var bottom := elevation - stride * 0.5 + 0.009
			var top := elevation + stride * 0.5 - 0.009
			var right := left + span
			panel([Vector2(left + 0.01, bottom), Vector2(right - 0.01, bottom + inset * 0.4), Vector2(right - 0.01, top), Vector2(left + 0.01, top - inset * 0.5)], front, 0.022, tint, 0.022)
			left = right
	for trim in [[0.23, 0.43, 0.55, STONE], [0.43, 0.085, 0.60, CHALK], [height - 0.375, 0.12, 0.61, STONE], [height - 0.246, 0.17, 0.68, CHALK], [height - 0.088, 0.17, 0.72, SHADE]]:
		box(Vector3(length / 2, trim[0], 0), Vector3(length, trim[1], trim[2] * 2.0), trim[3], 0.025)
	box(Vector3(length / 2, 0.115, 0.535), Vector3(length, 0.136, 0.116), LEAD, 0.02)
	box(Vector3(length / 2, 0.343, 0.552), Vector3(length, 0.037, 0.045), BRASS, 0.01)
	var stones := roundi(length / 1.28)
	var width := length / stones
	for index in stones:
		var middle := (index + 0.5) * width
		var cap := LEAD.lerp(STONE, 0.09 + 0.05 * sin(middle * 5.2))
		box(Vector3(middle, height + 0.023, 0), Vector3(width - 0.02, 0.066, 1.388), cap, 0.025)
		for side in [-1, 1]:
			box(Vector3(middle + side * width * 0.25, height - 0.469, 0.576), Vector3(0.271, 0.148, 0.164), STONE, 0.026)
	for coordinate in piers:
		_pier(end - coordinate if west else coordinate - start, height)
	finish(masonry, title).mesh.surface_set_material(0, limestone)

func _pennant(position: Vector3, west: bool, tincture: Color, rays: int, scale: float = 1.0) -> void:
	frame = Transform3D(Basis(Vector3.UP, PI / 2 if west else 0.0).scaled(Vector3.ONE * scale), position)
	rod(Vector3(-0.88, 0, 0), Vector3(0.88, 0, 0), 0.043, BRASS)
	for side in [-1, 1]:
		rod(Vector3(side * 0.81, 0, -0.44), Vector3(side * 0.81, 0, 0.045), 0.055, IRON)
		shaft(Vector3(side * 0.93, 0, 0), 0.103, 0.14, GOLD, 6, 0.047)
	var last := PackedVector3Array()
	for strip in 21:
		var offset := (strip - 10.0) * 0.064
		var fold := 0.045 * cos(offset * 21.5)
		var edge := -2.57 + 0.71 * absf(offset)
		var column := PackedVector3Array()
		for lift in [edge, edge + 0.091, edge + 0.14, -0.24, -0.18, -0.056]:
			column.append(Vector3(offset, lift, fold + 0.015 - 0.053 * lift))
		if strip:
			for row in 5:
				var border := row == 0 or row == 3 or strip == 1 or strip == 20
				var color := GOLD if border else tincture
				face([last[row], column[row], column[row+1], last[row+1]], color)
		last = column
	for side in [-1, 1]:
		box(Vector3(side * 0.46, -0.065, 0.016), Vector3(0.19, 0.23, 0.10), tincture, 0.018)
	frame *= Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -1.12, 0.135))
	ring(Vector3.ZERO, 0.425, 0.032, PARCHMENT, rays * 2)
	star(Vector3.UP * 0.005, 0.38, 0.185, GOLD, rays)
	star(Vector3.UP * 0.012, 0.21, 0.085, tincture, 4)
	star(Vector3(0, 0.014, 0.68), 0.132, 0.057, PARCHMENT, 4)
	frame = Transform3D.IDENTITY

func _door(at: Vector3, west: bool, span: float = 1.08) -> void:
	frame = Transform3D(Basis(Vector3.UP, PI / 2 if west else 0.0), at)
	for side in [-1, 1]:
		for course in 4:
			box(Vector3(side * (span + 0.18), 0.28 + course * 0.56, 0.455), Vector3(0.36, 0.56, 0.36), CHALK if course % 2 else STONE, 0.025)
		box(Vector3(side * (span + 0.18), 2.18, 0.475), Vector3(0.49, 0.125, 0.45), CHALK, 0.025)
	_arch(Vector3(0, 2.24, 0.64), span, 1.11, 0.36, STONE, 5)
	_arch(Vector3(0, 2.24, 0.69), span + 0.32, 1.43, 0.083, CHALK, 5, 0.009)
	panel([Vector2(-0.12, 3.28), Vector2(0.12, 3.28), Vector2(0.225, 3.86), Vector2(-0.225, 3.86)], 0.745, 0.285, CHALK, 0.026)
	frame = Transform3D.IDENTITY

func _casement(window: Node3D, hue: Color) -> MeshInstance3D:
	var spring := 1.49
	box(Vector3(0, 0.82, -0.035), Vector3(2.48, 1.67, 0.065), LEAD)
	face([Vector3(-1.22, 1.56, -0.003), Vector3(1.22, 1.56, -0.003), Vector3(0.98, 2.48, -0.003), Vector3(0, 3.38, -0.003), Vector3(-0.98, 2.48, -0.003)], LEAD)
	for side in [-1, 1]:
		var middle: float = side * 0.61
		for row in 4:
			var low := row * spring / 4.0
			var high := low + spring / 4.0
			face([Vector3(middle - 0.54, low, 0), Vector3(middle + 0.54, low, 0), Vector3(middle + 0.54, high, 0), Vector3(middle - 0.54, high, 0)], hue, 0.46 + row * 0.082)
		face([Vector3(middle - 0.54, spring, 0), Vector3(middle + 0.54, spring, 0), Vector3(middle + 0.39, 1.94, 0), Vector3(middle, 2.23, 0), Vector3(middle - 0.39, 1.94, 0)], hue, 0.81)
		for row in 5:
			for column in [-1, 1]:
				var tip := Vector3(middle, row * 0.37, 0.026)
				var diagonal := Vector3(column * 0.27, 0.37, 0)
				rod(tip, tip + diagonal, 0.019, LEAD, 4)
				if row < 4:
					rod(tip + Vector3.RIGHT * column * 0.54, tip + diagonal, 0.019, LEAD, 4)
					rod(tip + Vector3.RIGHT * column * 0.27, tip + Vector3.UP * 0.37, 0.019, LEAD, 4)
					rod(tip + Vector3.RIGHT * column * 0.27, tip + Vector3.RIGHT * column * 0.54 + Vector3.UP * 0.37, 0.019, LEAD, 4)
		_arch(Vector3(middle, spring, 0.12), 0.53, 0.72, 0.09, IRON, 5, 0.009)
		for course in 4:
			box(Vector3(side * 1.38, 0.21 + course * 0.42, 0.038), Vector3(0.32, 0.42, 0.43), STONE, 0.021)
		shaft(Vector3(side * 1.20, 0.83, 0.1), 0.072, 1.66, CHALK)
		box(Vector3(side * 1.36, 1.68, 0.085), Vector3(0.43, 0.14, 0.44), CHALK, 0.02)
	shaft(Vector3(0, 0.77, 0.035), 0.079, 1.57, STONE)
	_arch(Vector3(0, 1.72, 0.25), 1.22, 1.66, 0.31, STONE, 7, 0.021)
	_arch(Vector3(0, 1.72, 0.21), 1.14, 1.58, 0.084, CHALK, 7, 0.009)
	_arch(Vector3(0, 1.72, 0.31), 1.51, 1.95, 0.085, CHALK, 7, 0.009)
	panel([Vector2(-0.11, 3.28), Vector2(0.11, 3.28), Vector2(0.17, 3.82), Vector2(-0.17, 3.82)], 0.357, 0.36, CHALK, 0.024)
	box(Vector3(0, -0.082, 0.065), Vector3(3.35, 0.18, 0.65), CHALK, 0.035)
	box(Vector3(0, -0.22, 0.035), Vector3(3.07, 0.13, 0.49), STONE, 0.025)
	frame = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 2.69, 0.015))
	shaft(Vector3.ZERO, 0.49, 0.072, LEAD, 24)
	ring(Vector3.UP * 0.04, 0.497, 0.077, BRASS)
	for petal in 4:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, PI * 0.5 * petal)
		shaft(axis * 0.21 + Vector3.UP * 0.044, 0.169, 0.012, hue, 12, -1.0, 0.94)
	star(Vector3.UP * 0.064, 0.21, 0.09, PARCHMENT, 4, 1.0)
	return finish(window, "Quatrefoil")

func _window(title: String, origin: Vector3, west: bool, scale: float, hue: Color, slope: Vector2) -> void:
	var window := Node3D.new()
	window.name = title
	window.transform = Transform3D(Basis(Vector3.UP, PI / 2 if west else 0.0).scaled(Vector3.ONE * scale), origin)
	windows.add_child(window)
	if casements.has(hue):
		window.add_child(casements[hue].duplicate())
	else:
		casements[hue] = _casement(window, hue)
	var spill := OmniLight3D.new()
	spill.position = Vector3(0, 1.2, 1.25)
	spill.light_color = hue
	spill.light_energy = 1.27
	spill.light_bake_mode = Light3D.BAKE_DISABLED
	spill.omni_range = 4.7 * scale
	spill.distance_fade_enabled = true
	spill.distance_fade_begin = 20
	spill.distance_fade_length = 8
	window.add_child(spill)
	var beam := MeshInstance3D.new()
	var volume := BoxMesh.new()
	var sill := origin.y / scale
	var reach := (sill + 3.23) / -slope.y
	volume.size = Vector3(2.54 + reach * absf(slope.x), 3.25 + sill, reach)
	beam.position = Vector3(slope.x * reach * 0.5, (3.25 - sill) * 0.5, reach * 0.5)
	var moonlight := ShaderMaterial.new()
	moonlight.shader = preload("res://assets/castle/tracery/moonbeam.gdshader")
	moonlight.set_shader_parameter(&"slope", slope)
	moonlight.set_shader_parameter(&"sill", sill)
	moonlight.set_shader_parameter(&"offset", beam.position)
	moonlight.set_shader_parameter(&"tint", hue)
	volume.material = moonlight
	beam.mesh = volume
	beam.name = "Moonbeam"
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	beam.visibility_range_end = 33.0
	window.add_child(beam)

func _runner(title: String, center: Vector3, width: float, length: float, ground: Color, yaw: float = 0.0) -> void:
	frame = Transform3D(Basis(Vector3.UP, yaw), center)
	var border := ground.darkened(0.45)
	var silk := Color("b18663")
	box(Vector3.ZERO, Vector3(width, 0.035, length), border)
	box(Vector3.UP * 0.017, Vector3(width - 0.13, 0.012, length - 0.13), ground)
	for side in [-1, 1]:
		for offset in [0.09, 0.265]:
			box(Vector3(side * (width / 2 - offset), 0.024, 0), Vector3(0.026, 0.006, length - offset * 2), silk)
			box(Vector3(0, 0.024, side * (length / 2 - offset)), Vector3(width - offset * 2, 0.006, 0.026), silk)
		var knots := roundi(length / 0.22)
		for knot in range(1, knots):
			var point := Vector3(side * (width / 2 - 0.174), 0.029, (float(knot) / knots - 0.5) * length)
			star(point, 0.082, 0.049, silk if knot % 2 else border, 4)
		for tassel in roundi(width * 24):
			var horizontal := 0.024 + float(tassel) / 24.0 - width / 2.0
			box(Vector3(horizontal, 0, side * (length / 2.0 + 0.068)), Vector3(0.027, 0.014, rng.randf_range(0.14, 0.2)), silk)
	var count := roundi(length / (width - 0.32))
	for motif in count:
		var point := Vector3(0, 0.026, ((motif + 0.5) / count - 0.5) * (length - 0.54))
		var radius := minf(width / 2.0 - 0.31, (length - 0.54) / count * 0.5)
		star(point, radius, radius * 0.64, border, 12)
		ring(point + Vector3.UP * 0.002, radius * 0.82, 0.018, silk, 12)
		star(point + Vector3.UP * 0.004, radius * 0.69, radius * 0.39, silk, 8)
		star(point + Vector3.UP * 0.006, radius * 0.59, radius * 0.32, ground, 8)
		star(point + Vector3.UP * 0.008, radius * 0.35, radius * 0.142, silk, 4)
		for petal in 8:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, TAU * (petal + 0.5) / 8.0)
			star(point + axis * radius * 0.61 + Vector3.UP * 0.007, radius * 0.112, radius * 0.05, silk, 4)
	var textile := finish(inlays, title, 36)
	textile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _votive(at: Vector3, height: float) -> void:
	shaft(at + Vector3.UP * 0.025, 0.116, 0.05, BRASS, 10)
	shaft(at + Vector3.UP * height * 0.5, 0.069, height, Color("f5d69c"), 9, 0.065)
	shaft(at + Vector3.UP * (height + 0.06), 0.051, 0.14, Color("ffaf53"), 6, 0.007, 6.0)
	shaft(at + Vector3.UP * (height + 0.022), 0.054, 0.058, Color("fff7a4"), 6, 0.043, 4.0)

func _library() -> void:
	_wall("LibraryStacks", -12, -36, -12, false, [-35.3, -12.7], 6.52)
	_wall("WestGallery", -36, -12, 4, true, [-11.2, -7.5, -0.22, 3.55], 5.84)
	_window("TheLibrarian", Vector3(-35.41, 1.03, 1.69), true, 1.02, GLACIER, Vector2(0.37, -0.396))
	_window("NorthStar", Vector3(-24.35, 3.03, -10.02), false, 0.849, GLACIER, Vector2(0.02, -0.714))
	_runner("ScholarsCarpet", Vector3(-24.3, 0.073, -2.02), 2.13, 10.83, Color("8d3833"))
	for horizontal in [-34.5, -30.9, -27.3, -23.7, -20.1, -16.5, -13.8]:
		var post := Vector3(horizontal, 0, -7.52)
		shaft(post + Vector3.UP * 1.24, 0.214, 2.39, OAK)
		for lift in [0.16, 2.19, 2.34]:
			shaft(post + Vector3.UP * lift, 0.307, 0.136, WALNUT)
			shaft(post + Vector3.UP * (lift + 0.075), 0.272, 0.053, BRASS)
	for horizontal in [-32.7, -29.1, -25.5, -21.9, -18.3]:
		_arch(Vector3(horizontal, 1.74, -7.3), 1.62, 0.56, 0.195, OAK, 6)
		_arch(Vector3(horizontal, 1.74, -7.28), 1.61, 0.55, 0.051, BRASS, 6, 0.006)
	for horizontal in [-34.5, -30.9, -27.3, -23.7, -20.1, -17.2]:
		var newel := Vector3(horizontal, 3.6, -7.4)
		shaft(newel, 0.154, 0.11, BRASS)
		shaft(newel + Vector3.UP * 0.12, 0.13, 0.21, GOLD, 6, 0.018)
	box(Vector3(-25.65, 2.57, -7.27), Vector3(18.64, 0.18, 0.11), WALNUT, 0.021)
	box(Vector3(-25.65, 2.671, -7.24), Vector3(18.65, 0.046, 0.13), BRASS)
	tabletop = true
	for horizontal in [-26.9, -21.7]:
		_scroll(Vector3(horizontal - 0.475, 1.14, -1.737), -1.38, 0.889)
		_letter(Vector3(horizontal + 0.307, 1.147, -1.884), 0.35, 0.75, true)
		_plume(Vector3(horizontal + 0.469, 1.14, -3.008))
		for side in [-1, 1]:
			var edge: float = horizontal + 0.71 * side
			box(Vector3(edge, 1.148, -2.35), Vector3(0.033, 0.013, 4.09), BRASS)
			_votive(Vector3(horizontal + 0.53 * side, 1.14, -2.32), 0.42 if side < 0 else 0.26)
			for corner in [-1, 1]:
				star(Vector3(horizontal + 0.599 * side, 1.156, -2.35 + corner * 1.941), 0.1, 0.039, GOLD, 4)
		for volume in 3:
			frame = Transform3D(Basis(Vector3.UP, 0.19 - volume * 0.125), Vector3(horizontal - 0.08, 1.14 + volume * 0.093, -2.69))
			box(Vector3(0, 0.042, 0), Vector3(0.597, 0.08, 0.418), PARCHMENT)
			var binding: Color = [INDIGO, WINE, JADE][volume]
			box(Vector3(0, 0.082, 0), Vector3(0.621, 0.022, 0.456), binding)
			box(Vector3(-0.293, 0.047, 0), Vector3(0.044, 0.093, 0.452), binding)
			star(Vector3.UP * 0.096, 0.14, 0.063, GOLD, 4)
			frame = Transform3D.IDENTITY
	_scroll(Vector3(-30.438, 1.14, 1.939), 0.096, 0.909)
	_plume(Vector3(-31.394, 1.14, 1.669))
	tabletop = false
	for horizontal in [-32.7, -25.5, -18.3]:
		_lantern(Vector3(horizontal, 3.494, -7.286), false, CANDLELIGHT)
	for horizontal in [-30.67, -23.46]:
		_web(Vector3(horizontal, 2.298, -7.241), 0, 1.04)
	for depth in [-1.452, -4.644]:
		_lantern(Vector3(-31.976, 3.494, depth), true, CANDLELIGHT)
	for side in [-1, 1]:
		for step in [0, 4, 8, 13]:
			var cap := Vector3(-15.15 + side * 0.88, (step + 1) * 2.67 / 14 + 0.795, -1.55 - step * 0.41)
			shaft(cap, 0.086, 0.11, BRASS)
			shaft(cap + Vector3.UP * 0.109, 0.084, 0.134, GOLD, 6, 0.018)
	_pennant(Vector3(-30.9, 3.52, -7.22), false, INDIGO, 8, 0.72)
	_pennant(Vector3(-20.1, 3.52, -7.22), false, INDIGO, 8, 0.72)
	finish(masonry, "ArchivistsBalcony")

func _gatehouse() -> void:
	_wall("GreatGate", -12, -12, 12, false, [-11.37, -6.9, 6.9, 11.37], 5.98)
	_wall("GatehouseMinstrels", -12, -12, 10, true, [-11.33, -7.49, -1.96, 3.68, 9.56], 4.18)
	_wall("Registry", -12, 14, 20, true, [14.5, 19.35])
	_window("QueensLight", Vector3(-11.38, 0.63, 0.74), true, 0.885, GLACIER, Vector2(0.29, -0.38))
	for side in [-1, 1]:
		_window("GateWest" if side < 0 else "GateEast", Vector3(side * 9.0, 1.12, -11.4), false, 1.08, GLACIER, Vector2(-0.29 * side, -0.55))
	for side in [-1, 1]:
		_pennant(Vector3(side * 5.99, 5.5, -10.56), false, WINE, 6, 0.88)
		for level in [0.95, 2.5, 4.1]:
			var end: float = side * 0.8
			box(Vector3(side * 2.53, level, -10.53), Vector3(3.57, 0.246, 0.115), IRON, 0.023)
			for nail in 7:
				var point := Vector3(end + side * (0.18 + nail * 0.494), level, -10.48)
				rod(point, point + Vector3.BACK * 0.06, 0.072, BRASS, 6)
			frame = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(end, level, -10.461))
			star(Vector3.ZERO, 0.37, 0.157, BRASS, 4)
			star(Vector3.UP * 0.013, 0.22, 0.092, IRON, 4)
			frame = Transform3D.IDENTITY
		for course in 5:
			box(Vector3(side * 4.95, 0.36 + course * 0.594, -10.02), Vector3(0.844, 0.573, 0.247), CHALK if course % 2 else STONE, 0.06)
		_votive(Vector3(side * 5.94, 2.69, -10.31), 0.43)
		_votive(Vector3(side * 6.45, 2.69, -10.22), 0.29)
	frame = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 1.76, -10.05))
	shaft(Vector3.ZERO, 0.57, 0.18, IRON, 8)
	ring(Vector3.UP * 0.098, 0.541, 0.073, BRASS, 8, 0.0, PI / 8)
	star(Vector3.UP * 0.109, 0.436, 0.172, GOLD)
	shaft(Vector3.UP * 0.13, 0.117, 0.065, WINE, 8)
	shaft(Vector3(0, -0.47, 0), 0.946, 0.19, WALNUT, 12)
	ring(Vector3(0, -0.371, 0), 0.92, 0.094, BRASS, 12)
	_door(Vector3(-12, 0, 12), true)
	finish(masonry, "GateHeraldry")
	for height in [0.374, 3.038]:
		box(Vector3(-10.59, height, -4.8), Vector3(0.33, 0.157, 4.472), OAK, 0.034)
		box(Vector3(-10.408, height, -4.8), Vector3(0.043, 0.056, 4.36), BRASS)
	for depth in [-6.893, -2.707]:
		box(Vector3(-10.61, 1.712, depth), Vector3(0.258, 2.668, 0.136), OAK, 0.029)
		_lantern(Vector3(-10.488, 3.168, depth), true, CANDLELIGHT)
	for index in 6:
		var level := 0.973 + floori(index / 3.0) * 1.15
		var yoke := -6.122 + (index % 3) * 1.3
		frame = Transform3D(Basis(Vector3.UP, PI / 2) * Basis(Vector3.RIGHT, PI / 2), Vector3(-10.569, level, yoke))
		_letter(Vector3.ZERO, 0.086 * ((index % 3) - 1), 1.317, index % 2 == 0)
		shaft(Vector3(0, 0.046, -0.421), 0.047, 0.097, BRASS)
	frame = Transform3D.IDENTITY
	tabletop = true
	for depth in [5.06, 7.977, 9.813]:
		_scroll(Vector3(-9.081, 1.289, depth), 0.198, 1.044)
		_votive(Vector3(-8.193, 1.288, depth), 0.261)
	_plume(Vector3(-8.302, 1.29, 7.17))
	_scroll(Vector3(8.125, 1.175, -5.685), 0.116, 0.951)
	_plume(Vector3(9.215, 1.175, -6.115))
	for side in [-1, 1]:
		for depth in [11.35, 13.0]:
			var tower := Vector3(1.7 * side, 1.786, depth)
			shaft(tower, 0.275, 0.054, BRASS, 12)
			shaft(tower + Vector3.UP * 0.202, 0.258, 0.388, INDIGO, 8, 0.021)
			shaft(tower + Vector3.UP * 0.411, 0.051, 0.097, GOLD, 6, 0.011)
		_scroll(Vector3(side * 2.242, 1.208, 12.918), PI / 2.0, 1.08)
		for merlon in 9:
			box(Vector3(-1.39 + 0.34 * merlon, 1.568, 12.175 + side * 0.825), Vector3(0.178, 0.131, 0.128), CHALK)
	finish(masonry, "RegisterAndMap", 39)
	_runner("Procession", Vector3(0, 0.073, -7.19), 3.42, 5.78, WINE)
	_runner("Reception", Vector3(0, 0.073, 7.07), 3.42, 5.4, WINE)
	_horologe()

func _horologe() -> void:
	shaft(Vector3.UP * 0.15, 0.936, 0.019, IRON, 8)
	ring(Vector3.UP * 0.164, 0.916, 0.066, BRASS, 8, 0.0, PI / 8)
	star(Vector3.UP * 0.166, 0.785, 0.39, GOLD)
	star(Vector3.UP * 0.168, 0.57, 0.29, WALNUT)
	ring(Vector3.UP * 0.063, 1.636, 0.494, SHADE, 48)
	ring(Vector3.UP * 0.066, 1.695, 0.077, BRASS, 48)
	ring(Vector3.UP * 0.067, 1.191, 0.077, BRASS, 48)
	for division in 48:
		frame = Transform3D(Basis(Vector3.UP, division * TAU / 48.0), Vector3.ZERO)
		var long_tick := division % 3 == 0
		box(Vector3(1.37, 0.067, 0), Vector3(0.296 if long_tick else 0.149, 0.018, 0.041), GOLD if long_tick else BRASS)
		if long_tick:
			shaft(Vector3(1.56, 0.076, 0), 0.049, 0.022, GOLD, 6, 0.03)
	for quadrant in 4:
		frame = Transform3D(Basis(Vector3.UP, quadrant * PI * 0.5), Vector3.ZERO)
		for edge in [2.019, 3.97]:
			box(Vector3(0, 0.052, edge), Vector3(3.97, 0.06, 0.115), IRON)
			box(Vector3(0, 0.085, edge), Vector3(3.96, 0.013, 0.028), BRASS)
		for side in [-1, 1]:
			box(Vector3(side * 1.977, 0.055, 3.0), Vector3(0.14, 0.061, 1.88), IRON)
			for rivet in 5:
				shaft(Vector3(side * 1.977, 0.094, 2.19 + rivet * 0.402), 0.043, 0.024, BRASS, 6)
		frame *= Transform3D(Basis(Vector3.UP, -PI / 4.0), Vector3.ZERO)
		face([Vector3(1.74, 0.058, 0), Vector3(3.47, 0.059, 0.36), Vector3(4.162, 0.059, 0)], BRASS)
		face([Vector3(1.74, 0.058, 0), Vector3(4.162, 0.059, 0), Vector3(3.47, 0.059, -0.36)], IRON)
		star(Vector3(3.46, 0.066, 0), 0.488, 0.241, BRASS)
		star(Vector3(3.46, 0.068, 0), 0.356, 0.158, WINE)
		ring(Vector3(3.46, 0.062, 0), 0.425, 0.048, IRON, 8)
	finish(inlays, "AstralClock").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _alchemy() -> void:
	_wall("Laboratory", -12, 12, 48, false, [12.69, 26.48, 36.49, 47.38], 5.81)
	_wall("Apprentices", 12, -12, 0, true, [-11.44, -4.13, -0.63])
	_window("Vitriol", Vector3(31.5, 0.93, -10.91), false, 0.928, OPAL, Vector2(-0.33, -0.52))
	_column_still(Vector3(19.5, 0, -9.45))
	_condenser(Vector3(22.05, 0.72, -9.55))
	finish(masonry, "CopperAlembic")
	_distillates(Vector3(23.926, 1.57, -10.576), 7)
	_distillates(Vector3(23.926, 2.463, -10.576), 7)
	_distillates(Vector3(14.532, 2.562, -7.878), 9, true)
	for depth in [-5.625, -10.076]:
		box(Vector3(14.26, 1.671, depth), Vector3(0.302, 2.937, 0.218), OAK, 0.045)
		for lift in [0.377, 1.682, 2.932]:
			box(Vector3(14.26, lift, depth), Vector3(0.336, 0.095, 0.264), BRASS)
	for depth in [-6.033, -6.446, -9.25, -9.64]:
		_herbs(Vector3(14.821, 2.513, depth), Color("b97698") if depth < -8 else Color("adab42"))
	for horizontal in [24.662, 25.184]:
		_herbs(Vector3(horizontal, 1.515, -10.298), Color("8c7bb9"))
	_distillates(Vector3(25.122, 2.198, -5.813), 6, true)
	for depth in [-5.03, -5.52, -6.056, -6.77]:
		_herbs(Vector3(25.301, 2.129, depth), Color("a96d7b"))
	tabletop = true
	for vial in 3:
		_flask(Vector3(23.69 + vial * 0.341, 1.069, -3.428 + 0.109 * (vial % 2)), vial + 1, 0.84 + vial * 0.074)
	_scroll(Vector3(23.401, 1.068, -2.943), 0.386, 0.673)
	_letter(Vector3(23.126, 1.067, -4.139), 0.094, 0.783, true)
	_votive(Vector3(23.08, 1.061, -4.883), 0.297)
	_steam("Distillation", Vector3(22.075, 2.293, -9.547), OPAL)
	finish(masonry, "ApprenticeReagents", 32)
	var focus := Vector3(31.5, 0, -7.55)
	ring(focus + Vector3.UP * 0.322, 2.935, 0.079, COPPER, 8)
	ring(focus + Vector3.UP * 0.511, 2.477, 0.077, BRASS, 8)
	ring(focus + Vector3.UP * 0.696, 1.431, 0.028, OPAL, 48, 0.91)
	ring(focus + Vector3.UP * 0.696, 1.206, 0.037, BRASS, 48)
	ring(focus + Vector3.UP * 3.852, 0.532, 0.065, GOLD, 16)
	for division in 24:
		frame = Transform3D(Basis(Vector3.UP, division * TAU / 24), focus)
		var node := division % 4 == 0
		box(Vector3(1.316, 0.707, 0), Vector3(0.127, 0.019, 0.057), GOLD)
		if node:
			shaft(Vector3(1.60, 0.956, 0), 0.179, 0.133, COPPER, 8, 0.105)
			shaft(Vector3(1.60, 1.036, 0), 0.116, 0.058, BRASS)
			rod(Vector3(1.804, 1.41, 0), Vector3(1.837, 1.67, 0), 0.092, OPAL, 8, 1.18)
		else:
			star(Vector3(1.624, 0.712, 0), 0.11, 0.057, OPAL, 4 if division % 2 else 3, 1.06)
		if division % 3 == 0:
			shaft(Vector3(2.77, 0.323, 0), 0.091, 0.055, BRASS, 6, 0.055)
			star(Vector3(2.38, 0.522, 0), 0.16, 0.077, IRON, 4)
			star(Vector3(2.38, 0.525, 0), 0.092, 0.054, OPAL, 4, 0.75)
			shaft(Vector3(0.47, 3.916, 0), 0.065, 0.122, COPPER, 6, 0.024)
	frame = Transform3D.IDENTITY
	for horizontal in [26.5, 36.5]:
		for lift in [0.58, 2.83, 3.63]:
			box(Vector3(horizontal, lift, -4.4), Vector3(0.547, 0.13, 0.55), BRASS, 0.021)
		rod(Vector3(horizontal, 0.64, -4.066), Vector3(horizontal, 3.75, -4.066), 0.076, COPPER)
		for lift in [0.73, 1.66, 2.73, 3.52]:
			shaft(Vector3(horizontal, lift, -4.066), 0.101, 0.12, BRASS)
		_gauge(Vector3(horizontal, 2.08, -3.98), 0.312, 0.697 if horizontal < 31 else 2.153)
	finish(masonry, "AetherRegulator")
	_steam("Aether", Vector3(31.52, 1.496, -7.55), OPAL)
	for horizontal in [28.45, 34.58]:
		_distillates(Vector3(horizontal, 2.399, -10.575), 5)
	finish(masonry, "ElixirShelves", 31)
	_distillates(Vector3(38.098, 2.805, -7.731), 8, true)
	_gauge(Vector3(41.615, 2.142, -9.316), 0.28, 1.743, 0.445)
	tabletop = true
	for vial in 3:
		_flask(Vector3(44.18 + vial * 0.414, 1.137, -4.63), vial)
	finish(masonry, "RefinerySupplies", 32)
	_steam("Evaporation", Vector3(43.371, 2.79, -10.054), GLACIER)

func _steam(title: String, origin: Vector3, hue: Color) -> void:
	var billboards := SurfaceTool.new()
	billboards.begin(Mesh.PRIMITIVE_TRIANGLES)
	billboards.set_color(hue.srgb_to_linear())
	for wisp in 9:
		var center := Vector3.RIGHT.rotated(Vector3.UP, wisp * TAU / 9) * rng.randf_range(0.068, 0.25)
		for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			billboards.set_uv(corner)
			billboards.add_vertex(center)
	var steam := ShaderMaterial.new()
	steam.shader = preload("res://assets/castle/tracery/steam.gdshader")
	billboards.set_material(steam)
	var veil := MeshInstance3D.new()
	veil.name = title
	veil.mesh = billboards.commit()
	veil.position = origin
	veil.extra_cull_margin = 2.5
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veil.visibility_range_end = 31.0
	masonry.add_child(veil)

func _wings() -> void:
	_wall("Scriptorium", -36, 4, 20, true, [4.67, 7.24, 12.885, 17.079, 19.49], 5.26)
	_wall("PrintingPress", 4, -36, -28, false, [-31.81])
	_wall("ScribesRecess", 4, -24, -12, false, [-23.23, -17.32, -12.56])
	_window("Illuminators", Vector3(-35.38, 0.97, 14.964), true, 1.01, GLACIER, Vector2(0.21, -0.56))
	_pennant(Vector3(-21.61, 3.57, 4.65), false, INDIGO, 8)
	_pennant(Vector3(-18.93, 3.57, 4.65), false, INDIGO, 8)
	_door(Vector3(-26, 0, 4), false, 1.99)
	finish(masonry, "ScribesLivery")
	_web(Vector3(-35.363, 4.841, 12.936), -PI / 2, 1.821)
	_lantern(Vector3(-35.385, 3.631, 7.224), true, CANDLELIGHT)
	_lantern(Vector3(-35.385, 3.631, 17.105), true, CANDLELIGHT)
	tabletop = true
	_plume(Vector3(-30.687, 1.14, 8.243))
	_scroll(Vector3(-21.843, 1.14, 8.215), 0.728, 0.946)
	finish(masonry, "Bookbinders", 33)

	_wall("Armory", 12, 8, 20, true, [8.36, 11.01, 15.04, 19.38])
	_wall("Forge", 0, 20, 28, false, [20.4, 26.98])
	_wall("Smithy", 0, 12, 16, false, [12.69, 15.56])
	_window("WhiteSteel", Vector3(12.61, 0.71, 17.31), true, 0.84, GLACIER, Vector2(-0.15, -0.51))
	_wall("MirrorGallery", 0, 36, 48, false, [36.45, 40.41, 45.54])
	_wall("Conservatory", 28, 8, 20, true, [8.42, 11.56, 12.51, 16.51])
	_wall("ParlorAlcove", 0, 28, 32, false, [28.58, 31.52])
	_window("Vesper", Vector3(28.63, 0.8, 10.02), true, 0.811, AMETHYST, Vector2(-0.26, -0.55))
	_pennant(Vector3(46.43, 3.54, 0.66), false, INDIGO, 5)
	_door(Vector3(34, 0, 0), false)
	_door(Vector3(28, 0, 6), true)
	_lantern(Vector3(30.73, 3.504, 0.635), false, CANDLELIGHT)
	_lantern(Vector3(37.241, 3.526, 0.635), false, CANDLELIGHT)
	for side in [-1, 1]:
		_votive(Vector3(43.0 + 1.531 * side, 2.782, 1.218), 0.452)
		_votive(Vector3(43.0 + 1.274 * side, 2.782, 1.257), 0.316)
		_votive(Vector3(43.0 + 1.007 * side, 2.782, 1.391), 0.193)
	finish(masonry, "EveningHearth")
	var salon := Vector3(43, 0.113, 6.35)
	frame = Transform3D(Basis.from_scale(Vector3(1, 1, 4.85 / 3.95)), salon)
	var thread := Color("bd8259")
	ring(Vector3.ZERO, 3.644, 0.044, thread, 64)
	ring(Vector3.ZERO, 3.221, 0.043, thread, 64)
	for stitch in 44:
		var point := Vector3.RIGHT.rotated(Vector3.UP, stitch * TAU / 44.0) * 3.425
		star(point, 0.169, 0.068, thread, 4 if stitch % 2 else 6)
	for side in [-1, 1]:
		_rosette(Vector3(side * 2.29, 0.004, 0), 0.71, 6, WINE, thread)
	finish(inlays, "PersianBorder").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lantern(Vector3(12.611, 3.384, 11.045), true, CANDLELIGHT)
	_lantern(Vector3(12.611, 3.487, 19.301), true, CANDLELIGHT)
	finish(masonry, "Regiments")
	_wall("Herbalists", 12, 28, 36, false, [28.45, 35.36])
	_wall("Dispensary", 12, 40, 48, false, [40.38, 44.65, 47.49])
	_window("Viridian", Vector3(28.64, 0.74, 14.51), true, 0.794, OPAL, Vector2(-0.15, -0.51))
	_door(Vector3(38, 0, 12), false)
	_pennant(Vector3(46.41, 3.51, 12.65), false, JADE, 7, 0.83)
	for horizontal in [35.682, 40.342]:
		rod(Vector3(horizontal - 0.522, 3.361, 12.861), Vector3(horizontal + 0.522, 3.361, 12.861), 0.042, BRASS)
		for side in [-1, 1]:
			_herbs(Vector3(horizontal + 0.217 * side, 3.362, 12.857), Color("b18ec5") if side > 0 else Color("81aa4b"))
	tabletop = true
	_plume(Vector3(34.787, 1.121, 16.471))
	_scroll(Vector3(33.222, 1.121, 16.241), PI / 2.0, 0.94)
	finish(masonry, "Distillers")

	_wall("Vintners", -36, 20, 44, true, [20.5, 23.45, 28.01, 31.63, 36.3, 41.15, 43.5], 5.41)
	_wall("Cellar", 20, -36, -24, false, [-35.33, -32.31, -27.65])
	_window("CaskVent", Vector3(-35.41, 1.946, 26.12), true, 0.791, GLACIER, Vector2(0.126, -0.68))
	_web(Vector3(-35.302, 4.916, 23.621), -PI / 2, 1.737)
	_lantern(Vector3(-35.375, 3.669, 31.655), true, CANDLELIGHT)
	_lantern(Vector3(-35.375, 3.669, 41.149), true, CANDLELIGHT)
	_vineyard_stamp(Vector3(-30, 2.05, 23.432), 1.65, false)
	for depth in [29.4, 34.2, 39.0]:
		_vineyard_stamp(Vector3(-33.085, 1.5, depth), 1.15, true)
	tabletop = true
	_plume(Vector3(-27.666, 1.175, 41.415))
	_scroll(Vector3(-30.91, 1.175, 40.757), 0.142, 1.117)
	finish(masonry, "VintnersLamps")
	_wall("Ancestors", 20, -16, 12, false, [-10.81, -4.41, 1.923, 11.61])
	_wall("GalleryBend", -24, 28, 44, true, [28.53, 32.07, 36.28, 41.31, 43.41])
	_wall("GalleryEntry", -24, 20, 24, true, [20.68])
	_window("WidowsWalk", Vector3(-23.39, 0.85, 30.26), true, 0.751, AMETHYST, Vector2(0.28, -0.46))
	_window("ThePainter", Vector3(-23.39, 0.95, 34.18), true, 0.78, GLACIER, Vector2(-0.29, -0.47))
	_door(Vector3(-18, 0, 20), false)
	_door(Vector3(-24, 0, 26), true)
	_pennant(Vector3(-23.39, 3.64, 39.42), true, WINE, 6)
	for horizontal in [-10.844, -4.426, 1.921]:
		_lantern(Vector3(horizontal, 3.371, 20.628), false, CANDLELIGHT)
	finish(masonry, "HousePortraits")
	for side in [-1, 1]:
		box(Vector3(-3.463, 0.071, 26.0 + side * 2.16), Vector3(29.498, 0.019, 0.071), BRASS)
		box(Vector3(-3.463, 0.071, 26.0 + side * 2.275), Vector3(29.498, 0.019, 0.044), WALNUT)
	finish(inlays, "DynastyParquet").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall("VotiveChapel", -12, 32, 44, true, [32.65, 35.14, 38.95, 43.31])
	_wall("Sanctuary", 32, -4, 12, false, [-3.61, 7.94, 11.46])
	_wall("Vestibule", 32, -12, -8, false, [-8.65])
	_window("Remembrance", Vector3(-11.38, 0.708, 37.08), true, 0.861, AMETHYST, Vector2(0.22, -0.41))
	_door(Vector3(-6, 0, 32), false)
	_pennant(Vector3(-1.87, 3.52, 32.66), false, INDIGO, 4)
	_pennant(Vector3(10.43, 3.52, 32.66), false, INDIGO, 4)
	finish(masonry, "SanctuaryVeils")
	_rosette(Vector3(3.5, 0.153, 39.1), 1.15, 12, INDIGO, GOLD)
	finish(inlays, "RoseOfVigil").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_wall("BanquetHall", 20, 20, 36, false, [20.39, 25.82, 30.72, 35.48])
	_wall("Dais", 20, 40, 48, false, [40.56, 47.34])
	_wall("BanquetDoors", 20, 12, 16, false, [12.68, 15.45])
	_window("HighTable", Vector3(44.0, 0.711, 20.59), false, 0.859, GLACIER, Vector2(-0.28, -0.43))
	_window("TheCup", Vector3(28.15, 0.44, 20.59), false, 0.589, GLACIER, Vector2(-0.28, -0.43))
	for horizontal in [22.9, 26.7, 30.5]:
		_pennant(Vector3(horizontal, 3.567, 22.314), false, WINE, 6, 0.603)
	for horizontal in [21.0, 24.8, 28.6, 32.4]:
		_lantern(Vector3(horizontal, 3.142, 22.177), false, CANDLELIGHT)
	_door(Vector3(18, 0, 20), false)
	_door(Vector3(12, 0, 26), true)
	finish(masonry, "LordAndLady")
	_wall("KitchenPantry", 12, 32, 44, true, [32.44, 37.15, 43.58])
	_wall("KitchenStoves", 32, 20, 36, false, [20.33, 23.47, 29.8, 33.25])
	_wall("KitchenEntry", 32, 12, 16, false, [15.67])
	_window("Bakehouse", Vector3(12.61, 0.875, 34.85), true, 0.804, GLACIER, Vector2(-0.12, -0.482))
	_door(Vector3(18, 0, 32), false)
	_pennant(Vector3(31.52, 3.58, 32.64), false, JADE, 5, 0.754)
	_lantern(Vector3(15.553, 3.512, 32.622), false, CANDLELIGHT)
	_lantern(Vector3(20.335, 3.512, 32.622), false, CANDLELIGHT)
	rod(Vector3(21.981, 3.216, 32.939), Vector3(23.904, 3.216, 32.939), 0.048, OAK)
	for horizontal in [22.041, 23.836]:
		rod(Vector3(horizontal, 3.216, 32.371), Vector3(horizontal, 3.216, 32.977), 0.041, IRON)
	for herb in 4:
		_herbs(Vector3(22.248 + herb * 0.449, 3.216, 32.926), Color("977c3b") if herb % 2 else Color("a65f4c"))
	tabletop = true
	_scroll(Vector3(27.508, 1.15, 33.592), 0.173, 0.871)
	finish(masonry, "Scullery")
	_lower_court()

func _lower_court() -> void:
	_wall("Kingstomb", 44, -36, -18, false, [-35.44, -32.85, -29.28, -24.59, -22.04, -18.52])
	_wall("Crypt", -36, 44, 68, true, [44.51, 48.21, 53.76, 58.43, 62.96, 67.51], 5.91)
	_window("TheVigil", Vector3(-20.243, 0.773, 44.62), false, 0.811, OPAL, Vector2(-0.1, -0.374))
	_window("TheWidow", Vector3(-35.41, 1.74, 56.06), true, 1.03, GLACIER, Vector2(-0.33, -0.604))
	_window("TheKing", Vector3(-35.41, 1.74, 60.71), true, 1.03, GLACIER, Vector2(-0.33, -0.604))
	_door(Vector3(-16, 0, 44), false)
	for depth in [46.23, 65.33]:
		_pennant(Vector3(-35.38, 4.92, depth), true, INDIGO, 4, 1.358)
	finish(masonry, "BlackCourt")
	_effigy(Vector3(-27, 0, 48), 2.7, 4, WINE)
	for offset in [-1.01, 1.01]:
		_votive(Vector3(-27 + offset, 1.327, 49.521), 0.38)
		_votive(Vector3(-27 + offset, 1.327, 46.407), 0.54)
	for resting_place in [Vector3(-32, 0, 56), Vector3(-19.3, 0, 51.5), Vector3(-19.3, 0, 62.8), Vector3(-32, 0, 63.2)]:
		_effigy(resting_place, 1.85, 3.2, INDIGO)
		_votive(resting_place + Vector3(-0.664, 1.329, 1.065), rng.randf_range(0.192, 0.412))
	_lantern(Vector3(-31.7, 3.134, 45.334), false, OPAL)
	_lantern(Vector3(-22.3, 3.134, 45.334), false, OPAL)
	finish(masonry, "Offerings", 38)
	_rosette(Vector3(-26, 0.088, 56.6), 2.391, 8, Color("25746c"), BRASS)
	finish(inlays, "RoyalSeal").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall("Audience", 44, -4, 20, false, [-3.54, -0.81, 7.64, 12.01, 16.29, 19.6])
	_wall("RoyalGallery", 44, 24, 36, false, [24.57, 31.49, 35.36])
	_wall("HighCourt", -12, 44, 56, true, [44.64, 49.12, 55.47])
	_wall("WestCourt", -12, 60, 68, true, [60.47, 63.52, 67.26])
	_window("GildedWing", Vector3(-11.37, 0.72, 52.56), true, 0.87, GLACIER, Vector2(0.24, -0.39))
	_window("Courtier", Vector3(9.63, 0.72, 44.63), false, 0.87, GLACIER, Vector2(-0.24, -0.39))
	_door(Vector3(-12, 0, 58), true)
	_door(Vector3(22, 0, 44), false)
	_pennant(Vector3(14.03, 3.62, 44.66), false, WINE, 6)
	_pennant(Vector3(33.56, 3.62, 44.66), false, WINE, 6)
	finish(masonry, "TheCourt")
	for depth in [50, 56, 62]:
		var foot := Vector3(12, 0, depth)
		for lift in [0.37, 3.58]:
			shaft(foot + Vector3.UP * lift, 0.743, 0.137, CHALK, 8)
			shaft(foot + Vector3.UP * (lift + 0.093), 0.747, 0.063, BRASS, 8)
		for column in 8:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, column * TAU / 8.0)
			shaft(foot + axis * 0.53 + Vector3.UP * 1.92, 0.112, 3.14, STONE, 6)
	finish(masonry, "RoyalColumns")

	_wall("Treasury", 44, 36, 48, false, [36.56, 39.75, 44.23, 47.43])
	_wall("StrongRoom", 36, 60, 68, true, [60.4, 64.76, 67.47])
	_window("TheMint", Vector3(41.99, 0.717, 44.59), false, 0.884, Color("f6c587"), Vector2(-0.23, -0.536))
	_door(Vector3(36, 0, 58), true)
	_pennant(Vector3(36.66, 3.67, 65.92), true, JADE, 7)
	tabletop = true
	for desk in [Vector3(39.35, 1.12, 54.552), Vector3(41.016, 1.12, 62.185), Vector3(42.859, 1.12, 62.331)]:
		for coin in 17:
			var offset := Vector3.RIGHT.rotated(Vector3.UP, TAU * rng.randf()) * rng.randf_range(0.045, 0.254)
			var stack := (rng.randi_range(1, 4) if coin % 4 == 0 else 1) * 0.029
			shaft(desk + offset + Vector3.UP * (stack * 0.5 + coin * 0.0007), 0.079, stack, GOLD if coin % 3 else BRASS)
	tabletop = false
	_lantern(Vector3(39.717, 3.498, 44.672), false, CANDLELIGHT)
	_lantern(Vector3(44.217, 3.498, 44.672), false, CANDLELIGHT)
	finish(masonry, "MasterOfCoin")
	_wall("Ossuary", -36, 68, 92, true, [68.62, 73.94, 79.35, 83.85, 87.62, 91.37], 5.71)
	_wall("Mortuary", 68, -36, -28, false, [-35.47, -30.4])
	_window("PaleBones", Vector3(-35.41, 1.657, 76.62), true, 0.975, OPAL, Vector2(-0.27, -0.518))
	_window("Dust", Vector3(-35.41, 1.657, 85.94), true, 0.975, OPAL, Vector2(-0.27, -0.518))
	_door(Vector3(-26, 0, 68), false)
	_pennant(Vector3(-35.33, 4.72, 71.44), true, INDIGO, 4, 1.36)
	_lantern(Vector3(-35.383, 3.784, 79.351), true, OPAL)
	_lantern(Vector3(-35.383, 3.784, 83.889), true, OPAL)
	_web(Vector3(-35.293, 5.185, 87.741), -PI / 2, 2.278)
	tabletop = true
	_plume(Vector3(-22.849, 1.25, 89.474))
	finish(masonry, "Dirge")
	_rosette(Vector3(-27.7, 0.097, 81), 1.274, 6, WALNUT, CHALK)
	finish(inlays, "Requiem").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall("Archive", -20, 68, 82, true, [68.52, 72.16, 76.31, 79.51, 81.69])
	_wall("Scribes", 68, -14, -8, false, [-13.62, -8.548])
	_window("Index", Vector3(-11.02, 0.846, 68.63), false, 0.794, GLACIER, Vector2(-0.211, -0.41))
	_door(Vector3(-20, 0, 84), true)
	_pennant(Vector3(-19.33, 3.59, 70.7), true, INDIGO, 8)
	_lantern(Vector3(-19.32, 3.674, 76.31), true, CANDLELIGHT)
	tabletop = true
	_scroll(Vector3(-15.071, 1.14, 74.661), 1.126)
	_plume(Vector3(-13.043, 1.14, 77.502))
	_letter(Vector3(-13.364, 1.179, 88.901), 0.417, 0.971, true)
	finish(masonry, "Scholar")
	_wall("NorthernSky", 68, -8, 0, false, [-7.59, -0.43])
	_wall("Meridian", 68, 4, 12, false, [4.45, 11.56])
	_wall("Observatory", -8, 68, 80, true, [68.62, 72.13, 76.17, 79.58])
	_window("Moonrise", Vector3(-7.396, 0.758, 74.2), true, 0.871, GLACIER, Vector2(-0.263, -0.417))
	_window("EveningStar", Vector3(-2.089, 1.436, 68.63), false, 0.622, AMETHYST, Vector2(0.205, -0.49))
	_window("MorningStar", Vector3(5.641, 1.436, 68.63), false, 0.622, GLACIER, Vector2(0.205, -0.49))
	_door(Vector3(-8, 0, 82), true)
	_door(Vector3(2, 0, 68), false)
	finish(masonry, "SolarHouse")
	for pier in [Vector2(0, 84), Vector2(4, 84), Vector2(8, 84), Vector2(0, 88), Vector2(0, 92), Vector2(4, 92), Vector2(8, 92), Vector2(12, 92), Vector2(12, 88), Vector2(12, 84)]:
		var base := Vector3(pier.x, 5.38, pier.y)
		shaft(base, 0.295, 0.082, BRASS)
		shaft(base + Vector3.UP * 0.132, 0.238, 0.204, INDIGO, 8, 0.087)
		shaft(base + Vector3.UP * 0.27, 0.118, 0.169, GLACIER, 8, 0.071, 0.65)
		shaft(base + Vector3.UP * 0.389, 0.165, 0.131, BRASS, 8, 0.024)
	finish(masonry, "ObservingDeck")
	_orrery()

func _vineyard_stamp(center: Vector3, radius: float, west: bool) -> void:
	var orientation := Basis(Vector3.UP, PI / 2.0 if west else 0.0) * Basis(Vector3.RIGHT, PI / 2)
	frame = Transform3D(orientation.scaled(Vector3.ONE * radius), center)
	ring(Vector3.ZERO, 0.704, 0.039, BRASS, 24)
	ring(Vector3.ZERO, 0.627, 0.018, WALNUT, 24)
	for rivet in 12:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, TAU * rivet / 12.0)
		shaft(axis * 0.673, 0.031, 0.041, GOLD, 6)
	for row in 3:
		for berry in 3 - row:
			var point := Vector3((berry - 1 + row * 0.5) * 0.154, 0.019, -0.126 + row * 0.135)
			shaft(point, 0.076, 0.051, WINE, 8, 0.061)
			shaft(point + Vector3.UP * 0.034, 0.036, 0.018, COPPER, 6, 0.014)
	rod(Vector3(0, 0.015, -0.197), Vector3(0.083, 0.015, -0.386), 0.014, BRASS)
	star(Vector3(-0.046, 0.013, -0.316), 0.121, 0.06, Color("7a8844"), 5)
	frame = Transform3D.IDENTITY

func _orrery() -> void:
	var center := Vector3(1, 0.069, 75.2)
	ring(center, 3.678, 0.401, Color("283856"), 64)
	for radius in [1.525, 1.678, 3.301, 3.663]:
		ring(center + Vector3.UP * 0.004, radius, 0.043, BRASS, 64)
	for sign_index in 12:
		frame = Transform3D(Basis(Vector3.UP, sign_index * TAU / 12.0), center)
		for tick in 8:
			var place := Vector3.RIGHT.rotated(Vector3.UP, tick * TAU / 96.0)
			rod(place * 3.369 + Vector3.UP * 0.016, place * (3.591 if tick % 2 == 0 else 3.498) + Vector3.UP * 0.016, 0.018, GOLD, 4)
		star(Vector3(2.968, 0.011, 0), 0.259, 0.096, GOLD, 4)
		star(Vector3(2.968, 0.019, 0), 0.163, 0.052, INDIGO, 4)
		star(Vector3(2.857, 0.005, 0.666), 0.078, 0.039, PARCHMENT, 6)
	for orbit in 3:
		var basis := Basis(Vector3.UP, orbit * PI / 3.0).scaled_local(Vector3(1, 1, 0.721))
		frame = Transform3D(basis, center + Vector3.UP * (0.008 + orbit * 0.004))
		ring(Vector3.ZERO, 2.792, 0.025, BRASS, 56)
		var planet := Vector3.RIGHT.rotated(Vector3.UP, 1.457 * orbit + 0.64) * 2.792
		shaft(planet, 0.211, 0.026, GOLD, 12)
		shaft(planet + Vector3.UP * 0.012, 0.165, 0.018, [JADE, WINE, INDIGO][orbit], 12)
	finish(inlays, "Ephemeris").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _fallen_letters() -> void:
	for collection in [
		["LostFolios", Vector2(-30.002, 2.751), Vector2(-29.759, -4.519), Vector2(-22.012, 0.403), Vector2(-23.521, -6.596)],
		["Scraps", Vector2(-28.128, 9.022), Vector2(-24.621, 15.069), Vector2(-30.893, 7.285)],
		["Proclamations", Vector2(-9.968, -3.121), Vector2(-7.627, 8.142), Vector2(7.434, -4.998)],
		["Recipes", Vector2(16.926, -4.611), Vector2(21.877, -7.698), Vector2(22.441, -2.881), Vector2(25.551, -6.797)],
		["Formulae", Vector2(28.56, -3.924), Vector2(34.614, -4.907), Vector2(42.482, -5.211)],
		["IndexPages", Vector2(-15.483, 78.802), Vector2(-11.677, 74.407), Vector2(-12.087, 87.409)],
	]:
		for index in range(1, collection.size()):
			var position_value: Vector2 = collection[index]
			var center := Vector3(position_value.x, 0.063, position_value.y)
			_letter(center, rng.randf_range(-PI, PI), rng.randf_range(0.77, 1.131), index % 2 == 0)
			if index % 2:
				_letter(center + Vector3(-0.35, 0.01, 0.257), rng.randf_range(-PI, PI), 0.863, false)
		finish(inlays, collection[0], 31).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
