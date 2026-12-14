extends "res://scripts/art/cabinetmaking.gd"

const OUT := "res://assets/castle/furnishings/"

func _initialize() -> void:
	await process_frame
	rng.seed = 7253
	hall.name = "Furnishings"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var result := ResourceSaver.save(_chair(), OUT + "chair.res", ResourceSaver.FLAG_COMPRESS)
	_gallery()
	_scriptorium()
	_library()
	_workshops()
	_parlor()
	_feast()
	_counting_house()
	_kitchen()
	_apothecary()
	_regiments()
	_studio()
	_astronomers()
	_salon()
	_vigil()
	var triangles := 0
	for node in hall.get_children():
		node.owner = hall
		if node is MeshInstance3D:
			triangles += node.mesh.surface_get_array_index_len(0) / 3
	var scene := PackedScene.new()
	if result == OK:
		result = scene.pack(hall)
	if result == OK:
		result = ResourceSaver.save(scene, OUT + "furnishings.scn", ResourceSaver.FLAG_COMPRESS)
	print("Furnishings ", triangles, " triangles in ", hall.get_child_count(), " nodes. ", error_string(result))
	hall.free()
	await root.get_node("CastleAudio").shutdown()
	quit(result)

func _scriptorium() -> void:
	for horizontal: float in [-29.5, -20.5]:
		tabletop = true
		var hue := PEACOCK if horizontal < -25 else VELVET
		_desk(Vector3(horizontal, 1.14, 7.8), 3.5, 1.65, hue)
		for side: int in [-1, 1]:
			var page := Vector3(horizontal + 0.9 * side, 1.14, 7.75)
			_stool(Vector3(page.x, 0, 9.15), hue)
			box(page + Vector3(0, 0.006, 0.037), Vector3(1.186, 0.014, 1.095), hue, 0.006)
			for edge: int in [-1, 1]:
				box(page + Vector3(0.552 * edge, 0.016, 0.041), Vector3(0.018, 0.006, 1.042), FRINGE)
				box(page + Vector3(0, 0.016, 0.04 + edge * 0.51), Vector3(1.093, 0.006, 0.019), FRINGE)
			if side > 0:
				_codex(page + Vector3(-0.02, 0.021, 0.085), -0.07, 0.764)
				shaft(page + Vector3(0.521, 0.089, 0.373), 0.058, 0.142, BRASS, 8, 0.036)
				shaft(page + Vector3(0.521, 0.19, 0.373), 0.038, 0.093, WALNUT, 8, 0.069)
			else:
				var wax := page + Vector3(0.174, 0.039, 0.308)
				shaft(wax, 0.072, 0.026, WINE)
				star(wax + Vector3.UP * 0.014, 0.056, 0.022, GOLD, 5)
				_stack(Vector3(horizontal - 1.422, 1.147, 7.301), -0.12, [TWILIGHT, hue, MAHOGANY], 0.69)
				_scroll(Vector3(horizontal - 1.46, 1.149, 7.971), 1.41, 0.86)
		for index in 4:
			var scroll := Vector3(horizontal - 0.43 + index * 0.28, 1.499, 7.1)
			rod(scroll - Vector3.BACK * 0.035, scroll + Vector3.BACK * 0.035, 0.091, DAMASK, 12)
			shaft(scroll + Vector3.UP * 0.091, 0.045, 0.026, BRASS)
		for side: int in [-1, 1]:
			var upright := Vector3(horizontal + side * 0.634, 1.14, 7.1)
			box(upright + Vector3.UP * 0.273, Vector3(0.077, 0.546, 0.268), MAHOGANY, 0.015)
			shaft(upright + Vector3.UP * 0.592, 0.065, 0.104, GOLD, 6, 0.017)
		var rack := Vector3(horizontal, 1.64, 7.047)
		box(rack, Vector3(1.386, 0.079, 0.326), OAK, 0.018)
		box(rack + Vector3.BACK * 0.164, Vector3(1.364, 0.024, 0.035), BRASS)
		_stack(rack + Vector3(-0.206, 0.04, 0), 1.57, [hue, WALNUT], 0.53)
		_taper(rack + Vector3(0.352, 0.04, 0), 0.326, 0.061)
		_warmth(rack + Vector3(0.379, 0.509, 0.321), 1.52, 4)
		_swag(Vector3(horizontal - 1.336, 0.895, 8.688), 2.672, 0.4, hue)
		finish(hall, "Illuminator" if horizontal < -25 else "Scribe", 29)
	tabletop = true
	_desk(Vector3(-29.4, 1.14, 16.3), 2.1, 1.7, PORT)
	_desk(Vector3(-23.6, 1.14, 16.3), 3.7, 1.8, TWILIGHT)
	for index in 5:
		var page := Vector3(-24.8 + index * 0.58, 1.173 + index * 0.006, 16.3)
		var seal := page + Vector3(0.152, 0.006, 0.268)
		shaft(seal, 0.063, 0.022, WINE)
		star(seal + Vector3.UP * 0.012, 0.044, 0.022, GOLD, 4)
		star(page + Vector3(-0.151, 0.006, 0.197), 0.041, 0.022, GOLD, 5)
		box(page + Vector3(0, -0.024 - index * 0.003, 0), Vector3(0.541, 0.028 + index * 0.006, 0.805), Color("b08555"))
	_plume(Vector3(-25.214, 1.145, 16.564))
	box(Vector3(-23.6, 0.381, 16.3), Vector3(3.21, 0.079, 1.04), MAHOGANY, 0.016)
	_stack(Vector3(-23.946, 0.42, 16.335), 0.06, [WALNUT, PEACOCK, MAHOGANY], 0.69)
	_stack(Vector3(-23.194, 0.42, 16.335), -0.17, [VELVET, TWILIGHT], 0.714)
	_warmth(Vector3(-24.992, 1.869, 16.368), 1.39, 3.71)
	finish(hall, "PrintedProclamations", 30)
	for center: Vector2 in [Vector2(-33.6, 5.2), Vector2(-15.4, 5.2), Vector2(-18.1, 74), Vector2(-9.9, 74), Vector2(-18.1, 78), Vector2(-9.9, 78), Vector2(-18.1, 88.7), Vector2(-9.9, 88.7), Vector2(-16.5, 91), Vector2(-12, 91)]:
		var span := 2.6 if center.y < 20 else (3.3 if center.y > 90 else 2.0)
		var base := Vector3(center.x, 0, center.y)
		for side: int in [-1, 1]:
			var foot := base + Vector3((span * 0.5 - 0.022) * side, 0, 0.452)
			shaft(foot + Vector3.UP * 1.44, 0.084, 2.872, MAHOGANY)
			for lift: float in [0.181, 2.584, 2.831]:
				shaft(foot + Vector3.UP * lift, 0.104, 0.078, BRASS)
			shaft(foot + Vector3.UP * 3.082, 0.098, 0.241, GOLD, 7, 0.02)
		box(base + Vector3(0, 2.967, 0), Vector3(span + 0.232, 0.118, 1.023), LACQUER, 0.028)
		box(base + Vector3(0, 2.937, 0.514), Vector3(span + 0.208, 0.027, 0.044), BRASS)
		_cartouche(base + Vector3(0, 2.94, 0.568), span * 0.451, TWILIGHT)
		if center.x == -15.4:
			finish(hall, "Pigeonholes", 32)
	finish(hall, "ArchiveCabinets", 32)
	tabletop = true
	_desk(Vector3(-14, 1.14, 75.8), 3.15, 4.0, LACQUER)
	_desk(Vector3(-14.3, 1.14, 88.5), 4.1, 1.8, VELVET)
	_desk(Vector3(-10.1, 1.14, 71.1), 1.4, 2.5, LACQUER)
	_stool(Vector3(-14.3, 0, 87.1), VELVET)
	_stack(Vector3(-12.876, 1.15, 74.365), -0.113, [TWILIGHT, VELVET, JADE], 0.91)
	_plume(Vector3(-12.841, 1.15, 76.912))
	_stack(Vector3(-15.759, 1.15, 88.062), 0.108, [MAHOGANY, TWILIGHT], 0.78)
	finish(hall, "Registry", 29)

func _library() -> void:
	tabletop = true
	for depth: float in [-1.5, -4.6]:
		box(Vector3(-34.301, 4.744, depth), Vector3(1.43, 0.112, 2.873), MAHOGANY, 0.024)
	for horizontal: float in [-26.9, -21.7]:
		for depth: float in [-0.85, -3.85]:
			_codex(Vector3(horizontal, 1.171, depth), 0, 0.731)
	_codex(Vector3(-30.8, 1.18, 1.512), 0, 0.717)
	_stack(Vector3(-29.8, 1.14, 1.48), 0.087, [TWILIGHT, DAMASK, MAHOGANY], 0.885)
	finish(hall, "Atlases", 26)
	box(Vector3(-8.88, 1.302, 6.153), Vector3(1.204, 0.048, 1.487), PORT, 0.018)
	box(Vector3(8.305, 1.212, -6.469), Vector3(1.307, 0.069, 1.489), PEACOCK, 0.022)
	box(Vector3(-8.747, 1.284, 9.46), Vector3(0.791, 0.009, 0.872), OAK)
	finish(hall, "Blotters", 26)

func _coffer(origin: Vector3, yaw: float, size: Vector3, dye: Color) -> void:
	var saved := frame
	frame = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), origin)
	box(Vector3(0, 0.342, 0), Vector3(0.967, 0.652, 0.928), WALNUT, 0.027)
	for strip in 10:
		var first := PI * strip / 10.0
		var last := PI * (strip + 1) / 10.0
		var start := Vector3(0, 0.655 + 0.318 * sin(first), 0.472 * cos(first))
		var end := Vector3(0, 0.655 + 0.318 * sin(last), 0.472 * cos(last))
		var across := Vector3.RIGHT * 0.484
		face([start - across, start + across, end + across, end - across], MAHOGANY.lightened((strip % 3) * 0.036))
		for side: int in [-1, 1]:
			var edge := across * side
			var center := edge + Vector3.UP * 0.651
			face([center, start + edge, end + edge] if side < 0 else [center, end + edge, start + edge], OAK)
			for offset: float in [0.318, 0.452]:
				var lift := Vector3(side * offset, 0.009, 0)
				rod(start + lift, end + lift, 0.037 if offset < 0.4 else 0.019, LEAD if offset < 0.4 else BRASS, 6)
			if strip % 2:
				shaft(start + Vector3(side * 0.318, 0.04, 0), 0.02, 0.032, GOLD, 6)
	var base := frame
	for direction in 2:
		frame = base * Transform3D(Basis(Vector3.UP, PI * direction), Vector3.ZERO)
		for row in 4:
			box(Vector3(0, 0.133 + row * 0.147, 0.46), Vector3(0.933, 0.143, 0.039), MAHOGANY.darkened(0.08 * (row % 2)), 0.009)
		for side: int in [-1, 1]:
			box(Vector3(0.32 * side, 0.347, 0.483), Vector3(0.077, 0.655, 0.042), LEAD, 0.008)
			for lift: float in [0.146, 0.358, 0.574]:
				var stud := Vector3(side * 0.32, lift, 0.504)
				rod(stud, stud + Vector3.BACK * 0.018, 0.018, GOLD)
			box(Vector3(side * 0.452, 0.352, 0.463), Vector3(0.061, 0.664, 0.065), BRASS, 0.011)
		for lift: float in [0.062, 0.651]:
			box(Vector3(0, lift, 0.487), Vector3(0.975, 0.054, 0.059), BRASS)
			box(Vector3(0.478, lift, 0), Vector3(0.043, 0.054, 0.974), BRASS)
		_seal(Vector3(0, 0.541, 0.525), 0.147, dye, 8)
		box(Vector3(0, 0.31, 0.511), Vector3(0.139, 0.166, 0.071), GOLD, 0.021)
		box(Vector3(0, 0.314, 0.551), Vector3(0.033, 0.082, 0.016), LEAD)
		for side: int in [-1, 1]:
			box(Vector3(0.478, 0.369, 0.367 * side), Vector3(0.055, 0.572, 0.079), LEAD)
		frame *= Transform3D(WEST * FRONT, Vector3(0.499, 0.37, 0))
		ring(Vector3.ZERO, 0.132, 0.032, BRASS, 12)
		shaft(Vector3.FORWARD * 0.12, 0.039, 0.044, GOLD)
	frame = saved

func _workshops() -> void:
	tabletop = true
	_desk(Vector3(22.4, 1.12, 9.9), 4.2, 1.7, LEAD)
	_desk(Vector3(15.7, 1.12, 13.7), 2.1, 3.8, LEAD)
	_desk(Vector3(23, 1.12, 3.85), 3.7, 1.25, LEAD)
	_coffer(Vector3(21.394, 0.33, 9.917), 0, Vector3(1.032, 0.359, 0.802), VELVET)
	_coffer(Vector3(23.361, 0.33, 9.917), 0, Vector3(1.251, 0.364, 0.851), TWILIGHT)
	_stack(Vector3(20.767, 1.129, 9.556), 0.158, [TWILIGHT, PORT], 0.777)
	_letter(Vector3(20.822, 1.131, 10.204), 0.271, 0.679, true)
	_scroll(Vector3(23.919, 1.128, 9.354), -0.235)
	_taper(Vector3(24.216, 1.128, 10.353), 0.393, 0.083)
	_taper(Vector3(23.969, 1.128, 10.426), 0.184, 0.054)
	_warmth(Vector3(24.022, 1.831, 10.267), 2.48, 5.56)
	_taper(Vector3(16.143, 1.732, 15.394), 0.391)
	_warmth(Vector3(16.189, 2.28, 15.195), 1.87, 4.351)
	for index in 3:
		var horizontal: float = [21.8, 23.0, 24.1][index]
		_regalia(Vector3(horizontal, 1.234, 3.85), [PEACOCK, DAMASK, INDIGO][index], 0.348 if index == 1 else 0.237)
		_coffer(Vector3(horizontal, 0.33, 3.85), 0, Vector3(0.816, 0.349, 0.739), PORT)
		for side: int in [-1, 1]:
			box(Vector3(horizontal, 1.19, 3.85 + side * 0.448), Vector3(0.785, 0.049, 0.028), BRASS)
	_taper(Vector3(21.352, 1.125, 3.514), 0.438)
	_warmth(Vector3(21.582, 2.169, 4.38), 1.94, 4.912)
	finish(hall, "Quartermaster", 29)
	tabletop = true
	_desk(Vector3(32.4, 1.12, 16.2), 5.7, 1.22, JADE)
	_desk(Vector3(44.3, 1.12, 17.75), 3.0, 1.25, JADE)
	_bouquet(Vector3(29.964, 1.126, 16.072), Color("e197d4"))
	finish(hall, "Herbarium", 26)
	tabletop = true
	_coffer(Vector3(24.466, 0.05, -7.55), -PI / 2.0, Vector3(1.581, 1.284, 1.298), JADE)
	_coffer(Vector3(38.774, 0.061, -4.728), 0, Vector3(1.295, 0.797, 0.976), PEACOCK)
	_desk(Vector3(23.85, 1.05, -4.6), 2, 4, WALNUT)
	_stack(Vector3(23.872, 1.056, -4.114), PI / 2 + 0.06, [PORT, MAHOGANY], 0.811)
	_stack(Vector3(23.922, 1.056, -4.739), PI / 2 - 0.103, [PEACOCK, TWILIGHT, PORT], 0.897)
	_desk(Vector3(44.805, 1.051, -4.8), 1.98, 0.99, PEACOCK)
	for horizontal: float in [28.4, 34.6]:
		_desk(Vector3(horizontal, 1.07, -10.08), 1.8, 0.9, JADE)
	finish(hall, "MineralStores", 31)

func _parlor() -> void:
	tabletop = true
	_bouquet(Vector3(30.006, 1.014, 2.037), Color("e75275"), 0.853)
	_taper(Vector3(31.637, 0.991, 1.937), 0.394, 0.061)
	_warmth(Vector3(31.359, 1.697, 2.176), 1.239, 3.744)
	_swag(Vector3(30.022, 0.947, 2.439), 1.354, 0.342, DAMASK)
	_swag(Vector3(42.103, 0.751, 6.934), 1.794, 0.416, DAMASK)
	_stack(Vector3(42.98, 0.741, 3.965), 0.223, [PEACOCK, LACQUER], 0.735)
	_letter(Vector3(43.69, 0.744, 3.871), -0.214, 0.859, true)
	for side: int in [-1, 1]:
		for edge: int in [-1, 1]:
			var corner := Vector3(32.6 + side * 0.595, 0.894, 8.8 + edge * 0.592)
			shaft(corner, 0.067, 0.057, GOLD, 4)
		box(Vector3(32.6, 0.895, 8.8 + side * 0.582), Vector3(1.171, 0.031, 0.046), BRASS)
		box(Vector3(32.6 + side * 0.582, 0.895, 8.8), Vector3(0.046, 0.031, 1.171), BRASS)
	_taper(Vector3(31.787, 0.886, 8.592), 0.331, 0.064)
	_warmth(Vector3(31.876, 1.588, 8.551), 1.819, 4.13)
	finish(hall, "Unanswered", 31)

func _feast() -> void:
	tabletop = true
	for seat: Vector3 in [Vector3(22.1, 0.08, 23.55), Vector3(26.55, -0.13, 23.65), Vector3(21.0, -0.09, 28.38), Vector3(26.8, 0.12, 28.42), Vector3(32.8, -0.11, 23.52), Vector3(38.35, 0.14, 23.62), Vector3(34.15, 0.13, 23.5)]:
		frame = Transform3D(Basis(Vector3.UP, seat.y), Vector3(seat.x, 0.74, seat.z - 0.3))
		_crown_rail(0.752, 1.103, DAMASK)
		for side: int in [-1, 1]:
			var arm := Vector3(side * 0.32, 0.272, 0.549)
			shaft(arm + Vector3.DOWN * 0.144, 0.052, 0.332, BRASS)
			shaft(arm + Vector3.UP * 0.039, 0.068, 0.065, GOLD, 7, 0.031)
			rod(Vector3(side * 0.32, 0.335, 0), arm, 0.058, VELVET)
	finish(hall, "FeastSeating", 30)
	tabletop = true
	_desk(Vector3(15.6, 1.4, 26.1), 2.5, 1.17, LACQUER)
	_bouquet(Vector3(14.676, 1.413, 25.865), DAMASK, 0.76)
	_stack(Vector3(15.282, 1.41, 25.824), PI / 2.0, [TWILIGHT, MAHOGANY], 0.606)
	for index in 4:
		var plate := Vector3(14.86 + index * 0.5, 1.454, 26.25)
		ring(plate, 0.183, 0.016, BRASS, 16)
		for fruit in 3:
			var berry := plate + Vector3.RIGHT.rotated(Vector3.UP, fruit * TAU / 3.0) * 0.068
			shaft(berry + Vector3.UP * 0.032, 0.059, 0.09, WINE if index % 2 else Color("ea8c31"), 7, 0.072)
			shaft(berry + Vector3.UP * 0.105, 0.074, 0.063, DAMASK if index % 2 else Color("f7ad52"), 7, 0.033)
	_taper(Vector3(16.522, 1.405, 25.867), 0.425)
	_warmth(Vector3(16.397, 2.147, 26.209), 2.1, 4.044)
	finish(hall, "Sweetmeats", 28)
	tabletop = true
	for horizontal: float in [24.4, 27, 29.6]:
		for side: int in [-1, 1]:
			frame = Transform3D(Basis(Vector3.UP, PI if side > 0 else 0.0), Vector3(horizontal, 0.58, 64.4 + side * 1.94))
			_crown_rail(0.805, 1.295, TWILIGHT)
			for leg: int in [-1, 1]:
				shaft(Vector3(leg * 0.252, -0.325, 0.571), 0.042, 0.499, MAHOGANY, 8, 0.072)
				shaft(Vector3(leg * 0.252, -0.499, 0.571), 0.067, 0.073, BRASS)
	frame = Transform3D.IDENTITY
	_desk(Vector3(27, 1.225, 64.4), 8.1, 1.8, TWILIGHT)
	_stack(Vector3(25.974, 1.258, 64.335), 0.138, [VELVET, MAHOGANY, PORT], 0.976)
	_plume(Vector3(24.626, 1.24, 64.88))
	_codex(Vector3(29.045, 1.26, 64.461), -0.172, 0.92)
	_scroll(Vector3(27.476, 1.238, 63.796), 0.062, 1.119)
	_warmth(Vector3(27.761, 2.2, 64.384), 2.174, 5.261)
	finish(hall, "PrivyCouncil", 30)

func _counting_house() -> void:
	tabletop = true
	for horizontal: float in [38.35, 45.65]:
		frame = Transform3D(Basis.IDENTITY, Vector3(horizontal, 0, 45.55))
		for side: int in [-1, 1]:
			for lift: float in [0.099, 1.069]:
				box(Vector3(0, lift, 0.693 * side), Vector3(2.287, 0.095, 0.072), BRASS, 0.017)
				box(Vector3(side * 1.127, lift, 0), Vector3(0.07, 0.095, 1.369), BRASS, 0.015)
			for corner: int in [-1, 1]:
				box(Vector3(side * 1.072, 0.575, corner * 0.637), Vector3(0.146, 1.056, 0.131), LEAD, 0.018)
				for lift: float in [0.23, 0.571, 0.932]:
					var stud := Vector3(side * 1.072, lift, corner * 0.699)
					rod(stud, stud + Vector3.BACK * corner * 0.034, 0.039, GOLD)
			_seal(Vector3(side * 0.506, 0.529, 0.711), 0.185, TWILIGHT, 8)
		_seal(Vector3(0, 1.211, 0.693), 0.177, VELVET)
	frame = Transform3D.IDENTITY
	finish(hall, "CrownJewels", 32)
	tabletop = true
	_desk(Vector3(38.3, 1.12, 54.15), 2.9, 1.6, PORT)
	_desk(Vector3(42, 1.12, 62.1), 5.7, 1.65, PORT)
	_desk(Vector3(38.5, 1.12, 66.8), 2.55, 0.9, PORT)
	for index in 4:
		var base := Vector3(37.62 + index * 0.58, 1.12, 66.78)
		var height := 0.047 + (index % 2) * 0.05
		box(base + Vector3.UP * height * 0.5, Vector3(0.462, height, 0.757), LACQUER, 0.012)
		_book(base + Vector3.UP * (height + 0.169), 0, [PORT, TWILIGHT, JADE, MAHOGANY][index], 0.788)
	finish(hall, "Audit", 30)
