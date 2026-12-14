extends RefCounted

enum { BARK, HOLLOW, MOSS, NEEDLES, BRACKET, GILLS, SPORE }

const TIMBER := Color("754b40")
const REINDEER := Color("c0bb59")
const LOWER_SHELF := Vector3(-1.61, 0.74, 2.19)
const UPPER_SHELF := Vector3(1.58, 1.47, 1.93)

var _mesh := SurfaceTool.new()
var _count := 0
var _random := RandomNumberGenerator.new()

func build() -> ArrayMesh:
	_random.seed = 190887
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bole()
	_roots()
	_crown()
	_threshold()
	_spores()
	return _mesh.commit()

func _threshold() -> void:
	_limb([
		Vector4(-1.76, 0.61, 1.62, 0.22), Vector4(-1.39, 0.12, 1.92, 0.20),
		Vector4(-1.09, 0.04, 1.48, 0.18), Vector4(-0.63, 0.04, 1.26, 0.13),
		Vector4(-0.24, 0.04, 0.88, 0.12), Vector4(0.64, -0.09, 0.63, 0.072)], 12, true)
	_limb([
		Vector4(1.74, 0.88, 1.49, 0.26), Vector4(1.32, 0.34, 1.84, 0.20),
		Vector4(1.19, 0.12, 1.64, 0.19), Vector4(0.92, 0.02, 1.14, 0.16),
		Vector4(0.33, 0.03, 1.36, 0.12), Vector4(-0.25, -0.19, 1.75, 0.06)], 12, true)

func _point(at: Vector3, normal: Vector3, color: Color, style: int, uv: Vector2, weight := 0.0) -> void:
	if at.z > 2.25:
		at.z = 2.25 + 0.26 * tanh((at.z - 2.25) / 0.26)
	_mesh.set_normal(normal.normalized())
	_mesh.set_color(color)
	_mesh.set_uv(uv)
	_mesh.set_uv2(Vector2(style, weight))
	_mesh.add_vertex(at)
	_count += 1

func _band(width: int, from_tip := false, to_tip := false) -> void:
	for left in range(_count - width * 2, _count - width - 1):
		if not from_tip:
			_mesh.add_index(left)
			_mesh.add_index(left + width)
			_mesh.add_index(left + 1)
		if not to_tip:
			_mesh.add_index(left + 1)
			_mesh.add_index(left + width)
			_mesh.add_index(left + width + 1)

func _axis(angle: float) -> Vector3:
	return Vector3(sin(angle), 0, cos(angle))

func _spine(height: float) -> Vector3:
	var rise := maxf(height, 0)
	return Vector3(0.33 * sin(rise * 0.69 - 0.47) - rise * 0.046, height, 0.17 * sin(rise * 0.91))

func _bole() -> void:
	var right := PackedVector3Array()
	var left := PackedVector3Array()
	var sides := 80
	var brow := 17
	for row in 53:
		var arc := clampf((row - 2) / float(brow - 2), 0, 1)
		var height := 2.98 * sin(arc * PI * 0.5)
		if row < 2:
			height = -6.25 if row == 0 else -0.76
		elif row > brow:
			height += pow((row - brow) / 35.0, 1.29) * 13.42
		var rise := maxf(height, 0)
		var radius := 0.118 * (16.5 - rise) + 0.62 * exp(-rise * 0.66)
		var opening := 0.59 * pow(maxf(0, 1.0 - arc * arc), 0.51)
		var center := _spine(height)
		for side in sides + 1:
			var across := float(side) / sides
			var angle := lerpf(opening, TAU - opening, across)
			var knot := angle + rise * 0.18 + 0.14 * sin(3.0 * angle - rise * 0.8)
			var flute := 0.081 * sin(7 * knot) + 0.048 * sin(13 * angle - rise * 0.6) + 0.025 * sin(knot * 19)
			var swell := 0.085 * exp(-absf(height - 2.96) * 2) * maxf(0.0, cos(angle))
			var direction := _axis(angle + 0.054 * sin(3.0 * angle + rise * 0.8))
			var point := center + direction * Vector3(1, 0, 0.78) * radius * (1.0 + flute + swell)
			point.y += 0.065 * sin(4.0 * angle + height * 2.3) * minf(radius, 1.0)
			var shade := 0.9 + flute * 1.85 + 0.07 * sin(angle * 17 + height * 0.7)
			var normal := direction + Vector3.UP * (0.13 + 0.34 * exp(-rise))
			_point(point, normal, TIMBER * shade, BARK, Vector2(across * 11.6 + 0.04 * sin(knot * 4.0), height))
			if row > 0 and row <= brow:
				if side == 0:
					right.append(point)
				elif side == sides and row < brow:
					left.append(point)
		if row > 0:
			_band(sides + 1)
	left.reverse()
	right.append_array(left)
	_passage(right)

func _passage(rim: PackedVector3Array) -> void:
	var foot := rim[-1]
	for base in range(1, 13):
		rim.append(foot.lerp(rim[0], base / 12.0))
	for row in 34:
		var depth := row / 33.0
		var bend := Vector3(0.31 * sin(depth * 5.6) + 0.19, 0.55 - depth * 0.12, -1.32)
		var sill := bend.y * depth * depth - 0.18 * (1.0 - depth) ** 4
		var taper := 1.0 - smoothstep(0.62, 1.0, depth)
		for side in rim.size():
			var across := float(side) / (rim.size() - 1)
			var angle := TAU * across - PI * 0.23
			var wrinkle := sin(angle * 10 + depth * 4.0) + 0.74 * sin(depth * 41 - angle * 5)
			var point := rim[side].lerp(bend, depth)
			var furrow := sin(depth * 31.0 + sin(angle * 3.0) * 0.96 + wrinkle * 0.44)
			var swell := sin(depth * PI) * (0.23 + wrinkle * 0.035 + 0.083 * furrow)
			swell += depth * 0.19 * (1.0 - smoothstep(0.88, 1.0, depth))
			point += Vector3(cos(angle), sin(angle), 0) * swell
			point.y = maxf(point.y, sill + 0.024 * wrinkle * (1.0 - depth))
			var normal := Vector3(-cos(angle) * taper, -sin(angle) * taper, 0.27 + depth * 0.84 - 0.39 * furrow)
			var shade := 0.59 + (0.07 * wrinkle - 0.16 * furrow) * taper
			_point(point, normal, Color("694437") * shade, HOLLOW, Vector2(across * 8.0, depth))
		if row > 0:
			_band(rim.size(), false, row == 33)

func _roots() -> void:
	_limb([
		Vector4(0.32, 6.8, 0.33, 0.19), Vector4(0.61, 5.11, 0.64, 0.42),
		Vector4(0.33, 3.77, 1.08, 0.52), Vector4(-0.15, 3.22, 1.47, 0.38),
		Vector4(-0.96, 2.74, 1.42, 0.43), Vector4(-1.61, 1.74, 1.36, 0.58),
		Vector4(-1.91, 0.67, 1.67, 0.61), Vector4(-2.51, 0.08, 1.96, 0.36),
		Vector4(-3.33, -0.41, 2.12, 0.12)], 19, true)
	_limb([
		Vector4(-1.15, 6.8, 0.0, 0.23), Vector4(-0.62, 4.9, 0.93, 0.45),
		Vector4(-0.39, 3.89, 1.12, 0.44), Vector4(0.38, 3.14, 1.45, 0.36),
		Vector4(1.11, 2.49, 1.42, 0.46), Vector4(1.48, 1.58, 1.58, 0.46),
		Vector4(1.99, 0.61, 1.55, 0.68), Vector4(3.25, 0.22, 1.93, 0.41),
		Vector4(4.36, -0.26, 2.19, 0.13)], 19, true)
	for signum: float in [-1.0, 1.0]:
		var shift := signum * 0.23
		_limb([
			Vector4(signum * 0.46, 7.43, -0.31, 0.39), Vector4(signum * 1.06, 5.05, 0.24, 0.69),
			Vector4(signum * 1.39, 3.25, 0.53, 0.55), Vector4(signum * 2.32, 1.49 + shift, 0.52, 0.79),
			Vector4(signum * 3.11, 0.97 + shift, 0.56, 0.78), Vector4(signum * 4.08, 0.50 + shift, 1.33, 0.55),
			Vector4(signum * 5.19, 0.13, 1.28, 0.38), Vector4(signum * 6.27, -0.52, 1.89, 0.18)], 18, true)
		_limb([
			Vector4(signum * 0.57, 8.29, -0.53, 0.34), Vector4(signum * 1.0, 5.24, -0.61, 0.55),
			Vector4(signum * 1.58, 3.07, -0.39, 0.58), Vector4(signum * 2.42, 1.62, -0.74, 0.68),
			Vector4(signum * 3.7, 0.76, -0.58, 0.56), Vector4(signum * 4.89, 0.14, -0.83, 0.42),
			Vector4(signum * 6.25, -2.15, -1.94, 0.34), Vector4(signum * 7.54, -6.24, -2.78, 0.15)], 16, true)
		_limb([
			Vector4(signum * 0.86, 2.90, 1.48, 0.19), Vector4(signum * 1.53, 2.01, 1.28, 0.31),
			Vector4(signum * 2.36, 1.27, 1.19, 0.32), Vector4(signum * 3.25, 0.75 + shift, 1.33, 0.29),
			Vector4(signum * 3.91, 0.36, 1.77, 0.20), Vector4(signum * 4.66, 0.08, 2.17, 0.14),
			Vector4(signum * 5.64, -0.22, 2.46, 0.08)], 12, true)
	for patch: Vector4 in [
		Vector4(-1.16, 2.89, 1.59, 0.26), Vector4(-0.88, 3.01, 1.61, 0.32),
		Vector4(-0.57, 3.27, 1.62, 0.32), Vector4(-0.32, 3.37, 1.62, 0.28),
		Vector4(-0.16, 3.38, 1.76, 0.14), Vector4(0.36, 3.39, 1.51, 0.19),
		Vector4(0.54, 3.23, 1.62, 0.21), Vector4(0.72, 3.12, 1.57, 0.26)]:
		var center := Vector3(patch.x, patch.y, patch.z)
		_cushion(center, patch.w)
		_beard(center, patch.w, patch.w * 2.29, REINDEER * 0.85)
	_bracket(UPPER_SHELF, 0.39)
	_bracket(UPPER_SHELF + Vector3(0.21, -0.24, 0.10), 0.25)
	_bracket(UPPER_SHELF + Vector3(-0.08, -0.33, -0.01), 0.17)
	_bracket(LOWER_SHELF, 0.28)
	_bracket(LOWER_SHELF + Vector3(-0.18, -0.2, 0.03), 0.21)
	_bracket(LOWER_SHELF + Vector3(-0.44, -0.31, -0.06), 0.14)
	_bracket(Vector3(-1.13, 2.63, 1.65), 0.29, 0.08)
	_bracket(Vector3(-0.97, 2.47, 1.74), 0.17, 0.12)

func _limb(path: Array[Vector4], sides: int, moss: bool) -> void:
	var patches: Array[Vector4] = []
	var steps := 5 if moss else 1
	var cross := Vector3.BACK
	var distance := 0.0
	var last := Vector3(path[0].x, path[0].y, path[0].z)
	var phase := _random.randf() * TAU
	for row in (path.size() - 1) * steps + 1:
		var index := mini(row / steps, path.size() - 2)
		var along := float(row) / steps - index
		var sample := path[index].cubic_interpolate(path[index + 1], path[maxi(0, index - 1)], path[mini(path.size() - 1, index + 2)], along)
		var center := Vector3(sample.x, sample.y, sample.z)
		var tangent := (center - last).normalized()
		if row == 0:
			tangent = (Vector3(path[1].x, path[1].y, path[1].z) - center).normalized()
		distance += last.distance_to(center)
		last = center
		var across := tangent.cross(cross).normalized()
		cross = across.cross(tangent)
		for side in sides + 1:
			var width := float(side) / sides
			var angle := TAU * width + 0.54 * sin(distance * 0.78 + phase)
			var direction := cos(angle) * cross + sin(angle) * across
			var fold := sin(5.0 * angle + distance * 1.7) + 0.5 * sin(8 * angle - distance * 2.1)
			var point := center + direction * (sample.w * (1.0 + fold * 0.088))
			var shade := 0.9 + 0.15 * fold + 0.11 * direction.y
			_point(point, direction, TIMBER * shade, BARK, Vector2(width * path[2].w * TAU, distance))
			if moss and point.y > 0.1 and direction.y > 0.25 and direction.z > -0.15:
				var spread := 0.28 + 0.35 * sin(phase + distance * 2.71)
				if _random.randf() < spread:
					patches.append(Vector4(point.x, point.y, point.z, minf(0.35, sample.w * _random.randf_range(0.28, 0.76))))
		if row > 0:
			_band(sides + 1)
	for spot in patches:
		_cushion(Vector3(spot.x, spot.y, spot.z), spot.w)

func _cushion(center: Vector3, size: float) -> void:
	var color := REINDEER.lerp(Color("647e35"), _random.randf()) * _random.randf_range(0.72, 1.03)
	for row in 4:
		var radius := sin(row * PI / 3.0) * size
		for side in 8:
			var angle := TAU * side / 7.0
			var lump := _axis(angle) * radius * _random.randf_range(0.78, 1.2)
			lump.y = size * (0.30 * row - 0.52) + radius * _random.randf_range(-0.24, 0.22)
			_point(center + lump, lump * Vector3(1, 3.2, 1), color * (0.48 + 0.17 * row), MOSS, Vector2.ZERO)
		if row > 0:
			_band(8, row == 1, row == 3)
	if center.z > 0.25:
		_beard(center, size * 0.96, size * _random.randf_range(0.72, 2.68), color)

func _beard(center: Vector3, reach: float, length: float, tint: Color) -> void:
	for tuft in 8:
		var angle := _random.randf_range(-1.36, 1.36)
		var extent := _axis(angle) * reach * _random.randf_range(0.8, 1.62)
		var thickness := reach * _random.randf_range(0.09, 0.32)
		var spread := _axis(angle + 1.57) * thickness
		var fall := length * _random.randf_range(0.38, 1.08)
		var color := tint * _random.randf_range(0.79, 1.15)
		for row in 7:
			var along := row / 6.0
			var spine := center + extent * sin(along * 1.87) + Vector3.UP * (reach * (0.16 + along) - (fall + reach) * along * along)
			spine.x += thickness * 0.61 * sin(along * 8 + angle * 9)
			for edge in 2:
				var width := (1.0 - along) * (1.62 if (edge + row) % 2 else 0.34)
				var tip := spine + spread * width * (1 - 2 * edge)
				var normal := extent * along + Vector3.UP * reach * (1.0 - along)
				_point(tip, normal, color * (0.86 + 0.22 * sin(along * 5.3)), MOSS, Vector2(edge, along), fall * along * along)
			if row > 0:
				_band(2, false, row == 6)

func _bracket(center: Vector3, size: float, intensity := 1.0) -> void:
	var rings := [Vector2(0.01, -0.54), Vector2(0.38, -0.24), Vector2(0.96, -0.09), Vector2(1.0, 0), Vector2(0.88, 0.11), Vector2(0.74, 0.17), Vector2(0.70, 0.25), Vector2(0.40, 0.37), Vector2(0.01, 0.50)]
	var palette := ["512319", "916045", "eda963", "ffdc88", "e57836", "9a3e27", "b45b34", "782d1d", "5a251d"]
	var glow := [0.0, 0.16, 0.85, 1.0, 0.22, 0.03, 0.08, 0.01, 0.0]
	for row in rings.size():
		var shape: Vector2 = rings[row]
		var slope: Vector2 = rings[mini(rings.size() - 1, row + 1)] - rings[maxi(0, row - 1)]
		var color := Color(Color(palette[row]), glow[row] * intensity)
		for side in 27:
			var angle := (float(side) / 26 - 0.5) * 3.88
			var rim := _axis(angle) * shape.x * (1.0 + 0.045 * sin(9.0 * angle) + 0.068 * sin(4.0 * angle))
			rim.y = shape.y + 0.09 * rim.x + shape.x * (0.06 * cos(angle * 4.0) + 0.03 * sin(angle * 13.0))
			var normal := _axis(angle) * slope.y - Vector3.UP * slope.x
			_point(center + rim * size, normal, color, GILLS if row <= 2 else BRACKET, Vector2(angle, shape.x))
		if row > 0:
			_band(27)

func _crown() -> void:
	for tier in 10:
		var height := 6.44 + 1.05 * tier
		var progress := tier / 10.0
		for branch in 7:
			var angle := (branch + _random.randf_range(-0.17, 0.17)) * TAU / 7 + tier * 2.41
			var axis := _axis(angle)
			var side := axis.cross(Vector3.UP)
			var length := (5.97 - 5.46 * progress) * _random.randf_range(0.76, 1.08)
			var bridge_side := smoothstep(0.08, 0.76, axis.x - axis.z)
			length *= 1.0 - 0.69 * bridge_side * (1.0 - smoothstep(0, 4, tier))
			if axis.z > 0:
				length = minf(length, 1.61 / axis.z)
			var root := _spine(height + _random.randf_range(-0.49, 0.49))
			var bend := _random.randf_range(-0.18, 0.18) * length
			var droop := _random.randf_range(0.14, 0.31) * length
			var size := length * 0.068
			var limb: Array[Vector4] = []
			var color := Color("20604e").lerp(Color("38665a"), _random.randf()) * _random.randf_range(0.8, 1.12)
			for step in 9:
				var along := float(step) / 8.0
				var center := root + axis * along * length + side * bend * sin(along * 3.67)
				center.y += (along * -0.37 - sin(along * PI) * 0.67) * droop + 0.12 * sin(along * 8.0) + progress * along * 0.29
				var radius := size * (1.0 - 0.96 * along)
				limb.append(Vector4(center.x, center.y, center.z, radius))
				if tier < 2 and step in [3, 5, 6] and axis.z > -0.35:
					_beard(center, size * 0.79, length * _random.randf_range(0.17, 0.51), REINDEER * 0.75)
				if step < 2 or (tier == 0 and step < 4):
					continue
				for signum: float in [-1, 1]:
					var fan := length * (0.42 - 0.22 * along) * _random.randf_range(0.72, 1.17)
					var reach := axis * length * 0.27 + signum * side * fan * (1.0 - along * 0.46)
					reach.y -= fan * _random.randf_range(0.62, 1.31)
					_frond(center, reach, color * (0.78 + 0.3 * along))
			_limb(limb, 9 if tier < 3 else 5, false)

func _frond(root: Vector3, reach: Vector3, color: Color) -> void:
	var across := reach.cross(Vector3.UP).normalized()
	var size := reach.length()
	var top := across.cross(reach).normalized()
	for row in 11:
		var along := row * 0.1
		var bow := size * 0.12 * sin(along * PI)
		var stem := root + reach * along + Vector3.UP * bow
		var width := sin(PI * (0.26 + 0.74 * along)) * size * 0.33
		for side in range(-1, 2):
			var point := stem
			if side != 0:
				var scale := _random.randf_range(0.81, 1.27) * (1.0 if row % 2 else 0.44)
				point += (across * side + reach.normalized() * 0.62 - Vector3.UP * 0.51) * width * scale
			var value := 0.51 + 0.51 * along + (0.18 if side == 0 else 0.0)
			_point(point, top + across * side * 0.72, color * value, NEEDLES, Vector2(side, along), along * size)
		if row > 0:
			_band(3, false, row == 10)

func _spores() -> void:
	for index in 15:
		var center := Vector3(_random.randf_range(-1.04, 1.04), _random.randf_range(0.1, 1.67), _random.randf_range(0.16, 2.24))
		var radius := _random.randf_range(0.004, 0.013)
		var phase := _random.randf_range(0, TAU)
		for corner: Vector2 in [Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2.RIGHT]:
			var point := center + Vector3(corner.x, corner.y * 1.36, 0) * radius
			_point(point, Vector3.BACK, Color("ffc062"), SPORE, Vector2(phase, 0))
		_band(2)
