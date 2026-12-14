extends "sculpt.gd"

const Sculpt := preload("sculpt.gd")
const HAIR := [Color("e8cf9f"), Color("613323"), Color("be5728"), Color("763521"), Color("302239")]
const GOLD := Color("e2ad5755")
const SKIN := [Color("d49a7f"), Color("d88760"), Color("e8a77c"), Color("c17b57"), Color("b96f55")]
const FACE := [
	Vector4(-15.35, 0.1, 0.1, 8.5),
	Vector4(-15, 3.38, 2.67, 8.17),
	Vector4(-13.6, 6.65, 5.34, 6.62),
	Vector4(-11.5, 9.18, 8.6, 4.31),
	Vector4(-8, 11.39, 11.3, 1.93),
	Vector4(-5.65, 12.58, 12.3, 1.34),
	Vector4(-3.2, 13.43, 13.27, 0.6),
	Vector4(-1.6, 13.87, 13.4, 0.45),
	Vector4(0, 14.05, 13.42, 0.25),
	Vector4(1.7, 14.06, 13.4, 0.22),
	Vector4(3.43, 14.16, 13.52, 0.26),
	Vector4(5.3, 14.25, 13.8, 0.38),
	Vector4(8.7, 14.2, 13.66, 0),
	Vector4(12, 13, 12.4, 0),
	Vector4(15.7, 9, 9, 0),
	Vector4(17, 0.1, 0.1, 0)
]

var variant: int


func _init(index: int) -> void:
	variant = index
	const SIDES := 64
	var jaw: float = [1.32, 1.38, -0.81, 2.85, -0.53][index]
	var chin: float = [0.0, 0.78, 1.22, 0.0, -0.34][index]
	var bridge: float = [6.8, 4.43, 3.18, 5.75, 4.12][index]
	var tip: float = [-4.3, -2.94, -2.84, -3.49, -3.73][index]
	var breadth: float = [2.91, 2.55, 1.92, 3.22, 2.09][index]
	var crooked: float = [-0.39, 0.12, -0.08, 0.57, 0.1][index]
	var overhang: float = [1.05, 0.0, 0.0, 0.0, 0.0][index]
	var hollow: float = [1.12, 0.64, 0.64, 0.64, 0.64][index]
	var pouch: float = [0.38, 0.0, 0.0, 0.0, 0.0][index]
	var sections: Array[Vector4] = []
	for row in FACE.size() - 1:
		var section: Vector4 = FACE[row]
		var other: Vector4 = FACE[row + 1]
		var count := ceili((other.x - section.x) * (1.72 if row >= 3 and row <= 10 else 0.53))
		for step in count:
			sections.append(section.cubic_interpolate(other, FACE[maxi(0, row - 1)], FACE[mini(FACE.size() - 1, row + 2)], float(step) / count))
	sections.append(FACE[-1])
	for row in sections.size():
		var section := sections[row]
		var level := section.x + chin * smoothstep(-5.0, -15.35, section.x)
		var width := section.y + jaw * smoothstep(-2.2, -11, section.x) * smoothstep(-15.35, -9.6, section.x)
		var bulb := exp(-pow((level - tip) / 1.88, 2))
		var strength := smoothstep(tip - 3.1, tip + 1.35, level) * smoothstep(7.5, tip + 0.18, level)
		for side in SIDES:
			var angle := TAU * side / SIDES
			angle -= 0.64 * sin(angle)
			var across := sin(angle) * width
			var curve := cos(angle)
			var depth := section.w + section.z * curve
			var shade: Color = SKIN[index]
			if curve > 0.0:
				var cheek := exp(-pow((absf(across) - 8.31) / 4.52, 2) - pow((level + 4.26 - absf(across) * 0.15) / 3.23, 2))
				var socket := exp(-pow((absf(across) - 5.65) / 3.65, 2) - pow((level - 1.69) / 2.4, 2))
				var ridge := across - crooked * strength
				var nose := 0.53 * strength * exp(-pow(ridge / 1.59, 2)) + 0.61 * bulb * exp(-pow(ridge / breadth, 2))
				var nostril := exp(-pow((absf(ridge) - breadth * 0.86) / 1.08, 2) - pow((level - tip + 0.31) / 0.94, 2))
				var ledge := exp(-pow((absf(across) - 5.2) / 3.9, 2) - pow((level - 4.3 + 0.05 * absf(across)) / 1.2, 2))
				var bag := exp(-pow((absf(across) - 5.9) / 2.4, 2) - pow((level + 0.8) / 0.72, 2))
				depth += section.z * curve * 0.43 * (1.0 - curve) + cheek * 1.08 + bridge * nose + 0.68 * nostril - socket * hollow
				depth += overhang * ledge + pouch * bag
				shade = shade.lerp(Color("c44a37"), cheek * 0.45 + nose * 0.53 + nostril * 0.21)
				shade = shade.lerp(Color("884139"), socket * (0.38 + 0.2 * pouch) + bag * pouch * 0.6)
			vertices.append(Vector3(across, level, depth))
			colors.append(shade)
		if row > 0:
			_join((row - 1) * SIDES, SIDES)
	_smooth(0, sections.size(), SIDES)


func braid(side: int) -> Sculpt:
	const STEPS := 56
	const SIDES := 10
	var plait := Sculpt.new()
	plait.fiber = 0.7
	var start := Vector3(-side * 0.93, 2.81, -0.51)
	var arc := Vector3(side * 2.69, -8.73, 4.61)
	var knot := Vector3(-side * 5.63, -17.48, 7.72)
	var hair: Color = HAIR[variant]
	for strand in 3:
		var first := plait.vertices.size()
		var dye := hair.darkened(0.08 * strand)
		dye.a = plait.fiber
		for step in STEPS + 1:
			var phase := float(step) / STEPS
			var twist := TAU * (phase * 1.56 + float(strand) / 3.0)
			var path := start.lerp(arc, phase).lerp(arc.lerp(knot, phase), phase)
			var scale := 1.0 - 0.18 * phase - 0.24 * smoothstep(0.92, 1.0, phase)
			scale *= maxf(0.002, smoothstep(0.0, 0.11, phase))
			var center := path + Vector3(side * 1.95 * sin(twist), 0, 1.21 * sin(2 * twist)) * scale
			for point in SIDES:
				var angle := TAU * point / SIDES
				var offset := Vector3(1.51 * cos(angle), 0, 1.36 * sin(angle))
				plait.vertices.append(center + offset * scale)
				plait.colors.append(dye.lightened(0.075 * pow(maxf(0.0, sin(angle + 0.6)), 8)))
			if step > 0:
				plait._join(first + (step - 1) * SIDES, SIDES)
		plait._smooth(first, STEPS + 1, SIDES)
	var tilt := Vector3(-0.2, 0, -side * 0.41)
	plait.oval(knot, Vector3(2.84, 1.39, 2.67), GOLD, tilt, 16, 0.64)
	for curl in 3:
		var bend := knot + Vector3(side * (curl - 3.4), -3.9, curl - 1.33)
		var end := knot + Vector3(side * (2.31 - 1.7 * curl), -6.68 + curl * 0.58, 0.8 - curl)
		plait.lock(knot, bend, end, 1.46, 1.27, hair.darkened(curl * 0.07))
	return plait


func brow(side: int) -> Sculpt:
	var strands := Sculpt.new()
	strands.fiber = 0.72
	var width: float = [1.23, 0.94, 0.65, 1.32, 0.58][variant]
	var dye: Color = Color("c7b394") if variant == 0 else HAIR[variant].darkened(0.3)
	var inner: float = [-1.21, -0.96, -0.68, -0.05, -0.84][variant]
	var outer: float = [2.52, -0.17, 0.06, -0.32, 0.37][variant]
	var arch: float = [0.74, 0.91, 1.19, 0.62, 1.82][variant]
	if variant == 0:
		for strand in 13:
			var share := strand / 12.0
			var jitter := sin(strand * 2.71)
			strands.lock(
				Vector3(side * (-4.6 + 2.2 * share), -1.3 + 0.35 * jitter + 0.3 * share, 1.45 - 0.7 * share),
				Vector3(side * (0.4 + 2.2 * share), 1.35 + 0.7 * share - 0.25 * jitter, 1.1 - 0.9 * share),
				Vector3(side * (6.4 + 2.6 * share + 0.4 * jitter), 2.0 + 3.1 * share + 0.5 * jitter, -1.6 - 1.8 * share),
				0.74 - 0.26 * share, 0.62 - 0.18 * share, dye.lightened(0.04 + 0.1 * jitter), 9, 0.85
			)
		return strands
	var start := Vector3(-4.06 * side, inner, 1.23)
	strands.lock(start, Vector3(0.33 * side, arch, 0.41), Vector3(5.59 * side, outer, -3.15), width, 1.05, dye)
	strands.lock(
		start + Vector3(0, 0.16, 0.21), Vector3(0.6 * side, arch + 0.86 * width, 0.65), Vector3(4.44 * side, outer * 0.58, -1.74),
		width * 0.72, 0.71, dye.lightened(0.13)
	)
	return strands


func features() -> Sculpt:
	var face := Sculpt.new()
	var hair: Color = HAIR[variant]
	var skin: Color = SKIN[variant]
	face.fiber = 0.72
	face.oval(Vector3(0, 9.55, 0), Vector3(14.98, 3.42, 14.45), hair.darkened(0.13), Vector3.ZERO, 32, 0.86)
	face.oval(Vector3(0, 3, -4.5), Vector3(14.86, 14.4, 11.76), hair.darkened(0.24), Vector3.ZERO, 24)
	var tresses := 27 if variant == 0 else 15
	for lock in tresses:
		var angle := (lock - (tresses - 1) / 2.0) * 3.164 / (tresses - 1)
		var base := Vector3(sin(angle), 0, -cos(angle)) * 12.6
		var length := (17.0 if variant == 4 else 9.4) + 1.4 * sin(lock * 8.15)
		face.lock(
			base + Vector3(0, 11, 0), base * 1.22 + Vector3(0, -5, 1.1), base * 1.21 + Vector3(1.1, -length, -0.63),
			3.22 * (0.66 if variant == 0 else 1.0), 2.16 * (0.74 if variant == 0 else 1.0), hair.darkened(0.09 + 0.09 * cos(lock)), 9,
			0.7 if variant == 0 else 0.0
		)
	for side in [-1, 1]:
		face.fiber = 0.19
		face.lock(Vector3(side * 11, -3.82, 1.9), Vector3(side * 15.32, -1.46, 2.16), Vector3(side * 20.8, 4.71, -1.97), 3.7, 2.29, skin)
		face.lock(
			Vector3(side * 13.94, -2.9, 3.8), Vector3(side * 15.39, 0.4, 4.2), Vector3(side * 19.4, 3.3, 0.44), 1.69, 0.59, skin.darkened(0.27)
		)
		face.fiber = 0.7
		face.lock(
			Vector3(side * 10.56, 12.12, 3.98), Vector3(side * 14.77, 3.23, 4.27), Vector3(side * 14.01, -7.74, 2.7),
			3.22, 3.44, hair.darkened(0.13)
		)
		face.lock(Vector3(side * 10.54, 9.12, 6.36), Vector3(side * 14.23, 1.34, 6.51), Vector3(side * 12.57, -5.7, 7.72), 2.58, 2.54, hair)
		face.lock(
			Vector3(side * 9.29, 11.35, 9.32), Vector3(side * 10.66, 5.78, 10.21), Vector3(side * 13.36, 2.25, 8.75),
			1.71, 1.54, hair.lightened(0.08)
		)
		if variant == 4:
			var stud := Vector3(side * 15.28, -3.48, 3.5)
			face.oval(stud, Vector3.ONE * 0.81, GOLD)
			face.cord([stud, stud + Vector3.DOWN * 3.36], 0.16, GOLD)
			face.lathe(
				stud + Vector3.DOWN * 3.72, [Vector4(0.02, -2.28, 0.02, 0), Vector4(1.23, 0, 1.23, 0), Vector4(0.02, 1.73, 0.02, 0)], GOLD, 12
			)
	match variant:
		0:
			_lids(face, skin)
			_spectacles(face)
			_whiskers(face, hair)
		1:
			face.lock(Vector3(-5.5, 10.7, 10.8), Vector3(-0.52, 5.62, 16.17), Vector3(5.42, 7.19, 13.38), 1.88, 1.57, hair)
			face.lock(Vector3(-4.6, 9.81, 11.1), Vector3(-2.1, 4.68, 16.16), Vector3(0.23, 4.35, 15.2), 1.36, 1.42, hair.lightened(0.08))
			face.lock(Vector3(-8.1, 9.84, 8.82), Vector3(-7.23, 5.75, 12.57), Vector3(-10.87, 2.6, 10.35), 1.71, 1.61, hair)
			face.lock(Vector3(7.9, 9.63, 9.4), Vector3(7.2, 5.6, 12.63), Vector3(11.9, 3.93, 10.37), 1.72, 1.37, hair)
		2:
			face.lock(Vector3(7.69, 10.4, 9.34), Vector3(-0.89, 9.03, 17.99), Vector3(-10.71, 6.09, 10.84), 1.86, 2.09, hair)
			face.lock(Vector3(6.6, 10.3, 11.12), Vector3(3.1, 6.29, 15.84), Vector3(-2.46, 5.86, 14.9), 1.53, 1.73, hair.lightened(0.09))
		3:
			_beard(face, hair)
		4:
			face.lock(Vector3(6, 11.54, 11.62), Vector3(-0.52, 6.3, 18.9), Vector3(-13.65, 2.14, 8.21), 2.38, 2.51, hair)
			face.lock(Vector3(4.17, 10.1, 13.46), Vector3(-1.86, 6.32, 22.41), Vector3(-12.15, 3.4, 9.3), 0.46, 0.73, Color("856683"))
			face.lock(Vector3(10.27, 10.65, 7.47), Vector3(8.76, 4.91, 13.35), Vector3(13.71, -1.43, 9.17), 1.86, 2.23, hair.lightened(0.08))
			face.lock(Vector3(-11.78, 7.12, 7.27), Vector3(-16.42, -7.7, 9.22), Vector3(-10.62, -14.62, 7.79), 2.41, 2.73, hair.lightened(0.07))
	return face


func _spectacles(face: Sculpt) -> void:
	for side in [-1, 1]:
		var ring := PackedVector3Array()
		for step in 41:
			var angle := TAU * step / 40
			ring.append(Vector3(side * (5.95 + 4.22 * cos(angle)), 0.34 + 3.46 * sin(angle), 16.01 - 1.28 * cos(angle)))
		face.cord(ring, 0.234, GOLD, 8)
		face.cord([ring[0], Vector3(side * 14.77, 0.5, 6.0), Vector3(side * 15.3, 1.6, 1.6)], 0.22, GOLD)
	face.cord([Vector3(-1.85, 0.73, 17.33), Vector3(-0.81, 1.24, 17.71), Vector3(0.8, 1.24, 17.71), Vector3(1.86, 0.73, 17.33)], 0.26, GOLD)


func _skin_depth(across: float, level: float) -> float:
	var nearest := vertices[0]
	for point in vertices:
		if point.z > 0.0 and Vector2(point.x - across, point.y - level).length() < Vector2(nearest.x - across, nearest.y - level).length():
			nearest = point
	return nearest.z


func _lids(face: Sculpt, skin: Color) -> void:
	face.fiber = 0.19
	for side in [-1, 1]:
		var inner := Vector3(side * 2.95, 2.45, 0)
		var middle := Vector3(side * 5.6, 3.42, 0)
		var outer := Vector3(side * 8.55, 2.05, 0)
		inner.z = _skin_depth(inner.x, inner.y) + 0.12
		middle.z = _skin_depth(middle.x, middle.y) + 0.22
		outer.z = _skin_depth(outer.x, outer.y) + 0.12
		face.lock(inner, middle * 2.0 - (inner + outer) * 0.5, outer, 0.52, 0.42, skin.darkened(0.04))
	face.fiber = 0.72


func _whiskers(face: Sculpt, hair: Color) -> void:
	face.oval(Vector3(0, -11.4, 9.3), Vector3(12.4, 6.5, 7.1), hair.darkened(0.38), Vector3.ZERO, 24)
	for layer in 3:
		var count := 16 + 6 * layer
		var thickness: float = [2.5, 1.7, 1.12][layer]
		for strand in count:
			var arch := (float(strand) / (count - 1) - 0.5) * (2.62 - 0.32 * layer) + 0.06 * sin(strand * 2.3 + layer)
			var spread := sin(arch)
			var jitter := sin(strand * 5.17 + layer * 1.9)
			var base := Vector3(12.5 * spread, -7.6 + 3.8 * absf(arch) + 0.5 * layer, (14.1 + 1.0 * layer) * cos(arch))
			var tip := Vector3(
				spread * (10.6 + 0.8 * layer) - 3.4 * cos(arch) + 0.9 * jitter,
				-24.6 + 10.6 * absf(arch) + 2.3 * layer + 1.5 * jitter,
				(16.4 + 1.1 * layer) * cos(arch)
			)
			var middle := (base + tip) * 0.5 + Vector3(spread * 4.6 + 1.4 + 0.6 * jitter, -2.2, (5.4 + 0.7 * layer) * cos(arch))
			var girth := thickness * (0.86 + 0.22 * sin(strand * 7.31 + layer))
			var dye := hair.darkened(0.3 - 0.13 * layer + 0.08 * sin(strand * 3.71 + layer))
			face.lock(base, middle, tip, girth, girth * 0.8, dye, 12, 1.0)
	for side in [-1, 1]:
		for strand in 4:
			var drop := strand * 1.4
			face.lock(
				Vector3(10.6 * side, -0.8 - drop, 7.2 + 0.9 * strand),
				Vector3((15.0 - 0.6 * strand) * side, -6.0 - drop, 10.4 + 0.7 * strand),
				Vector3((15.0 - 1.2 * strand) * side, -13.6 - 1.4 * strand, 6.4 + 1.6 * strand),
				2.1 - 0.3 * strand, 1.9 - 0.3 * strand, hair.darkened(0.12 - 0.05 * strand), 9, 0.9
			)
		for strand in 7:
			var share := strand / 6.0
			var origin := Vector3(side * (0.4 + 1.0 * share), -6.1 - 0.5 * share, 17.4 - 0.5 * share)
			var middle := Vector3(side * (5.8 + 0.6 * share), -10.4 - 1.0 * share + 0.4 * sin(strand * 2.2), 21.4 - 1.1 * share)
			var tip := Vector3(side * (17.6 - 1.8 * share), -3.6 - 3.8 * share + side * 0.8, 12.2 + 0.9 * share)
			face.lock(origin, middle, tip, 1.5 - 0.4 * share, 1.35 - 0.35 * share, hair.lightened(0.12 - 0.16 * share), 12, 0.92)


func _beard(face: Sculpt, hair: Color) -> void:
	face.oval(Vector3(0, -11.7, 9.1), Vector3(12.65, 6.24, 7.02), hair.darkened(0.24), Vector3.ZERO, 24)
	face.lock(Vector3(-1.36, -7.12, 14.99), Vector3(-0.53, -10.32, 20.78), Vector3(2.26, -14.48, 19.43), 3.27, 1.85, hair.lightened(0.06))
	for lock in 11:
		var arch := (lock - 5) * 0.252
		var spread := sin(arch)
		var base := Vector3(12.63 * spread, -8.39 + 4.0 * absf(arch), 14.58 * cos(arch))
		var tip := Vector3(spread * 17.48, -18.54 + 3.81 * absf(arch) + sin(15.8 * arch), 16.6 * cos(arch))
		var center := (base + tip) * 0.5 + Vector3(spread * 4.74 + 1.53, -2.34, 5.61 * cos(arch))
		face.lock(base, center, tip, 3.74, 3.21, hair.darkened(0.14 + 0.09 * cos(lock * 8.0)))
		face.lock(base + Vector3(0, 0, 1.37), center + Vector3(0, 0, 2.92), tip + Vector3(0.91, -0.84, 0), 2.19, 1.62, hair)
	for side in [-1, 1]:
		face.lock(Vector3(10.43 * side, -1.43, 7.72), Vector3(14.91 * side, -5.96, 10.57), Vector3(15.52 * side, -13.47, 6.23), 3.38, 3.23, hair)
		var origin := Vector3(0, -5.18, 16.88)
		var middle := Vector3(side * 6.32, -4.25, 20.14)
		var tip := Vector3(side * 14.88, -12.37, 12.16)
		face.lock(origin, middle, tip, 2.91, 2.52, hair.lightened(0.11))
		face.lock(
			origin + Vector3(0, -0.27, 0.61), middle + Vector3(0, 1.36, 3.41), tip + Vector3(-1.32 * side, 1.54, 0),
			1.38, 1.53, hair.lightened(0.19)
		)
