extends "res://scenes/dawn/market/workshop.gd"

const Gnome := preload("res://scenes/dawn/gnomes/gnome.gd")
const Workshop := preload("res://scenes/dawn/market/workshop.gd")
const FIXTURES := 1 << 18
const CEDAR := Color("9c5e40")
const OAK := Color("7e4432")
const PINE := Color("c28552")
const WALNUT := Color("663934")
const IRON := Color("4a3641")
const COPPER := Color("b76b3d")
const STRAW := Color("f5cc8d")
const SCARLET := Color("873438")
const CANVAS := Color("c29b70")
const SILK := Color("b58051")
const BURGUNDY := Color("6c2931")
const STEEL := Color("adacb2")
const GOLD := Color("d69247")
const FACING := Basis(Vector3.RIGHT, PI * 0.5)


func build(parent: Node3D) -> void:
	_floor()
	_brackets()
	_stall()
	_stock(parent)
	_rack(parent)
	_rug()
	_noticeboard()
	_fence()
	_furniture()
	_foliage()
	_coil()
	finish(parent, "Millinery")
	var lamps := Workshop.new()
	_lantern(parent, lamps, Vector3(1.69, 1.454, 1.55), 0.79, 1.38)
	_lantern(parent, lamps, Vector3(3.69, 1.488, 1.486), 0.88, 1.16)
	_lantern(parent, lamps, Vector3(-1.72, 1.45, 3.38), 1.18)
	_lantern(parent, lamps, Vector3(-0.2, 0.54, 4.93), 1.0, 0.57)
	lamps.finish(parent, "Fireglass", FIXTURES)


func _floor() -> void:
	board(Vector3(-0.5, -0.162, 2.92), Vector3(12.99, 0.084, 6.468), WALNUT)
	for row in 25:
		var depth := row * 0.26 - 0.18
		var start := -7.0
		while start < 6.0:
			var end := minf(6.0, start + _random.randf_range(1.84, 3.29))
			if end > 5.26:
				end = 6.0
			var hue := Color("603c37").lerp(Color("9e6649"), _random.randf_range(0.18, 0.91))
			var level := _random.randf_range(-0.093, -0.087)
			board(
				Vector3((start + end) * 0.5, level, depth),
				Vector3(end - start - 0.008, 0.18, 0.256),
				hue,
				0.014
			)
			if end > -1 and start < 4 and depth > 1.5:
				spindle(
					Vector3(end - 0.048, level + 0.089, depth - 0.048),
					0.012,
					0.008,
					IRON,
					Basis.IDENTITY,
					BRASS,
					8
				)
				spindle(
					Vector3(start + 0.048, level + 0.089, depth + 0.048),
					0.012,
					0.008,
					IRON,
					Basis.IDENTITY,
					BRASS,
					8
				)
			start = end
	for length in 7:
		board(Vector3(-6.0 + 1.84 * length, -0.24, 6), Vector3(1.85, 0.26, 0.26), OAK, 0.028)


func _brackets() -> void:
	for side: int in [-1, 1]:
		var anchor := Vector3(-0.5 + side * 6.0, 0, 0.289)
		board(anchor + Vector3.DOWN * 1.76, Vector3(0.448, 3.346, 0.462), OAK, 0.043)
		board(anchor + Vector3.DOWN * 2.834, Vector3(0.611, 0.588, 0.615), WALNUT, 0.056)
		for height in [0.52, 2.38]:
			board(
				anchor + Vector3.DOWN * height,
				Vector3(0.511, 0.11, 0.53),
				IRON,
				0.028,
				Basis.IDENTITY,
				BRASS
			)
	for support in 5:
		var horizontal := -6.5 + support * 3.0
		board(Vector3(horizontal, -0.318, 2.886), Vector3(0.324, 0.321, 6.374), OAK, 0.035)
		var base := Vector3(horizontal, -2.36, 0.258)
		var cap := Vector3(horizontal, -0.333, 5.641)
		var diagonal := Basis(Quaternion(Vector3.BACK, base.direction_to(cap)))
		board(
			(base + cap) * 0.5, Vector3(0.236, 0.268, base.distance_to(cap)), CEDAR, 0.025, diagonal
		)
		if support > 0 and support < 4:
			board(Vector3(horizontal, -1.34, 0.19), Vector3(0.331, 2.379, 0.409), WALNUT, 0.036)
		for side: int in [-1, 1]:
			if support + side < 0 or support + side > 4:
				continue
			var brace := Vector3(side * 1.19, 1.05, 0)
			var pose := Basis(Quaternion(Vector3.RIGHT, brace.normalized()))
			board(
				base + Vector3.UP * 0.87 + brace * 0.5,
				Vector3(brace.length(), 0.188, 0.207),
				OAK,
				0.023,
				pose
			)
		board(Vector3(horizontal, -0.232, 6.012), Vector3(0.439, 0.29, 0.332), CEDAR, 0.028)
		spindle(Vector3(horizontal, -0.237, 6.177), 0.047, 0.039, IRON, FACING, BRASS)
	board(Vector3(-0.5, -1.66, 0.145), Vector3(12.37, 0.312, 0.274), WALNUT, 0.041)


func _stall() -> void:
	for index in 12:
		var horizontal := 1.94 + index * 0.174
		board(
			Vector3(horizontal, 0.99, 0.348),
			Vector3(0.171, 1.94, 0.086),
			WALNUT.lerp(OAK, _random.randf())
		)
		board(
			Vector3(horizontal, 0.267, 0.972),
			Vector3(0.171, 0.51, 0.078),
			OAK.lerp(CEDAR, _random.randf())
		)
	for side in [1.874, 3.92]:
		board(Vector3(side, 1.0, 0.356), Vector3(0.136, 2.0, 0.132), OAK)
		board(Vector3(side, 1.75, 1.026), Vector3(0.145, 0.14, 1.16), CEDAR)
	for step in 3:
		board(Vector3(2.897, 0.526, 0.533 + step * 0.237), Vector3(2.054, 0.094, 0.237), CEDAR)
	board(Vector3(2.897, 1.167, 0.617), Vector3(2.158, 0.065, 0.426), CEDAR)
	board(Vector3(2.897, 0.063, 1.011), Vector3(2.16, 0.122, 0.081), OAK)
	rod(Vector3(1.698, 2.071, 0.302), Vector3(4.09, 2.071, 0.302), 0.065, CEDAR, WOOD)
	rod(Vector3(1.63, 1.719, 1.493), Vector3(4.1, 1.719, 1.493), 0.042, CEDAR, WOOD)
	for side: float in [1.69, 3.69]:
		ring(Vector3(side, 1.716, 1.49), 0.055, 0.012, IRON, Basis(Vector3.BACK, PI * 0.5))
	rod(Vector3(1.69, 1.631, 1.55), Vector3(1.69, 1.722, 1.55), 0.009, IRON, BRASS)
	_awning()
	_runner()


func _medallion(center: Vector3, radius: float, stone: Color, pose := Basis.IDENTITY) -> void:
	spindle(center, radius, 0.013, COPPER, pose * FACING, BRASS, 8)
	ring(center + pose.z * 0.009, radius * 0.9, radius * 0.093, GOLD, pose * FACING, BRASS, 12)
	for step in 4:
		var frame := pose * Basis(Vector3.BACK, PI * 0.5 * step)
		var petal := center + frame.y * radius * 0.51 + frame.z * 0.011
		board(
			petal,
			Vector3.ONE * (radius * 0.368),
			STRAW,
			0.002,
			frame * Basis(Vector3.BACK, 0.785),
			BRASS
		)
	oval(center + pose.z * 0.013, Vector3(0.39, 0.39, 0.19) * radius, stone, pose, BRASS, 8)


func _inlay(center: Vector3, half: float, width: float, pose := Basis.IDENTITY) -> void:
	var along := pose.x * half
	var across := pose.y * width
	for side: int in [-1, 1]:
		var points := PackedVector3Array(
			[
				center - along,
				center - along * 0.64 + across * side,
				center + along * 0.64 - across * side,
				center + along
			]
		)
		cord(points, 0.007, WALNUT, WOOD, 5)
		for index in points.size():
			points[index] += pose.z * 0.005
		cord(points, 0.004, GOLD, BRASS, 5)


func _awning() -> void:
	var widths := [0.26, 0.44, 0.21, 0.52, 0.18, 0.38, 0.17]
	var start := 1.812
	for stripe in widths.size():
		var end: float = start + widths[stripe]
		var tint := CANVAS if stripe % 2 == 0 else SCARLET
		var seam := PackedVector3Array()
		for step in 14:
			seam.append(_canopy(start, step) + Vector3.UP * 0.003)
		cord(seam, 0.006, SILK)
		for column in 3:
			var left := lerpf(start, end, column / 3.0)
			var right := lerpf(start, end, (column + 1) / 3.0)
			for step in 13:
				panel(
					_canopy(right, step),
					_canopy(left, step),
					_canopy(right, step + 1),
					_canopy(left, step + 1),
					tint
				)
			var corner := _canopy(left, 13)
			var across := _canopy(right, 13)
			var left_tip := corner + Vector3(0, -0.133 - 0.017 * sin(PI * column / 3), 0.015)
			var right_tip := across + Vector3(0, -0.133 - 0.017 * sin(PI * (column + 1) / 3), 0.015)
			panel(across, corner, right_tip, left_tip, tint)
			cord([left_tip, right_tip], 0.008, SILK)
			var hem := Vector3(0, 0.018, 0.002)
			cord([left_tip + hem, right_tip + hem], 0.0035, BURGUNDY if stripe % 2 == 0 else CANVAS)
		var tip := _canopy(start, 13)
		cord([tip, tip + Vector3(0, -0.133, 0.016)], 0.005, STRAW)
		start = end


func _canopy(horizontal: float, step: int) -> Vector3:
	var depth := step / 13.0
	var curve := 0.07 * sin(PI * (horizontal - 1.812) / 2.16)
	var wave := sin(horizontal * 17.0 + depth) * 0.009 + cos(horizontal * 28.0) * 0.008
	var height := 2.137 - 0.303 * depth - 0.091 * sin(PI * depth) - curve + wave
	return Vector3(horizontal, height, 0.32 + depth * 1.237)


func _runner() -> void:
	board(
		Vector3(3.183, 0.576, 0.892),
		Vector3(0.411, 0.014, 0.495),
		SCARLET,
		0.006,
		Basis.IDENTITY,
		LINEN
	)
	board(
		Vector3(3.183, 0.391, 1.135),
		Vector3(0.411, 0.37, 0.016),
		SCARLET,
		0.006,
		Basis.IDENTITY,
		LINEN
	)
	for side: int in [-1, 1]:
		var horizontal := 3.183 + 0.174 * side
		board(
			Vector3(horizontal, 0.584, 0.891),
			Vector3(0.024, 0.004, 0.501),
			SILK,
			0.002,
			Basis.IDENTITY,
			LINEN
		)
		board(
			Vector3(horizontal, 0.391, 1.145),
			Vector3(0.024, 0.372, 0.004),
			SILK,
			0.002,
			Basis.IDENTITY,
			LINEN
		)
	board(
		Vector3(3.183, 0.224, 1.145),
		Vector3(0.396, 0.029, 0.004),
		SILK,
		0.002,
		Basis.IDENTITY,
		LINEN
	)
	for stitch in 14:
		var end := Vector3(3.001 + stitch * 0.028, 0.226, 1.14)
		rod(
			end,
			end + Vector3(0.005, -0.047, 0.01),
			0.008,
			SILK if stitch % 3 == 0 else BURGUNDY,
			LINEN,
			5
		)


func _stock(parent: Node3D) -> void:
	var shelf := [0, 1, 3, 5, 6, 2]
	for row in 2:
		for column in 3:
			var mark := Vector3(2.26 + 0.56 * column, 0.574 + 0.626 * row, 0.794 - 0.151 * row)
			var height := 0.198 - 0.098 * row
			var head := mark + Vector3.UP * height
			spindle(mark + Vector3.UP * 0.018, 0.128, 0.036, PINE, Basis.IDENTITY, WOOD)
			rod(mark, head, 0.041, PINE, WOOD)
			oval(head, Vector3(0.135, 0.119, 0.139), PINE)
			var brim := head + Vector3.UP * 0.034
			var style: int = shelf[column + row * 3]
			match style:
				5:
					_horned(brim)
				6:
					_visor(brim)
				_:
					var hat := Gnome.make_hat(style)
					parent.add_child(hat)
					hat.position = brim
					hat.rotation = Vector3(0.046, -0.17 + column * 0.14, 0.055 * (1 - column))
					hat.scale *= 0.95


func _horned(brim: Vector3) -> void:
	oval(brim, Vector3(0.16, 0.177, 0.161), COPPER, Basis.IDENTITY, BRASS, 24)
	spindle(brim, 0.177, 0.049, GOLD, Basis.IDENTITY, BRASS, 24)
	var strap := PackedVector3Array()
	for index in 13:
		var angle := PI * index / 12
		strap.append(brim + Vector3(0, 0.163 * sin(angle), 0.15 * cos(angle)))
	cord(strap, 0.026, STEEL, BRASS, 12)
	for side: int in [-1, 1]:
		lathe(
			brim + Vector3(side * 0.147, 0.076, 0),
			[
				Vector3(0.042, -0.028, 0),
				Vector3(0.065, 0.018, side * 0.038),
				Vector3(0.054, 0.071, side * 0.057),
				Vector3(0.033, 0.121, side * 0.057),
				Vector3(0.014, 0.155, side * 0.031),
				Vector3(0.0, 0.174, side * 0.025)
			],
			CANVAS
		)
	for stud in 8:
		var angle := PI * (stud - 3.5) / 8.0
		oval(
			brim + Vector3(0.176 * sin(angle), 0, 0.176 * cos(angle)),
			Vector3.ONE * 0.007,
			IRON,
			Basis.IDENTITY,
			BRASS,
			8
		)


func _visor(brim: Vector3) -> void:
	lathe(
		brim,
		[
			Vector3(0, -0.024, 0),
			Vector3(0.174, -0.024, 0),
			Vector3(0.171, 0.065, 0),
			Vector3(0.161, 0.116, 0),
			Vector3(0.115, 0.165, 0),
			Vector3(0.057, 0.193, 0),
			Vector3(0, 0.206, 0)
		],
		STEEL,
		Basis.IDENTITY,
		BRASS,
		24
	)
	ring(brim + Vector3.DOWN * 0.023, 0.173, 0.013, STEEL)
	for step in 6:
		var angle := (step - 2.5) * 0.392 - 0.12
		var pose := Basis(Vector3.UP, angle)
		var center := brim + pose * Vector3(0, 0.058, 0.167)
		board(
			center,
			Vector3(0.033, 0.104, 0.013),
			Color("281d25"),
			0.008,
			pose * Basis(Vector3.RIGHT, -0.14),
			MATTE
		)
	rod(brim + Vector3(0, -0.018, 0.188), brim + Vector3(0, 0.205, 0.009), 0.017, STEEL, BRASS)


func _rack(parent: Node3D) -> void:
	var foot := Vector3(4.366, 0, 1.605)
	spindle(foot + Vector3.UP * 0.045, 0.269, 0.09, OAK, Basis.IDENTITY, WOOD)
	spindle(foot + Vector3.UP * 0.116, 0.164, 0.073, CEDAR, Basis.IDENTITY, WOOD)
	spindle(foot + Vector3.UP * 0.774, 0.049, 1.332, OAK, Basis.IDENTITY, WOOD)
	for tier in 2:
		var center := foot + Vector3.UP * (0.53 + 0.391 * tier)
		rod(center - Vector3.RIGHT * 0.303, center + Vector3.RIGHT * 0.303, 0.027, CEDAR, WOOD)
	var witch := Gnome.make_hat(4)
	parent.add_child(witch)
	witch.position = foot + Vector3.UP * 1.354
	witch.rotation = Vector3(-0.09, -0.35, -0.17)
	witch.scale *= 1.13
	var straw := foot + Vector3(0.286, 0.957, 0)
	var pose := Basis.from_euler(Vector3(0.22, -0.4, 0.109))
	lathe(
		straw,
		[
			Vector3(0, -0.022, 0),
			Vector3(0.215, -0.006, 0),
			Vector3(0.218, 0.014, 0),
			Vector3(0.131, 0.037, 0),
			Vector3(0.11, 0.128, 0),
			Vector3(0.081, 0.149, 0),
			Vector3(0, 0.153, 0)
		],
		STRAW,
		pose,
		LINEN,
		24
	)
	spindle(straw + pose * Vector3.UP * 0.057, 0.134, 0.044, SCARLET, pose, LINEN, 24)
	oval(
		straw + Vector3(0.134, 0.168, 0.057),
		Vector3(0.026, 0.124, 0.012),
		SCARLET,
		Basis(Vector3.BACK, -0.64),
		LINEN
	)
	var hood := foot + Vector3(0.244, 0.465, 0)
	lathe(
		hood,
		[
			Vector3(0.176, -0.079, 0),
			Vector3(0.207, -0.072, 0),
			Vector3(0.189, 0.079, 0),
			Vector3(0.147, 0.163, 0),
			Vector3(0.091, 0.219, 0),
			Vector3(0, 0.243, 0)
		],
		SCARLET,
		Basis(Vector3.RIGHT, -0.51),
		LINEN,
		24
	)
	ring(
		hood + Vector3(0, -0.063, 0.038),
		0.189,
		0.023,
		BURGUNDY,
		Basis(Vector3.RIGHT, -0.51),
		LINEN,
		24
	)
	var leaf := foot + Vector3(-0.268, 0.942, 0)
	var veins := Color("778441")
	oval(leaf, Vector3(0.107, 0.194, 0.086), veins, Basis(Vector3.BACK, -0.66), LINEN)
	cord(
		[
			leaf + Vector3(-0.123, -0.14, 0),
			leaf + Vector3(-0.053, -0.038, 0.087),
			leaf + Vector3(0.062, 0.059, 0.087),
			leaf + Vector3(0.113, 0.139, 0)
		],
		0.012,
		veins.lightened(0.21)
	)
	var bonnet := foot + Vector3(-0.254, 0.53, 0)
	oval(bonnet, Vector3(0.125, 0.121, 0.138), GOLD, Basis.IDENTITY, LINEN)
	ring(bonnet + Vector3.BACK * 0.087, 0.102, 0.027, CANVAS, FACING, LINEN)
	oval(bonnet + Vector3.BACK * 0.121, Vector3(0.096, 0.092, 0.027), WALNUT)


func _rug() -> void:
	var origin := Vector3(2.31, 0.014, 2.02)
	board(origin, Vector3(1.89, 0.021, 1.24), BURGUNDY, 0.01, Basis.IDENTITY, TAPESTRY)
	for side in [-1, 1]:
		for stitch in 28:
			var stitch_color := SILK if stitch % 4 < 2 else BURGUNDY
			var root := origin + Vector3(side * 0.93, 0.006, stitch * 0.044 - 0.597)
			cord(
				[
					root,
					root + Vector3(0.041 * side, 0.002, 0.012),
					root + Vector3(0.077 * side, -0.008, 0.009)
				],
				0.014,
				stitch_color
			)
		for stitch in 44:
			var root := origin + Vector3(stitch * 0.042 - 0.911, 0.007, side * 0.609)
			cord(
				[
					root,
					root + Vector3(0.018, 0.003, side * 0.022),
					root + Vector3(0.034, -0.009, side * 0.029)
				],
				0.012,
				SCARLET if stitch % 2 == 0 else SILK
			)


func _noticeboard() -> void:
	var center := Vector3(-1.91, 0, 1.21)
	for side in [-1, 1]:
		var post := center + Vector3(side * 0.562, 0, 0)
		board(
			post + Vector3.UP * 0.697,
			Vector3(0.118, 1.393, 0.124),
			OAK,
			0.015,
			Basis(Vector3.BACK, side * 0.032)
		)
		board(post + Vector3.UP * 0.051, Vector3(0.148, 0.102, 0.446), CEDAR)
		board(center + Vector3(0, 0.88 + side * 0.426, 0.08), Vector3(1.416, 0.148, 0.111), OAK)
		for level in [0.44, 1.298]:
			var joint := post + Vector3(0, level, 0.136)
			board(joint, Vector3(0.113, 0.176, 0.014), IRON, 0.007, Basis.IDENTITY, BRASS)
			_medallion(joint + Vector3.BACK * 0.007, 0.037, IRON)
		_inlay(center + Vector3(0, 0.88 + side * 0.426, 0.137), 0.456, 0.038)
	var seals := [GOLD, Color("7547aa"), SCARLET, Color("728a91"), Color("4676d4"), Color("85a249")]
	for row in 3:
		board(
			center + Vector3(0, 0.64 + row * 0.24, 0.042),
			Vector3(1.092, 0.241, 0.08),
			PINE.lightened(0.083 * row)
		)
		for column in 2:
			var mark := center + Vector3(column * 0.617 - 0.31, 0.64 + row * 0.24, 0.095)
			var wax: Color = seals[column + row * 2]
			spindle(mark, 0.057, 0.034, COPPER, FACING, BRASS, 8)
			oval(mark + Vector3.BACK * 0.018, Vector3(0.049, 0.049, 0.02), wax)
			ring(mark + Vector3.BACK * 0.03, 0.031, 0.004, CANVAS, FACING, BRASS, 10)
	var map := center + Vector3(0.002, 0.866, 0.091)
	var parchment := Basis(Vector3.BACK, -0.072)
	board(map, Vector3(0.435, 0.508, 0.012), STRAW, 0.004, parchment, LINEN)
	for side: int in [-1, 1]:
		var line := map + parchment.y * side * 0.244
		rod(line - parchment.x * 0.226, line + parchment.x * 0.226, 0.017, CANVAS, LINEN)
		var tack := line + parchment.x * 0.147 * side
		spindle(tack, 0.018, 0.054, IRON, FACING, BRASS)
	var path := PackedVector3Array()
	for step in 19:
		var depth := step / 18.0
		var pin := (
			map
			+ parchment * Vector3(sin(depth * 8.0) * 0.093 - 0.037, depth * 0.422 - 0.209, 0.009)
		)
		path.append(pin)
		if step % 4 == 2:
			spindle(pin, 0.014, 0.007, SCARLET, FACING, LINEN, 8)
	cord(path, 0.006, OAK)
	for cluster: Vector2 in [Vector2(-0.15, 0.102), Vector2(0.118, 0.063), Vector2(0.084, -0.148)]:
		for tree in 3:
			var point := (
				map
				+ (
					parchment
					* Vector3(cluster.x + 0.043 * (tree - 1), cluster.y + tree % 2 * 0.035, 0.014)
				)
			)
			panel(
				point - parchment.x * 0.028,
				point + parchment.x * 0.028,
				point + parchment.y * 0.063,
				point + parchment.y * 0.063,
				Color("586041")
			)
	_medallion(map + parchment * Vector3(0.145, -0.184, 0.011), 0.053, BURGUNDY)


func _fence() -> void:
	var post := Vector3(-2.154, 0, 3.274)
	board(post + Vector3.UP, Vector3(0.19, 2.0, 0.19), OAK, 0.024)
	board(post + Vector3.UP * 1.95, Vector3(0.251, 0.115, 0.246), CEDAR, 0.021)
	board(
		post + Vector3(0.204, 1.796, 0.049),
		Vector3(0.678, 0.113, 0.118),
		CEDAR,
		0.012,
		Basis(Vector3.BACK, -0.161)
	)
	board(
		post + Vector3(0.115, 1.608, 0),
		Vector3(0.087, 0.43, 0.087),
		OAK,
		0.014,
		Basis(Vector3.BACK, -0.785)
	)
	rod(post + Vector3(0.406, 1.73, 0.055), Vector3(-1.72, 1.716, 3.38), 0.024, IRON, BRASS)
	for turn in 3:
		ring(
			post + Vector3.UP * (1.609 + turn * 0.048),
			0.124,
			0.027,
			PINE,
			Basis(Vector3.RIGHT, 0.104),
			LINEN,
			16
		)
	var previous := Vector3(-2.183, 0, 4.59)
	for anchor: Vector3 in [
		post, Vector3(-2.034, 0, 2.4), Vector3(-1.85, 0, 1.49), Vector3(-1.68, 0, 0.516)
	]:
		board(anchor + Vector3.UP * 0.259, Vector3(0.123, 0.533, 0.135), CEDAR)
		board(anchor + Vector3.UP * 0.476, Vector3(0.161, 0.105, 0.154), OAK)
		var beam := anchor - previous
		var pose := Basis(Quaternion(Vector3.BACK, beam.normalized()))
		board(
			(anchor + previous) * 0.5 + Vector3.UP * 0.448,
			Vector3(0.086, 0.081, beam.length()),
			CEDAR,
			0.012,
			pose
		)
		for step in range(1, 3):
			board(
				previous.lerp(anchor, step / 3.0) + Vector3.UP * 0.219,
				Vector3(0.071, 0.422, 0.069),
				OAK
			)
		previous = anchor
	for index in 5:
		var start := Vector3(-1.75 - index * 1.23, 0.741, 0.369)
		board(start * Vector3(1, 0.5, 1), Vector3(0.162, 0.765, 0.155), CEDAR)
		if index == 4:
			break
		var path := PackedVector3Array()
		for step in 13:
			var progress := step / 12.0
			path.append(start + Vector3(-1.23 * progress, -0.163 * sin(progress * PI), 0))
		cord(path, 0.022, PINE)
	var banner := post + Vector3(0.105, 1.31, 0.112)
	rod(banner - Vector3.RIGHT * 0.185, banner + Vector3.RIGHT * 0.185, 0.025, PINE, WOOD)
	var end := banner - Vector3.UP * 0.493
	board((banner + end) * 0.5, Vector3(0.269, 0.488, 0.021), SCARLET, 0.009, Basis.IDENTITY, LINEN)
	panel(
		end + Vector3(0.134, 0.013, 0),
		end + Vector3(-0.134, 0.013, 0),
		end + Vector3(0, -0.126, 0),
		end + Vector3(0, -0.126, 0),
		SCARLET
	)
	var center := banner + Vector3(0, -0.249, 0.014)
	for row in 2:
		var top := center + Vector3.UP * (0.117 - row * 0.073)
		var width := 0.077 + row * 0.017
		panel(top + Vector3(-width, -0.137, 0), top + Vector3(width, -0.137, 0), top, top, CANVAS)
	board(
		center + Vector3.DOWN * 0.119,
		Vector3(0.041, 0.07, 0.005),
		CANVAS,
		0.002,
		Basis.IDENTITY,
		LINEN
	)
	for side: int in [-1, 1]:
		var corner := end + Vector3(side * 0.129, 0.013, 0.012)
		cord(
			[
				banner + Vector3(side * 0.129, -0.021, 0.012),
				corner,
				end + Vector3(0, -0.122, 0.002)
			],
			0.007,
			SILK
		)


func _furniture() -> void:
	var table := Vector3(-0.184, 0, 4.964)
	for step in 4:
		board(
			table + Vector3(-0.54 + 0.36 * step, 0.36, 0), Vector3(0.357, 0.11, 0.99), CEDAR, 0.021
		)
	for side: int in [-1, 1]:
		for corner: int in [-1, 1]:
			board(
				table + Vector3(side * 0.512, 0.168, corner * 0.341),
				Vector3(0.114, 0.372, 0.122),
				OAK,
				0.017,
				Basis(Vector3.RIGHT, -corner * 0.149)
			)
		board(
			table + Vector3(0.963, 0.112, side * 0.467),
			Vector3(0.268, 0.233, 0.105),
			OAK,
			0.021,
			Basis(Vector3.RIGHT, -side * 0.18)
		)
	board(table + Vector3(0.963, 0.226, 0), Vector3(0.32, 0.101, 1.353), CEDAR, 0.019)
	board(
		table + Vector3(0.349, 0.419, 0),
		Vector3(0.354, 0.011, 1.006),
		BURGUNDY,
		0.005,
		Basis.IDENTITY,
		LINEN
	)
	board(
		table + Vector3(0.349, 0.289, 0.502),
		Vector3(0.354, 0.268, 0.016),
		BURGUNDY,
		0.005,
		Basis.IDENTITY,
		LINEN
	)
	var pattern := PackedVector3Array()
	for step in 6:
		pattern.append(table + Vector3(0.19 + step * 0.063, 0.309 - (step % 2) * 0.066, 0.512))
	cord(pattern, 0.009, SILK)
	for side: int in [-1, 1]:
		var hem := table + Vector3(0.349, 0.28 + side * 0.098, 0.512)
		cord([hem - Vector3.RIGHT * 0.165, hem + Vector3.RIGHT * 0.165], 0.006, STRAW)
	for stitch in 14:
		var tie := table + Vector3(0.198 + stitch * 0.023, 0.163, 0.502)
		cord(
			[tie, tie + Vector3(-0.003, -0.015, 0.004), tie + Vector3(0.007, -0.046, 0.005)],
			0.008,
			SILK if stitch % 3 == 0 else BURGUNDY
		)
	for page in 3:
		var letter := table + Vector3(-0.581, 0.425 + page * 0.008, -0.164 + page * 0.041)
		board(
			letter,
			Vector3(0.241, 0.007, 0.172),
			CANVAS,
			0.003,
			Basis(Vector3.UP, 0.31 * page - 0.2),
			LINEN
		)
	spindle(
		table + Vector3(-0.575, 0.454, -0.097), 0.028, 0.012, BURGUNDY, Basis.IDENTITY, MATTE, 8
	)
	_mug(table + Vector3(0.376, 0.425, 0.059), IRON)
	_mug(table + Vector3(0.954, 0.277, -0.322), STEEL)
	var box := Vector3(4.204, 0.148, 4.81)
	board(box, Vector3(0.894, 0.307, 0.695), OAK)
	for side in [-1, 1]:
		board(box + Vector3(side * 0.389, 0, 0), Vector3(0.093, 0.412, 0.784), CEDAR)
		board(box + Vector3(0, 0, side * 0.342), Vector3(0.902, 0.411, 0.081), CEDAR)
		board(
			box + Vector3(side * 0.26, 0.185, 0),
			Vector3(0.078, 0.073, 0.762),
			IRON,
			0.009,
			Basis.IDENTITY,
			BRASS
		)
		var strap := box + Vector3(side * 0.26, 0.038, 0.383)
		board(strap, Vector3(0.078, 0.351, 0.023), IRON, 0.009, Basis.IDENTITY, BRASS)
		for stud in 4:
			spindle(
				strap + Vector3(0, stud * 0.087 - 0.091, 0.014),
				0.012,
				0.011,
				GOLD,
				FACING,
				BRASS,
				8
			)
	_medallion(box + Vector3(0, 0.082, 0.391), 0.074, IRON)
	ring(box + Vector3(0, -0.001, 0.421), 0.053, 0.013, COPPER, FACING)


func _mug(foot: Vector3, metal: Color) -> void:
	lathe(
		foot,
		[
			Vector3(0, 0, 0),
			Vector3(0.081, 0.003, 0),
			Vector3(0.086, 0.073, 0),
			Vector3(0.074, 0.14, 0),
			Vector3(0.064, 0.142, 0),
			Vector3(0.062, 0.087, 0),
			Vector3(0, 0.087, 0)
		],
		CEDAR,
		Basis.IDENTITY,
		WOOD
	)
	for height in [0.021, 0.129]:
		spindle(foot + Vector3.UP * height, 0.088, 0.029, metal, Basis.IDENTITY, BRASS, 16)
	ring(foot + Vector3(0.096, 0.076, 0), 0.043, 0.014, metal, FACING)
	spindle(foot + Vector3.UP * 0.139, 0.064, 0.014, WALNUT)


func _foliage() -> void:
	var pot := Vector3(-0.546, 0.415, 5.067)
	lathe(
		pot,
		[
			Vector3(0.068, 0, 0),
			Vector3(0.091, 0.133, 0),
			Vector3(0.1, 0.135, 0),
			Vector3(0.101, 0.16, 0),
			Vector3(0.088, 0.164, 0),
			Vector3(0, 0.142, 0)
		],
		Color("a75631"),
		Basis.IDENTITY,
		MATTE,
		12
	)
	var soil := pot + Vector3.UP * 0.148
	_bush(soil, 0.43)
	for bloom in 5:
		var angle := TAU * bloom / 5.0
		var flower := (
			soil + Vector3(cos(angle) * 0.086, 0.118 + 0.044 * sin(2 * angle), sin(angle) * 0.08)
		)
		rod(soil, flower, 0.004, Color("7a9042"))
		for petal in 5:
			var pose := Basis(Vector3.BACK, TAU * petal / 5.0)
			oval(
				flower + pose.y * 0.021,
				Vector3(0.012, 0.022, 0.01),
				Color("ffde70"),
				pose,
				MATTE,
				6
			)
		oval(flower + Vector3.BACK * 0.009, Vector3.ONE * 0.014, GOLD, Basis.IDENTITY, MATTE, 6)
	_bush(Vector3(4.966, 0.088, 1.784), 1.81)
	_bush(Vector3(3.604, 0.068, 5.206), 1.24)
	_bush(Vector3(0.288, 0.058, 5.946), 1.12)
	_mushroom(Vector3(4.724, 0.0, 2.079), 1.0)
	_mushroom(Vector3(4.831, 0.0, 2.269), 0.56)


func _bush(origin: Vector3, factor: float) -> void:
	for leaf in 21:
		var pose := (
			Basis(Vector3.UP, leaf * 2.4) * Basis(Vector3.RIGHT, 0.29 + fmod(leaf * 0.49, 1.14))
		)
		var tint := Color("294429").lerp(Color("939745"), _random.randf())
		var length := factor * _random.randf_range(0.71, 1.1)
		var spine := PackedVector3Array()
		var previous := origin
		var width := Vector3.ZERO
		for step in 6:
			var fraction := step * 0.2
			var point := (
				origin + pose * Vector3(0, 0.341 * fraction, 0.126 * fraction * fraction) * length
			)
			var bulge := sin(PI * fraction)
			var span := pose.x * 0.075 * bulge * length
			var vein := point + pose.z * 0.024 * bulge * length
			if step > 0:
				var before := spine[step - 1]
				panel(before, vein, previous + width, point + span, tint, MATTE)
				panel(before, vein, previous - width, point - span, tint.darkened(0.097), MATTE)
			spine.append(vein)
			width = span
			previous = point
		cord(spine, 0.003 * length, tint.lightened(0.092), MATTE, 4)


func _mushroom(origin: Vector3, factor: float) -> void:
	var pose := Basis(Vector3.BACK, -0.112).scaled(Vector3.ONE * factor)
	lathe(
		origin,
		[
			Vector3(0.07, -0.012, 0),
			Vector3(0.074, 0.062, 0),
			Vector3(0.049, 0.144, 0),
			Vector3(0.045, 0.204, 0),
			Vector3(0.164, 0.213, 0)
		],
		CANVAS,
		pose
	)
	lathe(
		origin,
		[
			Vector3(0.133, 0.203, 0),
			Vector3(0.188, 0.213, 0),
			Vector3(0.192, 0.239, 0),
			Vector3(0.114, 0.305, 0),
			Vector3(0.051, 0.342, 0),
			Vector3(0, 0.352, 0)
		],
		SCARLET,
		pose,
		MATTE,
		20
	)
	for spot in 9:
		var angle := TAU * spot / 9.0
		var radius := 0.104 + 0.042 * cos(4 * angle)
		var frame := pose * Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, 0.654)
		var point := Vector3(sin(angle) * radius, 0.379 - radius * 0.62, cos(angle) * radius)
		oval(origin + pose * point, Vector3(0.027, 0.011, 0.024), Color("ffe6be"), frame, MATTE, 8)


func _coil() -> void:
	var start := Vector3(4.282, 0.045, 2.744)
	for ply in 3:
		var line := PackedVector3Array()
		for step in 241:
			var angle := TAU * step / 120.0
			var braid := angle * 9 + TAU * ply / 3.0
			var radius := 0.215 + 0.018 * sin(braid) + 0.018 * cos(angle * 1.5)
			var height := 0.071 * step / 120.0 + 0.018 * cos(braid)
			line.append(start + Vector3(radius * cos(angle), height, radius * sin(angle)))
		cord(line, 0.022, PINE.lerp(CEDAR, 0.18 * ply))


func _lantern(
	parent: Node3D, lamps: Workshop, center: Vector3, factor := 1.0, brightness := 1.0
) -> void:
	var diagonal := Basis(Vector3.UP, PI / 6).scaled(Vector3.ONE * factor)
	lamps.lathe(
		center, [Vector3(0.091, -0.096, 0), Vector3(0.113, 0.1, 0)], STRAW, diagonal, GLASS, 6
	)
	for bar in 6:
		var angle := TAU * bar / 6.0
		var radial := diagonal * Vector3(sin(angle), 0, cos(angle))
		var base := center + radial * 0.091
		var top := center + radial * 0.113
		lamps.rod(base - diagonal.y * 0.1, top + diagonal.y * 0.093, 0.012 * factor, IRON, BRASS, 6)
		lamps.oval(
			top + diagonal.y * 0.094, Vector3.ONE * factor * 0.016, GOLD, Basis.IDENTITY, BRASS, 8
		)
	lamps.lathe(
		center,
		[
			Vector3(0, -0.126, 0),
			Vector3(0.114, -0.126, 0),
			Vector3(0.125, -0.115, 0),
			Vector3(0.121, -0.098, 0),
			Vector3(0.105, -0.085, 0),
			Vector3(0, -0.085, 0)
		],
		IRON,
		diagonal,
		BRASS,
		6
	)
	for height in [-0.103, 0.024, 0.093]:
		var band := 0.117 if height != 0.024 else 0.11
		lamps.spindle(
			center + diagonal.y * height,
			band,
			0.012,
			COPPER if height < 0 else IRON,
			diagonal,
			BRASS,
			6
		)
	lamps.lathe(
		center,
		[
			Vector3(0, 0.096, 0),
			Vector3(0.145, 0.106, 0),
			Vector3(0.141, 0.118, 0),
			Vector3(0.085, 0.139, 0),
			Vector3(0.035, 0.18, 0),
			Vector3(0, 0.192, 0)
		],
		IRON,
		diagonal,
		BRASS,
		6
	)
	lamps.spindle(center + diagonal.y * 0.118, 0.148, 0.011, COPPER, diagonal, BRASS, 6)
	lamps.spindle(center + diagonal.y * 0.183, 0.034, 0.034, GOLD, diagonal, BRASS)
	lamps.ring(center + Vector3.UP * 0.229 * factor, 0.03 * factor, 0.008, IRON, FACING)
	var light := OmniLight3D.new()
	light.light_cull_mask &= ~FIXTURES
	light.position = center
	light.light_color = Color("ffa657")
	light.light_energy = 0.73 * factor * brightness
	light.omni_range = 1.89 * factor * brightness
	light.omni_attenuation = 0.81
	light.light_size = 0.265
	light.light_volumetric_fog_energy = 0.034
	parent.add_child(light)
