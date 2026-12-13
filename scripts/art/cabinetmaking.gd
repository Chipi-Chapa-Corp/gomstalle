extends "res://scripts/art/ancestral_frames.gd"

func _linen(at: Vector3, width: float, drop: float, overhang: float, dye: Color, trim: Color) -> void:
	var sections := [Vector2(-overhang, 0), Vector2(-0.02, 0), Vector2(0.028, -0.02), Vector2(0.057, -0.073),
		Vector2(0.058, -drop * 0.63), Vector2(0.047, -drop * 0.81), Vector2(0.046, -drop * 0.87),
		Vector2(0.039, -drop * 0.94), Vector2(0.04, -drop)]
	var previous := PackedVector3Array()
	for column in 25:
		var across := float(column) / 24
		var row := PackedVector3Array()
		var wave := sin(across * 22.0) + 0.4 * cos(across * 32.0)
		for index in sections.size():
			var profile: Vector2 = sections[index]
			var fold := smoothstep(-0.1, 0.4, -profile.y)
			var tip := at + Vector3(width * (across - 0.5), profile.y + wave * 0.011, profile.x + fold * wave * 0.040)
			row.append(tip)
			if index and column:
				var border := column in [2, 23] or index in [6, 8]
				var cloth := trim if border else dye.darkened(0.066 * (1.5 - wave))
				face([previous[index - 1], previous[index], row[index], row[index - 1]], cloth)
		if column % 2 == 0:
			rod(row[-1], row[-1] + Vector3.DOWN * (0.062 + wave * 0.017), 0.012, trim, 4)
		previous = row

func _berry_tart(at: Vector3, scale: float) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Vector3.UP, 0.49).scaled(Vector3.ONE * scale), at)
	var crust := Color("ea9849")
	shaft(Vector3.UP * 0.026, 0.353, 0.052, COPPER, 24, 0.424)
	shaft(Vector3.UP * 0.089, 0.368, 0.118, crust, 24, 0.388)
	shaft(Vector3.UP * 0.148, 0.358, 0.022, Color("a22243"), 24)
	for crimp in 24:
		var point := Vector3.RIGHT.rotated(Vector3.UP, crimp * TAU / 24.0) * 0.365
		shaft(point + Vector3.UP * 0.144, 0.052, 0.064, crust, 6, 0.038)
	for strip in range(-2, 3):
		var offset := 0.127 * strip
		var length := sqrt(0.128 - offset * offset) * 2.0
		box(Vector3(0, 0.167, offset), Vector3(length, 0.023, 0.056), FRINGE, 0.01)
		box(Vector3(offset, 0.181, 0), Vector3(0.056, 0.025, length), FRINGE, 0.007)
	frame = saved

func _kitchen() -> void:
	tabletop = true
	_desk(Vector3(34.5, 1.225, 38.2), 6.7, 2.25, WALNUT)
	_linen(Vector3(32.764, 1.251, 39.377), 1.096, 0.671, 0.291, PEACOCK, IVORY)
	_berry_tart(Vector3(34.661, 1.381, 38.031), 0.959)
	_taper(Vector3(31.521, 1.226, 37.38), 0.482)
	_warmth(Vector3(31.588, 2.061, 37.531), 1.749, 4.375)
	for offset in range(-2, 3):
		var radial := sqrt(1.0 - pow(offset * 0.342, 2))
		var previous := Vector3.ZERO
		for section in 11:
			var angle := 0.31 + section * 0.252
			var point := Vector3(32.45 + offset * 0.195, 1.56 + 0.226 * radial * sin(angle), 38.2 + 0.36 * radial * cos(angle))
			if section:
				rod(previous, point, 0.019, Color("ecc187"), 4)
			previous = point
	for index in 5:
		var base := Vector3(36.47 + (index % 2) * 0.47, 1.431, 38.0 - floorf(index / 2.0) * 0.22)
		for leaf in 7:
			var axis := Vector3.RIGHT.rotated(Vector3.UP, leaf * 2.4 + index)
			var width := axis.cross(Vector3.UP) * 0.104
			var middle := base + axis * 0.225 + Vector3.UP * 0.062
			var root_pos := base + axis * 0.144 - Vector3.UP * 0.106
			var tip := base + axis * 0.163 + Vector3.UP * (0.129 + leaf * 0.012)
			var edge := middle + axis * 0.042
			face([root_pos, edge + width, tip, middle], Color("7a9944"))
			face([root_pos, middle, tip, edge - width], Color("96ab56"))
	for index in 4:
		var carrot := Vector3(36.44 + index * 0.18, 1.37, 38.7)
		rod(carrot, carrot + Vector3(0.15, 0, -0.36), 0.061, Color("ec7932"), 7)
		for sprig in 4:
			var tip := carrot + Vector3(0.135 + sprig * 0.031, 0.135 + 0.085 * sin(sprig), -0.557)
			rod(carrot + Vector3(0.156, 0, -0.36), tip, 0.025, LEAF, 4)
	for side: int in [-1, 1]:
		box(Vector3(34.65 + 1.033 * side, 1.326, 38.2), Vector3(0.048, 0.021, 1.766), MAPLE)
		box(Vector3(34.65, 1.325, 38.2 + 0.855 * side), Vector3(2.044, 0.018, 0.041), MAPLE)
		shaft(Vector3(27.6, 1.081 + side * 0.082, 38.2), 0.885, 0.042, LEAD, 20)
		for end: int in [-1, 1]:
			var pillar := Vector3(27.6 + side * 0.742, 0.518, 38.2 + end * 0.742)
			box(pillar, Vector3(0.227, 0.96, 0.227), MAHOGANY, 0.023)
			for lift: float in [-0.321, 0.321]:
				box(pillar + Vector3.UP * lift, Vector3(0.264, 0.095, 0.264), BRASS, 0.013)
	for sack: Vector3 in [Vector3(28.85, 0.837, 38.3), Vector3(28.78, 0.837, 37.35), Vector3(26.44, 0.837, 37.6)]:
		shaft(sack, 0.141, 0.064, PEACOCK)
		shaft(sack + Vector3.UP * 0.087, 0.111, 0.117, PARCHMENT, 9, 0.214)
		shaft(sack + Vector3.UP * 0.146, 0.157, 0.017, MAPLE, 9)
	_desk(Vector3(27, 1.15, 33.2), 4.6, 2.3, PEACOCK)
	_linen(Vector3(26.205, 1.176, 34.41), 1.957, 0.563, 1.845, PEACOCK, IVORY)
	_berry_tart(Vector3(27.807, 1.163, 33.863), 0.776)
	_taper(Vector3(25.053, 1.161, 33.937), 0.446)
	_warmth(Vector3(25.241, 1.895, 33.816), 1.426, 4.239)
	_desk(Vector3(38, 1.125, 32.55), 6.7, 2, WALNUT)
	_linen(Vector3(38, 1.147, 33.609), 2.14, 0.649, 0.748, VELVET, FRINGE)
	_berry_tart(Vector3(37.617, 1.154, 33.194), 0.788)
	_berry_tart(Vector3(38.461, 1.154, 33.184), 0.715)
	_taper(Vector3(36.941, 1.126, 32.881), 0.43)
	_warmth(Vector3(36.871, 1.937, 33.117), 1.426, 4.203)
	finish(hall, "RoyalPatisserie", 27)

func _stile(base: Vector3, height: float, color: Color) -> void:
	shaft(base + Vector3.UP * height * 0.5, 0.098, height, color)
	for lift: float in [0.09, height - 0.134]:
		shaft(base + Vector3.UP * lift, 0.126, 0.172, WALNUT, 8, 0.151)
		shaft(base + Vector3.UP * (lift + 0.077), 0.157, 0.047, BRASS)
	shaft(base + Vector3.UP * (height + 0.064), 0.095, 0.191, GOLD, 7, 0.016)

func _apothecary() -> void:
	for index in 3:
		var width := 3.5 if index == 2 else 2.5
		var dye: Color = [TWILIGHT, JADE, VELVET][index]
		frame = Transform3D(Basis.IDENTITY, Vector3([30.7, 33.4, 42.6][index], 0, 13.425))
		for side: int in [-1, 1]:
			_stile(Vector3(side * (width * 0.5 - 0.093), 0, 0.018), 3.427, dye)
			var start := Vector3(side * (width * 0.5 - 0.065), 3.411, -0.176)
			var peak := Vector3(0, 3.795, -0.176)
			rod(start, peak, 0.058, BRASS)
			_herbs(start + Vector3(0, -0.044, 0.209), Color("bd84ab") if side > 0 else Color("94a657"))
		for shelf: float in [0.3, 1.04, 1.8, 2.56]:
			box(Vector3(0, shelf, 0), Vector3(width - 0.172, 0.139, 0.089), dye, 0.02)
			box(Vector3(0, shelf + 0.051, 0.041), Vector3(width - 0.175, 0.025, 0.028), BRASS)
			if shelf == 0.3:
				continue
			for jar in 5:
				var center := Vector3(width * (jar - 2) * 0.18, shelf, -0.305)
				var glaze: Color = [Color("56af9b"), Color("9264ac"), Color("bc733f")][(jar + index + int(shelf * 4)) % 3]
				var top := center + Vector3.UP * (0.576 if jar % 2 else 0.466)
				shaft(top, 0.092 if jar % 2 else 0.155, 0.061, glaze, 10, 0.055 if jar % 2 else 0.108, 0.179)
				shaft(top + Vector3.UP * 0.046, 0.038, 0.041, GOLD, 6)
				rod(center + Vector3(0, 0.234, 0.167), center + Vector3(0, 0.234, 0.191), 0.045, glaze, 6)
		for drawer in 3:
			var place := Vector3((drawer - 1) * (width - 0.439) / 3, 0.665, -0.038)
			var span := (width - 0.439) / 3 - 0.022
			box(place, Vector3(span, 0.598, 0.163), WALNUT, 0.031)
			box(place + Vector3.BACK * 0.094, Vector3(span - 0.103, 0.468, 0.058), dye, 0.024)
			box(place + Vector3(0, 0.116, 0.122), Vector3(0.248, 0.089, 0.021), PARCHMENT)
			_seal(place + Vector3(0, -0.051, 0.133), 0.094, LACQUER)
		frame = Transform3D.IDENTITY
	_taper(Vector3(33.589, 1.13, 16.442), 0.375)
	_warmth(Vector3(33.656, 1.967, 16.385), 1.304, 3.674)
	finish(hall, "Dispensary", 26)

func _regiments() -> void:
	for index in 3:
		var dye: Color = [PEACOCK, DAMASK, TWILIGHT][index]
		frame = Transform3D(Basis.IDENTITY, Vector3(20.3 + index * 2.4, 0, 1.59))
		for side: int in [-1, 1]:
			_stile(Vector3(side * 1.008, 0, 0), 3.343, LACQUER)
			box(Vector3(side, 1.596, -0.212), Vector3(0.134, 3.19, 0.467), WALNUT, 0.02)
		box(Vector3(0, 3.276, -0.212), Vector3(2.26, 0.124, 0.76), MAHOGANY, 0.021)
		box(Vector3(0, 3.251, 0.155), Vector3(2.257, 0.032, 0.08), BRASS)
		_swag(Vector3(-0.959, 3.192, 0.057), 1.918, 0.387, dye)
		for post in range(-1, 2):
			var field := Vector3(post * 0.649, 1.399, -0.311)
			box(field, Vector3(0.562, 2.516, 0.053), dye.darkened(0.355), 0.022)
			for edge: int in [-1, 1]:
				box(field + Vector3(edge * 0.258, 0, 0.029), Vector3(0.023, 2.477, 0.014), BRASS)
		for height: float in [0.75, 2.08]:
			box(Vector3(0, height, -0.061), Vector3(2.016, 0.043, 0.055), BRASS)
			for side: int in [-1, 1]:
				_seal(Vector3(side * 0.324, height, -0.035), 0.095, dye, 6)
	for index in 3:
		var dye: Color = [PEACOCK, DAMASK, TWILIGHT][index]
		frame = Transform3D(WEST, Vector3(13.294, 0, 5 + index * 4))
		for side: int in [-1, 1]:
			_stile(Vector3(side * 1.28, 0, 0), 2.804, WALNUT)
			var cloth := 0.698 * side
			panel([Vector2(cloth - 0.42, 0.828), Vector2(cloth, 0.597), Vector2(cloth + 0.42, 0.828),
				Vector2(cloth + 0.42, 2.329), Vector2(cloth - 0.42, 2.329)], -0.012, 0.056, dye)
			box(Vector3(cloth, 2.308, 0), Vector3(0.97, 0.057, 0.072), BRASS)
			_cartouche(Vector3(cloth, 1.915, 0), 0.456, dye)
	finish(hall, "Liveries", 29)

func _studio() -> void:
	tabletop = true
	_desk(Vector3(-22.02, 1.4, 37.8), 2.25, 3.75, LEAD)
	_codex(Vector3(-21.9, 1.461, 37.8), 0, 0.785)
	_stack(Vector3(-22.642, 1.414, 39.079), 0.141, [PEACOCK, LACQUER, PORT], 0.843)
	_plume(Vector3(-22.633, 1.429, 37.532))
	_scroll(Vector3(-21.407, 1.411, 39.058), 1.436, 1.139)
	for index in 5:
		var paint := Vector3(-21.417, 1.427, 36.218 + index * 0.244)
		shaft(paint, 0.106, 0.079, OAK, 10, 0.128)
		shaft(paint + Vector3.UP * 0.041, 0.102, 0.015, [INDIGO, DAMASK, JADE, GOLD, IVORY][index], 10)
	_taper(Vector3(-22.692, 1.404, 36.31), 0.419)
	_warmth(Vector3(-22.628, 2.061, 36.453), 1.835, 4.338)
	finish(hall, "Restoration", 26)

func _astronomers() -> void:
	tabletop = true
	_desk(Vector3(-4.8, 1.14, 75.2), 2.4, 4.0, TWILIGHT)
	frame = Transform3D(Basis.IDENTITY, Vector3(2, 4.055, 90.5))
	_desk(Vector3(0, 1.13, 0), 2.3, 0.9, TWILIGHT)
	frame = Transform3D.IDENTITY
	_stack(Vector3(-4.318, 1.144, 73.671), -0.116, [MAHOGANY, TWILIGHT, PORT], 0.838)
	_scroll(Vector3(-5.759, 1.152, 74.843), 1.536)
	_plume(Vector3(-3.811, 1.154, 75.022))
	_ledger(Vector3(-4.72, 1.192, 74.562), -0.037)
	_codex(Vector3(2, 5.215, 90.497), 0, 0.783)
	_warmth(Vector3(-5.473, 2.044, 73.879), 2.115, 4.342)
	var base := Vector3(-5.291, 1.17, 76.535)
	shaft(base + Vector3.UP * 0.074, 0.384, 0.16, WALNUT, 16, 0.229)
	shaft(base + Vector3.UP * 0.154, 0.244, 0.058, BRASS, 16, 0.183)
	shaft(base + Vector3.UP * 0.271, 0.133, 0.184, BRASS, 8, 0.085)
	var center := base + Vector3.UP * 0.794
	shaft(center, 0.14, 0.145, GLOW, 12, 0.141, 0.7)
	for orbit in 4:
		var tilt := Basis(Vector3.UP, 0.97 * orbit + 0.451) * Basis(Vector3.RIGHT, PI / 2 if orbit == 0 else 0.42 + orbit * 0.253)
		for segment in 24:
			var start := Vector3.RIGHT.rotated(Vector3.UP, TAU * segment / 24) * (0.457 - orbit * 0.05)
			var end := start.rotated(Vector3.UP, TAU / 24)
			rod(center + tilt * start, center + tilt * end, 0.022 if orbit == 0 else 0.013, GOLD if orbit % 2 else BRASS)
			if segment == 3 + orbit * 4:
				shaft(center + tilt * start, 0.061, 0.105, [OPAL, AMETHYST, BRASS, GLACIER][orbit], 8, 0.054, 0.577)
	rod(center - Vector3.UP * 0.455, center + Vector3.UP * 0.499, 0.032, BRASS)
	finish(hall, "Ephemerides", 31)

func _salon() -> void:
	tabletop = true
	for side: int in [-1, 1]:
		frame = Transform3D(Basis(Vector3.UP, 0 if side < 0 else PI), Vector3(43, 0, 3.7 if side < 0 else 9.05))
		for edge: int in [-1, 1]:
			var arm := Vector3(edge * 1.735, 0.88, 0.498)
			_seal(arm, 0.137, PORT, 6)
			shaft(arm + Vector3(0, -0.225, -0.036), 0.08, 0.137, BRASS, 8, 0.064)
		for cushion in range(-1, 2):
			var center := Vector3(cushion * 1.2, 0.742, 0.035)
			for hem: int in [-1, 1]:
				box(center + Vector3(0, 0, 0.387 * hem), Vector3(0.953, 0.009, 0.022), Color("c48c65"))
				box(center + Vector3(0.475 * hem, 0, 0), Vector3(0.022, 0.009, 0.77), Color("c48c65"))
			for nail in range(-1, 2):
				shaft(center + Vector3(nail * 0.285, 0, 0.3), 0.022, 0.017, BRASS, 6)
		_linen(Vector3(-0.997, 0.761, 0.573), 0.734, 0.525, 0.815, TWILIGHT if side > 0 else VELVET, FRINGE)
	frame = Transform3D(Basis.IDENTITY, Vector3(38.8, 0, 1.157))
	tabletop = false
	for side: int in [-1, 1]:
		_stile(Vector3(side * 0.859, 0.061, 0), 2.646, MAHOGANY)
		var angle := Vector3(side * 0.732, 2.737, 0)
		rod(angle, Vector3(side * 0.493, 3.124, 0), 0.073, BRASS)
		rod(angle, Vector3(side * 0.859, 2.567, 0), 0.091, BRASS)
		rod(angle, Vector3(side * 0.732, 0.572, 0), 0.044, BRASS)
	_cartouche(Vector3(0, 3.119, 0), 0.704, PEACOCK)
	_swag(Vector3(-0.777, 0.547, 0), 1.554, 0.341, VELVET)
	frame = Transform3D.IDENTITY
	tabletop = true
	_bouquet(Vector3(43.005, 2.789, 1.344), Color("bc5969"), 1.184)
	_berry_tart(Vector3(41.963, 0.818, 6.461), 0.565)
	_taper(Vector3(43.465, 0.812, 6.027), 0.361, 0.057)
	_warmth(Vector3(43.362, 1.527, 6.053), 1.21, 3.819)
	finish(hall, "Serenade", 27)

func _vigil() -> void:
	tabletop = true
	_linen(Vector3(3.5, 1.688, 34.767), 1.396, 0.258, 1.269, PORT, FRINGE)
	_codex(Vector3(3.5, 1.734, 34.14), 0, 0.832)
	for side: int in [-1, 1]:
		_bouquet(Vector3(3.5 + 1.143 * side, 1.671, 33.805), IVORY)
		for taper in 3:
			_taper(Vector3(3.5 + side * (1.658 + taper * 0.221), 1.67, 34.124 + taper * 0.134), 0.46 - 0.113 * taper)
	finish(hall, "BookOfHours", 25)
	for horizontal: float in [-32.8, -22.65]:
		frame = Transform3D(Basis.IDENTITY, Vector3(horizontal, 0, 69.69))
		for edge: int in [-1, 1]:
			_stile(Vector3(edge * 1.643, 0, -0.035), 3.746, GRANITE)
			box(Vector3(edge * 1.634, 1.874, -0.45), Vector3(0.146, 3.732, 0.76), SLATE, 0.022)
			_stile(Vector3(edge * 0.795, 0.01, -0.048), 3.442, WALNUT)
		box(Vector3(0, 3.794, -0.459), Vector3(3.532, 0.168, 1.173), GRANITE, 0.027)
		box(Vector3(0, 3.765, 0.123), Vector3(3.562, 0.056, 0.067), BRASS)
		for tier in 4:
			var lift := 0.43 + tier * 0.82
			box(Vector3(0, lift - 0.022, 0), Vector3(3.388, 0.146, 0.102), SLATE, 0.017)
			box(Vector3(0, lift + 0.037, 0.058), Vector3(3.378, 0.024, 0.043), BRASS)
			for column in 6:
				var inset := Vector3(-1.3 + column * 0.52, lift, -0.411)
				shaft(inset + Vector3.UP * 0.071, 0.214, 0.05, VELVET, 10)
				box(inset + Vector3(0, -0.025, 0.471), Vector3(0.286, 0.079, 0.024), BRASS, 0.01)
				box(inset + Vector3(0, -0.025, 0.485), Vector3(0.183, 0.027, 0.014), WALNUT)
		_swag(Vector3(-1.549, 3.679, 0.052), 3.098, 0.412, TWILIGHT)
	frame = Transform3D.IDENTITY
	tabletop = true
	for bench: Vector3 in [Vector3(-32.4, 3.3, 76), Vector3(-23.4, 2.6, 77)]:
		var base := Vector3(bench.x, 1.055, bench.z)
		_desk(base, bench.y, 1.65, TWILIGHT)
		_linen(base + Vector3(0, 0.047, 0.88), 1.417, 0.573, 1.474, TWILIGHT, Color("b69770"))
		_bouquet(base + Vector3(-bench.y * 0.338, 0.032, -0.419), Color("ba9ad7"), 0.746)
		_stack(base + Vector3(bench.y * 0.344, 0.032, 0.255), 0.085, [PORT, MAHOGANY], 0.594)
		_warmth(base + Vector3(bench.y * 0.326, 0.591, -0.336), 0.932, 2.346)
	_desk(Vector3(-23.4, 1.16, 89.2), 1.70, 1.25, TWILIGHT)
	_codex(Vector3(-23.4, 1.246, 89.2), 0, 0.747)
	_plume(Vector3(-22.713, 1.161, 88.846))
	finish(hall, "KeepersOfNames", 28)
