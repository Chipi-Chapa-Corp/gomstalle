extends "res://scripts/art/furniture_props.gd"

func _swag(ahead: Vector3, width: float, drop: float, hue: Color) -> void:
	var previous := PackedVector3Array()
	for column in 33:
		var progress := column / 32.0
		var depth := sin(PI * progress)
		var cross_section := PackedVector3Array()
		for row in 13:
			var fraction := row / 12.0
			var sag := drop * (depth * (0.54 + fraction * 0.43) + fraction * 0.081)
			var ridge := sin(fraction * TAU * 2.5 + depth * 1.5)
			var fold := 0.053 * ridge + 0.134 * depth
			cross_section.append(ahead + Vector3(width * progress, -sag, fold))
			if column > 0 and row > 0:
				var color := BRASS if row in [1, 11] else hue.darkened(0.13 - ridge * 0.12)
				face([previous[row - 1], previous[row], cross_section[row], cross_section[row - 1]], color)
		previous = cross_section
	for endpoint: float in [0.0, width]:
		var clasp := ahead + Vector3(endpoint, -0.02, 0.075)
		_seal(clasp, 0.099, hue)
		rod(clasp, clasp + Vector3.DOWN * 0.231, 0.025, CORD)
		shaft(clasp + Vector3.DOWN * 0.29, 0.066, 0.173, FRINGE, 7, 0.023)

func _cartouche(at: Vector3, width: float, hue: Color) -> void:
	var saved := frame
	frame *= Transform3D(Basis.IDENTITY, at)
	for side: int in [-1, 1]:
		var previous := Vector3.ZERO
		for step in 13:
			var angle := step * PI * 0.125
			var point := Vector3(side * (0.79 - cos(angle) * exp(-angle * 0.58) * 0.79) * width, sin(angle) * exp(-angle * 0.43) * 0.416, 0.004)
			if step > 0:
				rod(previous, point, 0.032, BRASS, 6)
			previous = point
		for leaflet in 4:
			var root_pos := Vector3(0.151 * side, 0.059, 0.002)
			var tip := Vector3((0.156 + leaflet * 0.13) * side, 0.454 - leaflet * 0.071, 0.005)
			var vein := (root_pos + tip) * 0.5 + Vector3.BACK * 0.062
			var across := Vector3(0.07, -0.031 * side, -0.043)
			face([root_pos, vein + across, tip, vein], FRINGE)
			face([root_pos, vein, tip, vein - across], BRASS)
	_seal(Vector3.BACK * 0.055, 0.198, hue, 8)
	shaft(Vector3.UP * 0.282, 0.058, 0.228, GOLD, 6, 0.121)
	shaft(Vector3.UP * 0.458, 0.121, 0.137, FRINGE, 6, 0.006)
	frame = saved

func _portrait(horizontal: float, height: float, width: float, hue: Color) -> void:
	frame = Transform3D(Basis.IDENTITY, Vector3(horizontal, 0.75, 20.60))
	var half := width * 0.5
	for side: int in [-1, 1]:
		var edge := half * side
		box(Vector3(edge, height * 0.5, 0.121), Vector3(0.283, height + 0.212, 0.21), WALNUT, 0.041)
		box(Vector3(edge, height * 0.5, 0.224), Vector3(0.205, height + 0.192, 0.063), hue, 0.018)
		for inset: float in [-0.129, 0.087, 0.164]:
			var rail := Vector3(edge - inset * side, 0, 0.245 - absf(inset) * 0.26)
			rod(rail, rail + Vector3.UP * height, 0.033 if inset > 0.1 else 0.024, GOLD if inset < 0 else BRASS)
		for stud in 10:
			var point := Vector3(edge, height * (stud + 0.5) * 0.1, 0.273)
			_seal(point, 0.052 if stud % 2 else 0.028, CORD)
		for elevation: float in [0.0, height]:
			_seal(Vector3(edge, elevation, 0.261), 0.175, hue, 6)
			for leaf in 3:
				var corner := Vector3(edge, elevation, 0.273)
				var rise := 1.0 if elevation == 0 else -1.0
				var tip := corner + Vector3(-side * (0.189 + leaf * 0.099), rise * (0.396 - leaf * 0.123), -0.055)
				var mid := corner.lerp(tip, 0.65)
				var axis := Vector3(0.043, 0.043 * side * rise, 0)
				face([corner, mid + axis, tip, mid - axis] if rise > 0 else [corner, mid - axis, tip, mid + axis], FRINGE)
	for elevation: float in [0.0, height]:
		box(Vector3(0, elevation, 0.117), Vector3(width, 0.241, 0.212), LACQUER, 0.032)
		for trim: float in [-0.11, 0.0, 0.11]:
			box(Vector3(0, elevation + trim, 0.222), Vector3(width, 0.039, 0.049), BRASS, 0.009)
	_cartouche(Vector3(0, height, 0.251), 0.88, hue)
	_swag(Vector3(-half - 0.42, height + 0.39, 0.25), half + 0.42, 0.423, hue)
	_swag(Vector3(0, height + 0.39, 0.25), half + 0.42, 0.423, hue)
	_memorial(half, hue)

func _memorial(half: float, dye: Color) -> void:
	var ledge := Vector3(0, -0.133, 0.174)
	box(ledge, Vector3(half * 2.0 + 0.515, 0.104, 0.538), MAHOGANY, 0.028)
	box(ledge + Vector3(0, -0.041, 0.272), Vector3(half * 2.0 + 0.463, 0.03, 0.035), BRASS)
	for side: int in [-1, 1]:
		var bracket := Vector3(side * (half - 0.057), -0.272, 0.136)
		box(bracket, Vector3(0.184, 0.291, 0.246), WALNUT, 0.027)
		_seal(bracket + Vector3.BACK * 0.147, 0.076, dye)
	var vase := Vector3(-half - 0.096, -0.081, 0.311)
	_bouquet(vase, Color("de4660") if dye == VELVET else Color("c496ed"), 0.82)
	var vigil := Vector3(half + 0.073, -0.081, 0.317)
	_taper(vigil, 0.435, 0.068)
	_taper(vigil + Vector3.LEFT * 0.223, 0.244, 0.05)
	_warmth(frame * (vigil + Vector3(0, 0.509, 0.237)), 1.2, 2.58)
	frame = Transform3D.IDENTITY

func _cameo(horizontal: float, dye: Color) -> void:
	frame = Transform3D(Basis.IDENTITY, Vector3(horizontal, 0.75, 20.62))
	var base := frame
	frame *= Transform3D(FRONT.scaled(Vector3(0.79, 1.1, 1.0)), Vector3(0, 1.3, 0.113))
	ring(Vector3.ZERO, 1.246, 0.169, LACQUER, 48)
	ring(Vector3.UP * 0.009, 1.244, 0.038, GOLD, 48)
	ring(Vector3.UP * 0.013, 1.118, 0.026, BRASS, 48)
	for bead in 32:
		var point := Vector3.RIGHT.rotated(Vector3.UP, TAU * bead / 32) * 1.168
		shaft(point + Vector3.UP * 0.022, 0.052 if bead % 2 else 0.033, 0.053, BRASS, 6, 0.023)
	frame = base
	_cartouche(Vector3(0, 2.603, 0.199), 0.751, dye)
	for side: int in [-1, 1]:
		var corner := Vector3(1.047 * side, 2.724, 0.173)
		_swag(corner if side < 0 else Vector3(0, 2.724, 0.173), 1.047, 0.361, dye)
		rod(corner, corner + Vector3.DOWN * 1.247, 0.019, BRASS)
		_seal(corner + Vector3.DOWN * 1.313, 0.105, dye)
		shaft(corner + Vector3.DOWN * 1.489, 0.079, 0.195, FRINGE, 6, 0.027)
	_memorial(0.913, dye)

func _gallery() -> void:
	_cameo(-21.77, VELVET)
	_cameo(-13.6, PEACOCK)
	finish(hall, "Founders", 33)
	_portrait(-7.7, 3.15, 2.6, TWILIGHT)
	_portrait(-1.2, 2.9, 2.4, VELVET)
	finish(hall, "LastWatch", 33)
	_cameo(5, INDIGO)
	_portrait(9.2, 2.6, 1.6, PEACOCK)
	finish(hall, "RoyalSeal", 33)
	tabletop = true
	for bench: Vector2 in [Vector2(-11, 2.7), Vector2(0.2, 3.8), Vector2(8.3, 3.1)]:
		for end: int in [-1, 1]:
			var corner := Vector3(bench.x + (bench.y * 0.5 - 0.087) * end, 0.457, 30.6)
			box(corner, Vector3(0.131, 0.198, 0.975), MAHOGANY, 0.028)
			for side: int in [-1, 1]:
				var pillar := corner + Vector3.BACK * 0.404 * side
				shaft(pillar + Vector3.UP * 0.191, 0.065, 0.511, WALNUT)
				shaft(pillar + Vector3.UP * 0.421, 0.082, 0.082, BRASS)
				shaft(pillar + Vector3.UP * 0.522, 0.067, 0.141, GOLD, 7, 0.008)
			rod(corner + Vector3(0, 0.37, -0.385), corner + Vector3(0, 0.37, 0.385), 0.069, DAMASK)
		for side: int in [-1, 1]:
			box(Vector3(bench.x, 0.492, 30.6 + side * 0.474), Vector3(bench.y, 0.033, 0.029), BRASS)
	_stack(Vector3(-10.192, 0.695, 30.6), -0.22, [TWILIGHT, PORT], 0.795)
	_letter(Vector3(-10.853, 0.698, 30.513), 0.238, 0.772, true)
	_scroll(Vector3(7.238, 0.698, 30.522), -0.321, 0.821)
	finish(hall, "PortraitBenches", 26)
