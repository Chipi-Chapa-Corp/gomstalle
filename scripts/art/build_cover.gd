extends "res://scripts/art/passage_props.gd"

const STAVES := 14
const CHESTNUT := Color("995939")
const HONEY := Color("bd8251")
const RED_OAK := Color("9b5140")
const CINNAMON := Color("784732")
const VELVET := Color("9e2542")
const BLUE := Color("35548b")
const GREEN := Color("147967")
const PITCH := Color("341d20")

var cargo := Node3D.new()
var stack := StaticBody3D.new()
var contact := ShaderMaterial.new()
var bounds: Array[AABB] = []

func _initialize() -> void:
	await process_frame
	material.shader = preload("res://assets/castle/cover/cooperage.gdshader")
	contact.shader = preload("res://assets/castle/cover/contact.gdshader")
	contact.render_priority = 1
	cargo.name = "CastleCover"
	rng.seed = 6345
	_library()
	_gatehouse()
	_laboratory()
	_stores()
	stack.free()
	cargo.set_meta("furniture_bounds", bounds)
	var triangles := 0
	for node in cargo.find_children("*", "", true, false):
		node.owner = cargo
		if node is MeshInstance3D:
			for section in node.mesh.get_surface_count():
				triangles += node.mesh.surface_get_array_index_len(section) / 3
	var scene := PackedScene.new()
	var result := scene.pack(cargo)
	if result == OK:
		result = ResourceSaver.save(scene, "res://assets/castle/cover/stores.scn", ResourceSaver.FLAG_COMPRESS)
	print("Castle cover ", triangles, " triangles in ", cargo.get_child_count(), " clusters. ", error_string(result))
	cargo.free()
	await root.get_node("CastleAudio").shutdown()
	quit(result)

func _place(title: String, horizontal: float, depth: float, turn: float) -> void:
	stack.name = title
	stack.collision_layer = 1
	stack.collision_mask = 0
	stack.position = Vector3(horizontal, 0.035, depth)
	stack.rotation.y = turn
	var freight := finish(stack, "Freight", 35.0)
	var shadows := SurfaceTool.new()
	shadows.begin(Mesh.PRIMITIVE_TRIANGLES)
	shadows.set_material(contact)
	for obstacle: CollisionShape3D in stack.find_children("*", "CollisionShape3D", true, false):
		var shape := obstacle.shape
		if shape is CylinderShape3D:
			obstacle.rotation.y = -turn
		bounds.append(stack.transform * obstacle.transform * shape.get_debug_mesh().get_aabb())
		var half: Vector2 = Vector2(shape.size.x, shape.size.z) * 0.5 if shape is BoxShape3D else Vector2.ONE * shape.radius * 0.86
		var shorter := minf(half.x, half.y)
		var corner := 0.095 if shape is BoxShape3D else shorter
		shadows.set_color(Color(shorter - corner, corner, 0.0))
		for offset: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var point := offset * (half + Vector2.ONE * 0.36)
			shadows.set_uv(offset * (shorter + 0.36))
			shadows.add_vertex(obstacle.transform * Vector3(point.x, 0.031 - obstacle.position.y, point.y) - freight.position)
	shadows.index()
	shadows.commit(freight.mesh)
	cargo.add_child(stack)
	stack = StaticBody3D.new()

func _solid(shape: Shape3D, height: float) -> void:
	var obstacle := CollisionShape3D.new()
	obstacle.shape = shape
	obstacle.transform = frame.translated_local(Vector3.UP * height * 0.5)
	stack.add_child(obstacle, true)

func _block(size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_solid(shape, size.y)

func _lamp(at: Vector3) -> void:
	_hand_lamp(at)
	var light := OmniLight3D.new()
	light.position = frame * (at + Vector3.UP * 0.39)
	light.light_bake_mode = Light3D.BAKE_DISABLED
	light.light_color = AMBER
	light.light_energy = 1.49
	light.omni_range = 4.1
	light.omni_attenuation = 0.86
	light.distance_fade_enabled = true
	light.distance_fade_begin = 26
	light.distance_fade_length = 9
	stack.add_child(light, true)

func _timber(points: PackedVector3Array, tint: Color, grain: Vector2, variation: float) -> void:
	var normal := (points[1] - points[0]).cross(points[2] - points[0]).normalized()
	surface.set_normal(frame.basis * normal)
	surface.set_color(tint.srgb_to_linear())
	for index in range(2, points.size()):
		for corner: int in [0, index, index - 1]:
			var vertex := points[corner]
			var local := Vector2(vertex.x, vertex.y)
			surface.set_uv(Vector2(4.0 + local.cross(grain) + variation, local.dot(grain) + variation))
			surface.add_vertex(frame * vertex)

func _plank(outline: PackedVector2Array, front: float, tint: Color, grain: Vector2, bevel := 0.011) -> void:
	var lip := PackedVector3Array()
	var rim := PackedVector3Array()
	var base := PackedVector3Array()
	for index in outline.size():
		var point := outline[index]
		var inset := point + bevel * (point.direction_to(outline[index - 1]) + point.direction_to(outline[(index + 1) % outline.size()]))
		lip.append(Vector3(inset.x, inset.y, front))
		rim.append(Vector3(point.x, point.y, front - bevel))
		base.append(Vector3(point.x, point.y, front - 0.055))
	_timber(lip, tint, grain, rng.randf())
	for index in outline.size():
		face([rim[index - 1], rim[index], lip[index], lip[index - 1]], tint.lightened(0.17))
		face([base[index - 1], base[index], rim[index], rim[index - 1]], tint.darkened(0.3))

func _board(low: Vector2, high: Vector2, front: float, tint: Color) -> void:
	var grain := Vector2.RIGHT if high.x - low.x > high.y - low.y else Vector2.DOWN
	_plank([low, Vector2(high.x, low.y), high, Vector2(low.x, high.y)], front, tint, grain)

func _skids(width: float, depth: float, offset: float) -> void:
	var half := width * 0.5
	frame = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0, offset))
	for index in 9:
		var start := (index / 9.0 - 0.5) * depth
		var end := start + depth / 9.0 - 0.018
		var edge := half - rng.randf_range(0.0, 0.046)
		_board(Vector2(-edge, start), Vector2(edge, end), 0.025, CHESTNUT.darkened(rng.randf_range(0.05, 0.21)))
		for side: int in [-1, 1]:
			var nail := Vector3((half - 0.117) * side, 0.5 * (start + end), 0.025)
			rod(nail, nail + Vector3.BACK * 0.008, 0.024, IRON, 6)
	frame = Transform3D.IDENTITY

func _crate_side(width: float, height: float, oak: Color, crossed: bool) -> void:
	var rim := width * 0.119
	var half := Vector2(width, height) * 0.5
	var inset := half - Vector2.ONE * rim
	for index in 5:
		var left := -inset.x + inset.x * 0.4 * index
		_board(Vector2(left + 0.004, -inset.y), Vector2(left + inset.x * 0.4 - 0.004, inset.y), -0.051, oak.darkened(rng.randf_range(0.07, 0.25)))
	var cut := Vector2(rim * 0.7, rim * 0.7 * inset.y / inset.x)
	var rise := Vector2(0, cut.y)
	var run := Vector2(cut.x, 0)
	var corner := Vector2(inset.x, -inset.y)
	if crossed:
		for side in 2:
			_plank([-cut, corner - run, corner, corner + rise, cut], -0.019, oak, corner.normalized())
			frame *= Transform3D(Basis(Vector3.BACK, PI), Vector3.ZERO)
	_plank([-inset + rise, -inset, -inset + run, inset - rise, inset, inset - run], -0.015, oak.lightened(0.06), inset.normalized())
	for side in 2:
		_board(Vector2(-half.x, inset.y), half, 0.0, oak.lightened(0.08))
		_board(Vector2(inset.x, -inset.y), Vector2(half.x, inset.y), 0.0, oak)
		for direction in [-1, 1]:
			var anchor := Vector2(direction * (half.x - 0.5 * rim), half.y - 0.5 * rim)
			var plate := PackedVector2Array()
			for point: Vector2 in [Vector2(-1.28, 0.59), Vector2(-1.28, -0.19), Vector2(-0.15, -1.28), Vector2(0.59, -1.28), Vector2(0.59, 0.59)]:
				plate.append(anchor + point * Vector2(direction, 1) * rim)
			if direction < 0:
				plate.reverse()
			panel(plate, 0.012, 0.021, IRON, 0.006)
			for offset in [Vector2(-0.72 * direction, 0.04), Vector2(0.04, -0.67)]:
				var nail: Vector2 = anchor + offset * rim
				rod(Vector3(nail.x, nail.y, 0.012), Vector3(nail.x, nail.y, 0.028), rim * 0.164, BRASS, 6)
		frame *= Transform3D(Basis(Vector3.BACK, PI), Vector3.ZERO)

func _crate(horizontal: float, depth: float, width: float, height: float, yaw: float, oak: Color = CHESTNUT) -> void:
	var origin := Transform3D(Basis(Vector3.UP, yaw), Vector3(horizontal, 0, depth))
	frame = origin
	var size := Vector3(width, height, width)
	_block(size)
	box(Vector3.UP * height * 0.5, size - Vector3.ONE * 0.14, PITCH)
	for side in 4:
		frame = origin * Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3.UP * height * 0.5)
		frame = frame.translated_local(Vector3.BACK * width * 0.5)
		_crate_side(width, height, oak, false)
	frame = origin * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.UP * height)
	_crate_side(width, width, oak, true)
	frame = origin.translated_local(Vector3.UP * (height + 0.005))

func _belly(radius: float, level: float) -> float:
	return radius * (1.0 - 0.71 * (level - 0.5) * (level - 0.5))

func _stave(radius: float, height: float, oak: Color) -> void:
	var grain := rng.randf()
	var span := tan(PI / STAVES)
	var previous := PackedVector3Array()
	for level in [0.0, 0.12, 0.30, 0.52, 0.71, 0.88, 1.0]:
		var distance := _belly(radius, level)
		var half := distance * span
		var row := PackedVector3Array()
		for lateral in [-1.0, -0.9, 0.9, 1.0]:
			row.append(Vector3(half * lateral, level * height, distance - (0.023 if absf(lateral) == 1.0 else 0.0)))
		if previous:
			_timber([previous[1], previous[2], row[2], row[1]], oak, Vector2.DOWN, grain)
			face([previous[0], previous[1], row[1], row[0]], oak.lightened(0.13))
			face([previous[2], previous[3], row[3], row[2]], oak.darkened(0.38))
		previous = row
	var left := previous[1]
	var right := previous[2]
	var inner_left := left + Vector3.FORWARD * 0.045
	var inner_right := right + Vector3.FORWARD * 0.045
	face([left, right, inner_right, inner_left], oak.lightened(0.2))
	face([inner_left, inner_right, inner_right + Vector3.DOWN * 0.09, inner_left + Vector3.DOWN * 0.09], oak.darkened(0.24))

func _hoop(radius: float, height: float, middle: float, buckle: bool) -> void:
	var span := tan(PI / STAVES)
	var previous := PackedVector3Array()
	for profile: Vector2 in [Vector2(-0.055, -0.009), Vector2(-0.049, 0.026), Vector2(-0.038, 0.039), Vector2(0.038, 0.039), Vector2(0.049, 0.026), Vector2(0.054, -0.009)]:
		var elevation := middle * height + profile.x
		var distance := _belly(radius, elevation / height) + profile.y
		var left := Vector3(-distance * span, elevation, distance)
		var right := Vector3(distance * span, elevation, distance)
		if previous:
			var tint := IRON
			if profile.x > 0.038 or profile.x < 0:
				tint = Color("78828d") if profile.x > 0 and profile.y > 0 else SHADE
			face([previous[0], previous[1], right, left], tint)
		previous = [left, right]
	if buckle:
		var center := Vector3(0, height * middle, _belly(radius, middle) + 0.038)
		box(center, Vector3(0.111, 0.104, 0.019), IRON, 0.007)
		rod(center + Vector3.BACK * 0.01, center + Vector3.BACK * 0.026, 0.022, BRASS, 6)

func _cask(horizontal: float, depth: float, radius: float, height: float, oak: Color = CHESTNUT) -> void:
	frame = Transform3D(Basis(Vector3.UP, rng.randf_range(-0.9, 0.9)), Vector3(horizontal, 0, depth))
	var shape := CylinderShape3D.new()
	shape.height = height
	shape.radius = radius + 0.033
	_solid(shape, height)
	_barrel(radius, height, oak)

func _barrel(radius: float, height: float, oak: Color) -> void:
	var origin := frame
	var crown := _belly(radius, 1.0)
	shaft(Vector3.UP * (0.5 * height - 0.033), crown * 0.993, height - 0.066, PITCH, STAVES)
	for index in STAVES:
		frame = origin * Transform3D(Basis(Vector3.UP, TAU * index / STAVES), Vector3.ZERO)
		_stave(radius, height + rng.randf_range(-0.007, 0.009), oak.darkened(rng.randf_range(0.0, 0.21)))
		for level in [0.115, 0.52, 0.878]:
			_hoop(radius, height, level, index % 4 == 0)
	frame = origin * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * (height - 0.043))
	var lid := crown - 0.039
	for plank in 5:
		var edge := PackedVector2Array()
		for side in [-1, 1]:
			for sample in 5:
				var progress := (plank + (sample if side == -1 else 4 - sample) * 0.25) / 5.0
				var lateral := lerpf(-lid, lid, progress)
				var along := sqrt(maxf(0, lid * lid - lateral * lateral))
				if along > 0 or side == -1:
					edge.append(Vector2(lateral, side * along))
		_plank(edge, 0.0, oak.darkened(rng.randf_range(0.02, 0.16)), Vector2.DOWN, 0.008)
	frame = origin.translated_local(Vector3.UP * (height - 0.041))
	var bung := Vector3(lid * 0.4, 0.0, -lid * 0.35)
	shaft(bung, 0.058, 0.011, PITCH, 10)
	shaft(bung + Vector3.UP * 0.01, 0.041, 0.018, HONEY, 9)
	if oak == RED_OAK:
		var mark := Vector3(-0.079, 0.003, 0.031)
		ring(mark, 0.146, 0.016, WALNUT, 16)
		star(mark, 0.114, 0.048, WALNUT, 6)

func _drape(width: float, hue: Color) -> void:
	var sections := [
		Vector2(-0.74, 0.014), Vector2(-0.62, 0.038), Vector2(-0.35, 0.03), Vector2(-0.035, 0.036),
		Vector2(0.026, 0.023), Vector2(0.052, -0.033), Vector2(0.054, -0.24), Vector2(0.065, -0.317),
		Vector2(0.07, -0.341), Vector2(0.072, -0.36), Vector2(0.075, -0.373), Vector2(0.081, -0.407)
	]
	var previous := PackedVector3Array()
	for index in sections.size():
		var rail: Vector2 = sections[index]
		var drop := clampf(-rail.y * 3.0, 0.0, 1.0)
		var row := PackedVector3Array()
		for seam in 21:
			var wave := sin(seam * 1.43) + 0.48 * sin(seam * 1.9 + drop)
			var point := Vector3((seam - 10) * 0.029, rail.y, width * 0.5 + rail.x)
			point.y += 0.009 * wave + drop * (0.017 * sin(seam * 0.4) + seam * 0.003)
			point.z += drop * 0.031 * wave
			row.append(point)
		if previous:
			for seam in 20:
				var border := index in [8, 10] or seam in [1, 18]
				var tint := GOLD if border else hue.lightened(0.037 * (1.0 + sin(seam * 1.43)))
				face([previous[seam], row[seam], row[seam + 1], previous[seam + 1]], tint)
		previous = row
	for tuft in 11:
		var start := previous[tuft * 2]
		rod(start, start + Vector3(0, -0.044, 0.009), 0.012, BRASS, 5)
	frame = frame.translated_local(Vector3.UP * 0.041)

func _dispatches() -> void:
	frame *= Transform3D(Basis(Vector3.UP, 0.2), Vector3(-0.014, 0, 0.058))
	box(Vector3.ZERO, Vector3(0.426, 0.022, 0.295), PARCHMENT)
	for side in [-1, 1]:
		rod(Vector3(side * 0.209, 0.013, -0.145), Vector3(0, 0.013, 0.056), 0.006, COPPER, 4)
	shaft(Vector3(0, 0.026, 0.051), 0.057, 0.024, VELVET, 10)
	star(Vector3(0, 0.039, 0.051), 0.042, 0.018, GOLD, 5)
	_scroll(Vector3(-0.078, 0, -0.24), -0.12, 0.66)
	_scroll(Vector3(0.062, 0.017, -0.116), -0.04, 0.65)

func _library() -> void:
	_cask(-0.49, -0.56, 0.395, 1.28, HONEY)
	_cask(-0.55, 0.43, 0.414, 1.11)
	_cask(0.45, -1.08, 0.386, 1.07, CINNAMON)
	_crate(0.44, -0.04, 0.96, 1.24, -0.055)
	_crate(0.35, 0.95, 0.814, 0.88, 0.093, RED_OAK)
	_drape(0.814, BLUE)
	_dispatches()
	_place("Bindings", -30.29, -2.135, -0.07)
	_crate(-0.33, 0, 1.065, 1.15, 0.07, HONEY)
	_scroll(Vector3(-0.031, 0, -0.16), -0.59, 0.86)
	_scroll(Vector3(0.014, 0, 0.095), -0.36, 0.79)
	_cask(0.795, 0.196, 0.421, 0.935)
	_place("Cartography", -21.74, 1.965, 0.34)

func _customs_desk() -> void:
	_mat(Vector3(0.062, 0, -0.112), 2.454, 3.064, Color("236666"))
	frame = Transform3D(Basis(Vector3.UP, -0.074), Vector3(0.28, 0, -0.73))
	_block(Vector3(1.225, 1.166, 1.944))
	frame *= Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)
	var desk := frame
	box(Vector3.UP * 0.557, Vector3(1.824, 1.112, 1.117), WALNUT, 0.02)
	for direction: int in [-1, 1]:
		frame = desk * Transform3D(Basis(Vector3.UP, 0.0 if direction > 0 else PI), Vector3.ZERO)
		for index in 9:
			var left := -0.892 + index * 0.198
			_board(Vector2(left, 0.139), Vector2(left + 0.195, 1.048), 0.568, CINNAMON.darkened(rng.randf_range(0, 0.23)))
		for offset: float in [-0.863, -0.29, 0.29, 0.863]:
			box(Vector3(offset, 0.581, 0.568), Vector3(0.1, 0.828, 0.063), OAK, 0.013)
			for elevation: float in [0.226, 0.961]:
				box(Vector3(offset, elevation, 0.583), Vector3(0.146, 0.078, 0.048), BRASS, 0.009)
		var front := frame
		frame *= Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)
		_board(Vector2(-0.549, 0.173), Vector2(0.549, 1.027), 0.914, CHESTNUT)
		box(Vector3(0, 0.303, 0.92), Vector3(1.073, 0.085, 0.041), BRASS, 0.009)
		frame = front * Transform3D(FACE_FRONT, Vector3(-0.563, 0.58, 0.597))
		_seal(Vector3.ZERO, 0.185, GREEN)
	frame = desk
	for elevation: float in [0.121, 1.051]:
		box(Vector3.UP * elevation, Vector3(1.918, 0.155, 1.205), OAK, 0.027)
		box(Vector3.UP * (elevation + 0.026), Vector3(1.923, 0.033, 1.212), BRASS)
	frame *= Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.UP * 1.166)
	for index in 5:
		var edge := index * 0.245 - 0.6125
		_board(Vector2(-0.972, edge), Vector2(0.972, edge + 0.243), 0.0, CHESTNUT.lightened(rng.randf_range(0.0, 0.144)))
	var top := desk.translated_local(Vector3.UP * 1.167)
	frame = top.translated_local(Vector3(-0.464, 0, 0))
	_drape(1.225, VELVET)
	_letter(Vector3(0, 0.016, 0.236), 0.12, 0.864, true)
	_scroll(Vector3(0.012, 0.009, -0.131), -0.065, 0.795)
	frame = top
	_balance(Vector3(0.396, 0, -0.03))
	_lamp(Vector3(-0.734, 0, -0.39))
	_cask(-0.875, -0.413, 0.364, 1.195, RED_OAK)
	_plume(Vector3(-0.064, 0.0, 0.007))
	_cask(-0.496, 0.651, 0.419, 0.964, HONEY)
	_rope(Vector3.UP * 0.033, 0.273)
	_cask(0.607, 0.736, 0.389, 1.075)
	frame = Transform3D(Basis(Vector3.UP, -0.327), Vector3(1.103, 0.034, -0.179))
	_letter(Vector3.ZERO, 0.617, 0.714, false)
	_letter(Vector3(0.06, 0.005, -0.204), 0.17, 0.681, true)
	_place("LettersOfPassage", -6.32, -1.92, 0.29)

func _handcart() -> void:
	frame = Transform3D.IDENTITY
	_block(Vector3(2.336, 1.052, 1.51))
	box(Vector3.UP * 0.484, Vector3(2.341, 0.161, 1.239), CINNAMON, 0.019)
	for direction: int in [-1, 1]:
		frame = Transform3D(Basis(Vector3.UP, 0.0 if direction > 0 else PI), Vector3.ZERO)
		for board in 3:
			var level := 0.544 + 0.15 * board
			_board(Vector2(-1.154, level), Vector2(1.154, level + 0.142), 0.621, HONEY if board == 2 else CHESTNUT)
		box(Vector3(0, 1.001, 0.666), Vector3(2.358, 0.101, 0.18), CINNAMON, 0.014)
		box(Vector3(0, 1.017, 0.761), Vector3(2.366, 0.027, 0.015), BRASS)
		for post: float in [-1.077, 0, 1.077]:
			box(Vector3(post, 0.743, 0.612), Vector3(0.136, 0.609, 0.095), CINNAMON, 0.015)
			for level: float in [0.509, 0.99]:
				box(Vector3(post, level, 0.643), Vector3(0.152, 0.121, 0.068), IRON, 0.012)
				rod(Vector3(post, level, 0.664), Vector3(post, level, 0.694), 0.036, GOLD, 6)
		frame *= Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO)
		for board in 3:
			var level := 0.532 + 0.148 * board
			_board(Vector2(-0.571, level), Vector2(0.571, level + 0.14), 1.167, CHESTNUT)
		frame = Transform3D.IDENTITY
		var axle := Vector3(0.725 * direction, 0.473, 0)
		rod(axle + Vector3.FORWARD * 0.839, axle + Vector3.BACK * 0.839, 0.088, LEAD)
		for side: int in [-1, 1]:
			_wheel(axle + Vector3.BACK * side * 0.756, 0.466, side)
		var handle := Vector3(-1.107, 0.612, direction * 0.443)
		var grip := handle + Vector3(-0.218, 0.438, 0)
		rod(handle, grip, 0.063, HONEY)
		rod(grip, grip + Vector3(-0.049, 0.193, 0), 0.073, LEATHER)
		rod(grip, grip + Vector3(-0.012, 0.042, 0), 0.08, BRASS)
	frame = Transform3D(Basis(Vector3.UP, 0.37), Vector3(0.65, 0.556, 0))
	_barrel(0.392, 0.926, HONEY)
	frame = Transform3D(Basis(Vector3.UP, -0.035), Vector3(-0.432, 0.556, 0.129))
	_coffer(1.183, 0.771, 0.78, BLUE)
	frame = Transform3D.IDENTITY
	box(Vector3(-0.435, 0.738, -0.394), Vector3(1.252, 0.38, 0.312), OAK)
	_bedroll(Vector3(-0.436, 0.933, -0.386), 1.217, VELVET, 0.046)
	_bedroll(Vector3(-0.461, 1.221, -0.364), 1.163, JADE, -0.015)
	_claim_tag(Vector3(0.11, 1.024, 0.773))
	_rope(Vector3(0.014, 0.048, 0.934), 0.313)
	_packing_straw(Vector3(-1.073, 0.025, 0.52))
	_packing_straw(Vector3(0.752, 0.024, 0.922))
	_place("Customs", -6.236, -6.57, 0.444)

func _gatehouse() -> void:
	_customs_desk()
	_handcart()
	_skids(2.94, 2.71, 0.087)
	_cask(-0.748, -0.357, 0.39, 1.184, RED_OAK)
	_cask(0.208, -0.514, 0.417, 1.295, HONEY)
	_letter(Vector3(0.01, 0.005, -0.037), -0.157, 0.669, true)
	_cask(1.028, -0.09, 0.353, 0.96, CINNAMON)
	_lamp(Vector3.ZERO)
	frame = Transform3D(Basis(Vector3.UP, 0.027), Vector3(-0.214, 0, 0.711))
	_block(Vector3(1.702, 1.032, 1.004))
	_coffer(1.702, 1.004, 1.124, WINE)
	_claim_tag(Vector3(0.518, 0.856, 0.577))
	_packing_straw(Vector3(1.078, 0.043, 0.73))
	_packing_straw(Vector3(-0.765, 0.037, 1.332))
	_place("CoachmansToll", 6.32, 2.074, 0.159)
	frame = Transform3D(Basis(Vector3.UP, 0.136), Vector3(-0.276, 0, 0.382))
	_block(Vector3(1.785, 1.044, 1.079))
	_coffer(1.785, 1.079, 1.118, GREEN)
	_claim_tag(Vector3(-0.56, 0.849, 0.619))
	_crate(-0.389, -0.846, 1.038, 0.961, 0.074, HONEY)
	_drape(1.038, BLUE)
	_lamp(Vector3(-0.04, 0, -0.155))
	_scroll(Vector3(0.031, 0, 0.21), 0.19, 0.796)
	frame = Transform3D(Basis(Vector3.UP, -0.054), Vector3(0.694, 0, -0.754))
	_block(Vector3(0.978, 1.004, 0.89))
	_coffer(0.978, 0.89, 1.08, CINNAMON)
	_bedroll(Vector3(0, 1.116, 0), 0.958, VELVET, 0)
	_place("Valet", 5.976, 13.59, 0.277)

func _laboratory() -> void:
	_cask(-0.425, 0.04, 0.392, 1.12)
	_crate(0.65, -0.156, 0.871, 0.93, 0.08, HONEY)
	_flask(Vector3(-0.116, 0, 0.084), 0, 0.868)
	_flask(Vector3(0.16, 0, -0.033), 3, 0.665)
	_place("Reagents", 16.23, -8.862, 0)
	_cask(0.527, 0.048, 0.417, 1.18, HONEY)
	_crate(-0.573, 0.036, 1.019, 1.054, -0.093, CINNAMON)
	_drape(1.019, GREEN)
	_flask(Vector3(0.048, 0, 0.12), 3, 0.692)
	_flask(Vector3(-0.11, 0, -0.067), 5, 0.531)
	_place("Distillates", 26.415, -6.757, 1.496)
	_crate(-0.478, -0.316, 0.938, 1.153, 0.172)
	_flask(Vector3(-0.168, 0, -0.103), 5, 0.813)
	_scroll(Vector3(0.095, 0, 0.146), 0.368, 0.724)
	_cask(0.644, 0.192, 0.423, 1.286, RED_OAK)
	_cask(-0.571, -1.346, 0.379, 1.023)
	_place("SaltAndSoda", 41.35, -6.011, 0.085)

func _stores() -> void:
	_cask(0.43, 0.088, 0.417, 1.19, CINNAMON)
	_crate(-0.566, -0.12, 0.956, 1.092, -0.121, HONEY)
	_drape(0.956, VELVET)
	_scroll(Vector3(0, 0, 0.057), 0.35, 0.807)
	_place("FineVellum", -30.47, 13.837, 0.181)
	_crate(0.394, 0, 1.22, 1.278, -0.039, RED_OAK)
	_crate(-0.782, -0.218, 0.904, 0.89, 0.135)
	_dispatches()
	_place("Gilding", -13.69, 22.561, -0.314)
	_skids(2.425, 2.118, -0.059)
	_cask(0.576, 0.258, 0.492, 1.273, RED_OAK)
	_cask(-0.526, 0.31, 0.417, 1.135)
	_rope(Vector3.UP * 0.035, 0.275)
	_cask(0.027, -0.563, 0.395, 1.036, HONEY)
	_lamp(Vector3.ZERO)
	_place("Cellarmaster", -33.762, 25.868, -0.423)
