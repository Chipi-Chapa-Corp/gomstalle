extends "res://scripts/art/tracery_mesh.gd"

const INK := Color("102436")
const VERDIGRIS := Color("126366")
const HONEY := Color("ffc959")
const RED := Color("922939")
const JADE := Color("6cf4c6")

func _initialize() -> void:
	await process_frame
	for variant in ["censer", "lotus", "lantern"]:
		_stand()
		match variant:
			"censer": _censer()
			"lotus": _lotus()
			"lantern": _lantern()
		surface.index()
		var mesh := surface.commit()
		mesh.surface_set_material(0, material)
		var result := ResourceSaver.save(mesh, "res://assets/castle/embers/%s.res" % variant, ResourceSaver.FLAG_COMPRESS)
		print(variant, " ", mesh.get_faces().size() / 3, " triangles. ", error_string(result))
		if result != OK:
			quit(result)
			return
		surface.clear()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	await root.get_node("CastleAudio").shutdown()
	quit()

func _stand() -> void:
	shaft(Vector3.UP * 0.06, 0.4, 0.12, LEAD, 12, 0.36)
	shaft(Vector3.UP * 0.14, 0.375, 0.06, GOLD, 12, 0.335)
	shaft(Vector3.UP * 0.23, 0.32, 0.13, INK, 12, 0.185)
	shaft(Vector3.UP * 0.495, 0.12, 0.48, VERDIGRIS, 12, 0.177)
	for step in [0.29, 0.37, 0.68, 0.76]:
		shaft(Vector3.UP * step, 0.209, 0.055, BRASS, 12, 0.18)
	for side in 6:
		frame.basis = Basis(Vector3.UP, side * TAU / 6)
		rod(Vector3(0, 0.18, 0.304), Vector3(0, 0.42, 0.14), 0.028, GOLD)
		rod(Vector3(0, 0.4, 0.14), Vector3(0, 0.684, 0.172), 0.019, GOLD)
		panel([Vector2(-0.055, 0.53), Vector2(0, 0.422), Vector2(0.055, 0.53), Vector2(0, 0.642)], 0.176, 0.052, JADE, 0.016)
	frame = Transform3D.IDENTITY
	shaft(Vector3.UP * 0.86, 0.158, 0.19, BRASS, 12, 0.376)
	shaft(Vector3.UP * 0.978, 0.394, 0.077, INK, 12, 0.4)
	shaft(Vector3.UP * 1.029, 0.422, 0.045, GOLD, 12)
	shaft(Vector3.UP * 1.06, 0.35, 0.035, LEAD, 12)
	ring(Vector3.UP * 1.081, 0.327, 0.03, HONEY, 24)
	star(Vector3.UP * 1.083, 0.31, 0.109, BRASS)

func _lotus() -> void:
	for side in 12:
		frame.basis = Basis(Vector3.UP, side * TAU / 12)
		var height := 1.425 if side % 2 == 0 else 1.235
		var left := Vector3(-0.136, 1.138, 0.366)
		var heel := Vector3(0, 0.934, 0.36)
		var tip := Vector3(0, height, 0.492)
		var right := Vector3(0.136, 1.138, 0.366)
		var ridge := Vector3(0, 1.17, 0.452)
		face([heel, ridge, left], VERDIGRIS)
		face([left, ridge, tip], JADE)
		face([heel, right, ridge], VERDIGRIS)
		face([ridge, right, tip], VERDIGRIS)
		face([heel, left, tip, right], COPPER)
		rod(left, tip, 0.016, GOLD)
		rod(tip, right, 0.016, GOLD)
		rod(heel, tip, 0.017, BRASS)
		shaft(tip, 0.034, 0.085, GOLD, 6, 0.005)
	frame = Transform3D.IDENTITY

func _lantern() -> void:
	for side in 4:
		frame.basis = Basis(Vector3.UP, PI * 0.25 + side * PI * 0.5)
		rod(Vector3(0, 1, 0.38), Vector3(0, 1.94, 0.428), 0.025, BRASS)
		for height in [1.13, 1.83]:
			shaft(Vector3(0, height, 0.406), 0.055, 0.115, GOLD, 6, 0.027)
		for direction in [-1, 1]:
			rod(Vector3(0, 1.69, 0.416), Vector3(direction * 0.168, 1.91, 0.246), 0.016, GOLD)
			rod(Vector3(0, 1.3, 0.396), Vector3(direction * 0.155, 1.05, 0.235), 0.017, BRASS)
	frame = Transform3D.IDENTITY
	shaft(Vector3.UP * 1.94, 0.473, 0.072, GOLD, 8)
	shaft(Vector3.UP * 2.042, 0.46, 0.162, RED, 8, 0.228)
	shaft(Vector3.UP * 2.13, 0.263, 0.048, GOLD, 8, 0.209)
	shaft(Vector3.UP * 2.205, 0.203, 0.12, INK, 8, 0.085)
	shaft(Vector3.UP * 2.319, 0.086, 0.133, BRASS, 8, 0.03)
	frame.basis = Basis(Vector3.RIGHT, PI / 2)
	ring(Vector3.FORWARD * 2.462, 0.132, 0.035, GOLD)
	frame = Transform3D.IDENTITY

func _censer() -> void:
	for side in [-1, 1]:
		frame.basis = Basis(Vector3.UP, PI / 2 * side)
		var start := Vector3(0, 0.79, 0.18)
		for step in 13:
			var angle := lerpf(-1.35, 1.42, step / 12.0)
			var point := Vector3(0, 1.436 + 0.654 * sin(angle), 0.145 + 0.359 * cos(angle))
			rod(start, point, 0.037, GOLD)
			if step > 1 and step % 2 == 0:
				shaft(point, 0.056, 0.075, INK, 8, 0.04)
			start = point
		shaft(start, 0.09, 0.2, GOLD, 6, 0.0)
		rod(start, Vector3(0, 1.87, 0.19), 0.01, BRASS)
		shaft(Vector3(0, 1.841, 0.19), 0.046, 0.146, HONEY, 6, 0.01)
	frame = Transform3D.IDENTITY
	for side in 8:
		frame.basis = Basis(Vector3.UP, side * PI / 4)
		rod(Vector3(0, 1.03, 0.406), Vector3(0, 0.79, 0.417), 0.011, GOLD)
		panel([Vector2(-0.062, 0.767), Vector2(0, 0.631), Vector2(0.062, 0.767), Vector2(0, 0.85)], 0.443, 0.063, RED, 0.017)
	frame = Transform3D.IDENTITY
