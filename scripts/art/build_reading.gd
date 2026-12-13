extends "res://scripts/art/reading_gallery.gd"

const OUT := "res://assets/castle/reading/"
const VELLUM := Color("b89567")
const COVERS := [Color("67343a"), Color("803d31"), Color("724730"), Color("523334"), Color("394657"), Color("3c5850"), Color("7c5837"), Color("503447")]

func _initialize() -> void:
	await process_frame
	rng.seed = 2468
	hall.name = "ReadingHall"
	_grain()
	_stacks()
	_gallery()
	_furnish()
	var triangles := 0
	for batch: MeshInstance3D in hall.get_children():
		batch.owner = hall
		triangles += batch.mesh.surface_get_array_index_len(0) / 3
	var scene := PackedScene.new()
	var result := scene.pack(hall)
	if result == OK:
		result = ResourceSaver.save(scene, OUT + "hall.scn", ResourceSaver.FLAG_COMPRESS)
	print("Reading hall ", triangles, " triangles in ", hall.get_child_count(), " batches. ", error_string(result))
	hall.free()
	await root.get_node("CastleAudio").shutdown()
	quit(result)

func _grain() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.008
	noise.fractal_octaves = 5
	var knots := noise.get_seamless_image(1024, 512)
	noise.frequency = 0.03
	var ripples := noise.get_seamless_image(1024, 512)
	var fibers := noise.get_seamless_image(256, 512)
	var grain := Image.create_empty(1024, 512, false, Image.FORMAT_L8)
	for row in 512:
		for column in 1024:
			var figure := knots.get_pixel(column, row).r - 0.5
			var curl := ripples.get_pixel(column, row).r - 0.5
			var offset := row + figure * 48.0 + curl * 5.0
			var phase := offset * TAU / 32.0
			var fiber := fibers.get_pixel(column / 4, posmod(roundi(8.0 * offset), 512)).r - 0.5
			var ring := 0.5 + 0.5 * sin(phase + 2.3 * sin(phase * 0.25))
			var grain_value := 0.53 + 0.26 * figure + 0.27 * curl + 0.41 * fiber - 0.19 * pow(ring, 5.0)
			grain.set_pixel(column, row, Color(grain_value, grain_value, grain_value))
	grain.generate_mipmaps()
	var result := ResourceSaver.save(ImageTexture.create_from_image(grain), OUT + "oak.res", ResourceSaver.FLAG_COMPRESS)
	assert(result == OK)

func _stacks() -> void:
	for index in 7:
		var origin := Vector3(-33.2 + 2.95 * index, 0, -10.65)
		_case(Transform3D(Basis.IDENTITY, origin), 2.8, 3)
		if index != 3:
			_case(Transform3D(Basis.IDENTITY, origin + Vector3.UP * 2.7), 2.8, 4)
			_crown(origin + Vector3(0, 5.34, 0.459), index)
		finish(hall, "Stacks%d" % index)
	for index in 2:
		var west := Basis(Vector3.UP, PI / 2.0)
		_case(Transform3D(west, Vector3(-34.2, 0, -2.1 - index * 3.05)), 2.6, 3)
		_case(Transform3D(west, Vector3(-34.2, 2.7, -1.5 - index * 3.1)), 2.8, 3)
		finish(hall, "West%d" % index)

func _case(base: Transform3D, width: float, rows: int) -> void:
	frame = base
	tabletop = true
	var height := rows * 0.57 + 0.28
	var limit := width * 0.5 - 0.20
	box(Vector3(0, height * 0.5, -0.07), Vector3(width - 0.26, height, 0.07), Color("21171d"))
	for level in rows + 1:
		var edge := 0.17 + level * 0.57
		box(Vector3(0, edge, 0.409), Vector3(width - 0.23, 0.095, 0.058), NUT, 0.013)
		box(Vector3(0, edge - 0.039, 0.44), Vector3(width - 0.23, 0.017, 0.021), BURL)
		if level == rows:
			break
		var cursor := -limit
		var special := rng.randf_range(-1.26, 0.47)
		while cursor < limit - 0.086:
			if cursor > special and cursor < limit - 0.51:
				if rng.randf() < 0.56:
					_pile(Vector3(cursor + 0.24, edge + 0.046, 0.193), rng.randi_range(2, 4), 0.45)
					cursor += 0.51
				else:
					var angle := rng.randf_range(0.23, 0.48)
					var slope := 0.41 * sin(angle)
					frame = base * Transform3D(Basis(Vector3.BACK, angle), Vector3(cursor + slope + 0.064, edge + 0.046 + 0.059 * sin(angle), 0.325))
					_book(0.118, 0.408, _leather())
					cursor += 0.136 + slope
					frame = base
				special = limit
			else:
				var size := minf(limit - cursor, rng.randf_range(0.075, 0.173))
				var leather := _leather()
				var tall := rng.randf_range(0.272, 0.455)
				for volume in rng.randi_range(1, 4):
					if cursor + size > limit + 0.001:
						break
					frame = base.translated_local(Vector3(cursor + size * 0.5, edge + 0.046, rng.randf_range(0.289, 0.366)))
					_book(size, tall + rng.randf_range(-0.02, 0.02), leather)
					cursor += size + rng.randf_range(0.008, 0.021)
				frame = base
	_joinery(width, height)

func _leather() -> Color:
	return COVERS[rng.randi_range(0, COVERS.size() - 1)].darkened(rng.randf_range(0.0, 0.11))

func _book(width: float, height: float, leather: Color) -> void:
	var half_width := width * 0.5
	var flat := half_width * 0.72
	var cover := leather.lightened(0.045)
	var left := Vector3(-flat, 0, 0)
	var right := Vector3(flat, 0, 0)
	var top := Vector3.UP * height
	face([left, right, right + top, left + top], leather)
	for side in [-1, 1]:
		var point := Vector3(half_width * side, 0, -0.018)
		var outer := point + Vector3.FORWARD * 0.29
		var inner: Vector3 = right * side
		if side > 0:
			face([inner, point, point + top, inner + top], cover)
			face([point, outer, outer + top, point + top], leather)
		else:
			face([point, inner, inner + top, point + top], cover)
			face([outer, point, point + top, outer + top], leather)
	face([top + left, top + right, top + Vector3(half_width, 0, -0.31), top + Vector3(-half_width, 0, -0.31)], VELLUM.darkened(0.16))
	var tooling := GILT.darkened(rng.randf_range(0.17, 0.46))
	for line in [0.14, 0.82]:
		var strip := Vector3(half_width * 0.93, 0, 0)
		var base := Vector3(0, height * line, 0.003)
		var rise := Vector3.UP * 0.014
		face([base - strip, base + strip, base + strip + rise, base - strip + rise], tooling)
	if width > 0.127 and rng.randf() < 0.6:
		var title := Vector3(0, height * 0.59, 0.004)
		var reach := Vector3.RIGHT * flat * 0.66
		var peak := Vector3.UP * height * 0.114
		face([title - reach, title - peak, title + reach, title + peak], tooling)

func _pile(origin: Vector3, count: int, width: float) -> void:
	var saved := frame
	var lift := 0.0
	for volume in count:
		var length := width * rng.randf_range(0.79, 1.0)
		var depth := length * 0.71
		var thickness := width * rng.randf_range(0.14, 0.239)
		var leather := _leather()
		frame = saved * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.22, 0.22)), origin + Vector3.UP * (lift + thickness * 0.5))
		box(Vector3.ZERO, Vector3(length - 0.028, thickness * 0.8, depth - 0.021), VELLUM.darkened(0.076))
		for side in [-1, 1]:
			box(Vector3.UP * thickness * 0.44 * side, Vector3(length, thickness * 0.14, depth), leather)
		box(Vector3.LEFT * (length * 0.5 - 0.011), Vector3(0.043, thickness, depth), leather, 0.008)
		if volume == count - 1:
			star(Vector3.UP * thickness * 0.52, depth * 0.279, depth * 0.097, GILT, 4)
			ring(Vector3.UP * thickness * 0.52, depth * 0.193, 0.009, GILT, 12)
		lift += thickness
	frame = saved

func _joinery(width: float, height: float) -> void:
	box(Vector3(0, 0.076, 0.401), Vector3(width, 0.14, 0.139), WALNUT, 0.028)
	box(Vector3(0, height + 0.043, 0.487), Vector3(width + 0.088, 0.138, 0.144), NUT, 0.022)
	box(Vector3(0, height + 0.081, 0.556), Vector3(width + 0.076, 0.021, 0.032), BRASS)
	for side in [-1, 1]:
		var jamb := Vector3((width * 0.5 - 0.079) * side, 0, 0.475)
		shaft(jamb + Vector3.UP * height * 0.5, 0.087, height - 0.11, NUT)
		for lift in [0.143, height - 0.116]:
			shaft(jamb + Vector3.UP * lift, 0.12, 0.096, BURL)
			shaft(jamb + Vector3.UP * (lift + 0.054), 0.104, 0.029, BRASS)
		box(jamb + Vector3.UP * (height + 0.021), Vector3(0.288, 0.156, 0.271), WALNUT, 0.023)

func _furnish() -> void:
	tabletop = true
	for horizontal: float in [-26.9, -21.7]:
		for side: int in [-1, 1]:
			_bench(Vector3(horizontal + 1.15 * side, 0.64, -2.35))
			box(Vector3(horizontal + 0.747 * side, 0.995, -2.35), Vector3(0.064, 0.076, 4.197), WALNUT, 0.013)
			for end: int in [-1, 1]:
				var corner := Vector3(horizontal + 0.729 * side, 1.041, -2.35 + 2.064 * end)
				box(corner, Vector3(0.109, 0.178, 0.135), BRASS, 0.017)
				rod(corner, corner + Vector3.RIGHT * side * 0.067, 0.024, WALNUT, 6)
		for depth: float in [-1.55, -4.55]:
			_lamp(Vector3(horizontal, 1.15, depth))
	_lamp(Vector3(-31.85, 1.16, 1.4))
	_press()
	finish(hall, "Bindery")
	_pile(Vector3(-23.569, 2.671, -9.625), 4, 0.674)
	_pile(Vector3(-22.944, 2.671, -9.459), 2, 0.619)
	_pile(Vector3(-28.967, 2.671, -9.817), 4, 0.716)
	_pile(Vector3(-18.561, 2.671, -9.805), 3, 0.805)
	_pile(Vector3(-33.582, 2.671, -1.72), 4, 0.732)
	_scroll(Vector3(-28.3, 2.671, -9.713), 1.18, 1.151)
	_scroll(Vector3(-18.077, 2.671, -9.429), -0.371, 1.2)
	_letter(Vector3(-23.0, 2.682, -8.922), 0.335, 0.817, false)
	_letter(Vector3(-29.206, 2.682, -9.357), -0.496, 0.83, true)
	_vigils(Vector3(-25.445, 2.677, -9.611))
	_vigils(Vector3(-19.333, 2.677, -9.818))
	_vigils(Vector3(-31.157, 2.677, -9.831))
	_web(Vector3(-31.994, 3.562, -4.429), PI / 2.0, 0.611)
	tabletop = true
	_pile(Vector3(-34.2, 4.8, -4.208), 3, 0.741)
	_vigils(Vector3(-34.209, 4.799, -0.821))
	_web(Vector3(-17.182, 5.263, -10.021), 0.0, 0.764)
	_web(Vector3(-28.531, 5.313, -10.003), 0.0, 0.617)
	finish(hall, "Unreturned")

func _lamp(origin: Vector3) -> void:
	frame = Transform3D(Basis.IDENTITY, origin)
	shaft(Vector3.UP * 0.056, 0.151, 0.067, BRASS, 12, 0.097)
	shaft(Vector3.UP * 0.123, 0.067, 0.077, BRONZE, 10, 0.046)
	shaft(Vector3.UP * 0.249, 0.043, 0.225, BRASS)
	var axis := Vector3.UP * 0.444
	for segment in 10:
		var start := axis + Vector3.BACK.rotated(Vector3.LEFT, PI * segment / 10.0) * 0.199
		var end := axis + Vector3.BACK.rotated(Vector3.LEFT, PI * (segment + 1) / 10.0) * 0.199
		var edge := Vector3.RIGHT * 0.334
		var glass := Color("327060").lerp(Color("214549"), sin(PI * (segment + 0.5) / 10.0))
		face([start - edge, start + edge, end + edge, end - edge], glass, 0.067)
		face([axis - edge, start - edge, end - edge], glass)
		face([axis + edge, end + edge, start + edge], glass)
		for side: int in [-1, 1]:
			rod(start + edge * side, end + edge * side, 0.014, BRASS, 4)
	for side: int in [-1, 1]:
		rod(Vector3(-0.334, 0.447, side * 0.197), Vector3(0.334, 0.447, side * 0.197), 0.017, BRASS)
		var hinge := Vector3(side * 0.335, 0.502, 0)
		rod(hinge, hinge + Vector3.RIGHT * side * 0.037, 0.048, GILT)
		rod(hinge, Vector3(side * 0.248, 0.321, 0), 0.018, BRONZE)
		rod(Vector3(side * 0.248, 0.321, 0), Vector3.UP * 0.321, 0.018, BRONZE)
	rod(Vector3(0.261, 0.441, 0.133), Vector3(0.261, 0.169, 0.133), 0.009, BRASS, 4)
	shaft(Vector3(0.261, 0.145, 0.133), 0.028, 0.062, GILT, 6, 0.014)
	frame = Transform3D.IDENTITY

func _bench(origin: Vector3) -> void:
	frame = Transform3D(Basis.IDENTITY, origin)
	var piping := Color("8c7050")
	for side: int in [-1, 1]:
		rod(Vector3(side * 0.188, 0.001, -1.698), Vector3(side * 0.188, 0.001, 1.698), 0.009, piping, 4)
		box(Vector3(0, -0.139, side * 1.647), Vector3(0.484, 0.073, 0.177), NUT, 0.016)
		rod(Vector3(-0.188, 0.002, side * 1.698), Vector3(0.188, 0.002, side * 1.698), 0.009, piping, 4)
	for button in range(-4, 5):
		var center := Vector3(0, 0.002, button * 0.371)
		var front := Vector3.BACK * 0.183
		for side: int in [-1, 1]:
			var edge := center + Vector3.RIGHT * (0.188 * side)
			rod(edge, center + front, 0.006, VERDIGRIS, 4)
			rod(edge, center - front, 0.006, VERDIGRIS, 4)
		shaft(center, 0.021, 0.011, BRASS, 6)
	frame = Transform3D.IDENTITY

func _press() -> void:
	frame = Transform3D(Basis.IDENTITY, Vector3(-29.9, 1.143, -5.85))
	for coil in 8:
		shaft(Vector3(-0.56, 0.049 + coil * 0.028, 0), 0.069, 0.025, VELLUM, 12)
	box(Vector3.UP * 0.596, Vector3(1.233, 0.211, 0.253), NUT, 0.023)
	box(Vector3.UP * 0.713, Vector3(1.288, 0.062, 0.294), BRASS, 0.011)
	for side: int in [-1, 1]:
		var cheek := Vector3.RIGHT * 0.49 * side
		shaft(cheek + Vector3.UP * 0.307, 0.069, 0.431, BRONZE)
		for lift in [0.163, 0.463]:
			shaft(cheek + Vector3.UP * lift, 0.093, 0.064, BRASS)
	shaft(Vector3.UP * 0.806, 0.066, 0.577, IRON)
	shaft(Vector3.UP * 0.77, 0.13, 0.138, BRONZE, 8, 0.091)
	rod(Vector3(-0.284, 1.046, -0.158), Vector3(0.284, 1.046, 0.158), 0.043, NUT)
	for turn in 4:
		shaft(Vector3.UP * (0.863 + turn * 0.046), 0.083, 0.022, BRASS)
	frame = Transform3D.IDENTITY

func _vigils(at: Vector3) -> void:
	shaft(at, 0.275, 0.036, BRONZE, 12, 0.284)
	for index in 3:
		var foot := at + Vector3.RIGHT.rotated(Vector3.UP, 2.094 * index) * 0.121
		var height := 0.247 + index * 0.137
		shaft(foot + Vector3.UP * height * 0.5, 0.085, height, Color("f4d396"), 9, 0.077, 0.14)
		shaft(foot + Vector3.UP * (height + 0.036), 0.052, 0.135, Color("ffac51"), 6, 0.001, 4.2)
		shaft(foot + Vector3.UP * (height + 0.023), 0.038, 0.068, Color("fff7a1"), 6, 0.014, 4.3)
		for drip in 3:
			var wax := foot + Vector3.BACK.rotated(Vector3.UP, rng.randf_range(-1.6, 1.6)) * 0.077
			var end := height - rng.randf_range(0.063, 0.157)
			rod(wax + Vector3.UP * end, wax + Vector3.UP * height, 0.015, Color("fae3b2"), 5)
