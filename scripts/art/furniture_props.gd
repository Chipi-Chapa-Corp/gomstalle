extends "res://scripts/art/build_gatehouse.gd"

const LACQUER := Color("431e27")
const CORD := Color("d59254")
const DAMASK := Color("892942")
const FRINGE := Color("e6ad58")
const IVORY := Color("ffe6ad")
const LEAF := Color("538065")
const PEACOCK := Color("226363")
const PORT := Color("54182f")
const SHADOW := Color("201520")

func _seal(center: Vector3, radius: float, hue: Color, points: int = 4) -> void:
	var saved := frame
	frame *= Transform3D(FRONT, center)
	if radius < 0.07:
		shaft(Vector3.ZERO, radius, 0.036, BRASS, 6, radius * 0.58)
	else:
		shaft(Vector3.ZERO, radius, 0.036, BRASS, 10, radius * 0.91)
		shaft(Vector3.UP * 0.022, radius * 0.79, 0.018, hue, 10)
		star(Vector3.UP * 0.033, radius * 0.74, radius * 0.31, GOLD, points, 0.11)
	frame = saved

func _crown_rail(width: float, height: float, dye: Color) -> void:
	var half := width * 0.5
	var seat := frame
	for side: int in [-1, 1]:
		var pillar := Vector3((half - 0.044) * side, 0, 0)
		shaft(pillar + Vector3.UP * height * 0.46, 0.058, height * 0.92, MAHOGANY)
		for lift: float in [0.12, 0.78, 0.91]:
			shaft(pillar + Vector3.UP * lift * height, 0.067, 0.035, BRASS)
		shaft(pillar + Vector3.UP * height * 0.97, 0.055, height * 0.09, GOLD, 6, 0.009)
	for direction: int in [0, 1]:
		frame = seat * Transform3D(Basis(Vector3.UP, PI * direction), Vector3.ZERO)
		var outline := PackedVector2Array([Vector2(-half + 0.065, 0.058), Vector2(half - 0.065, 0.058),
			Vector2(half - 0.065, height * 0.78), Vector2(half * 0.45, height * 0.91),
			Vector2(0, height), Vector2(-half * 0.45, height * 0.91), Vector2(-half + 0.065, height * 0.78)])
		panel(outline, 0.071, 0.084, LACQUER, 0.018)
		for index in outline.size():
			var point := outline[index]
			var next := outline[(index + 1) % outline.size()]
			rod(Vector3(point.x, point.y, 0.077), Vector3(next.x, next.y, 0.077), 0.015, BRASS, 5)
		for index in outline.size():
			outline[index] = outline[index].lerp(Vector2(0, height * 0.5), 0.135)
		panel(outline, 0.099, 0.032, dye if direction == 0 else MAHOGANY, 0.024)
		for side: int in [-1, 1]:
			for row in 4:
				var nail := Vector3(side * (half - 0.142), height * (0.25 + 0.14 * row), 0.098)
				rod(nail, nail + Vector3.BACK * 0.012, 0.016, FRINGE)
		_seal(Vector3(0, height * 0.66, 0.11), width * 0.165, dye.darkened(0.39))
		_seal(Vector3(0, height * 0.33, 0.11), width * 0.054, BRASS)
	frame = seat

func _chair() -> ArrayMesh:
	tabletop = true
	frame = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			var foot := Vector3(side * 0.279, 0, end * 0.261)
			shaft(foot + Vector3.UP * 0.036, 0.061, 0.072, BRASS, 8, 0.054)
			shaft(foot + Vector3.UP * 0.20, 0.045, 0.28, MAHOGANY, 8, 0.071)
			shaft(foot + Vector3.UP * 0.292, 0.075, 0.049, BRASS)
		box(Vector3(0.279 * side, 0.153, 0), Vector3(0.05, 0.058, 0.54), OAK)
		box(Vector3(0, 0.341, 0.264 * side), Vector3(0.64, 0.104, 0.107), MAHOGANY, 0.019)
	box(Vector3(0, 0.397, 0), Vector3(0.735, 0.089, 0.734), LACQUER, 0.024)
	box(Vector3(0, 0.434, 0), Vector3(0.744, 0.022, 0.741), BRASS)
	box(Vector3(0, 0.466, 0.066), Vector3(0.69, 0.069, 0.596), DAMASK, 0.024)
	for nail in 7:
		shaft(Vector3((nail - 3) * 0.09, 0.502, 0.319), 0.014, 0.009, GOLD, 6)
	frame = frame.translated_local(Vector3(0, 0.42, -0.231))
	_crown_rail(0.71, 0.793, DAMASK)
	surface.index()
	surface.set_material(material)
	var mesh := surface.commit()
	surface.clear()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	frame = Transform3D.IDENTITY
	return mesh

func _desk(origin: Vector3, width: float, depth: float, dye: Color) -> void:
	var saved := frame
	frame *= Transform3D(Basis.IDENTITY, origin)
	var top := frame
	var half := width * 0.5
	var reach := depth * 0.5
	for side: int in [-1, 1]:
		frame = top * Transform3D(Basis(Vector3.UP, 0 if side > 0 else PI), Vector3.ZERO)
		box(Vector3(0, -0.17, reach - 0.012), Vector3(width + 0.035, 0.104, 0.097), LACQUER, 0.017)
		box(Vector3(0, -0.119, reach + 0.026), Vector3(width + 0.07, 0.024, 0.041), BRASS)
		box(Vector3(0, -0.045, reach - 0.008), Vector3(width + 0.038, 0.099, 0.074), MAHOGANY, 0.016)
		box(Vector3(half - 0.018, -0.074, 0), Vector3(0.084, 0.154, depth), OAK, 0.016)
		box(Vector3(half + 0.032, -0.107, 0), Vector3(0.027, 0.026, depth), BRASS)
		box(Vector3(half - 0.091, 0.005, 0), Vector3(0.018, 0.008, depth - 0.17), CORD)
		box(Vector3(0, 0.005, reach - 0.09), Vector3(width - 0.18, 0.008, 0.019), CORD)
		var drawers := maxi(1, roundi((width - 0.55) / 0.86))
		var span := (width - 0.52) / drawers
		for drawer in drawers:
			var center := Vector3((drawer + 0.5 - drawers * 0.5) * span, -0.331, reach - 0.092)
			box(center, Vector3(span - 0.014, 0.231, 0.172), WALNUT, 0.019)
			box(center + Vector3.BACK * 0.089, Vector3(span - 0.082, 0.183, 0.046), MAHOGANY, 0.021)
			box(center + Vector3.BACK * 0.113, Vector3(span - 0.158, 0.106, 0.027), dye, 0.01)
			_seal(center + Vector3.BACK * 0.137, 0.064, BRASS)
		for end: int in [-1, 1]:
			var corner := Vector3((half - 0.079) * end, -0.081, reach - 0.058)
			box(corner, Vector3(0.213, 0.188, 0.215), BRASS, 0.03)
			shaft(corner + Vector3.UP * 0.107, 0.047, 0.027, LEAD, 6, 0.033)
			var foot := Vector3(end * (half - 0.234), -origin.y, reach - 0.174)
			box(foot + Vector3.UP * 0.111, Vector3(0.276, 0.206, 0.24), LACQUER, 0.027)
			shaft(foot + Vector3.UP * 0.24, 0.141, 0.074, BRASS, 8, 0.106)
			shaft(foot + Vector3.UP * 0.461, 0.084, 0.401, MAHOGANY, 8, 0.139)
			shaft(foot + Vector3.UP * 0.619, 0.145, 0.048, BRASS)
			box(foot + Vector3.UP * 0.759, Vector3(0.266, 0.255, 0.267), OAK, 0.026)
	frame = top
	var planks := maxi(2, roundi(depth * 3.2))
	for section in range(1, planks):
		var seam := -reach + depth * section / planks
		box(Vector3(0, 0.003, seam), Vector3(width - 0.175, 0.006, 0.012), WALNUT)
	frame = saved

func _stool(origin: Vector3, dye: Color) -> void:
	var top := origin + Vector3.UP * 0.656
	shaft(top, 0.349, 0.072, LACQUER, 16, 0.362)
	shaft(top + Vector3.UP * 0.042, 0.362, 0.023, BRASS, 16)
	shaft(top + Vector3.UP * 0.082, 0.357, 0.061, dye, 16, 0.307)
	ring(top + Vector3.UP * 0.114, 0.266, 0.017, CORD, 16)
	star(top + Vector3.UP * 0.116, 0.176, 0.055, dye.lightened(0.19), 4)
	shaft(top + Vector3.UP * 0.122, 0.031, 0.016, GOLD)
	for side in 3:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, side * 2.1)
		var foot := origin + axis * 0.283
		shaft(foot + Vector3.UP * 0.093, 0.069, 0.098, BRASS, 8, 0.08)
		rod(top + axis * 0.205 + Vector3.DOWN * 0.146, top + axis * 0.226 + Vector3.DOWN * 0.209, 0.072, BRASS)

func _stack(at: Vector3, yaw: float, colors: Array, size: float = 1.0) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	for index in colors.size():
		_book(Vector3.UP * (0.217 * index), sin(float(index) * 2.52) * 0.173, colors[index])
	frame = saved

func _codex(at: Vector3, yaw: float, size: float) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	_ledger(Vector3.ZERO, 0)
	frame = saved

func _regalia(origin: Vector3, hue: Color, height: float) -> void:
	var saved := frame
	frame = Transform3D(Basis.IDENTITY, origin)
	shaft(Vector3.UP * 0.02, 0.306, 0.045, BRASS, 16, 0.342)
	shaft(Vector3.UP * 0.487, 0.35, 0.089, BRASS, 16, 0.29)
	shaft(Vector3.UP * 0.566, 0.291, 0.092, hue, 16, 0.201)
	shaft(Vector3.UP * 0.634, 0.164, 0.056, GOLD, 12, 0.099)
	for step in range(-4, 5):
		var angle := step * PI * 0.094
		var point := Vector3.BACK.rotated(Vector3.UP, angle)
		var next := point.rotated(Vector3.UP, PI * 0.094)
		var upper := Vector3.UP * 0.429
		var lower := Vector3.UP * 0.301
		face([point * 0.433 + lower, next * 0.433 + lower, next * 0.413 + upper, point * 0.413 + upper], SHADOW)
		rod(point * 0.433 + lower, next * 0.433 + lower, 0.018, BRASS, 4)
		rod(point * 0.413 + upper, next * 0.413 + upper, 0.02, GOLD, 4)
	_seal(Vector3(0, 0.461, 0.418), 0.104, hue)
	for side: int in [-1, 1]:
		rod(Vector3(side * 0.373, 0.311, 0.129), Vector3(side * 0.297, 0.09, 0.143), 0.032, BRASS, 6)
	var previous := Vector3.UP * 0.633
	for step in 7:
		var angle := (step + 1) * 0.371
		var point := Vector3(0, 0.633 + sin(angle) * height, (cos(angle) - 1.0) * 0.31)
		var width := 0.037 + sin(angle) * 0.053
		rod(previous, point, width, hue.lightened(0.074 * sin(angle)), 6)
		previous = point
	frame = saved

func _bouquet(origin: Vector3, hue: Color, scale: float = 1.0) -> void:
	var saved := frame
	frame *= Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale), origin)
	shaft(Vector3.UP * 0.051, 0.147, 0.102, BRASS, 10, 0.124)
	shaft(Vector3.UP * 0.17, 0.124, 0.155, TWILIGHT, 10, 0.198)
	shaft(Vector3.UP * 0.31, 0.198, 0.133, PEACOCK, 10, 0.093)
	shaft(Vector3.UP * 0.247, 0.208, 0.029, BRASS, 10)
	shaft(Vector3.UP * 0.395, 0.093, 0.085, GOLD, 10, 0.129)
	for index in 9:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, 2.4 * index)
		var side := axis.cross(Vector3.UP)
		var stem := Vector3.UP * 0.411
		var flower := stem + axis * (0.284 - 0.026 * index) + Vector3.UP * (0.194 + 0.046 * index)
		var leaf := stem + axis * (0.353 + 0.124 * sin(index * 2.8)) + Vector3.UP * (0.071 + 0.034 * index)
		var mid := stem.lerp(leaf, 0.54) + Vector3.UP * 0.117
		var edge := mid - Vector3.UP * 0.032
		face([stem, edge - side * 0.082, leaf, mid], LEAF.darkened(0.2))
		face([stem, mid, leaf, edge + side * 0.082], LEAF)
		rod(stem, flower, 0.013, LEAF, 4)
		var petal := hue if index % 4 else IVORY
		shaft(flower, 0.041, 0.114, petal.darkened(0.25), 6, 0.104)
		shaft(flower + Vector3.UP * 0.073, 0.093, 0.055, petal, 7, 0.054)
		shaft(flower + Vector3.UP * 0.105, 0.032, 0.03, GOLD, 5)
	frame = saved
