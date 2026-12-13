extends "res://scripts/art/frontispiece_props.gd"

const WINDOW := Vector3(0, 2.71, -3.68)
const TABLE := Vector3(0, 0.605, 2.74)

func _initialize() -> void:
	await process_frame
	rng.seed = 1924
	library.name = "CouncilChamber"
	var noise := FastNoiseLite.new()
	noise.frequency = 0.039
	var wash := NoiseTexture2D.new()
	wash.noise = noise
	wash.seamless = true
	material.shader = preload("res://assets/castle/frontispiece/patina.gdshader")
	material.set_shader_parameter("wash", wash)
	aureole.shader = preload("res://assets/castle/frontispiece/halo.gdshader")
	contact.shader = preload("res://assets/castle/frontispiece/shadow.gdshader")
	_gallery()
	_rose()
	_chart()
	var scene := PackedScene.new()
	for piece in library.get_children():
		piece.owner = library
		piece.layers = 2
	var result := scene.pack(library)
	if result == OK:
		result = ResourceSaver.save(scene, "res://assets/castle/gathering.scn", ResourceSaver.FLAG_COMPRESS)
	print("Council chamber ", library.get_child_count(), " batches. ", error_string(result))
	library.free()
	await root.get_node("CastleAudio").shutdown()
	quit(result)

func _gallery() -> void:
	box(Vector3(0, -0.07, 0), Vector3(17, 0.14, 14), WALNUT)
	for side in [-1, 1]:
		frame = Transform3D(Basis(Vector3.UP, -side * 0.48), Vector3(2.24 * side, 0, -3.68))
		box(Vector3(3.1 * side, 2.4, -0.34), Vector3(6.26, 6, 0.5), Color("362b43"))
		for bay in 3:
			var axis := Vector3(side * (0.32 + 2.03 * bay), 0, 0)
			_turned(axis, [Vector2(0.39, 0), Vector2(0.36, 0.56), Vector2(0.27, 0.66),
				Vector2(0.23, 0.81), Vector2(0.22, 3.38), Vector2(0.33, 3.63), Vector2(0.39, 3.84)], STONE)
			for band in [0.61, 0.76, 0.89, 2.51, 2.56, 3.34, 3.42]:
				shaft(axis + Vector3.UP * band, 0.266, 0.042, BRASS, 12)
			for ridge in 9:
				var flute := Vector3.BACK.rotated(Vector3.UP, (ridge - 4.0) * 0.38)
				shaft(axis + Vector3.UP * 2.13 + flute * 0.227, 0.032, 2.53, CHALK)
			_lantern(axis + Vector3(0, 3.06 + bay * 0.21, 0.22), false, WICK)
			_plane("Lamplight", axis + Vector3(0, 2.45 + bay * 0.21, 0.89), Vector2.ONE * 2.84, aureole)
			_ivy(axis + Vector3(0.16, 3.71, 0.3), 0.024 * side, 12 + bay * 2)
			_ivy(axis + Vector3(-0.2, 3.71, 0.32), -0.01 * side, 17)
			var cloth := axis + Vector3(side * 1.01, 0, 0.034)
			for fold in 22:
				var strip := PackedVector3Array()
				for edge in [fold, fold + 1]:
					var offset: float = (edge - 11.0) * 0.047
					var hem := cloth + Vector3(offset, 0.74 + absf(offset) * 0.73, 0.04 * cos(edge * 1.26))
					strip.append(hem)
					strip.append(hem + Vector3.UP * 4.08)
				face([strip[0], strip[2], strip[3], strip[1]], BRASS if fold in [1, 20] else WINE)
				rod(strip[0], strip[2], 0.013, GOLD)
			_seal(cloth + Vector3(0, 2.06, 0.068), 0.32, GOLD)
		for lift in [0.42, 0.56, 1.31, 1.42]:
			box(Vector3(side * 2.86, lift, 0.78), Vector3(5.96, 0.092, 0.322), OAK, 0.021)
			box(Vector3(side * 2.86, lift, 0.949), Vector3(5.96, 0.014, 0.017), GOLD)
		for post in 17:
			var point := Vector3(side * post * 0.354, 0, 0.78)
			_turned(point, [Vector2(0.093, 0.56), Vector2(0.096, 0.69), Vector2(0.048, 0.764),
				Vector2(0.084, 0.88), Vector2(0.039, 1.14), Vector2(0.1, 1.3)], WALNUT, 8)
			if post % 6 < 3:
				_candlestick(point + Vector3.UP * 1.47, 0.14 + 0.09 * (post % 3), rng.randf_range(0.1, 0.35), 0.055)
		finish(library, "MinstrelsGallery")

func _rose() -> void:
	frame = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), WINDOW)
	shaft(Vector3.UP * -0.33, 7.3, 0.18, LEAD, 48)
	shaft(Vector3.UP * -0.14, 2.21, 0.12, Color("28498a"), 96, -1.0, 0.32)
	for border in [[2.52, 0.26, STONE], [2.41, 0.042, BRASS], [2.28, 0.096, SHADE],
			[2.2, 0.039, GOLD], [2.09, 0.036, LEAD], [1.73, 0.084, LEAD], [1.67, 0.022, BRASS],
			[0.732, 0.073, LEAD], [0.672, 0.026, GOLD], [0.566, 0.013, GLACIER]]:
		ring(Vector3.UP * (0.002 + border[1] * 0.28), border[0], border[1], border[2], 96, 0.18)
	for step in 24:
		var phase := step * TAU / 24
		var axis := Vector3.FORWARD.rotated(Vector3.UP, phase)
		var across := axis.rotated(Vector3.UP, PI / 2)
		var petal := axis * 2.047
		var base := axis * 0.693
		var middle := axis * 1.293
		var width := across * 0.155
		var tint := Color("71c6e7") if step % 2 == 0 else Color("7369cb")
		face([base, middle - width, petal, middle + width], tint, 0.31)
		var enamel := middle + Vector3.UP * 0.01
		face([base, enamel - width * 0.67, petal, enamel + width * 0.67], Color("3370af"), 0.25)
		for edge in [-1, 1]:
			var bend: Vector3 = middle + width * edge
			rod(base, bend, 0.023, LEAD)
			rod(bend, petal, 0.023, LEAD)
		star(axis * 1.917 + Vector3.UP * 0.02, 0.106, 0.036, PARCHMENT, 4, 1.84)
		if step % 2 == 0:
			rod(base + Vector3.UP * 0.045, axis * 1.184 + Vector3.UP * 0.045, 0.021, BRASS)
			star(middle + Vector3.UP * 0.045, 0.092, 0.03, GLACIER, 4, 1.94)
			ring(middle + Vector3.UP * 0.044, 0.117, 0.017, GOLD, 12, 0.39)
	star(Vector3.UP * 0.012, 0.555, 0.23, Color("78bded"), 8, 1.1)
	star(Vector3.UP * 0.018, 0.512, 0.144, Color("fff7ce"), 4, 2.7)
	finish(library, "RoseWindow")
	var shafts := ShaderMaterial.new()
	shafts.shader = preload("res://assets/castle/frontispiece/shafts.gdshader")
	_plane("Moonlight", Vector3(-1.16, 2.01, -1.26), Vector2(6.14, 4.4), shafts)

func _chart() -> void:
	frame.origin = TABLE
	shaft(Vector3.DOWN * 0.102, 2.031, 0.204, WALNUT, 64)
	shaft(Vector3.DOWN * 0.034, 2.047, 0.022, BRASS, 64)
	shaft(Vector3.ZERO, 1.793, 0.012, Color("214254"), 64)
	for radius in [1.995, 1.868, 1.788, 1.705, 1.497]:
		ring(Vector3.UP * 0.009, radius, 0.017, BRASS, 64)
	_rosette(Vector3.UP * 0.012, 1.373, 12, JADE, BRASS)
	for step in 48:
		var radial := Vector3.BACK.rotated(Vector3.UP, TAU * step / 48)
		star(radial * 1.6 + Vector3.UP * 0.021, 0.079, 0.025, GOLD, 4, 0.14)
		shaft(radial * 1.927 + Vector3.UP * 0.01, 0.036, 0.033, BRASS, 6, 0.017)
	for side in [-1, 1]:
		_candlestick(Vector3(side * 1.285, 0.013, -1.137), 0.142, 0.159, 0.053)
		_candlestick(Vector3(side * 1.114, 0.013, -1.316), 0.085, 0.122, 0.038)
		_candlestick(Vector3(side * 1.103, 0.013, -1.056), 0.094, 0.072, 0.043)
		_scroll(Vector3(side * 0.822, 0.032, -1.524), side * -0.58, 0.64)
		_letter(Vector3(side * 0.839, 0.033, -1.016), side * 0.56, 0.763, true)
	_folio(Vector3(-1.537, 0.018, -0.573), -0.51, Vector3(0.53, 0.13, 0.38), WINE)
	_folio(Vector3(-1.548, 0.149, -0.601), 2.91, Vector3(0.47, 0.111, 0.33), JADE)
	frame = Transform3D(Basis(Vector3.UP, 0.44).scaled(Vector3.ONE * 0.67), TABLE + Vector3(1.584, 0.017, -0.541))
	_inkwell(Vector3.ZERO)
	frame = Transform3D(Basis.IDENTITY, TABLE)
	shaft(Vector3(0, 0.07, -1.267), 0.334, 0.097, BRASS, 12)
	shaft(Vector3(0, 0.119, -1.267), 0.354, 0.024, INDIGO, 12)
	ring(Vector3(0, 0.135, -1.267), 0.316, 0.018, GLACIER, 48, 2.5)
	finish(library, "KingsTable")
	frame.origin = TABLE
	for tower in [Vector3(0, 0.252, -1.317), Vector3(-0.121, 0.176, -1.223),
			Vector3(0.139, 0.207, -1.193), Vector3(-0.148, 0.146, -1.39), Vector3(0.151, 0.136, -1.411)]:
		var flank := Vector3(tower.x, 0.13, tower.z)
		shaft(flank + Vector3.UP * tower.y * 0.5, 0.074, tower.y, PARCHMENT, 8, 0.06, 0.12)
		shaft(flank + Vector3.UP * 0.021, 0.079, 0.016, BRASS, 8)
		shaft(flank + Vector3.UP * tower.y, 0.089, 0.04, BRASS, 8)
		shaft(flank + Vector3.UP * tower.y * 1.337, 0.095, tower.y * 0.67, Color("22667a"), 8, 0.005, 0.48)
		shaft(flank + Vector3.UP * tower.y * 1.686, 0.017, 0.064, GOLD, 6, 0.002, 2.4)
		for slit in 6:
			var slot := Vector3.BACK.rotated(Vector3.UP, TAU * slit / 6) * 0.065
			shaft(flank + Vector3.UP * (tower.y - 0.071) + slot, 0.011, 0.046, WICK, 5, 0.009, 3.64)
	finish(library, "Miniature")
