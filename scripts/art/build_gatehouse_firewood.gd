extends "res://scripts/art/tracery_mesh.gd"

const SIDES := 18
const HIDE := Color("472727")
const SAPWOOD := Color("eab471")
const SEAL := Color("b82e36")
const BINDING := Color("283344")
const KNOT := Color("48291e")

var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	await process_frame
	rng.seed = 3605
	_billet(Vector3(-0.541, 0.274, 0.027), 0.266, 1.46, 0.1, Color("884433"))
	_billet(Vector3(0.003, 0.283, -0.024), 0.269, 1.56, 1.78, Color("693122"))
	_billet(Vector3(0.549, 0.281, 0.052), 0.274, 1.47, 2.95, Color("985732"))
	_billet(Vector3(-0.269, 0.744, -0.045), 0.278, 1.46, 1.04, Color("a95f37"))
	_billet(Vector3(0.279, 0.748, 0.027), 0.268, 1.42, 0.19, Color("7c4129"))
	_billet(Vector3(0.004, 1.198, 0.008), 0.259, 1.57, -0.71, Color("995030"))
	_binding(-0.41)
	_binding(0.386)
	box(Vector3(0, 1.46, -0.012), Vector3(0.19, 0.053, 0.803), HIDE, 0.016)
	for direction in [-1, 1]:
		shaft(Vector3(0, 1.504, direction * 0.387), 0.051, 0.042, GOLD, 6, 0.038)
	shaft(Vector3(0, 1.486, 0), 0.202, 0.058, BRASS, 8, 0.184)
	shaft(Vector3(0, 1.52, 0), 0.151, 0.016, SEAL)
	star(Vector3.UP * 1.531, 0.149, 0.069, GOLD, 8, 0.2)
	shaft(Vector3.UP * 1.536, 0.044, 0.012, HIDE, 6)
	surface.index()
	var wood := surface.commit()
	material.shader = preload("res://assets/castle/gatehouse/firewood.gdshader")
	wood.surface_set_material(0, material)
	var contact := ShaderMaterial.new()
	contact.shader = preload("res://assets/castle/cover/contact.gdshader")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(contact)
	surface.set_color(Color(0.38, 0.29, 0.0))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		surface.set_uv(corner * 1.04)
		surface.add_vertex(Vector3(corner.x * 1.083, 0.066, corner.y))
	surface.commit(wood)
	var result := ResourceSaver.save(wood, "res://assets/castle/gatehouse/firewood.res", ResourceSaver.FLAG_COMPRESS)
	print("Firewood ", wood.get_faces().size() / 3, " triangles. ", error_string(result))
	await root.get_node("CastleAudio").shutdown()
	quit(result)

func _grain(points: PackedVector3Array, tint: Color, grain: PackedVector2Array) -> void:
	var normal := (points[1] - points[0]).cross(points[2] - points[0]).normalized()
	surface.set_normal(frame.basis * normal)
	surface.set_color(tint.srgb_to_linear())
	for index in range(2, points.size()):
		for corner: int in [0, index, index - 1]:
			surface.set_uv(grain[corner])
			surface.add_vertex(frame * points[corner])

func _billet(center: Vector3, radius: float, length: float, angle: float, bark: Color) -> void:
	frame = Transform3D(Basis(Vector3.BACK, angle), center)
	var slope := rng.randf_range(-0.16, 0.16)
	var core := SAPWOOD.darkened(rng.randf_range(0.0, 0.19))
	var rims: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var ends: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	for index in SIDES:
		var ray := Vector3.RIGHT.rotated(Vector3.BACK, TAU * index / SIDES)
		var point := ray * radius * rng.randf_range(0.93, 1.045)
		point.x = minf(point.x, radius * 0.79)
		for side in 2:
			var signum := 2.0 * side - 1.0
			var reach := length * 0.5 + slope * point.y + rng.randf_range(-0.017, 0.017)
			rims[side].append(point + Vector3.BACK * signum * (reach - 0.026))
			var chip := rng.randf_range(0.74, 0.84) if index % 5 == side else 0.88
			ends[side].append(point * chip + Vector3.BACK * signum * reach)
	for index in SIDES:
		var start := 3.0 + (index + 0.0) / SIDES
		var stop := start + 1.0 / SIDES
		var hue := bark.darkened(rng.randf_range(0.0, 0.23))
		if index in [0, 1, SIDES - 2, SIDES - 1]:
			hue = core.darkened(0.16)
		var next := (index + 1) % SIDES
		_grain([rims[0][index], rims[0][next], rims[1][next], rims[1][index]], hue,
			[Vector2(start, -0.76), Vector2(stop, -0.76), Vector2(stop, 0.76), Vector2(start, 0.76)])
		for side in 2:
			var first := index if side else next
			var second := next if side else index
			var left := ends[side][first]
			var right := ends[side][second]
			face([rims[side][first], rims[side][second], right, left], hue.lightened(0.121))
			var heart := Vector3.BACK * (side - 0.5) * length
			var origin := Vector2(7, 0)
			_grain([heart, left, right], core, [origin, origin + Vector2(left.x, left.y) / (radius * 0.88),
				origin + Vector2(right.x, right.y) / (radius * 0.88)])
			if index == 7 or index == 12 + side or index == 1:
				var crack := Transform3D(Basis.IDENTITY, Vector3.BACK * (side - 0.5) * 0.008)
				face([crack * heart.lerp(left, 0.28 if index == 7 else 0.59), crack * left, crack * left.lerp(right, 0.35)], KNOT)
	frame = Transform3D.IDENTITY

func _binding(depth: float) -> void:
	var path := PackedVector3Array()
	var centers := [Vector2(0.548, 0.283), Vector2(0.004, 1.198), Vector2(-0.541, 0.278)]
	for corner in 3:
		for step in 6:
			var angle := -PI / 2 + TAU / 3 * (corner + step / 5.0)
			var point: Vector2 = centers[corner] + Vector2.from_angle(angle) * 0.299
			path.append(Vector3(point.x, maxf(0.016, point.y), depth))
	for index in path.size():
		var start := path[index - 1]
		var end := path[index]
		var span := start.distance_to(end)
		var tangent := start.direction_to(end)
		var normal := tangent.cross(Vector3.BACK)
		frame = Transform3D(Basis(-tangent, normal, Vector3.BACK), (start + end) / 2.0)
		box(Vector3.DOWN * 0.022, Vector3(span + 0.012, 0.049, 0.159), BINDING)
		for side in [-1, 1]:
			box(Vector3(0, 0.004, side * 0.072), Vector3(span + 0.007, 0.016, 0.021), BRASS)
		if span > 0.9 and index > 0:
			for stud in [-0.36, 0.36]:
				shaft(Vector3(stud, 0.011, 0), 0.042, 0.03, GOLD, 6, 0.03)
			box(Vector3(0, 0.014, 0), Vector3(0.211, 0.036, 0.19), BRASS, 0.014)
			box(Vector3(0, 0.043, 0), Vector3(0.117, 0.03, 0.125), HIDE)
			shaft(Vector3.UP * 0.064, 0.041, 0.026, GOLD, 6, 0.024)
	frame = Transform3D.IDENTITY
