extends "res://scripts/art/tracery_detail.gd"

const SLATE := Color("394053")
const GRANITE := Color("585668")
const MORTAR := Color("27202a")
const VERMILION := Color("aa3535")
const VELVET := Color("6a2439")
const TWILIGHT := Color("273e60")
const MAHOGANY := Color("784134")
const MAPLE := Color("ad7251")
const GLOW := Color("ffaf5d")
const SUN := Color("ffe6a6")
const FRONT := Basis(Vector3.RIGHT, PI / 2)
const WEST := Basis(Vector3.UP, PI / 2)

var hall := Node3D.new()

func _initialize() -> void:
	await process_frame
	hall.name = "Gatehouse"
	rng.seed = 2309
	_outer_gate()
	_noticeboard()
	_reception()
	_model_castle()
	_watch()
	_cloakroom()
	_parquet()
	var triangles := 0
	for node in hall.get_children():
		node.owner = hall
		if node is MeshInstance3D:
			triangles += node.mesh.get_faces().size() / 3
	var scene := PackedScene.new()
	var result := scene.pack(hall)
	if result == OK:
		result = ResourceSaver.save(scene, "res://assets/castle/gatehouse/foyer.scn", ResourceSaver.FLAG_COMPRESS)
	print("Gatehouse ", triangles, " triangles in ", hall.get_child_count(), " nodes. ", error_string(result))
	hall.free()
	await root.get_node("CastleAudio").shutdown()
	quit(result)

func _parquet() -> void:
	for footprint: Rect2 in [Rect2(-11.49, 4.12, 5.12, 6.72), Rect2(-3.52, 10.01, 7.04, 4.32), Rect2(7.84, 10.62, 3.68, 8.29), Rect2(-8.37, 17.01, 12.32, 2.43)]:
		var center := footprint.get_center()
		var extent := footprint.size * 0.5
		frame = Transform3D(Basis.IDENTITY, Vector3(center.x, 0.055, center.y))
		var inset := extent - Vector2.ONE * 0.183
		face([Vector3(-extent.x, 0, -extent.y), Vector3(-extent.x, 0, extent.y),
			Vector3(extent.x, 0, extent.y), Vector3(extent.x, 0, -extent.y)], MORTAR)
		var rows := roundi(inset.y * 2.0 / 0.39)
		for row in rows:
			var left := -inset.x
			var step := inset.y * 2.0 / rows
			var back := -inset.y + step * row
			while left < inset.x:
				var right := left + rng.randf_range(1.7, 2.74)
				if left == -inset.x and row % 2:
					right -= 1.01
				if right > inset.x - 0.61:
					right = inset.x
				var color := MAHOGANY.lerp(MAPLE, rng.randf_range(0.0, 0.47)).darkened(rng.randf_range(0.12, 0.34))
				tabletop = true
				face([Vector3(left + 0.008, 0.003, back + 0.008), Vector3(left + 0.008, 0.003, back + step - 0.008),
					Vector3(right - 0.008, 0.003, back + step - 0.008), Vector3(right - 0.008, 0.003, back + 0.008)], color)
				left = right
		for side: int in [-1, 1]:
			var middle := Vector2(inset.x + 0.092, inset.y + 0.092) * side
			tabletop = true
			box(Vector3(0, 0.002, middle.y), Vector3(2 * inset.x, 0.006, 0.151), OAK)
			tabletop = false
			box(Vector3(middle.x, 0.002, 0), Vector3(0.151, 0.006, 2 * inset.y), OAK)
			for end in [-1, 1]:
				var corner := Vector3(middle.x * end, 0.007, middle.y)
				star(corner, 0.128, 0.074, BRASS, 4)
				star(corner + Vector3.UP * 0.002, 0.078, 0.034, WALNUT, 4)
	var floorboards := finish(hall, "Parquet", 40)
	var timber := ShaderMaterial.new()
	timber.shader = preload("res://assets/castle/gatehouse/joinery.gdshader")
	timber.set_shader_parameter(&"parquet", true)
	floorboards.mesh.surface_set_material(0, timber)
	floorboards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _warmth(at: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_bake_mode = Light3D.BAKE_STATIC
	light.light_color = GLOW
	light.light_energy = energy
	light.omni_range = reach
	hall.add_child(light, true)

func _taper(at: Vector3, height: float, radius: float = 0.073) -> void:
	var top := at + Vector3.UP * height
	shaft(at + Vector3.UP * 0.017, radius * 1.59, 0.034, BRASS, 9, radius * 1.95)
	shaft((top + at) / 2, radius, height, Color("f5d399"), 9, radius * 0.92)
	for bead in 3:
		var offset := Vector3.RIGHT.rotated(Vector3.UP, bead * TAU / 3.0) * (radius * 0.89)
		var length := rng.randf_range(0.13, 0.59) * height
		shaft(top + offset - Vector3.UP * length * 0.5, 0.018, length, PARCHMENT, 5, 0.024)
	shaft(top + Vector3.UP * 0.046, 0.051, 0.082, SUN, 7, 0.054, 5.0)
	shaft(top + Vector3.UP * 0.159, 0.055, 0.15, GLOW, 7, 0.003, 5.0)

func _sconce(at: Vector3) -> void:
	var saved := frame
	frame *= Transform3D(Basis.IDENTITY, at)
	shaft(Vector3.DOWN * 0.194, 0.027, 0.362, BRASS, 7, 0.127)
	rod(Vector3(0, -0.302, -0.443), Vector3(0, -0.022, 0), 0.056, IRON)
	shaft(Vector3.ZERO, 0.182, 0.093, IRON, 10, 0.294)
	shaft(Vector3.UP * 0.068, 0.298, 0.055, BRASS, 10, 0.285)
	_taper(Vector3(0, 0.081, -0.101), 0.552, 0.094)
	_taper(Vector3(0.149, 0.084, 0.059), 0.347)
	_taper(Vector3(-0.141, 0.093, 0.065), 0.209)
	_warmth(frame * Vector3(0, 0.49, 0.239), 1.72, 4.25)
	frame = saved

func _column(at: Vector3, height: float, scale: float = 1.0) -> void:
	var saved := frame
	frame *= Transform3D(Basis.IDENTITY.scaled(Vector3(scale, 1, scale)), at)
	box(Vector3.UP * 0.195, Vector3(0.935, 0.39, 0.921), SLATE, 0.05)
	shaft(Vector3.UP * 0.423, 0.534, 0.133, GRANITE, 8, 0.483)
	shaft(Vector3.UP * 0.567, 0.473, 0.157, SHADE, 8, 0.361)
	shaft(Vector3.UP * height * 0.5, 0.363, height - 1.0, SLATE, 10)
	for flute in 8:
		var normal := Vector3.BACK.rotated(Vector3.UP, flute * PI / 4.0)
		var offset := normal * 0.339
		shaft(offset + Vector3.UP * height * 0.5, 0.086, height - 1.32, GRANITE, 7, 0.079)
	for lift in [0.714, height - 0.717]:
		shaft(Vector3.UP * lift, 0.472, 0.144, STONE, 8)
		for edge in [-0.069, 0.069]:
			shaft(Vector3.UP * (lift + edge), 0.489, 0.034, BRASS)
	shaft(Vector3.UP * (height - 0.511), 0.375, 0.275, GRANITE, 8, 0.59)
	box(Vector3.UP * (height - 0.275), Vector3(1.151, 0.23, 1.131), SLATE, 0.052)
	box(Vector3.UP * (height - 0.088), Vector3(1.019, 0.151, 1.026), GRANITE, 0.031)
	frame = saved

func _fold(offset: float, drop: float, relief: float = 0.0) -> Vector3:
	var wave := 0.062 * sin(offset * 19.3 + drop * 0.9) + 0.027 * cos(offset * 11.6 - drop)
	return Vector3(offset, -drop, wave + drop * 0.048 + relief)

func _hanging(anchor: Vector3, width: float, length: float, dye: Color) -> void:
	var saved := frame
	frame *= Transform3D(Basis.IDENTITY.scaled(Vector3(width, length, width)), anchor)
	rod(Vector3.LEFT * 0.611, Vector3.RIGHT * 0.611, 0.028, BRASS)
	for side in [-1, 1]:
		rod(Vector3(side * 0.583, 0, 0), Vector3(side * 0.672, 0, 0), 0.053, GOLD)
		box(Vector3(side * 0.36, 0, 0.018), Vector3(0.107, 0.099, 0.082), dye)
	var previous := PackedVector3Array()
	for strip in 33:
		var offset := strip / 32.0 - 0.5
		var point := 1.0 - 0.22 * absf(offset * 2)
		var worn := point - rng.randf_range(0.0, 0.049)
		if strip in [3, 10, 21, 28]:
			worn = point - rng.randf_range(0.108, 0.124)
		var column := PackedVector3Array()
		for drop in [0.014, 0.063, 0.08, 0.23, 0.39, 0.53, 0.605, point - 0.164, point - 0.145, worn]:
			column.append(_fold(offset, drop))
		if strip:
			for seam in range(1, column.size()):
				var trim := seam in [2, 8] or strip in [2, 31] and seam < 9
				var pigment := BRASS if trim else dye.darkened(rng.randf_range(0.0, 0.057))
				face([previous[seam], column[seam], column[seam - 1], previous[seam - 1]], pigment)
		previous = column
	var diameter := minf(1.0, length / width)
	for ray in 32:
		var start := Vector2.from_angle(ray * TAU / 32)
		var end := start.rotated(TAU / 32.0)
		var ribbon := PackedVector3Array()
		for corner: Vector2 in [start * 0.295, end * 0.295, end * 0.269, start * 0.269]:
			ribbon.append(_fold(corner.x * diameter, 0.394 - corner.y * width / length * diameter, 0.035))
		face(ribbon, PARCHMENT)
		if ray % 4 == 0:
			var wing := PackedVector3Array()
			for tip: Vector2 in [start.rotated(-PI / 8.0) * 0.106, start * (0.332 if ray % 8 == 0 else 0.227), start.rotated(PI / 8.0) * 0.106]:
				wing.append(_fold(tip.x * diameter, 0.394 - tip.y * width / length * diameter, 0.056))
			face(wing, GOLD)
	frame *= Transform3D(FRONT, _fold(0, 0.394, 0.078))
	frame.basis = frame.basis.orthonormalized().scaled(Vector3.ONE * width * diameter)
	shaft(Vector3.ZERO, 0.112, 0.016, BRASS)
	star(Vector3.UP * 0.016, 0.087, 0.043, PARCHMENT, 4)
	frame = saved

func _outer_gate() -> void:
	var spring := Vector2(0, 2.9)
	for wedge in 17:
		var first := Vector2.from_angle(PI * (wedge + 0.011) / 17)
		var last := Vector2.from_angle(PI * (wedge + 0.989) / 17)
		var tint := GRANITE.lerp(STONE, 0.196 if wedge % 2 else 0.448)
		panel([spring + first * 4.42, spring + first * 5.185, spring + last * 5.185, spring + last * 4.42],
			-10.063, 0.194, tint, 0.052)
		for radius: float in [4.507, 5.081]:
			var start := spring + first * radius
			var end := spring + last * radius
			rod(Vector3(start.x, start.y, -10.022), Vector3(end.x, end.y, -10.022), 0.042, BRASS, 6)
		var boss := spring + (first + last).normalized() * 4.803
		frame = Transform3D(FRONT, Vector3(boss.x, boss.y, -10.041))
		star(Vector3.ZERO, 0.216, 0.081, SHADE, 4)
		star(Vector3.UP * 0.012, 0.147, 0.066, BRASS, 4)
		frame = Transform3D.IDENTITY
	for side in [-1, 1]:
		_column(Vector3(side * 4.971, 0, -10.103), 4.61, 1.05)
		_sconce(Vector3(side * 4.971, 1.579, -9.496))
		_hanging(Vector3(side * 3.585, 5.211, -10.099), 1.14, 3.154, TWILIGHT)
		for lift in [1.587, 1.916]:
			box(Vector3(side * 2.45, lift, -10.039), Vector3(3.88, 0.044, 0.062), WALNUT)
			for nail in 7:
				var cap := Vector3(side * (0.798 + nail * 0.549), lift, -10.0)
				rod(cap, cap + Vector3.BACK * 0.023, 0.029, BRASS)
		for lift in [2.499, 4.103]:
			var curve := Vector3(side * 1.16, lift, -10.439)
			for segment in 9:
				var angle := segment * 0.471
				var reach := 0.432 - segment * 0.027
				var curl := Vector3(side * (1.157 - reach * sin(angle)), lift + 0.396 - reach * cos(angle), -10.447)
				rod(curve, curl, 0.042, BRASS, 5)
				curve = curl
			rod(curve, curve + Vector3.BACK * 0.062, 0.078, GOLD, 6)
		for offset in [1.031, 3.487]:
			var plate := Vector3(side * offset, 1.735, -9.981)
			box(plate, Vector3(0.293, 0.707, 0.175), IRON, 0.047)
			frame = Transform3D(FRONT, plate + Vector3.BACK * 0.094)
			for end in [-1, 1]:
				shaft(Vector3.FORWARD * end * 0.234, 0.046, 0.033, BRASS, 6)
			shaft(Vector3.ZERO, 0.121, 0.084, BRASS, 8, 0.094)
			shaft(Vector3.UP * 0.052, 0.071, 0.042, LEAD, 6)
			frame = Transform3D.IDENTITY
		for link in 17:
			var distance := link / 16.0
			var center := Vector3(side * (1.031 + distance * 2.456), 1.735 - distance * (1.0 - distance) * 2.77, -9.845)
			var angle := atan((distance - 0.5) * 2.255 * side)
			var slope := Basis(Vector3.BACK, angle) * Basis(Vector3.RIGHT, 1.536 if link % 2 else 0.451)
			frame = Transform3D(slope * Basis.from_scale(Vector3(1.0 + absf(distance - 0.5) * 0.71, 1, 0.565)), center)
			ring(Vector3.ZERO, 0.127, 0.045, BRASS if link % 2 else IRON, 10)
			ring(Vector3.UP * 0.011, 0.114, 0.017, GOLD if link % 2 else GRANITE, 10)
		frame = Transform3D.IDENTITY
		var handle := Vector3(side * 1.98, 3.134, -10.44)
		panel([Vector2(handle.x, 2.631), Vector2(handle.x + 0.339, 2.989), Vector2(handle.x + 0.339, 3.402),
			Vector2(handle.x, 3.889), Vector2(handle.x - 0.339, 3.402), Vector2(handle.x - 0.339, 2.989)], handle.z, 0.226, LEAD, 0.027)
		frame = Transform3D(FRONT, handle)
		star(Vector3(0, 0.018, -0.285), 0.316, 0.139, BRASS, 8)
		shaft(Vector3(0, 0.065, -0.223), 0.146, 0.14, GOLD, 8, 0.092)
		ring(Vector3.UP * 0.124, 0.303, 0.074, BRASS, 14)
		ring(Vector3.UP * 0.135, 0.296, 0.023, GOLD, 14)
		frame = Transform3D.IDENTITY
		_web(Vector3(side * 4.418, 3.976, -10.465), PI if side > 0 else 0.0, 1.328)
	finish(hall, "WardensGate")

func _noticeboard() -> void:
	for depth in [-7.518, -1.973, 3.684]:
		_column(Vector3(-11.286, 0, depth), 4.174, 0.85)
	for depth in [-6.893, -2.707]:
		_warmth(Vector3(-9.718, 2.335, depth), 1.31, 4.46)
	frame = Transform3D(WEST, Vector3(-10.376, 0, -4.8))
	for side in [-1, 1]:
		box(Vector3(side * 2.104, 0.364, -0.287), Vector3(0.221, 0.621, 0.322), WALNUT, 0.03)
		box(Vector3(side * 2.104, 3.171, -0.18), Vector3(0.224, 0.103, 0.253), BRASS)
		shaft(Vector3(side * 2.104, 3.329, -0.18), 0.135, 0.251, MAHOGANY, 6, 0.023)
		box(Vector3(side * 1.032, 3.206, -0.126), Vector3(1.969, 0.151, 0.185), WALNUT)
		for stud in 5:
			var tip := Vector3(side * (0.366 + 0.359 * stud), 3.209, -0.026)
			rod(tip, tip + Vector3.BACK * 0.019, 0.037, BRASS, 4)
	frame *= Transform3D(FRONT, Vector3(0, 3.212, 0))
	shaft(Vector3.ZERO, 0.367, 0.102, WALNUT)
	shaft(Vector3.UP * 0.062, 0.319, 0.04, VELVET)
	ring(Vector3.UP * 0.084, 0.312, 0.033, BRASS, 8, 0.0, PI / 8)
	star(Vector3.UP * 0.089, 0.282, 0.096, GOLD, 8)
	frame = Transform3D.IDENTITY
	_web(Vector3(-10.934, 3.09, -6.876), -PI / 2, 1.141)
	finish(hall, "Proclamations")

func _book(at: Vector3, yaw: float, hue: Color, scale: float = 1.0) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), at)
	box(Vector3.UP * 0.108, Vector3(0.528, 0.136, 0.705), PARCHMENT)
	for lift in [0.026, 0.19]:
		box(Vector3.UP * lift, Vector3(0.587, 0.047, 0.751), hue, 0.012)
	box(Vector3(-0.286, 0.111, 0), Vector3(0.092, 0.208, 0.751), hue.darkened(0.11), 0.024)
	for side in [-1, 1]:
		box(Vector3(-0.29, 0.115, side * 0.236), Vector3(0.103, 0.227, 0.038), BRASS)
		box(Vector3(0.027, 0.217, side * 0.299), Vector3(0.394, 0.01, 0.014), BRASS)
		box(Vector3(0.027 + 0.201 * side, 0.217, 0), Vector3(0.014, 0.01, 0.605), BRASS)
		shaft(Vector3(0.239, 0.216, side * 0.323), 0.068, 0.024, BRASS, 4)
	ring(Vector3(0.026, 0.22, 0), 0.151, 0.014, BRASS, 8)
	star(Vector3(0.026, 0.224, 0), 0.136, 0.054, GOLD, 4)
	frame = saved

func _ledger(at: Vector3, yaw: float) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Vector3.UP, yaw), at)
	box(Vector3.UP * 0.036, Vector3(1.379, 0.069, 1.076), VELVET, 0.018)
	for side: int in [-1, 1]:
		box(Vector3(side * 0.325, 0.093, 0), Vector3(0.621, 0.088, 0.978), Color("cda675"))
		var binding := frame
		for section in 8:
			var left := section * 0.081
			var right := left + 0.081
			var low := 0.145 + sin(left * 5.6) * 0.081
			var high := 0.145 + sin(right * 5.6) * 0.081
			frame = binding * Transform3D(Basis(Vector3.BACK, atan2((high - low) * side, 0.081)), Vector3(left * side, low, 0))
			var length := side * Vector2(0.081, high - low).length()
			var page := PackedVector3Array([Vector3(0, 0, -0.485), Vector3(0, 0, 0.485),
				Vector3(length, 0, 0.485), Vector3(length, 0, -0.485)])
			if side < 0:
				page.reverse()
			face(page, PARCHMENT)
			for edge: int in [-1, 1]:
				var seam := Vector3.BACK * 0.484 * edge
				var fore_edge := PackedVector3Array([seam, seam + Vector3.DOWN * (low - 0.076),
					seam + Vector3(length, 0.076 - high, 0), seam + Vector3.RIGHT * length])
				if side != edge:
					fore_edge.reverse()
				face(fore_edge, Color("cda675"))
			for line in 11:
				if section in [0, 7] or section == 6 and line % 3 == 2:
					continue
				var depth := line * 0.073 - 0.385
				var ink := VERMILION if line in [0, 6] else OAK
				var end := length * rng.randf_range(0.73, 1.0)
				var marks := PackedVector3Array([Vector3(0, 0.005, depth), Vector3(0, 0.005, depth + 0.017),
					Vector3(end, 0.005, depth + 0.016), Vector3(end, 0.005, depth - 0.004)])
				if side < 0:
					marks.reverse()
				face(marks, ink)
		frame = binding
	box(Vector3(0, 0.157, 0.143), Vector3(0.043, 0.012, 1.241), VERMILION)
	shaft(Vector3(0.427, 0.226, 0.374), 0.085, 0.031, WINE)
	star(Vector3(0.427, 0.243, 0.374), 0.055, 0.024, GOLD, 4)
	frame = saved

func _ogive(center: Vector3, half: float, rise: float, trim: Color) -> void:
	for side: int in [-1, 1]:
		var previous := center + Vector3.RIGHT * side * half
		for section in 6:
			var angle := (section + 1.0) / 6.0 * acos(0.25)
			var reach := half * (cos(angle) - 0.25) / 0.75
			var tip := center + Vector3(reach * side, rise * sin(angle) / 0.968246, 0)
			rod(previous, tip, half * 0.079, trim, 5)
			previous = tip

func _reception() -> void:
	frame = Transform3D(WEST, Vector3(-10.52, 0, 7.35))
	for tier in [1.389, 2.441, 2.595]:
		box(Vector3(0, tier, 0.331), Vector3(5.773, 0.118, 0.789), OAK, 0.018)
		box(Vector3(0, tier, 0.732), Vector3(5.798, 0.022, 0.026), BRASS)
	for divider in 6:
		var foot := Vector3((divider - 2.5) * 1.1, 0, 0.608)
		shaft(foot + Vector3.UP * 1.876, 0.075, 1.018, MAHOGANY, 7)
		for elevation in [1.491, 2.083, 2.354]:
			shaft(foot + Vector3.UP * elevation, 0.095, 0.064, BRASS)
		shaft(foot + Vector3.UP * 2.708, 0.092, 0.139, WALNUT, 8, 0.045)
		shaft(foot + Vector3.UP * 2.793, 0.059, 0.057, BRASS, 6, 0.023)
	for hook in range(-2, 3):
		var center := Vector3(hook * 1.1, 0, 0)
		box(center + Vector3(0, 1.922, 0.073), Vector3(1.02, 0.971, 0.052), TWILIGHT if hook % 2 else VELVET, 0.012)
		_ogive(center + Vector3(0, 2.095, 0.628), 0.545, 0.332, BRASS)
		var bracket := frame
		frame *= Transform3D(FRONT, center + Vector3(0, 2.149, 0.221))
		ring(Vector3.ZERO, 0.126, 0.044, GOLD, 12, 0.09)
		shaft(Vector3(0, 0.004, -0.102), 0.044, 0.118, BRASS, 7)
		star(Vector3(0, 0.008, 0.282), 0.116, 0.043, GOLD, 4)
		frame = bracket
		if hook % 2:
			_scroll(center + Vector3(-0.027, 1.453, 0.394), -0.036, 0.849)
		else:
			_book(center + Vector3(-0.018, 1.451, 0.391), 1.493, JADE, 0.807)
	for side in [-1, 1]:
		var edge := Vector3(2.777 * side, 2.629, 0.283)
		_taper(edge, 0.56, 0.091)
		_taper(edge + Vector3(-0.253 * side, 0, 0.092), 0.269)
		_warmth(frame * (edge + Vector3(-0.33 * side, 0.246, 0.6)), 1.314, 4.77)
		_column(Vector3(side * 2.934, 0, -0.63), 4.204, 0.666)
	_hanging(Vector3(0, 3.931, -0.609), 1.619, 1.219, VELVET)
	_web(Vector3(-2.919, 3.733, -0.497), 0, 1.263)
	for mount in [-2.967, -1.942, -0.781, 0.847, 1.983, 2.689]:
		box(Vector3(mount, 0.552, 2.415), Vector3(0.11, 1.116, 0.082), OAK, 0.019)
	for lift in [0.145, 1.036, 1.219]:
		box(Vector3(-0.153, lift, 2.452), Vector3(5.874, 0.043, 0.074), MAPLE)
	for side in [-1, 1]:
		frame = Transform3D(WEST, Vector3(-8.034, 0.592, 7.3 + side * 2.1))
		box(Vector3.ZERO, Vector3(1.634, 0.807, 0.161), MAHOGANY, 0.044)
		box(Vector3(0, 0, 0.081), Vector3(1.492, 0.682, 0.043), WALNUT, 0.017)
		frame *= Transform3D(FRONT, Vector3(0, 0, 0.111))
		for inlet in [-1, 1]:
			star(Vector3.RIGHT * 0.517 * inlet, 0.164, 0.069, BRASS, 4)
		shaft(Vector3.ZERO, 0.293, 0.053, BRASS)
		shaft(Vector3.UP * 0.028, 0.248, 0.023, VELVET)
		star(Vector3.UP * 0.042, 0.222, 0.117, GOLD, 8, 0.155)
	frame = Transform3D(WEST, Vector3(-7.832, 0, 7.316))
	_hanging(Vector3(0, 1.211, 0), 0.984, 1.08, VELVET)
	frame = Transform3D.IDENTITY
	tabletop = true
	_ledger(Vector3(-8.881, 1.325, 6.153), 1.459)
	_book(Vector3(-8.748, 1.286, 9.461), 0.224, JADE)
	_book(Vector3(-8.684, 1.519, 9.411), -0.202, VELVET, 0.904)
	_book(Vector3(-9.612, 1.289, 8.827), 0.035, TWILIGHT)
	_taper(Vector3(-9.401, 1.297, 7.184), 0.306)
	_taper(Vector3(-9.311, 1.297, 7.459), 0.186)
	_taper(Vector3(-8.481, 1.295, 4.822), 0.398)
	_warmth(Vector3(-7.474, 1.588, 7.441), 1.232, 4.21)
	finish(hall, "KeysAndLedger")

func _model_castle() -> void:
	tabletop = true
	for side: int in [-1, 1]:
		for lift in [0.976, 1.116]:
			box(Vector3(0, lift, 12.2 + side * 1.692), Vector3(5.521, 0.057, 0.042), OAK)
			box(Vector3(side * 2.797, lift, 12.2), Vector3(0.055, 0.049, 3.314), BRASS)
		for edge in [-1, 1]:
			var corner := Vector3(2.633 * side, 1.178, 12.2 + edge * 1.544)
			shaft(corner, 0.201, 0.032, BRASS)
			star(corner + Vector3.UP * 0.018, 0.194, 0.083, WALNUT, 8)
			shaft(corner + Vector3.UP * 0.028, 0.063, 0.026, GOLD, 6)
			if edge < 0:
				_taper(corner + Vector3(-side * 0.248, 0.01, 0.343), 0.29)
		var line := 1.705 * side
		for merlon in 4:
			box(Vector3(line, 1.561, 11.748 + merlon * 0.284), Vector3(0.143, 0.121, 0.16), STONE)
		for depth in [11.35, 13.0]:
			var tower := Vector3(line, 1.415, depth)
			shaft(tower, 0.229, 0.369, CHALK, 8, 0.205)
			shaft(tower + Vector3.UP * 0.194, 0.238, 0.06, SLATE, 8, 0.26)
			shaft(tower + Vector3.UP * 0.402, 0.305, 0.052, BRASS, 8, 0.295)
			shaft(tower + Vector3.UP * 0.624, 0.307, 0.413, TWILIGHT, 8, 0.028)
			shaft(tower + Vector3.UP * 0.54, 0.252, 0.036, INDIGO, 8, 0.218)
			shaft(tower + Vector3.UP * 0.871, 0.064, 0.107, GOLD, 6, 0.008)
			for slit in 6:
				var direction := Vector3.BACK.rotated(Vector3.UP, slit * TAU / 6)
				shaft(tower + direction * 0.212, 0.03, 0.126, GLOW, 5, 0.026, 0.82)
		var arch := Vector3(0, 1.439, 12.175 + side * 0.825)
		box(arch, Vector3(0.544, 0.463, 0.25), GRANITE, 0.019)
		box(arch + Vector3(0, -0.07, side * 0.129), Vector3(0.264, 0.312, 0.018), WALNUT)
		box(arch + Vector3.UP * 0.258, Vector3(0.596, 0.079, 0.325), BRASS)
		for window in [-1, 1]:
			for slot in 3:
				var opening := Vector3(window * (0.499 + slot * 0.387), 1.359, arch.z + side * 0.065)
				box(opening, Vector3(0.069, 0.147, 0.029), SLATE)
		box(Vector3(0, 1.217, 12.18 + side * 1.149), Vector3(3.783, 0.008, 0.027), MAPLE)
		box(Vector3(2.073 * side, 1.218, 12.18), Vector3(0.019, 0.008, 2.383), MAPLE)
	for block: Vector3 in [Vector3(-0.8, 1.58, 11.9), Vector3(0.7, 1.83, 12.3), Vector3(-0.3, 1.48, 12.55)]:
		box(block, Vector3(0.694, 0.087, 0.775), MAHOGANY, 0.017)
		var eave := block + Vector3.UP * 0.041
		for side: int in [-1, 1]:
			var edge := eave + Vector3.RIGHT * side * 0.353
			var ridge := eave + Vector3.UP * 0.261
			var roof := PackedVector3Array([edge + Vector3.FORWARD * 0.411, edge + Vector3.BACK * 0.411,
				ridge + Vector3.BACK * 0.254, ridge + Vector3.FORWARD * 0.254])
			if side > 0:
				roof.reverse()
			face(roof, TWILIGHT)
			rod(edge + Vector3.BACK * 0.411, ridge + Vector3.BACK * 0.254, 0.021, BRASS, 5)
			rod(edge + Vector3.FORWARD * 0.411, ridge + Vector3.FORWARD * 0.254, 0.021, BRASS, 5)
			face([eave + Vector3(-0.353 * side, 0, 0.411 * side), eave + Vector3(0.353 * side, 0, 0.411 * side),
				ridge + Vector3.BACK * 0.254 * side], INDIGO)
			for pane in [-0.183, 0.0, 0.183]:
				box(block + Vector3(pane, -0.123, 0.354 * side), Vector3(0.055, 0.094, 0.021), GLOW)
		shaft(block + Vector3.UP * 0.371, 0.024, 0.246, BRASS)
		box(block + Vector3(0.119, 0.432, 0), Vector3(0.239, 0.131, 0.043), VERMILION)
		shaft(block + Vector3.UP * 0.509, 0.049, 0.078, GOLD, 6, 0.009)
		rod(block + Vector3(0, 0.302, -0.254), block + Vector3(0, 0.302, 0.254), 0.023, BRASS, 5)
	for perch: Vector3 in [Vector3(0.956, 1.224, 11.919), Vector3(-1.098, 1.224, 12.21)]:
		var height := 1.011 if perch.x > 0 else 0.736
		shaft(perch + Vector3.UP * height / 2, 0.179, height, CHALK, 8, 0.145)
		for edge in 5:
			var slit := Vector3.BACK.rotated(Vector3.UP, TAU * edge / 5.0) * 0.146
			shaft(perch + slit + Vector3.UP * (height - 0.176), 0.031, 0.128, GLOW, 5, 0.023, 0.859)
		var cornice := perch + Vector3.UP * height
		shaft(cornice, 0.19, 0.098, BRASS, 8, 0.245)
		shaft(cornice + Vector3.UP * 0.318, 0.252, 0.583, INDIGO, 8, 0.011)
		shaft(cornice + Vector3.UP * 0.63, 0.061, 0.105, GOLD, 6, 0.009)
	for side in [-1, 1]:
		for index in 12:
			var at := Vector3((index - 5.5) * 0.298, 1.225, 12.177 + 1.245 * side)
			star(at, 0.067, 0.031, OAK, 4)
		for index in 5:
			var point := Vector3(side * 1.312, 1.22, 11.596 + index * 0.279)
			shaft(point + Vector3.UP * 0.052, 0.035, 0.121, OAK, 5)
			shaft(point + Vector3.UP * 0.165, 0.123, 0.212, JADE, 7, 0.002)
	_rosette(Vector3(-2.056, 1.221, 11.107), 0.246, 8, VELVET, OAK)
	_book(Vector3(2.205, 1.214, 11.476), 0.145, VELVET, 0.836)
	_warmth(Vector3(0.037, 2.496, 12.091), 0.874, 3.449)
	finish(hall, "MarchOfTheWatch")

func _watch() -> void:
	tabletop = true
	_ledger(Vector3(8.305, 1.247, -6.469), -1.751)
	_book(Vector3(9.271, 1.199, -5.759), -0.158, VELVET, 0.699)
	_taper(Vector3(9.392, 1.182, -7.065), 0.278)
	for direction in [-1, 1]:
		box(Vector3(8.5, 1.024, -6.5 + direction * 1.093), Vector3(2.34, 0.18, 0.059), OAK)
		box(Vector3(8.5, 1.066, -6.5 + direction * 1.128), Vector3(2.331, 0.027, 0.015), MAPLE)
		for side in [-1, 1]:
			var corner := Vector3(8.5 + side * 1.088, 1.194, -6.5 + direction * 0.979)
			shaft(corner, 0.125, 0.029, BRASS, 4)
			shaft(corner + Vector3.UP * 0.021, 0.051, 0.021, IRON)
	tabletop = false
	frame = Transform3D(WEST.inverse(), Vector3(10.378, 0, -6.379))
	for side in [-1, 1]:
		shaft(Vector3(side * 1.093, 0.678, 0), 0.1, 1.361, OAK)
		shaft(Vector3(side * 1.093, 1.371, 0), 0.131, 0.117, BRASS, 7, 0.07)
	_hanging(Vector3(0, 1.18, 0), 1.037, 1.072, TWILIGHT)
	frame = Transform3D.IDENTITY
	finish(hall, "WatchDesk")

func _mantle(anchor: Vector3, dye: Color) -> void:
	var saved := frame
	frame *= Transform3D(Basis.IDENTITY, anchor)
	var previous := PackedVector3Array()
	var phase := rng.randf_range(-PI, PI)
	var profile: Array[Vector3] = [
		Vector3(0.491, 0.794, 0.296), Vector3(0.491, 0.869, 0.296),
		Vector3(0.489, 0.905, 0.295), Vector3(0.471, 1.387, 0.26),
		Vector3(0.436, 2.329, 0.239), Vector3(0.451, 2.426, 0.287),
		Vector3(0.471, 2.45, 0.307), Vector3(0.421, 2.765, 0.306),
		Vector3(0.339, 2.826, 0.339), Vector3(0.24, 3.018, 0.201),
		Vector3(0.092, 3.054, 0.096), Vector3(0.049, 2.927, 0.044)]
	for row in profile.size():
		var section := profile[row]
		var outline := PackedVector3Array()
		for step in 24:
			var radial := Vector2.from_angle(step * TAU / 24)
			var ripple := sin(7.0 * step * TAU / 24 + phase + section.y * 0.46)
			var fold := 1.0 + ripple * (0.017 if row > 7 else 0.069)
			var width := signf(radial.x) * sqrt(absf(radial.x)) * fold
			var depth := signf(radial.y) * sqrt(absf(radial.y)) * fold
			outline.append(Vector3(width * section.x, section.y + 0.05 * ripple * maxf(0, 1.22 - section.y), depth * section.z))
		if row:
			var fabric := dye if row < 5 else dye.lightened(0.075)
			if row in [2, 6]:
				fabric = BRASS
			for edge in outline.size():
				face([previous[edge - 1], outline[edge - 1], outline[edge], previous[edge]], fabric)
		previous = outline
	for side in [-1, 1]:
		var clasp := Vector3(0, 2.579, side * 0.335)
		rod(clasp, clasp + Vector3.BACK * (side * 0.032), 0.091, BRASS, 8)
		rod(clasp, clasp + Vector3.BACK * (side * 0.052), 0.047, GOLD, 4)
	frame = saved

func _cloakroom() -> void:
	frame = Transform3D(WEST.inverse(), Vector3(10.328, 0, 14.8))
	for side in [-1, 1]:
		_column(Vector3(side * 3.197, 0, -0.22), 3.385, 0.592)
	box(Vector3(0, 3.104, -0.006), Vector3(6.513, 0.185, 0.506), OAK, 0.026)
	box(Vector3(0, 3.159, 0.265), Vector3(6.55, 0.052, 0.049), BRASS)
	tabletop = true
	for cloak in 5:
		var color: Color = [TWILIGHT, VELVET, JADE, WINE, TWILIGHT][cloak]
		_mantle(Vector3(-2.8 + cloak * 1.1, 0, 0.066), color)
	for depth in [-2.8, -0.8, 1.7]:
		var trunk := Vector3(depth, 1.363, 1.078)
		for panel_index in 5:
			box(trunk + Vector3(0, 0.012, (panel_index - 2) * 0.206), Vector3(1.335, 0.058, 0.195), MAHOGANY.darkened(rng.randf_range(0.0, 0.22)), 0.018)
		for side in [-1, 1]:
			box(trunk + Vector3(0.43 * side, 0.057, 0), Vector3(0.117, 0.05, 1.081), LEAD, 0.012)
			box(trunk + Vector3(0.43 * side, -0.296, 0.534), Vector3(0.117, 0.712, 0.065), LEAD, 0.012)
			for bolt in [-1, 1]:
				shaft(trunk + Vector3(0.43 * side, 0.082, 0.39 * bolt), 0.038, 0.026, GOLD, 6)
		box(trunk + Vector3(0, -0.276, 0.548), Vector3(0.217, 0.221, 0.068), BRASS, 0.025)
	_letter(Vector3(1.716, 1.459, 0.943), 0.063, 1.027, true)
	tabletop = false
	frame = Transform3D.IDENTITY
	for column in [-7.726, -3.001, -1.086, 3.104]:
		_column(Vector3(column, 0, 18.182), 3.351, 0.49)
	for horizontal in [-5.3, 1.0]:
		frame = Transform3D(Basis(Vector3.UP, PI), Vector3(horizontal, 0, 18.44))
		_hanging(Vector3(0, 3.257, 0), 1.322, 1.82, VELVET)
		_sconce(Vector3(-1.921, 1.695, 0.428))
	frame = Transform3D.IDENTITY
	finish(hall, "TravelersBelongings")
