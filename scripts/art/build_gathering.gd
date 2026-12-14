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
	finish(library, "KingsTable")
	_keep()

const SLATE := Color("24405c")
const GLAZE := Color("257683")
const LIMESTONE := Color("d3b797")

func _keep() -> void:
	frame = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), TABLE + Vector3(0, 0.03, -1.267))
	shaft(Vector3.UP * 10, 359, 20, WALNUT, 12, 354)
	shaft(Vector3.UP * 22, 355, 5, GOLD, 12, 351)
	shaft(Vector3.UP * 28, 351, 9, Color("184959"), 12)
	ring(Vector3.UP * 33, 337, 3, GOLD, 48)
	ring(Vector3.UP * 33, 327, 1.5, BRASS, 48)
	for mark in 36:
		var ray := Vector3.BACK.rotated(Vector3.UP, TAU * mark / 36)
		shaft(ray * 332 + Vector3.UP * 34, 3 if mark % 3 else 5, 4, GOLD, 6, 2)
	shaft(Vector3.UP * 41, 280, 19, Color("64545b"), 10, 262)
	shaft(Vector3.UP * 53, 261, 7, VELLUM, 10, 254)
	var site := frame
	for index in 10:
		frame = site.rotated_local(Vector3.UP, TAU * index / 10)
		if index != 0:
			box(Vector3(0, 86, 215), Vector3(144, 69, 25), LIMESTONE, 2)
			for course in [64, 106, 119]:
				box(Vector3(0, course, 215), Vector3(142, 5, 32), BRASS if course == 119 else STONE)
			for tooth in range(-2, 3):
				box(Vector3(tooth * 21, 127, 224), Vector3(13, 13, 12), CHALK, 1)
			for window in [-1, 0, 1]:
				_window(Vector3(window * 27, 86, 228), 7, 23)
		if index in [0, 2, 7, 9]:
			_turret(Vector3(69, 50, 215), 34, 105 if index in [0, 9] else 136, 60)
		else:
			shaft(Vector3(69, 89, 215), 18, 74, STONE, 8)
			shaft(Vector3(69, 127, 215), 21, 6, CHALK, 8)
	frame = site
	_gatehouse()
	for side in [-1, 1]:
		frame = site.rotated_local(Vector3.UP, side * PI * 0.5)
		_hall(Vector3(0, 56, 140), 204, 68, 96, 51)
		for row in 3:
			var tree := Vector3(-24 + 44 * row, 55, 80)
			for level in 3:
				shaft(tree + Vector3.UP * (20 + 15 * level), 19 - level * 3, 43, Color("165353"), 7, 2)
	frame = site
	_hall(Vector3(0, 56, -109), 216, 112, 137, 79)
	_turret(Vector3(64, 56, -105), 49, 226, 109, true)
	_turret(Vector3(-110, 56, -68), 41, 172, 92, true)
	for stair in 7:
		box(Vector3(0, 56 + stair * 2, 32 - stair * 7), Vector3(61, 4, 9), CHALK)
	shaft(Vector3(0, 60, 92), 31, 7, BRASS, 10)
	shaft(Vector3(0, 65, 92), 26, 4, GLACIER, 10, 24, 0.68)
	shaft(Vector3(0, 82, 92), 9, 33, GOLD, 8, 2)
	finish(library, "Miniature")

func _window(center: Vector3, width: float, height: float) -> void:
	box(center, Vector3(width + 4, height + 4, 3), LEAD)
	box(center + Vector3.BACK * 1.6, Vector3(width, height, 2), WICK)
	var floor := center + Vector3.BACK * 3 - Vector3.UP * height * 0.5
	for side in [-1, 1]:
		var edge: Vector3 = floor + Vector3.RIGHT * side * width * 0.38
		rod(edge, edge + Vector3.UP * height, width * 0.22, WICK, 5, 1.97)

func _turret(base: Vector3, radius: float, height: float, roof: float, pennant := false) -> void:
	var saved := frame
	frame = frame.translated_local(base)
	shaft(Vector3.UP * height * 0.5, radius, height, LIMESTONE, 10, radius * 0.88)
	for level in [6.0, height * 0.45, height - 13]:
		shaft(Vector3.UP * level, radius * 1.05, 7, STONE, 10, radius * 0.99)
	shaft(Vector3.UP * (height - 5), radius * 1.08, 7, BRASS, 10)
	for slit in 5:
		_window(Vector3(0, height - 34, radius * 0.88), radius * 0.23, 24)
		frame = frame.rotated_local(Vector3.UP, TAU / 5)
	var peak := height + roof
	shaft(Vector3.UP * (height + 5), radius * 1.23, 13, SLATE, 10, radius * 0.95)
	shaft(Vector3.UP * (height + roof * 0.5 + 6), radius * 0.97, roof - 10, GLAZE, 10, 2)
	shaft(Vector3.UP * height, radius * 1.22, 3, GOLD, 10)
	for ridge in 5:
		var toe := Vector3.BACK.rotated(Vector3.UP, TAU * ridge / 5) * radius * 0.955
		rod(toe + Vector3.UP * (height + 11), Vector3.UP * peak, 1.35, BRASS, 4)
	shaft(Vector3.UP * (peak + 6), 5, 20, GOLD, 6, 1, 0.42)
	if pennant:
		rod(Vector3.UP * peak, Vector3.UP * (peak + 48), 2, GOLD)
		panel([Vector2(0, peak + 17), Vector2(30, peak + 20), Vector2(63, peak + 14),
			Vector2(51, peak + 28), Vector2(66, peak + 39), Vector2(30, peak + 45),
			Vector2(0, peak + 42)], 1, 2, Color("c02846"))
	frame = saved

func _hall(base: Vector3, width: float, depth: float, height: float, slope: float) -> void:
	var saved := frame
	frame = frame.translated_local(base)
	box(Vector3.UP * height * 0.5, Vector3(width, height, depth), LIMESTONE, 4)
	for _side in 2:
		for bay in range(-2, 3):
			_window(Vector3(bay * 36, height - 35, depth * 0.5), 14, 43)
			box(Vector3(bay * 36 + 16, height * 0.48, depth * 0.5), Vector3(7, height, 15), STONE)
		var eave := depth * 0.5 + 10
		var pitch := atan2(slope, eave)
		frame = frame.rotated_local(Vector3.RIGHT, pitch)
		var midpoint := Vector3(0, height + slope * 0.5, eave * 0.5).rotated(Vector3.RIGHT, -pitch)
		box(midpoint, Vector3(width + 14, 8, Vector2(slope, eave).length() + 4), SLATE, 1)
		for seam in range(-3, 4):
			box(midpoint + Vector3(seam * 33, 5, 0), Vector3(2, 3, Vector2(slope, eave).length()), GLAZE)
		frame = frame.rotated_local(Vector3.RIGHT, -pitch).rotated_local(Vector3.UP, PI)
	rod(Vector3(-width * 0.5, height + slope, 0), Vector3(width * 0.5, height + slope, 0), 4, GOLD)
	frame = saved

func _gatehouse() -> void:
	for side in [-1, 1]:
		box(Vector3(43 * side, 93, 215), Vector3(38, 84, 37), STONE, 2)
		for step in 5:
			var start := PI * step / 10
			var end := PI * (step + 1) / 10
			var first := Vector3(24 * side * cos(start), 99 + 24 * sin(start), 236)
			var last := Vector3(24 * side * cos(end), 99 + 24 * sin(end), 236)
			rod(first, last, 5.2, GOLD, 5)
		box(Vector3(25 * side, 77, 236), Vector3(7, 46, 7), GOLD)
		rod(Vector3(34 * side, 106, 235), Vector3(34 * side, 51, 316), 1.8, BRASS)
		rod(Vector3(32 * side, 54, 209), Vector3(32 * side, 40, 320), 3.5, GOLD)
	box(Vector3(0, 133, 216), Vector3(110, 23, 40), LIMESTONE, 3)
	box(Vector3(0, 110, 214), Vector3(51, 24, 35), LEAD)
	box(Vector3(0, 147, 216), Vector3(114, 7, 46), GOLD)
	for step in 13:
		box(Vector3(0, 56 - 1.22 * step, 208 + 9 * step), Vector3(66, 6, 8.6), OAK if step % 2 else COPPER)
