extends "res://scripts/art/frontispiece_props.gd"

const DIRECTORY := "res://assets/castle/frontispiece/"
const PLINTH := 0.14

func _initialize() -> void:
	await process_frame
	rng.seed = 1623
	library.name = "TheNoctuary"
	var noise := FastNoiseLite.new()
	noise.frequency = 0.041
	noise.fractal_octaves = 3
	var wash := NoiseTexture2D.new()
	wash.noise = noise
	wash.seamless = true
	material.shader = preload(DIRECTORY + "patina.gdshader")
	material.set_shader_parameter("wash", wash)
	aureole.shader = preload(DIRECTORY + "halo.gdshader")
	contact.shader = preload(DIRECTORY + "shadow.gdshader")
	_archive()
	_reading_corner()
	_casement()
	var scene := PackedScene.new()
	var triangles := 0
	for node: MeshInstance3D in library.get_children():
		node.owner = library
		node.layers = 2
		triangles += node.mesh.get_faces().size() / 3
	var result := scene.pack(library)
	if result == OK:
		result = ResourceSaver.save(scene, DIRECTORY + "noctuary.scn", ResourceSaver.FLAG_COMPRESS)
	print("Noctuary ", triangles, " triangles in ", library.get_child_count(), " batches. ", error_string(result))
	library.free()
	await root.get_node("CastleAudio").shutdown()
	quit(result)

func _case(base: Vector3, yaw: float, bays: int) -> void:
	var spacing := 1.94
	var bank := Transform3D(Basis(Vector3.UP, yaw), base)
	var length := spacing * bays
	frame = bank
	box(Vector3(-length * 0.5, 2.45, -0.485), Vector3(length + 0.18, 4.9, 0.16), Color("171421"))
	for shelf in 6:
		var lift := 0.32 + shelf * 0.745
		frame = bank
		box(Vector3(-length * 0.5, lift - 0.068, -0.155), Vector3(length, 0.136, 0.692), WALNUT, 0.019)
		box(Vector3(-length * 0.5, lift - 0.028, 0.19), Vector3(length, 0.048, 0.063), OAK, 0.009)
		box(Vector3(-length * 0.5, lift - 0.084, 0.194), Vector3(length, 0.012, 0.022), BRASS)
		for bay in bays:
			var edge := -spacing * (bay + 1) + 0.108
			var end := edge + spacing - 0.216
			while edge < end - 0.088:
				var width := minf(rng.randf_range(0.083, 0.168), end - edge)
				var height := rng.randf_range(0.397, 0.595)
				var lean := -0.258 if end - edge > width + 0.16 and rng.randf() < 0.1 else 0.0
				var foot := Vector3(edge + width * 0.5, lift + absf(lean) * width * 0.5, rng.randf_range(0.019, 0.136))
				frame = bank * Transform3D(Basis(Vector3.BACK, lean), foot)
				var hide: Color = LEATHERS[rng.randi() % LEATHERS.size()]
				_binding(width - 0.004, height, 0.423, hide.darkened(rng.randf_range(0.0, 0.22)), false)
				edge += width - lean * height
	frame = bank
	for pillar in range(bays + 1):
		var center := Vector3(-spacing * pillar, 0, 0.174)
		box(center + Vector3(0, 2.31, -0.334), Vector3(0.221, 4.62, 0.76), WALNUT, 0.023)
		_turned(center, [Vector2(0.21, 0), Vector2(0.21, 0.21), Vector2(0.135, 0.31), Vector2(0.123, 0.43),
			Vector2(0.175, 0.52), Vector2(0.13, 0.65), Vector2(0.108, 0.71), Vector2(0.104, 3.78),
			Vector2(0.17, 3.9), Vector2(0.186, 4.23)], OAK)
		for band in [0.26, 0.49, 0.684, 0.736, 1.799, 3.71, 3.76, 3.94]:
			shaft(center + Vector3.UP * band, 0.182 if band < 0.55 or band > 3.8 else 0.125, 0.029, BRASS, 12)
		for facet in range(-2, 4):
			var ridge := center + Vector3.BACK.rotated(Vector3.UP, facet * PI / 5.0) * 0.104
			shaft(ridge + Vector3.UP * 2.22, 0.014, 2.927, WALNUT, 5)
		frame = bank * Transform3D(Basis(Vector3.UP, -yaw), center)
		for lift in [1.01, 2.5, 3.21]:
			_seal(Vector3(0, lift, 0.111), 0.079, BRASS)
		frame = bank
	finish(library, "Stacks")

func _archive() -> void:
	for index in 26:
		var timber := OAK.darkened(rng.randf_range(0.07, 0.4))
		box(Vector3(0, PLINTH - 0.056, 4.04 - index * 0.487), Vector3(18, 0.112, 0.484), timber, 0.008)
	box(Vector3(0, 4.392, -3.72), Vector3(18, 0.18, 12.0), WALNUT)
	for beam in range(5):
		var ridge := Vector3(0, 4.266, -2.104 - beam * 1.497)
		box(ridge, Vector3(15, 0.143, 0.252), OAK, 0.033)
		box(ridge - Vector3.UP * 0.073, Vector3(15, 0.017, 0.112), BRASS)
	finish(library, "Boards")
	_case(Vector3(-1.023, PLINTH, -3.42), 0.82, 4)
	_case(Vector3(2.42, PLINTH, -6.914), -0.08, 2)
	frame = Transform3D(Basis(Vector3.UP, 0.82), Vector3(-1.023, PLINTH, -3.42))
	_ivy(Vector3(-0.15, 3.99, 0.347), 0.016, 15)
	_ivy(Vector3(-0.436, 3.87, 0.381), -0.043, 11)
	_ivy(Vector3(-1.839, 3.78, 0.364), 0.048, 13)
	_ivy(Vector3(-1.927, 3.91, 0.387), -0.014, 17)
	frame *= Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.653), Vector3(-1.337, 3.213, 0.208))
	_lantern(Vector3.ZERO, false, Color("ff913b"))
	frame *= Transform3D(Basis(Vector3.UP, -0.82), Vector3(0, -0.607, 0.612))
	_seal(Vector3(0, 0, 0.201), 0.131, BRASS)
	_plane("LanternGlow", Vector3.ZERO, Vector2.ONE * 2.67, aureole)
	finish(library, "Herbarium")
	for lift in [0.26, 1.061, 1.147]:
		box(Vector3(0.49, lift, -5.472), Vector3(3.21, 0.071, 0.164), OAK, 0.016)
	for upright in 11:
		var base := Vector3(-1.053 + upright * 0.311, 0, -5.472)
		_turned(base, [Vector2(0.079, 0.166), Vector2(0.079, 0.369), Vector2(0.035, 0.487),
			Vector2(0.064, 0.673), Vector2(0.027, 0.764), Vector2(0.024, 0.92), Vector2(0.075, 1.034)], WALNUT, 8)
		shaft(base + Vector3.UP * 0.713, 0.057, 0.035, BRASS)
	finish(library, "Gallery")

func _reading_corner() -> void:
	frame = Transform3D(Basis.IDENTITY, Vector3(0.126, 0, -0.147))
	_plane("FolioShadow", Vector3(-1.603, 0.152, -0.991), Vector2(2.11, 1.683), contact)
	_folio(Vector3(-1.603, 0.15, -0.991), 0.24, Vector3(1.09, 0.167, 0.81), JADE)
	_folio(Vector3(-1.588, 0.317, -1.02), PI - 0.159, Vector3(1.04, 0.132, 0.73), WINE)
	_folio(Vector3(-1.56, 0.449, -0.981), 0.141, Vector3(0.91, 0.196, 0.68), OAK)
	_folio(Vector3(-1.497, 0.645, -0.958), PI - 0.132, Vector3(0.846, 0.126, 0.62), INDIGO)
	_candlestick(Vector3(-1.597, 0.771, -1.051), 0.253, 0.231, 0.057)
	_candlestick(Vector3(-1.304, 0.771, -0.93), 0.153, 0.167, 0.067)
	_candlestick(Vector3(-1.718, 0.771, -0.829), 0.152, 0.098, 0.052)
	var scrolls := Vector3(-1.994, 0.15, 0.073)
	_plane("ScrollShadow", scrolls + Vector3.UP * 0.002, Vector2(1.47, 1.137), contact)
	_folio(scrolls, 0.28, Vector3(0.832, 0.151, 0.553), WINE)
	_letter(scrolls + Vector3.UP * 0.153, -0.943, 0.756, true)
	_scroll(scrolls + Vector3(0, 0.155, -0.081), 0.118, 0.788)
	_letter(Vector3(-1.874, 0.153, -0.187), 0.47, 0.769, false)
	_letter(Vector3(-1.768, 0.161, -0.211), -0.59, 0.67, true)
	finish(library, "Candlelight")
	frame = Transform3D(Basis.IDENTITY, Vector3(-0.072, 0, -0.156))
	var desk := Vector3(2.387, 0, -1.246)
	_plane("DeskShadow", desk + Vector3.UP * 0.153, Vector2.ONE * 2.67, contact)
	_turned(desk, [Vector2(0.185, PLINTH), Vector2(0.149, 0.257), Vector2(0.182, 0.311),
		Vector2(0.134, 0.393), Vector2(0.227, 0.582), Vector2(0.677, 0.772), Vector2(0.724, 0.805)], OAK, 16)
	shaft(desk + Vector3.UP * 0.317, 0.179, 0.032, BRASS, 16)
	for index in 5:
		var foot := Vector3.RIGHT.rotated(Vector3.UP, TAU * index / 5.0)
		rod(desk + foot * 0.54 + Vector3.UP * 0.238, desk + foot * 0.114 + Vector3.UP * 0.396, 0.074, OAK, 8)
		shaft(desk + foot * 0.54 + Vector3.UP * 0.198, 0.069, 0.123, BRASS, 8, 0.081)
	for trim in [[0.732, 0.728, 0.044, BRASS], [0.77, 0.839, 0.095, WALNUT], [0.823, 0.89, 0.029, GOLD], [0.881, 0.91, 0.087, OAK]]:
		shaft(desk + Vector3.UP * trim[0], trim[1], trim[2], trim[3], 32)
	for index in 32:
		var radial := Vector3.BACK.rotated(Vector3.UP, index * TAU / 32.0)
		shaft(desk + radial * 0.803 + Vector3.UP * 0.736, 0.046, 0.165, OAK, 6, 0.076)
		rod(desk + radial * 0.718 + Vector3.UP * 0.688, desk + radial * 0.267 + Vector3.UP * 0.475, 0.039, WALNUT)
	ring(desk + Vector3.UP * 0.927, 0.824, 0.016, BRASS)
	_silk(desk)
	_folio(Vector3(2.565, 0.925, -1.351), -0.41, Vector3(0.905, 0.152, 0.61), WINE)
	_folio(Vector3(2.593, 1.077, -1.31), PI - 0.231, Vector3(0.774, 0.124, 0.56), JADE)
	_candlestick(Vector3(2.464, 1.201, -1.39), 0.373, 0.32, 0.052)
	_candlestick(Vector3(2.723, 1.201, -1.295), 0.189, 0.263, 0.064)
	_inkwell(Vector3(2.037, 0.926, -1.498))
	_letter(Vector3(2.108, 0.928, -0.829), 1.049, 0.77, true)
	_scroll(Vector3(2.453, 0.93, -0.693), 0.017, 0.9)
	finish(library, "Scribe")

func _tracery(center: Vector3, radius: float, lift: float, width: float, color: Color) -> void:
	for side in [-1, 1]:
		var last: Vector3 = center + Vector3.RIGHT * radius * side
		for step in range(1, 13):
			var angle := step * acos(1.0 / 3.0) / 12.0
			var corner := center + Vector3(side * (1.5 * cos(angle) - 0.5) * radius, lift * sin(angle) / sqrt(8.0 / 9.0), 0)
			rod(last, corner, width, color, 8)
			last = corner

func _skyline() -> void:
	for star_index in 80:
		var point := Vector3(rng.randf_range(3.21, 9.06), rng.randf_range(1.6, 5.84), -11.2)
		shaft(point, rng.randf_range(0.007, 0.017), 0.035, GLACIER, 5, 0.002, 2.4)
	for belfry in [Vector3(6.7, 2.141, -9.61), Vector3(7.46, 1.72, -9.2), Vector3(7.29, 1.07, -9.53)]:
		var roof := Color("244176")
		shaft(belfry - Vector3.UP * 1.4, 0.327, 2.8, roof, 8, 0.309, 0.56)
		shaft(belfry, 0.36, 0.114, roof, 8, 0.37, 0.49)
		shaft(belfry + Vector3.UP * 0.524, 0.41, 0.956, roof, 8, 0.041, 0.35)
		shaft(belfry + Vector3.UP * 1.098, 0.027, 0.278, roof)
		for slit in range(3):
			var direction := Vector3.BACK.rotated(Vector3.UP, -slit * PI / 4.0)
			shaft(belfry + direction * 0.313 - Vector3.UP * 0.258, 0.028, 0.14, WICK, 4, 0.02, 1.61)
	for layer in 2:
		var depth := -8.67 + layer * 1.91
		var hue := Color("23578b") if layer == 0 else Color("15365b")
		for index in 17:
			var offset := 2.6 + index * 0.357
			var peak := rng.randf_range(1.85, 2.632) + 0.34 * absf(offset - 5.7) - 0.39 * layer
			var tree := Vector3(offset, peak, depth + rng.randf_range(-0.49, 0.49))
			shaft(tree - Vector3.UP * 1.76, 0.059, 3.21, hue, 4, 0.011, 0.46)
			for tier in 8:
				var span := 0.153 + 0.054 * tier
				var center := tree + Vector3.DOWN * tier * 0.276
				for needle in 8:
					var direction := Vector3.BACK.rotated(Vector3.UP, (needle + rng.randf()) * TAU / 8.0)
					var branch := center + direction * span - Vector3.UP * rng.randf_range(0.26, 0.463)
					var next := center + direction.rotated(Vector3.UP, -1.02) * span - Vector3.UP * 0.32
					face([center, branch, next], hue, 0.61)
	finish(library, "Woods").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _casement() -> void:
	_skyline()
	var center := Vector3(3.897, 0.0, -4.835)
	box(center + Vector3(0, 0.317, 0), Vector3(7.29, 0.634, 0.51), SHADE, 0.021)
	box(center + Vector3(0, 0.654, 0), Vector3(3.81, 0.104, 0.86), STONE, 0.033)
	box(center + Vector3(-1.986, 2.38, 0), Vector3(0.945, 5.16, 0.65), SHADE, 0.075)
	box(center + Vector3(3.85, 2.38, 0), Vector3(4.79, 5.16, 0.65), SHADE, 0.075)
	for side in [-1, 1]:
		var pier := center + Vector3(side * 1.431, 0, 0.205)
		for offset in [-1, 0, 1]:
			var base := pier + Vector3(0.128 * offset, 0, 0.1 if offset == 0 else 0.0)
			_turned(base, [Vector2(0.17, 0.14), Vector2(0.149, 0.54), Vector2(0.171, 0.72), Vector2(0.11, 0.917),
				Vector2(0.085, 2.407), Vector2(0.124, 2.532), Vector2(0.139, 2.653)], STONE)
			for lift in [0.892, 2.389, 2.571]:
				shaft(base + Vector3.UP * lift, 0.132, 0.029, BRASS)
		var lancet := center + Vector3(side * 0.682, 2.638, 0.131)
		_tracery(lancet, 0.688, 0.894, 0.096, STONE)
		_tracery(lancet + Vector3.BACK * 0.088, 0.663, 0.871, 0.023, BRASS)
		for spur in [-1, 1]:
			var cusp := lancet + Vector3(0.434 * spur, 0.064, 0.0)
			_tracery(cusp, 0.199, 0.339, 0.032, STONE)
			shaft(cusp + Vector3(-0.198 * spur, -0.041, 0), 0.009, 0.104, BRASS, 6, 0.051)
	_tracery(center + Vector3(0, 2.644, 0.237), 1.434, 1.726, 0.168, SHADE)
	_tracery(center + Vector3(0, 2.644, 0.379), 1.473, 1.765, 0.054, STONE)
	shaft(center + Vector3(0, 1.67, 0.132), 0.104, 2.06, STONE)
	shaft(center + Vector3(0, 1.67, 0.225), 0.031, 2.06, BRASS)
	frame = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), center + Vector3(0, 3.489, 0.218))
	ring(Vector3.ZERO, 0.473, 0.092, STONE)
	ring(Vector3.UP * 0.006, 0.411, 0.023, BRASS)
	for petal in 4:
		ring(Vector3.RIGHT.rotated(Vector3.UP, petal * PI / 2.0) * 0.222, 0.187, 0.033, STONE, 20)
	star(Vector3.UP * 0.011, 0.221, 0.067, BRASS, 4)
	finish(library, "Oriel")
	_curtain(center + Vector3(-1.778, 0, 0.479))
	var sky := ShaderMaterial.new()
	sky.shader = preload(DIRECTORY + "sky.gdshader")
	_plane("Night", Vector3(6.51, 1.96, -11.42), Vector2(16.0, 8.0), sky)
	var beams := ShaderMaterial.new()
	beams.shader = preload(DIRECTORY + "shafts.gdshader")
	_plane("Moonlight", Vector3(0.171, 1.76, -2.132), Vector2(5.47, 3.92), beams)
