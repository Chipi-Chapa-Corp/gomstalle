extends "res://scripts/art/tracery_detail.gd"

const LEATHERS := [WINE, JADE, INDIGO, OAK, Color("a46635"), Color("563353"), Color("255170"), Color("762a24")]
const WICK := Color("ffbf67")
const VELLUM := Color("d7ac74")

var library := Node3D.new()
var aureole := ShaderMaterial.new()
var contact := ShaderMaterial.new()

func _plane(title: String, center: Vector3, size: Vector2, style: ShaderMaterial) -> void:
	var mesh := QuadMesh.new()
	if style == contact:
		mesh.orientation = PlaneMesh.FACE_Y
	mesh.size = size
	mesh.material = style
	var plane := MeshInstance3D.new()
	plane.name = title
	plane.mesh = mesh
	plane.transform = frame * Transform3D(Basis.IDENTITY, center)
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	library.add_child(plane, true)

func _turned(center: Vector3, profile: PackedVector2Array, tint: Color, sides: int = 12) -> void:
	for level in range(1, profile.size()):
		var bottom := profile[level - 1]
		var top := profile[level]
		var middle := center + Vector3.UP * ((top.y + bottom.y) * 0.5)
		shaft(middle, bottom.x, top.y - bottom.y, tint, sides, top.x)

func _seal(center: Vector3, radius: float, color: Color) -> void:
	var original := frame
	frame *= Transform3D(Basis(Vector3.RIGHT, PI / 2.0), center)
	ring(Vector3.ZERO, radius, 0.12 * radius, color, 12)
	star(Vector3.UP * 0.002, radius * 0.85, radius * 0.36, color, 4)
	frame = original

func _binding(width: float, height: float, depth: float, hide: Color, loose: bool) -> void:
	var board := width * 0.5
	var bevel := minf(0.018, width * 0.13)
	if loose:
		box(Vector3(0, height / 2.0, -depth * 0.5), Vector3(width - 0.026, height - 0.046, depth - 0.038), VELLUM, 0.009)
		for side in [-1, 1]:
			var edge: float = (board - 0.009) * side
			box(Vector3(edge, height / 2.0, -depth * 0.5), Vector3(0.018, height, depth), hide, 0.006)
			for end in [0.038, height - 0.038]:
				box(Vector3(edge, end, -depth + 0.046), Vector3(0.021, 0.066, 0.09), BRASS, 0.006)
		for leaf in 3:
			var offset := width * (leaf - 1) * 0.19
			box(Vector3(offset, height - 0.022, -depth * 0.51), Vector3(0.002, 0.003, depth - 0.082), OAK)
	else:
		box(Vector3(0, height * 0.5, -depth * 0.5), Vector3(width, height, depth), hide.darkened(0.15), bevel)
	var left := Vector3(-board + bevel, 0, 0.012)
	var right := Vector3(board - bevel, 0, 0.012)
	var up := Vector3.UP * height
	face([left, right, right + up, left + up], hide)
	for side in [-1, 1]:
		var hinge := Vector3(side * board, 0, -bevel)
		var lip := right if side == 1 else left
		if side == 1:
			face([lip, hinge, hinge + up, lip + up], hide.lightened(0.06))
		else:
			face([hinge, lip, lip + up, hinge + up], hide.lightened(0.06))
	var border := GOLD if loose or rng.randf() > 0.48 else BRASS
	var style := rng.randi_range(0, 3)
	var bands := [[0.08, 0.66, 0.88], [0.06, 0.125, 0.88, 0.945], [0.2, 0.82], [0.067, 0.932]]
	var stops: Array = [0.074, 0.138, 0.70, 0.873, 0.936] if loose else bands[style]
	for fraction in stops:
		var center := Vector3(0, height * fraction, 0.007)
		box(center, Vector3(width + 0.003, height * 0.028, 0.029), hide.darkened(0.26), 0.006)
		box(center + Vector3.BACK * 0.016, Vector3(width - 0.009, height * 0.011, 0.004), border)
	if style != 3 or loose:
		var label := Vector3(0, height * (0.77 if style == 0 or loose else 0.61), 0.014)
		box(label, Vector3(width * 0.74, height * 0.109, 0.006), LEAD if hide != INDIGO else WINE)
		for line in [-1, 0, 1]:
			box(label + Vector3(0, height * line * 0.023, 0.004), Vector3(width * rng.randf_range(0.29, 0.57), 0.006, 0.004), border)
	if loose or style == 0:
		_seal(Vector3(0, height * 0.42, 0.016), width * 0.31, border)

func _folio(at: Vector3, yaw: float, size: Vector3, hide: Color) -> void:
	var original := frame
	frame *= Transform3D(Basis(Vector3.UP, yaw), at)
	if yaw > PI * 0.5:
		for leaf in 5:
			var lift := size.y * (0.22 + 0.14 * leaf)
			box(Vector3(0, lift, -size.z * 0.5 + 0.019), Vector3(size.x - 0.07, 0.004, 0.004), Color("926339"))
		var ribbon := Vector3(-size.x * 0.203, size.y * 0.67, -0.5 * size.z)
		box(ribbon, Vector3(0.049, 0.005, 0.099), WINE)
		box(ribbon + Vector3(0, -0.077, -0.046), Vector3(0.049, 0.154, 0.006), WINE)
		box(ribbon + Vector3(0, -0.131, -0.046), Vector3(0.051, 0.009, 0.009), GOLD)
	frame *= Transform3D(Basis(Vector3.BACK, PI / 2), size * 0.5)
	_binding(size.y, size.x, size.z, hide, true)
	frame = original

func _candlestick(at: Vector3, stand: float, height: float, radius: float) -> void:
	var original := frame
	frame *= Transform3D(Basis.IDENTITY, at)
	var foot := radius * 1.87
	_turned(Vector3.ZERO, [Vector2(foot, 0), Vector2(foot, 0.026), Vector2(foot * 0.78, 0.043),
		Vector2(radius * 0.57, stand * 0.29), Vector2(radius * 0.36, stand * 0.45),
		Vector2(radius * 0.36, stand * 0.69), Vector2(foot * 0.92, stand - 0.032), Vector2(foot, stand)], BRASS)
	for lift in [0.028, stand * 0.57, stand]:
		shaft(Vector3.UP * lift, radius * 0.69 if lift == stand * 0.57 else foot * 1.03, 0.014, GOLD, 12)
	var crown := Vector3.UP * (stand + height)
	shaft(crown - Vector3.UP * height * 0.5, radius * 1.05, height, VELLUM, 12, radius, 0.11)
	shaft(crown, radius * 1.06, 0.031, WICK, 12, radius * 0.88, 1.12)
	for drip in 6:
		var length := rng.randf_range(0.03, height * 0.73)
		var stem := crown + Vector3.BACK.rotated(Vector3.UP, drip * 1.07) * radius
		shaft(stem - Vector3.UP * length * 0.5, 0.008, length, PARCHMENT, 6, 0.017, 0.115)
	shaft(crown + Vector3.UP * 0.024, 0.005, 0.045, WALNUT, 5)
	var flame := crown + Vector3.UP * 0.057
	shaft(flame, 0.012, 0.045, Color("ffe6af"), 7, 0.028, 4.2)
	shaft(flame + Vector3.UP * 0.071, 0.028, 0.097, Color("ff9839"), 7, 0.002, 6.0)
	_plane("Nimbus", flame + Vector3(0, 0.03, -0.035), Vector2.ONE * 0.94, aureole)
	frame = original

func _silk(center: Vector3) -> void:
	var original := frame
	frame *= Transform3D(Basis(Vector3.UP, -0.674), center)
	var previous := PackedVector3Array()
	for column in 33:
		var offset := (column - 16) * 0.018
		var fold := sin(offset * 38.0) * 0.017 + cos(offset * 67.0) * 0.012
		var radius := sqrt(0.923 * 0.923 - offset * offset)
		var drop := 0.379 + 0.55 * absf(offset) + 0.42 * fold
		var strip := PackedVector3Array()
		for lift in [drop, drop + 0.021, drop + 0.033, drop + 0.047, drop + 0.074, 0.838, 0.908]:
			strip.append(Vector3(offset, lift, radius + fold * (1.0 - lift)))
		strip.append(Vector3(offset, 0.933, radius - 0.044))
		strip.append(Vector3(offset, 0.932, 0.31))
		if column:
			for step in range(1, strip.size()):
				var trim := step in [2, 4] or column in [2, 4, 29, 31]
				face([previous[step - 1], strip[step - 1], strip[step], previous[step]], GOLD if trim else Color("144250"))
		if column % 2 == 0:
			shaft(strip[0] - Vector3.UP * 0.031, 0.009, 0.065, BRASS, 5, 0.006)
		previous = strip
	frame *= Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.688, 0.935))
	_rosette(Vector3.ZERO, 0.168, 8, INDIGO, GOLD)
	frame = original

func _ivy(at: Vector3, direction: float, count: int) -> void:
	var point := at
	for index in count:
		var next := point + Vector3(direction + rng.randf_range(-0.066, 0.066), -0.091, rng.randf_range(-0.012, 0.012))
		rod(point, next, 0.008, Color("3b4523"), 4)
		var side := 1.0 if index % 2 == 0 else -1.0
		var size := rng.randf_range(0.83, 1.41) * (1.0 - float(index) * 0.47 / count)
		var tilt := Basis(Vector3.BACK, side * rng.randf_range(0.49, 1.35)).scaled(Vector3.ONE * size)
		var tip := point + tilt * Vector3(0, -0.174, 0.001)
		var vein := point + tilt * Vector3(0, -0.072, 0.032)
		var hue := Color("32715a").darkened(rng.randf_range(0.03, 0.37))
		for edge in [-1, 1]:
			var ear := point + tilt * Vector3(edge * 0.078, -0.014, -0.015)
			var lobe := point + tilt * Vector3(edge * 0.063, -0.087, -0.009)
			if edge == -1:
				face([point, ear, lobe, vein], hue)
				face([vein, lobe, tip], hue.lightened(0.12))
			else:
				face([point, vein, lobe, ear], hue.darkened(0.19))
				face([vein, tip, lobe], hue)
		point = next

func _curtain(at: Vector3) -> void:
	var previous := PackedVector3Array()
	var burgundy := Color("561537")
	for column in 39:
		var phase := column / 38.0
		var fold := 0.067 * sin(phase * TAU * 7.0) + 0.028 * cos(phase * TAU * 11.0)
		var strip := PackedVector3Array()
		for lift in [0.184, 0.236, 0.258, 0.281, 0.34, 0.75, 1.25, 1.58, 1.608, 1.683, 1.714, 1.853, 2.25, 2.78, 3.3, 3.72, 4.65]:
			var flare := pow(absf(lift - 1.656), 1.31)
			var offset := (phase - 0.5) * (0.214 + 0.327 * flare)
			var sweep := maxf(0.0, lift - 2.29) * 0.265
			var hem := fold * maxf(0.0, 1.36 - lift)
			strip.append(at + Vector3(offset + sweep, lift + hem, fold + 0.117 * sin(lift * 1.76)))
		if column:
			for row in range(1, strip.size()):
				var border := row in [2, 4, 8, 10] or column in [2, 4, 35, 37]
				var tint := BRASS if border else OAK if row == 9 else burgundy
				face([previous[row - 1], strip[row - 1], strip[row], previous[row]], tint)
		previous = strip
	_seal(at + Vector3(0, 1.649, 0.133), 0.092, GOLD)
	finish(library, "Velvet")

func _inkwell(at: Vector3) -> void:
	var original := frame
	frame *= Transform3D(Basis.IDENTITY, at)
	_turned(Vector3.ZERO, [Vector2(0.107, 0), Vector2(0.125, 0.03), Vector2(0.13, 0.113),
		Vector2(0.073, 0.172), Vector2(0.066, 0.211)], Color("154353"), 8)
	shaft(Vector3.UP * 0.026, 0.127, 0.027, BRASS)
	shaft(Vector3.UP * 0.2, 0.083, 0.036, GOLD)
	shaft(Vector3.UP * 0.221, 0.061, 0.013, LEAD)
	_seal(Vector3(0, 0.095, 0.122), 0.054, GOLD)
	var previous := Vector3.UP * 0.21
	for index in 14:
		var progress := (index + 1.0) / 14.0
		var stem := Vector3(0.31 * progress * progress, 0.21 + 0.679 * progress, -0.14 * progress)
		rod(previous, stem, 0.007, GOLD, 5)
		if index > 2:
			var width := 0.098 * sin(PI * (index - 2) / 12.0)
			var plume := Color("518087").lerp(PARCHMENT, progress)
			for side in [-1, 1]:
				var vane := Vector3(width * side, 0.084 - side * width * 0.51, 0.024)
				var start := previous + vane
				var end := stem + vane - Vector3.UP * (0.023 if index % 4 == 2 else 0.003)
				if side > 0:
					face([previous, start, end, stem], plume.darkened(0.25))
				else:
					face([previous, stem, end, start], plume, 0.164)
		previous = stem
	frame = original
