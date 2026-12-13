extends "res://scripts/art/build_tracery.gd"

const OUT := "res://assets/castle/stonework/"
const BASALT := Color("394056")
const FLINT := Color("626376")
const MARL := Color("968c86")
const IVORY := Color("c2b5a3")

var arcades := Node3D.new()
var details: Array[Callable] = []

func _initialize() -> void:
	await process_frame
	arcades.name = "Arcades"
	rng.seed = 285
	_library()
	_gatehouse()
	_alchemy()
	_wings()
	for detail in details:
		detail.call()
	for unused in [castle, masonry, windows, inlays]:
		unused.free()
	var triangles := 0
	for batch: MeshInstance3D in arcades.get_children():
		batch.owner = arcades
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		triangles += batch.mesh.surface_get_array_index_len(0) / 3
	var packed := PackedScene.new()
	var result := packed.pack(arcades)
	if result == OK:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		result = ResourceSaver.save(packed, OUT + "arcades.scn", ResourceSaver.FLAG_COMPRESS)
	print("Arcades ", triangles, " triangles in ", arcades.get_child_count(), " batches. ", error_string(result))
	arcades.free()
	await root.get_node("CastleAudio").shutdown()
	quit(result)

func _wall(title: String, axis: float, start: float, end: float, west: bool, piers: Array, height: float = 4.14) -> void:
	super._wall(title, axis, start, end, west, piers, height)
	details.append(_arcade.bind(title, axis, start, end, west, piers, height))

func _arcade(title: String, axis: float, start: float, end: float, west: bool, piers: Array, height: float) -> void:
	var origin := Vector3(axis, 0, end) if west else Vector3(start, 0, axis)
	frame = Transform3D(Basis(Vector3.UP, PI / 2.0 if west else 0.0), origin)
	var length := end - start
	_coping(0, length, height)
	var previous := -1.0
	for coordinate: float in piers:
		var center := end - coordinate if west else coordinate - start
		_capital(center, height)
		if previous >= 0.0:
			var span := absf(center - previous)
			var middle := (center + previous) * 0.5
			if span > 2.25 and span < 9.0 and not _window_bay(middle, span, height):
				_vault(middle, span, height)
		previous = center
	finish(arcades, title)

func _coping(start: float, length: float, height: float) -> void:
	var courses := roundi(length / 1.28)
	var width := length / courses
	for index in courses:
		var middle := start + (index + 0.5) * width
		var slate := BASALT.lerp(FLINT, rng.randf_range(0.06, 0.34))
		box(Vector3(middle, height + 0.069, 0), Vector3(width - 0.017, 0.099, 1.431), slate, 0.026)
		for side: int in [-1, 1]:
			box(Vector3(middle, height + 0.086, side * 0.598), Vector3(width - 0.021, 0.151, 0.17), slate.lightened(0.092), 0.023)

func _door(at: Vector3, west: bool, span: float = 1.08) -> void:
	super._door(at, west, span)
	details.append(_passage.bind(at, west, span))

func _passage(at: Vector3, west: bool, span: float) -> void:
	frame = Transform3D(Basis(Vector3.UP, PI / 2.0 if west else 0.0), at)
	_coping(-2.0, 4.0, 4.14)
	var sweep := acos(0.45 / 1.45)
	box(Vector3(0, 4.022, 0), Vector3(4.0, 0.318, 1.267), FLINT, 0.041)
	box(Vector3(0, 3.962, 0.658), Vector3(4.0, 0.158, 0.149), MARL, 0.031)
	box(Vector3(0, 3.868, 0.661), Vector3(4.0, 0.035, 0.109), BRASS)
	for side: int in [-1, 1]:
		var last := Vector2(side * (span + 0.088), 2.24)
		for step in range(1, 6):
			var angle := sweep * step / 5.0
			var radial := (1.45 * cos(angle) - 0.45) * (span + 0.088)
			var point := Vector2(side * radial, 2.24 + 1.196 * sin(angle) / sin(sweep))
			var wedge := PackedVector2Array([last, point, Vector2(point.x, 3.893), Vector2(last.x, 3.893)])
			if side > 0:
				wedge.reverse()
			panel(wedge, 0.531, 1.012, FLINT.lerp(STONE, rng.randf_range(0.06, 0.45)), 0.016)
			last = point
		if span < 1.9:
			for course in 4:
				box(Vector3(1.605 * side, 2.448 + course * 0.412, 0.031), Vector3(0.874, 0.406, 1.008), FLINT, 0.017)
		var spring := Vector3(side * 1.822, 3.776, 0.565)
		var scroll := Vector3(1.517 * side, 3.594, 0.576)
		for step in 13:
			var ratio := float(step) / 12.0
			var angle := 0.54 + ratio * TAU * 1.07
			var point := scroll + Vector3(side * cos(angle), -sin(angle), 0.0) * (0.27 - 0.224 * ratio)
			rod(spring, point, 0.044 - 0.018 * ratio, MARL, 6)
			spring = point
		rod(spring, spring + Vector3.BACK * 0.052, 0.052, BRASS)
		for step in 3:
			var position := Vector3(side * (0.55 + step * 0.259), 3.783, 0.547)
			var size := 0.062 + 0.032 * step
			rod(position, position + Vector3(side * 0.086, -size, 0.018), 0.048, MARL, 6)
		var pier := Vector3((span + 0.21) * side, 0, 0.664)
		shaft(pier + Vector3.UP * 1.095, 0.101, 2.137, MARL)
		shaft(pier + Vector3.UP * 0.184, 0.156, 0.34, FLINT)
		for level in [0.384, 2.075]:
			shaft(pier + Vector3.UP * level, 0.141, 0.073, IVORY)
			shaft(pier + Vector3.UP * (level - 0.053), 0.144, 0.037, BRASS)
		box(pier + Vector3.UP * 2.173, Vector3(0.413, 0.135, 0.311), MARL, 0.027)
	_arch(Vector3(0, 2.24, 0.714), span + 0.036, 1.146, 0.088, FLINT, 5, 0.013)
	_arch(Vector3(0, 2.24, 0.719), span + 0.105, 1.215, 0.041, BRASS, 5, 0.007)
	panel([Vector2(-0.06, 3.356), Vector2(0.06, 3.356), Vector2(0.12, 3.775), Vector2(-0.12, 3.775)], 0.763, 0.042, FLINT, 0.013)
	finish(arcades, "Door%d_%d" % [at.x, at.z])

func _window_bay(center: float, span: float, height: float) -> bool:
	for window: Node3D in windows.get_children():
		var local := frame.affine_inverse() * window.position
		if absf(local.z) < 1.2 and absf(local.x - center) < span * 0.5 and local.y + 3.69 * window.scale.y > height - 0.84:
			return true
	return false

func _vault(center: float, span: float, height: float) -> void:
	var rise := clampf(span * 0.213, 0.65, 1.25)
	var radius := span * 0.5 - 0.357
	var spring := Vector3(center, height - 0.41 - rise, 0.727)
	var steps := ceili(span * 1.18)
	_arch(spring, radius - 0.077, rise - 0.072, 0.327, FLINT, steps)
	_arch(spring + Vector3.BACK * 0.061, radius, rise, 0.183, MARL, steps)
	_arch(spring + Vector3.BACK * 0.09, radius - 0.022, rise - 0.022, 0.06, CHALK, steps, 0.011)
	_arch(spring + Vector3.BACK * 0.068, radius + 0.185, rise + 0.185, 0.037, BRASS, steps, 0.004)
	for side: int in [-1, 1]:
		var bracket := spring + Vector3((radius + 0.168) * side, 0, -0.096)
		box(bracket - Vector3.UP * 0.057, Vector3(0.493, 0.117, 0.389), CHALK, 0.018)
		shaft(bracket - Vector3.UP * 0.164, 0.102, 0.118, FLINT, 8, 0.178)
		shaft(bracket - Vector3.UP * 0.224, 0.118, 0.039, BRASS)
	var saved := frame
	frame *= Transform3D(Basis.IDENTITY, Vector3(center, height, 0))
	panel([Vector2(-0.109, -0.55), Vector2(0.109, -0.55), Vector2(0.232, -0.068), Vector2(-0.232, -0.068)], 0.865, 0.273, IVORY, 0.028)
	panel([Vector2(-0.033, -0.461), Vector2(0.033, -0.461), Vector2(0.074, -0.112), Vector2(-0.074, -0.112)], 0.878, 0.041, FLINT, 0.01)
	frame = saved

func _capital(center: float, height: float) -> void:
	var saved := frame
	frame *= Transform3D(Basis.IDENTITY, Vector3(center, height, 0))
	box(Vector3(0, 0.015, 0.347), Vector3(1.039, 0.195, 1.061), FLINT, 0.046)
	box(Vector3(0, 0.124, 0.347), Vector3(0.915, 0.161, 0.949), BASALT, 0.035)
	box(Vector3(0, -0.184, 0.771), Vector3(0.868, 0.09, 0.117), MARL, 0.014)
	box(Vector3(0, -0.29, 0.813), Vector3(1.007, 0.043, 0.088), BRASS, 0.012)
	for side: int in [-1, 1]:
		shaft(Vector3(side * 0.19, -0.965, 0.61), 0.129, 0.135, FLINT, 8, 0.163)
		shaft(Vector3(side * 0.19, -1.034, 0.61), 0.137, 0.036, BRASS)
		for level in [0.81 - height, -1.11]:
			shaft(Vector3(side * 0.21, level, 0.556), 0.127, 0.105, IVORY, 8, 0.111)
		_leaf(side * 0.137, side * 0.301)
		_leaf(side * 0.051, side * 0.117)
	frame = saved

func _leaf(root_offset: float, tip_offset: float) -> void:
	var tip := Vector3(tip_offset, -0.408, 0.817)
	var stem := Vector3(root_offset, -0.91, 0.717)
	var shoulder := stem.lerp(tip, 0.67) + Vector3.BACK * 0.053
	var ridge := shoulder + Vector3.BACK * 0.049
	var curl := tip + Vector3(0, -0.045, 0.088)
	for side: int in [-1, 1]:
		var point := shoulder + Vector3.RIGHT * side * 0.081
		var base := point - Vector3.BACK * 0.192
		var first := point if side > 0 else ridge
		var second := ridge if side > 0 else point
		face([stem, first, second], MARL if side > 0 else CHALK)
		face([curl, second, first], CHALK)
		face([tip, curl, point] if side > 0 else [tip, point, curl], IVORY)
		face([stem, base, point] if side > 0 else [stem, point, base], FLINT)
		face([point, base, tip] if side > 0 else [base, point, tip], STONE)
