extends "res://scripts/art/frontispiece_props.gd"

const PITCH := 2.85
const EDGE := Color("89543d")
const FRIEZE := Color("513031")
const GILT := Color("bc8b50")
const ASH := Color("646274")
const RECESS := Color("252236")

func _initialize() -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		push_error("A rendering device is required to bake the library MultiMeshes.")
		quit(1)
		return
	library.name = "Afterhours"
	rng.seed = 1073
	var rows: Array[Array] = [[], [], [], [], [], [], [], []]
	var bays: Array[Transform3D]
	var columns: Array[Transform3D]
	var rails: Array[Transform3D]
	for side: int in [-1, 1]:
		var wall := Transform3D(Basis(Vector3.UP, -side * PI / 2), Vector3(side * 7.01, 0, 0))
		for bay in range(-3, 4):
			var start := wall.translated_local(Vector3(bay * PITCH, 0, 0))
			for base: float in [0.42, 4.25]:
				bays.append(start.translated_local(Vector3.UP * base))
				for row in 7:
					var index := (row * 3 + bay * 7 + int(base) + int(side)) % rows.size()
					rows[index].append(start.translated_local(Vector3(0, base + row * 0.43 + 0.06, 0)))
		for division in range(-3, 5):
			columns.append(wall.translated_local(Vector3((division - 0.5) * PITCH, 0, 0)))
		for section in 15:
			rails.append(wall.translated_local(Vector3(side * (section * 1.22 - 8.59), 4.0, 1.99)))
		frame = wall
		_cornice(20.3, 3.73, 2.08)
		_cornice(20.1, 7.71, 0.18)
		for slot in [-2, 0, 2]:
			_ivy(Vector3(slot * PITCH + 0.36, 3.81, 2.35), -0.02, rng.randi_range(7, 13))
			_ivy(Vector3(slot * PITCH + 0.27, 3.83, 2.34), 0.055, 5)
			_lamp(Vector3(slot * PITCH, 3.47, 2.06))
	finish(library, "Overhang")
	for index in rows.size():
		_books(index)
		_repeat("Folio%d" % index, rows[index])
	_bay()
	_repeat("Bookcases", bays)
	_support()
	_repeat("Hammerbeams", columns)
	_railing()
	for section in 6:
		var stretch := Basis.IDENTITY.scaled(Vector3(1.6 / 1.22, 1, 1))
		rails.append(Transform3D(stretch, Vector3(section * 1.6 - 4.0, 4.0, -9.48)))
	_repeat("Balustrade", rails)
	_aperture()
	_desks()
	_folios()
	_runner()
	for piece in library.get_children():
		piece.owner = library
	var scene := PackedScene.new()
	var result := scene.pack(library)
	if result == OK:
		result = ResourceSaver.save(scene, "res://assets/castle/midnight_library/afterhours.scn", ResourceSaver.FLAG_COMPRESS)
	print("Afterhours ", library.get_child_count(), " batches ", error_string(result))
	library.free()
	await root.get_node("CastleAudio").shutdown()
	quit(result)

func _repeat(title: String, placements: Array) -> void:
	var template := finish(library, title)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = template.mesh
	batch.instance_count = placements.size()
	for index in placements.size():
		batch.set_instance_transform(index, placements[index] * template.transform)
	template.free()
	var group := MultiMeshInstance3D.new()
	group.name = title
	group.multimesh = batch
	library.add_child(group)

func _books(variation: int) -> void:
	for side: int in [-1, 1]:
		var cursor := 0.084
		var bound := 1.236
		if variation % 3 == side + 1:
			bound -= 0.33
			for volume in 3:
				var tone: Color = LEATHERS[rng.randi() % LEATHERS.size()]
				frame = Transform3D(Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)), Vector3(side * 1.07, 0.052 + 0.098 * volume, 0.045))
				box(Vector3.ZERO, Vector3(0.295, 0.071, 0.17), VELLUM)
				for leaf in [-1, 1]:
					box(Vector3.UP * leaf * 0.041, Vector3(0.318, 0.014, 0.19), tone)
		while cursor < bound - 0.06:
			var width := rng.randf_range(0.094, 0.205)
			if cursor + width > bound - 0.08:
				width = bound - cursor
			var height := rng.randf_range(0.235, 0.318)
			var tint: Color = LEATHERS[rng.randi() % LEATHERS.size()].lightened(rng.randf_range(0.0, 0.18))
			var location := Vector3(side * (cursor + width * 0.5), 0.0, rng.randf_range(0.055, 0.146))
			frame = Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.032, 0.032)), location)
			var half := width * 0.48
			panel([Vector2(-half, 0), Vector2(half, 0), Vector2(half, height), Vector2(-half, height)], 0, 0.21, tint, 0.016)
			var band := GILT if rng.randf() > 0.37 else tint.darkened(0.36)
			for lift in [0.041, height - 0.04]:
				var point := Vector3(-half, lift, 0.002)
				face([point, point + Vector3.RIGHT * width, point + Vector3(width, 0.014, 0), point + Vector3.UP * 0.014], band)
			if width > 0.14:
				box(Vector3(0, height * 0.59, 0.003), Vector3(width * 0.68, 0.059, 0.009), WALNUT)
				_seal(Vector3(0, height * 0.59, 0.009), 0.025, GILT)
			cursor += width + 0.005

func _arch(foot: Vector3, width: float, rise: float, radius: float, tone: Color) -> void:
	for side: int in [-1, 1]:
		var spring := foot + Vector3.RIGHT * side * width
		var turn := spring + Vector3.UP * rise * 0.67
		var peak := foot + Vector3.UP * rise
		var start := spring
		for segment in range(1, 8):
			var fraction := segment / 7.0
			var end := spring.lerp(turn, fraction).lerp(turn.lerp(peak, fraction), fraction)
			rod(start, end, radius, tone)
			start = end

func _bay() -> void:
	for row in 7:
		var nose := Vector3(0, row * 0.43, 0.065)
		box(nose, Vector3(2.59, 0.112, 0.182), FRIEZE, 0.018)
		box(nose + Vector3(0, 0.023, 0.081), Vector3(2.56, 0.028, 0.026), EDGE)
	box(Vector3(0, 1.36, 0.113), Vector3(0.14, 2.77, 0.15), WALNUT, 0.018)
	shaft(Vector3(0, 1.34, 0.194), 0.056, 2.59, EDGE)
	for height in [0.13, 0.19, 2.51, 2.6]:
		shaft(Vector3(0, height, 0.194), 0.083, 0.048, GILT)
	for side: int in [-1, 1]:
		var foot := Vector3(side * 0.648, 2.33, 0.19)
		_arch(foot, 0.63, 0.67, 0.054, OAK)
		_arch(foot + Vector3(0, -0.01, 0.053), 0.596, 0.64, 0.015, GILT)
		for offset in [-1, 1]:
			_arch(foot + Vector3.RIGHT * 0.297 * offset, 0.294, 0.351, 0.022, EDGE)
		_seal(foot + Vector3(0, 0.38, 0.037), 0.12, BRASS)

func _cornice(span: float, height: float, front: float) -> void:
	var origin := Vector3(0, height, front)
	box(origin, Vector3(span, 0.31, 0.26), FRIEZE, 0.03)
	for side: int in [-1, 1]:
		var edge := origin + Vector3(0, side * 0.155, 0.055)
		box(edge, Vector3(span + 0.05, 0.093, 0.33), EDGE, 0.024)
		box(edge + Vector3(0, -side * 0.052, 0.144), Vector3(span, 0.021, 0.029), BRASS)
	for tooth in int(span / 0.19):
		box(origin + Vector3(0.19 * tooth + 0.13 - span / 2, 0, 0.129), Vector3(0.088, 0.146, 0.07), OAK, 0.014)

func _support() -> void:
	for base in [0.0, 3.88]:
		var column := Vector3(0, base, 0.144)
		_turned(column, [Vector2(0.216, 0), Vector2(0.216, 0.34), Vector2(0.149, 0.49), Vector2(0.126, 2.71), Vector2(0.212, 2.98), Vector2(0.212, 3.72)], FRIEZE)
		for band in [0.3, 0.43, 2.74, 2.87, 3.2]:
			shaft(column + Vector3.UP * band, 0.23 if band in [0.3, 3.2] else 0.19, 0.066, BRASS)
		for rib in range(-2, 3):
			var offset := Vector3.BACK.rotated(Vector3.UP, rib * 0.51)
			rod(column + Vector3.UP * 0.48 + offset * 0.14, column + Vector3.UP * 2.78 + offset * 0.12, 0.034, EDGE)
	box(Vector3(0, 3.46, 1.13), Vector3(0.31, 0.24, 2.12), WALNUT, 0.023)
	var last := Vector3(0, 2.26, 0.211)
	for step in range(1, 13):
		var phase := step / 12.0
		var point := Vector3(0, 2.26 + 1.14 * sin(phase * PI / 2), 0.211 + 1.742 * phase)
		rod(last, point, 0.12, OAK, 8)
		for side: int in [-1, 1]:
			var lip := Vector3.RIGHT * side * 0.118
			rod(last + lip, point + lip, 0.019, BRASS)
		last = point
	for index in 3:
		var delta := Vector3(0, 0.13 * index, 0.43 * index)
		shaft(Vector3(0, 3.17, 0.52) + delta, 0.06, 0.79 - 0.26 * index, EDGE)
		shaft(Vector3(0, 3.02, 0.52) + delta, 0.088, 0.072, GILT)

func _railing() -> void:
	box(Vector3(0, 0.97, 0), Vector3(1.22, 0.146, 0.198), EDGE, 0.029)
	box(Vector3(0, 0.305, 0), Vector3(1.22, 0.068, 0.151), OAK, 0.012)
	for index in 3:
		var axis := Vector3(index * 0.407 - 0.61, 0, 0)
		shaft(axis + Vector3.UP * 0.304, 0.039, 0.87, EDGE)
		shaft(axis + Vector3.UP * 0.663, 0.063, 0.069, BRASS)
		_arch(axis + Vector3(0.2035, 0.658, 0), 0.2035, 0.275, 0.036, OAK)
	_turned(Vector3(-0.61, 1.039, 0), [Vector2(0.117, 0), Vector2(0.076, 0.08), Vector2(0.086, 0.132), Vector2(0.012, 0.238)], BRASS, 6)

func _lamp(at: Vector3) -> void:
	shaft(at - Vector3.UP * 0.246, 0.124, 0.288, Color("ffaf5d"), 8, 0.151, 2.1)
	for side: int in [-1, 1]:
		shaft(at + Vector3(0, -0.244 + side * 0.16, 0), 0.181, 0.045, BRASS)
		shaft(at + Vector3(0, -0.244 + side * 0.22, 0), 0.18 if side == 1 else 0.05, 0.1, FRIEZE, 8, 0.05 if side == 1 else 0.18)
	for edge in 6:
		var offset := Vector3.BACK.rotated(Vector3.UP, edge * TAU / 6)
		rod(at - Vector3.UP * 0.4 + offset * 0.127, at - Vector3.UP * 0.086 + offset * 0.154, 0.016, IRON)
	shaft(at - Vector3.UP * 0.56, 0.012, 0.151, BRASS, 6, 0.073)

func _aperture() -> void:
	frame = Transform3D(Basis.IDENTITY, Vector3(0, 0, -10.45))
	for bay in range(-3, 4):
		var foot := Vector3(bay * 1.91, 1.74, 0)
		box(foot, Vector3(1.89, 3.46, 0.21), WALNUT, 0.056)
		box(foot + Vector3.BACK * 0.099, Vector3(1.58, 2.964, 0.11), RECESS, 0.036)
		for side: int in [-1, 1]:
			var axis := foot + Vector3(side * 0.421, 0.487, 0.185)
			_arch(axis, 0.42, 0.72, 0.053, EDGE)
			_arch(axis + Vector3.BACK * 0.052, 0.416, 0.67, 0.013, GILT)
			shaft(axis + Vector3(side * 0.42, -0.873, 0), 0.1, 1.91, OAK)
			box(axis - Vector3.UP * 0.822, Vector3(0.604, 1.52, 0.064), FRIEZE, 0.031)
		shaft(foot + Vector3(0, -0.39, 0.213), 0.068, 1.76, EDGE)
		_seal(foot + Vector3(0, 0.89, 0.214), 0.185, BRASS)
		if bay % 2:
			rod(foot + Vector3(0, 0.81, 0.052), foot + Vector3(0, 0.751, 0.426), 0.038, BRASS)
			_lamp(foot + Vector3(0, 0.751, 0.426))
	_cornice(13.69, 3.71, 1.074)
	for side: int in [-1, 1]:
		for rib in [0.0, 0.19, 0.38]:
			shaft(Vector3((3.118 + rib) * side, 6.78, 0.14), 0.121, 5.94, ASH, 10)
		for bay in [4.23, 5.984]:
			var axis := Vector3(side * bay, 7.34, 0.253)
			_arch(axis, 0.773, 1.823, 0.113, STONE)
			for wing in [-1, 1]:
				var foot := axis + Vector3(wing * 0.382, 0, 0)
				shaft(foot + Vector3(wing * 0.382, -1.757, 0), 0.108, 3.516, STONE)
				_arch(foot, 0.389, 0.927, 0.064, ASH)
				for step in 13:
					var bottom := foot + Vector3.UP * (step * 0.317 - 3.38)
					var radius := 0.305 if step < 11 else 0.22 if step == 11 else 0.105
					var pane := Color("49568b").lerp(Color("879cce"), step / 15.0)
					var flank := Vector3.RIGHT * radius
					var top := bottom + Vector3.UP * 0.309
					face([bottom - flank, bottom + flank, top + flank, top - flank], pane, 0.27)
					var center := bottom + Vector3(0, 0.153, 0.007)
					var tint := Color("546ea9") if step % 2 else Color("736390")
					face([center - flank, center + Vector3.DOWN * 0.146, center + flank, center + Vector3.UP * 0.146], tint, 0.23)
					rod(center - flank, center + Vector3.UP * 0.146, 0.011, LEAD, 4)
					rod(center + flank, center + Vector3.UP * 0.146, 0.011, LEAD, 4)
			shaft(axis + Vector3.DOWN * 1.732, 0.056, 3.52, ASH)
			_seal(axis + Vector3.UP * 0.962, 0.336, GILT)
	finish(library, "EastWindow")

func _desks() -> void:
	for side: int in [-1, 1]:
		frame = Transform3D(Basis(Vector3.UP, -side * PI / 2), Vector3(side * 4.45, 0, -1.35))
		box(Vector3(0, 1.012, 1.032), Vector3(2.779, 0.061, 0.063), BRASS, 0.013)
		box(Vector3(0, 1.102, 1.033), Vector3(2.783, 0.091, 0.077), EDGE, 0.021)
		for index in [-1, 1]:
			var corner := Vector3(index * 1.112, 0.037, 0.664)
			_turned(corner, [Vector2(0.142, 0), Vector2(0.113, 0.41), Vector2(0.137, 0.62), Vector2(0.108, 0.942)], OAK, 8)
			shaft(corner + Vector3.UP * 0.658, 0.141, 0.044, BRASS)
		_inkwell(Vector3(0.76, 1.157, -0.237))
		_scroll(Vector3(0.93, 1.198, 0.63), 0.44, 1.1)
	finish(library, "Scribes")

func _folios() -> void:
	for horizontal: float in [-5.87, -2.53]:
		frame = Transform3D(Basis.IDENTITY, Vector3(horizontal, 0, 0.204))
		box(Vector3(0, 0.73, 0), Vector3(1.266, 1.033, 0.06), FRIEZE, 0.027)
		box(Vector3(0, 0.73, 0.032), Vector3(1.09, 0.881, 0.063), WALNUT, 0.026)
		for side in [-1, 1]:
			shaft(Vector3(side * 0.661, 1.222, 0), 0.066, 2.41, EDGE)
			for band: float in [0.19, 0.23, 1.316, 2.341]:
				shaft(Vector3(side * 0.661, band, 0), 0.095, 0.046, GILT)
			_arch(Vector3(side * 0.247, 0.77, 0.079), 0.246, 0.294, 0.026, EDGE)
			shaft(Vector3(side * 0.494, 0.59, 0.079), 0.024, 0.399, EDGE)
		shaft(Vector3(0, 0.59, 0.079), 0.024, 0.399, EDGE)
		_seal(Vector3(0, 0.909, 0.074), 0.138, BRASS)
		for row in 2:
			box(Vector3(0, 1.381 + row * 0.52, 0.033), Vector3(1.275, 0.079, 0.173), EDGE, 0.013)
			for index in 5:
				frame.origin = Vector3(horizontal - 0.48 + index * 0.24, 1.419 + row * 0.52, rng.randf_range(0.319, 0.358))
				_binding(0.199, 0.413, 0.151, LEATHERS[rng.randi() % LEATHERS.size()], false)
			frame.origin = Vector3(horizontal, 0, 0.204)
	for location: Vector4 in [
		Vector4(-3.58, 0.18, -3.62, -0.24), Vector4(-3.18, 0.16, -4.06, 0.18),
		Vector4(3.58, 0.17, -3.48, 0.31), Vector4(3.20, 0.14, -3.98, -0.12),
		Vector4(4.18, 0.18, -4.25, 0.42), Vector4(-4.15, 0.16, -4.38, -0.38),
		Vector4(2.85, 0.20, 1.28, 0.17), Vector4(-2.86, 0.18, 1.56, -0.28)
	]:
		frame = Transform3D(Basis(Vector3.UP, -location.w), Vector3(location.x, location.y, location.z))
		var hide: Color = LEATHERS[rng.randi() % LEATHERS.size()]
		box(Vector3(0, 0.145, 0), Vector3(0.59, 0.054, 0.828), hide, 0.02)
		box(Vector3(0, -0.082, 0), Vector3(0.594, 0.056, 0.831), hide, 0.02)
		box(Vector3(-0.269, 0.03, 0), Vector3(0.102, 0.271, 0.823), hide, 0.036)
		for band: float in [-0.327, -0.269, 0.269, 0.327]:
			box(Vector3(-0.277, 0.027, band), Vector3(0.094, 0.281, 0.025), BRASS)
		for side in [-1, 1]:
			box(Vector3(0.016 + side * 0.222, 0.173, 0), Vector3(0.013, 0.005, 0.684), GILT)
			box(Vector3(0.016, 0.173, side * 0.344), Vector3(0.455, 0.005, 0.013), GILT)
		ring(Vector3(0.016, 0.177, 0), 0.153, 0.016, BRASS, 24)
		star(Vector3(0.016, 0.178, 0), 0.125, 0.028, GILT, 4)
	finish(library, "Bindings")

func _runner() -> void:
	var hall := preload("res://assets/castle/midnight_library/midnight_library.glb").instantiate()
	var metal: MeshInstance3D = hall.get_node("MidnightLibrary_Brass_metal")
	var source := metal.mesh
	var arrays := source.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	var rings := {}
	for index in range(0, indices.size(), 3):
		var point := points[indices[index]]
		if absf(point.x) < 0.82 and absf(point.y - 0.112) < 0.03:
			var center := floori(point.z / 2.0) * 2 + 1
			rings[center] = rings.get(center, 0) + 1
		else:
			kept.append(indices[index])
			kept.append(indices[index + 1])
			kept.append(indices[index + 2])
	print("Removed aisle rings ", rings)
	assert(rings.size() == 10 and rings.values().all(func(count: int) -> bool: return count == 424))
	arrays[Mesh.ARRAY_INDEX] = kept
	var clean := ArrayMesh.new()
	clean.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	clean.surface_set_material(0, source.surface_get_material(0))
	metal.mesh = clean
	metal.owner = null
	metal.reparent(library, false)
	hall.free()
	for side: int in [-1, 1]:
		var border := Vector3(side * 1.537, 0.081, -5.2)
		box(border, Vector3(0.231, 0.009, 7.805), Color("532237"))
		for offset: float in [-0.167, -0.117, 0.117, 0.151]:
			box(border + Vector3(offset, 0.008, 0), Vector3(0.018, 0.009, 7.844), GILT)
		for stitch in 44:
			var start := border + Vector3(0, 0.009, 0.176 * stitch - 3.775)
			var half := Vector3.RIGHT * 0.087
			var lift := Vector3.BACK * 0.081
			face([start - half, start + lift, start + half, start - lift], EDGE if stitch % 2 else GILT)
		for end in [-1, 1]:
			for thread in range(1, 69):
				var tassel := Vector3(side * thread * 0.025, 0.063, -5.2 + end * 4.03)
				box(tassel, Vector3(0.017, 0.013, rng.randf_range(0.117, 0.193)), GILT if thread % 7 == 0 else FRIEZE)
	finish(library, "Selvedge")
