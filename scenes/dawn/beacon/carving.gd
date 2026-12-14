extends "../village/joinery.gd"

const IRON := Color("47414b")
const COPPER := Color("b76239")
const TRIM := Color("d19351")
const PATINA := Color("486565")
const CEDAR := Color("985737")
const GILT := Color("f6ce83")
const MOSS := Color("789141")
const SHAFT := -0.035
const SPAN := 0.425
const PLAQUE := 0.28

var random := RandomNumberGenerator.new()

func post(variant: int) -> void:
	random.seed = 9103 + 97 * variant
	_turn([
		Vector3(0.151, -0.13, 0), Vector3(0.13, 0.12, -0.032),
		Vector3(0.1, 0.41, -0.057), Vector3(0.089, 0.63, -0.003),
		Vector3(0.088, 0.81, 0.027), Vector3(0.103, 1.025, 0.004),
		Vector3(0.083, 1.08, -0.011), Vector3(0.073, 1.163, SHAFT),
		Vector3(0.075, 1.69, SHAFT), Vector3(0.096, 1.716, SHAFT),
		Vector3(0.085, 1.765, SHAFT), Vector3(0.001, 1.77, SHAFT)
	], CEDAR, 12, TIMBER)
	frame.origin = Vector3(SHAFT, 0, 0)
	for level: float in [1.205, 1.464, 1.649]:
		rod(Vector3.UP * (level - 0.041), Vector3.UP * (level + 0.041), 0.087, IRON, 1.02, 12, METAL)
		for edge: float in [-0.036, 0.036]:
			var start := Vector3.UP * (level + edge)
			rod(start, start + Vector3.UP * 0.006, 0.09, TRIM, 1.0, 12, METAL)
		for stud in 6:
			oval(Vector3.UP * level + _radial(stud * TAU / 6) * 0.087, Vector3.ONE * 0.014, COPPER, Basis.IDENTITY, 6, METAL)
	_turn([
		Vector3(0.089, 1.735, 0), Vector3(0.122, 1.755, 0), Vector3(0.126, 1.771, 0),
		Vector3(0.076, 1.792, 0), Vector3(0.029, 1.836, 0), Vector3(0.009, 1.877, 0)
	], COPPER, 10)
	oval(Vector3.UP * 1.875, Vector3(0.021, 0.036, 0.021), TRIM, Basis.IDENTITY, 10, METAL)
	frame = Transform3D.IDENTITY
	_sign(variant)
	_undergrowth(variant)

func _radial(angle: float) -> Vector3:
	return Vector3(sin(angle), 0, cos(angle))

func _turn(profile: Array[Vector3], tint: Color, sides: int, finish := METAL) -> void:
	for row in profile.size():
		var node := profile[row]
		var slope := profile[mini(row + 1, profile.size() - 1)] - profile[maxi(row - 1, 0)]
		for face in sides + 1:
			var angle := (face - 0.5) * TAU / sides
			var relief := 0.0
			if finish == TIMBER:
				angle += 0.125 * sin(node.y * 5 + angle * 3)
				relief = 0.066 * sin(5 * angle + node.y * 1.6) + 0.046 * cos(4 * angle)
			var outward := _radial(angle)
			var position := Vector3(node.z, node.y, 0) + outward * node.x * (1.0 + relief)
			var normal := (outward * slope.y - Vector3.UP * slope.x).normalized()
			var surface := tint.darkened(0.085 - relief * 1.7 + 0.068 * sin(face * 2.4 + row * 0.65))
			vertex(position, normal, Color(surface, FINISH[finish]), Vector2(angle * 0.1, node.y))
		if row:
			strip(sides)

func _bracket(side: int, height: float) -> void:
	frame = Transform3D(Basis.IDENTITY, Vector3(SHAFT, 0, 0))
	var sweep: Array[Vector4] = [
		Vector4(0.053 * side, height - 0.257, 0, 0.033),
		Vector4(0.154 * side, height - 0.129, 0, 0.027),
		Vector4(0.292 * side, height + 0.053, 0, 0.023)
	]
	for step in 13:
		var angle := step * 0.514 - 0.74
		var radius := 0.117 - step * 0.008
		sweep.append(Vector4((SPAN + 0.008 + sin(angle) * radius) * side, height + 0.065 + cos(angle) * radius, 0, 0.022 - 0.001 * step))
	limb(sweep, IRON, 8)
	var terminal := sweep[-1]
	oval(Vector3(terminal.x, terminal.y, 0), Vector3.ONE * 0.019, TRIM, Basis.IDENTITY, 8, METAL)
	var stay: Array[Vector4] = [
		Vector4(0.07 * side, height - 0.026, 0, 0.024),
		Vector4(0.179 * side, height + 0.014, 0, 0.016),
		Vector4(0.252 * side, height + 0.005, 0, 0.013),
		Vector4(0.282 * side, height - 0.037, 0, 0.012),
		Vector4(0.263 * side, height - 0.074, 0, 0.011),
		Vector4(0.226 * side, height - 0.073, 0, 0.009),
		Vector4(0.224 * side, height - 0.049, 0, 0.006)
	]
	limb(stay, PATINA, 7)
	for strand in 2:
		var twist: Array[Vector4] = []
		for step in 24:
			var progress := step / 23.0
			var angle := progress * TAU * 3 + strand * PI
			var offset := cos(angle) * 0.024
			var center := Vector3(0.072, -0.225, 0).lerp(Vector3(0.277, 0.036, 0), progress)
			twist.append(Vector4((center.x + 0.785 * offset) * side, height + center.y - offset * 0.62, 0.024 * sin(angle), 0.006))
		limb(twist, COPPER if strand else PATINA, 5)

func lantern(side: int, high: bool, variant: int) -> Vector3:
	var size := 1.0 if high else 0.76
	var height := 1.685 if high else 1.494
	_bracket(side, height)
	var pivot := Vector3(SHAFT + side * SPAN, height, 0)
	var axes := Basis(Vector3.UP, 0.18 * side + 0.24 * variant).scaled(Vector3.ONE * size)
	frame = Transform3D(axes, pivot - Vector3.UP * 0.334 * size)
	var link: Array[Vector4] = []
	for index in 13:
		var angle := TAU * index / 12
		link.append(Vector4(0.028 * side * sin(angle), 0.303 + 0.059 * cos(angle), 0.046 * sin(angle), 0.009))
	limb(link, TRIM, 7)
	_turn([
		Vector3(0.002, -0.214, 0), Vector3(0.04, -0.179, 0), Vector3(0.112, -0.158, 0),
		Vector3(0.151, -0.151, 0), Vector3(0.154, -0.132, 0), Vector3(0.142, -0.119, 0)
	], COPPER, 12)
	rod(Vector3.DOWN * 0.131, Vector3.DOWN * 0.121, 0.154, TRIM, 1, 12, METAL)
	oval(Vector3.DOWN * 0.202, Vector3(0.021, 0.034, 0.021), TRIM, Basis.IDENTITY, 8, METAL)
	var roof := COPPER if high != (variant == 2) else PATINA
	_turn([
		Vector3(0.018, 0.122, 0), Vector3(0.185, 0.12, 0), Vector3(0.195, 0.132, 0),
		Vector3(0.19, 0.144, 0), Vector3(0.128, 0.157, 0), Vector3(0.078, 0.192, 0),
		Vector3(0.051, 0.227, 0), Vector3(0.051, 0.244, 0), Vector3(0.001, 0.258, 0)
	], roof, 12)
	rod(Vector3.UP * 0.134, Vector3.UP * 0.14, 0.197, TRIM, 0.99, 12, METAL)
	rod(Vector3.UP * 0.219, Vector3.UP * 0.229, 0.064, TRIM, 1, 12, METAL)
	for panel in 6:
		var angle := TAU * panel / 6
		var left := _radial(angle - PI / 6)
		var right := _radial(angle + PI / 6)
		var toward := _radial(angle)
		var base := Vector3.DOWN * 0.128 + left * 0.13
		var crown := Vector3.UP * 0.13 + left * 0.15
		rod(base, crown, 0.015, IRON, 1.08, 7, METAL)
		oval(left * 0.164 + Vector3.UP * 0.097, Vector3.ONE * 0.01, TRIM, Basis.IDENTITY, 6, METAL)
		var rib: Array[Vector4] = []
		for step: Vector2 in [Vector2(0.053, 0.225), Vector2(0.082, 0.191), Vector2(0.125, 0.16), Vector2(0.188, 0.142)]:
			rib.append(Vector4(toward.x * step.x, step.y, toward.z * step.x, 0.0045))
		limb(rib, TRIM, 5)
		for row in 5:
			var level := row * 0.25
			var center := Vector3.UP * (level * 0.254 - 0.126)
			var radius := lerpf(0.128, 0.148, level) + 0.006 * sin(PI * level)
			for column in 3:
				var transverse := column * 0.5
				var direction := left.lerp(right, transverse)
				var point := center + direction * radius + toward * (0.008 if column == 1 else 0.0)
				vertex(point, toward, Color.WHITE, Vector2(transverse, level))
			if row:
				strip(2)
	if high or variant == 0:
		_moth(side)
	return frame.origin

func _moth(side: int) -> void:
	var perched := frame
	frame = frame * Transform3D(Basis(Vector3.BACK, -0.56 * side) * Basis(Vector3.RIGHT, -0.42), Vector3(0.111 * side, 0.171, 0.14))
	for wing: int in [-1, 1]:
		for upper in [false, true]:
			var shade := Color("ffe4ac") if upper else Color("da8a4c")
			for row in 11:
				var reach := row * 0.1
				var fan := sin(PI * pow(reach, 1.36))
				for column in 5:
					var across := (1.0 - column * 0.5) * wing
					var rim := fan * across * 0.035
					var outward := (reach * (0.099 if upper else 0.051) - rim * 0.48) * wing
					var rise := reach * (0.053 if upper else -0.053) + rim
					var fold := reach * (0.056 if upper else 0.028) + fan * (0.009 - across * across * 0.006)
					var normal := Vector3(-0.49 * wing, 0.34 * across, 1).normalized()
					vertex(Vector3(outward, rise, fold), normal, Color(shade, FINISH[LINEN]), Vector2(reach, across))
				if row:
					strip(4)
		limb([Vector4(0, 0.018, 0, 0.0026), Vector4(0.009 * wing, 0.043, 0.008, 0.002), Vector4(0.029 * wing, 0.059, 0.011, 0.0011)], TRIM, 5)
	oval(Vector3.ZERO, Vector3(0.01, 0.036, 0.013), Color("80452e"))
	oval(Vector3.UP * 0.017, Vector3(0.013, 0.015, 0.014), Color("f5cb89"))
	frame = perched

func _sign(variant: int) -> void:
	frame = Transform3D(Basis(Vector3.BACK, -0.058 + 0.048 * variant), Vector3(0, 0.761, 0.118))
	var border := PackedVector2Array([
		Vector2(-0.653, 0.009), Vector2(-0.435, -0.177), Vector2(-0.434, -0.116),
		Vector2(-0.193, -0.125), Vector2(0.158, -0.112), Vector2(0.194, -0.083),
		Vector2(0.173, -0.021), Vector2(0.119, -0.009), Vector2(0.176, -0.004),
		Vector2(0.192, 0.086), Vector2(0.16, 0.121), Vector2(-0.192, 0.113),
		Vector2(-0.427, 0.13), Vector2(-0.411, 0.18)
	])
	var count := border.size()
	var center := Vector2(-0.198, 0.0)
	for row in 4:
		var depth: float = [-0.04, -0.028, 0.027, 0.042][row]
		var bevel := row == 0 or row == 3
		var start := vertices.size()
		for index in count + 1:
			var corner := border[index % count]
			var tangent := (border[(index + 1) % count] - border[index - 1]).normalized()
			var normal := Vector3(tangent.y, -tangent.x, 0.0)
			var shade := CEDAR.darkened(0.12 + 0.09 * cos(index * 3.2))
			if bevel:
				corner = center + (corner - center) * Vector2(0.968, 0.881)
				normal = Vector3.BACK * signf(depth)
				shade = Color("a9683e")
			vertex(Vector3(corner.x, corner.y, depth), normal, Color(shade, PLAQUE), Vector2(corner.y, corner.x))
		if row:
			strip(count)
		if bevel:
			var triangles := Geometry2D.triangulate_polygon(border)
			if row:
				triangles.reverse()
			for index in triangles:
				indices.append(start + index)
	for side in [-1, 1]:
		oval(Vector3(0.028, side * 0.057, 0.043), Vector3(0.023, 0.023, 0.009), IRON, Basis.IDENTITY, 8, METAL)
		oval(Vector3(0.028, side * 0.057, 0.051), Vector3(0.013, 0.013, 0.008), TRIM, Basis.IDENTITY, 6, METAL)
		leaf(Vector3(-0.579, 0.007, 0.043), Vector3(-0.455, 0.102 * side, 0.043), 0.016, GILT, Vector3.BACK)
		for grain in 3:
			var root := Vector3(-0.406 + 0.031 * grain, 0.008, 0.043)
			leaf(root, root + Vector3(-0.032, side * 0.04, 0), 0.009, TRIM, Vector3.BACK)
	leaf(Vector3(-0.578, 0.007, 0.043), Vector3(-0.298, 0.009, 0.043), 0.013, GILT, Vector3.BACK)
	var hub := Vector3(-0.197, 0.014, 0.046)
	for spoke in 8:
		var radius := Vector3.UP.rotated(Vector3.BACK, spoke * PI / 4.0)
		var next := radius.rotated(Vector3.BACK, PI / 4.0)
		rod(hub, hub + radius * 0.072, 0.0043, GILT, 1.0, 5)
		rod(hub + radius * 0.061, hub + next * 0.061, 0.006, GILT, 1.0, 5)
		var paddle := radius.cross(Vector3.BACK) * 0.012
		rod(hub + radius * 0.072 - paddle, hub + radius * 0.072 + paddle, 0.005, GILT, 1.0, 5)
	oval(hub, Vector3(0.015, 0.015, 0.009), GILT)
	for wave in 2:
		var stream: Array[Vector4] = []
		for point in 8:
			stream.append(Vector4(-0.303 + 0.03 * point, -0.059 - 0.022 * wave + sin(point * 2.45) * 0.007, 0.046, 0.005))
		limb(stream, GILT, 5)
	frame = Transform3D.IDENTITY

func _undergrowth(variant: int) -> void:
	var last := Vector3.ZERO
	for node in 34:
		var angle := 0.48 * node + variant
		var level := 0.041 * node
		var along := _radial(angle)
		var drift := Vector3(-0.043 * sin(level * 5.85), level, 0.0)
		var stem := drift + along * (0.13 - 0.029 * level)
		if level > 0.6 and level < 0.905:
			stem.z = minf(stem.z, 0.067)
		rod(last, stem, 0.009, Color("535031"), 0.89, 5)
		last = stem
		for side in [-1, 1]:
			var out := along.rotated(Vector3.UP, side * 0.94)
			var tip := stem + (out + Vector3.DOWN * 0.83) * random.randf_range(0.066, 0.13)
			var shade := Color("709445").darkened(random.randf_range(-0.11, 0.34))
			leaf(stem, tip, 0.044, shade, along + Vector3.UP * 0.32)
			leaf(stem, tip.lerp(stem, 0.22) + Vector3.UP * 0.027, 0.023, shade, along)
		if node % 8 == 2 and absf(level - 0.76) > 0.18:
			var cluster := stem + along * 0.096
			rod(stem, cluster + Vector3.DOWN * 0.016, 0.004, MOSS, 0.57, 4)
			for berry in 4:
				var fruit := cluster + _radial(berry * 2.4) * 0.016 + Vector3.DOWN * (0.012 * berry)
				oval(fruit, Vector3.ONE * 0.017, Color("b84033").lightened(berry * 0.042), Basis.IDENTITY, 8)
	for rock in 16:
		var angle := 2.4 * rock
		var size := random.randf_range(0.072, 0.216) * (1.0 - rock * 0.034)
		var center := _radial(angle) * (0.145 + 0.022 * rock)
		var axis := Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, random.randf_range(-0.36, 0.36))
		var shape := Vector3(size, size * 0.83, size * 0.82)
		oval(center, shape, Color("6b677b"), axis, 7)
		oval(center + axis.y * size * 0.43, shape * Vector3(0.898, 0.64, 0.87), MOSS.darkened(random.randf() * 0.33), axis, 8)
	for tuft in 8:
		var angle := 2.4 * tuft + variant * 0.47
		var base := _radial(angle) * 0.215
		for blade in 9:
			var start := base + _radial(angle + blade * 2.4) * 0.085
			var tip := start + _radial(angle + blade * 0.6) * random.randf_range(0.12, 0.24) + Vector3.UP * random.randf_range(0.13, 0.28)
			leaf(start, tip, random.randf_range(0.015, 0.044), MOSS.darkened(random.randf_range(-0.21, 0.38)), Vector3.UP)
		if tuft % 2:
			var tilt := _radial(angle)
			var stem := base + tilt * 0.027 + Vector3.UP * 0.06
			var height := random.randf_range(0.25, 0.43)
			for segment in 9:
				var progress := (segment + 1) / 9.0
				var frond := base + tilt * height * progress + Vector3.UP * (0.06 + height * sin(progress * 2.25))
				rod(stem, frond, 0.004, MOSS, 0.91, 4)
				for side in [-1, 1]:
					var spread := tilt.rotated(Vector3.UP, 1.09 * side)
					var tip := frond + spread * (0.136 - progress * 0.104) + Vector3.UP * 0.034
					leaf(frond, tip, 0.023 - 0.012 * progress, MOSS.lightened(0.13 * progress), Vector3.UP - tilt)
				stem = frond
