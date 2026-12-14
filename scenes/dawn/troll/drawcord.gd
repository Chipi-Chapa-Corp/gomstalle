extends MeshInstance3D

const SEAT := Vector3(0, -0.54, -0.43)
const REST := Transform3D(Basis(Vector3.RIGHT, 0.316) * 0.88, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -SEAT)
const HITCH := Vector3(0, -1.126, -0.48)
const BRACE := Vector3(-0.066, -0.021, -0.031)
const TAIL := Vector3(0.054, -0.083, -0.064)
const DRAWN := Vector3(0.147, -0.135, -0.099)
const SLIP := 0.68
const FREE := 0.98
const HEMP := Color("b27a48")
const FLAX := Color("cc8d50")
const MADDER := Color("ba3923")
const BRASS := Color("c58439")
const PLEATS := 14
const STEPS := PLEATS * 8
const EYE := 7
const ROLL := [
	Vector2(0, -0.035), Vector2(-0.005, -0.028), Vector2(0.008, -0.023),
	Vector2(0.019, -0.013), Vector2(0.022, 0), Vector2(0.019, 0.016),
	Vector2(0.01, 0.028), Vector2(-0.007, 0.035), Vector2(-0.031, 0.032),
	Vector2(-0.047, 0.022), Vector2(-0.057, 0.005), Vector2(-0.048, -0.017),
	Vector2(-0.036, -0.066)
]
const SIDES := 12

var _sack: MeshInstance3D
var _material := ShaderMaterial.new()
var _grasp := Vector3.ZERO
var _brace := Vector3.ZERO
var _pull := Vector3.ZERO
var _last := -1
var _slack := 1.0
var _arrival := 0.0
var _release := 0.0
var _time := 0.0
var _sway := 0.0
var _swing := Vector2.ZERO
var _velocity := Vector2.ZERO
var _stowed := Vector3.ZERO
var _loom := SurfaceTool.new()
var _vertices := 0

func setup(elder: Node3D) -> void:
	_sack = elder.find_child("Sack", true, false)
	layers = _sack.layers
	_material.shader = preload("drawcord.gdshader")
	material_override = _material
	_loom.begin(Mesh.PRIMITIVE_TRIANGLES)
	_loom.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	_loom.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	_lower_rim()
	_cuff()
	_hitch()
	mesh = _loom.commit()
	_loom = null
	custom_aabb = AABB(Vector3(-1, 0, -3), Vector3(3.2, 3.4, 3))
	hide()

func knot_position() -> Vector3:
	return to_global(_grasp)

func brace_position() -> Vector3:
	return to_global(_brace)

func pull_position() -> Vector3:
	return to_global(_pull)

func pose(delta: float, captives: int, progress: float, struggling: bool) -> void:
	visible = true
	var bag := global_transform.affine_inverse() * _sack.global_transform
	var seat := bag * SEAT
	var knot := bag * Vector3(0, -0.95, -0.86)
	var anchor := Vector2(knot.x, knot.z)
	var rest := bag * Vector3(0, -1.2, -0.88)
	if _last < 0 or delta == 0.0:
		_arrival = 0.0
		_slack = float(captives == 0)
		_release = progress
		_swing = anchor
		_velocity = Vector2.ZERO
		_stowed = rest
	elif captives != _last:
		_arrival = 0.29 if captives > _last else 0.21
		_slack = maxf(_slack, clampf(inverse_lerp(SLIP, FREE, _release), 0.0, 1.0))
	_last = captives
	_arrival = maxf(0.0, _arrival - delta)
	var opening := _arrival > 0.0 or captives == 0
	_slack = move_toward(_slack, float(opening), delta * (5.0 if opening else 2.85))
	_release = maxf(progress, _release - delta * 3.2)
	_time += delta
	_sway = move_toward(_sway, float(struggling), delta * 7.0)
	var tease := smoothstep(0.31, 0.44, _release) * (1.0 - smoothstep(0.44, 0.59, _release))
	var pull := maxf(smoothstep(0.0, 0.53, _slack), 0.29 * tease + smoothstep(0.52, 0.73, _release))
	var spread := maxf(smoothstep(0.0, 1.0, _slack), smoothstep(SLIP, FREE, _release))
	var tug := sin(_time * 24.0) * _sway
	var tension := sin(PI * _release)
	_velocity = (_velocity + (anchor - _swing) * (63 * delta)) * exp(-6 * delta)
	_swing = anchor + (_swing + _velocity * delta - anchor).limit_length(0.19)
	knot.x = _swing.x + 0.065 * tug - 0.022 * tension
	knot.y = 0.42 + 0.13 * (seat.y - 1.55) + 0.035 * absf(tug) - 0.028 * tension
	knot.z = _swing.y - 0.065 - 0.051 * tension
	_grasp = knot + Vector3(0, -0.05, -0.048)
	_stowed = _stowed.lerp(rest, 1.0 - exp(-delta * 17.0))
	var inward := bag.basis.z.normalized()
	_stowed -= inward * maxf(0.0, inward.dot(_stowed - rest))
	knot = knot.lerp(_stowed, spread)
	_brace = knot + BRACE
	var drop := Vector3(-0.096, -0.035, 0.063) * spread
	_pull = knot + TAIL.lerp(DRAWN, pull) + drop
	_material.set_shader_parameter(&"bag", bag * REST.affine_inverse())
	_material.set_shader_parameter(&"seat", seat + Vector3(0.009 * tug, 0.008 * absf(tug), 0))
	_material.set_shader_parameter(&"fall", knot - HITCH)
	_material.set_shader_parameter(&"pull", pull)
	_material.set_shader_parameter(&"spread", spread)
	_material.set_shader_parameter(&"tension", 0.66 * tease + 0.55 * tension + 0.23 * absf(tug))
	_material.set_shader_parameter(&"drop", drop)

func _lower_rim() -> void:
	var arrays := _sack.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for index in points.size():
		var height := points[index].y
		if height < -0.35:
			continue
		if colors[index].a > 0.2:
			points[index].y = -0.35 + (height + 0.35) * 0.1
		else:
			var tuck := 1.0 - smoothstep(-0.19, -0.05, height)
			points[index].y -= 0.106 * tuck
			points[index].x *= 1.0 + 0.054 * tuck
			points[index].z -= 0.032 * tuck
			colors[index] = colors[index].darkened(0.33 * tuck)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var shortened := ArrayMesh.new()
	shortened.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_sack.mesh = shortened

func _cuff() -> void:
	const GATHERS := 8
	var closed := PackedVector3Array()
	var opened := PackedVector3Array()
	for row in GATHERS + ROLL.size():
		var rise := minf(1, float(row) / GATHERS)
		var welt: Vector2 = ROLL[maxi(0, row - GATHERS)]
		for column in STEPS + 1:
			var angle := TAU * column / STEPS
			var around := Vector3(sin(angle), 0, -cos(angle))
			var gather := smoothstep(0.0, 0.84, absf(around.x)) if around.z < 0 else 1.0
			var fold := sin(PLEATS * angle + 0.51 * sin(5.0 * angle) + 0.78 * rise)
			var pleat := gather * (fold - 0.24 * fold * fold)
			var ripple := gather * (0.008 * sin(5 * angle) + 0.006 * fold)
			var rim := Vector3(0, -0.396, -0.346) + Vector3(0.497, 0, 0.414) * around
			var mouth := Vector3(0, 0.442 + ripple + welt.y - 0.025 * absf(around.x), 0)
			var flare := gather * (1.0 - smoothstep(GATHERS, GATHERS + 4, row))
			mouth += around * (0.17 + welt.x + 0.011 * pleat + 0.054 * flare)
			var bulge := sin(PI * rise)
			var seam := (REST * rim).lerp(mouth, rise)
			seam += (Vector3.UP * 0.052 + around * (0.045 + 0.027 * pleat)) * bulge
			closed.append(seam)
			var loose := Vector3(0, -0.121 + welt.y + 1.84 * ripple, -0.352)
			loose += around * (Vector3(0.43, 0, 0.349) + Vector3.ONE * (welt.x + 0.009 * pleat))
			opened.append(REST * (rim.lerp(loose, rise) + around * (0.021 * bulge)))
		if row == GATHERS + 4:
			for side in [-1, 1]:
				var outlet: int = row * (STEPS + 1) + (EYE if side > 0 else STEPS - EYE)
				_lace(side, closed[outlet], opened[outlet])
	for row in GATHERS + ROLL.size():
		var rise := minf(1, float(row) / GATHERS)
		var shade := 0.42 * (1.0 - rise) + 0.5 * smoothstep(15, 20, row)
		for column in STEPS + 1:
			var index := row * (STEPS + 1) + column
			var face := _normal(closed, index, column)
			var flat := _normal(opened, index, column)
			var dye := Color("a67b50").srgb_to_linear().darkened(shade + 0.21 * sin(column * TAU / 8.0 + 1.1))
			_loom.set_color(dye)
			_loom.set_normal(face)
			_loom.set_uv(Vector2(TAU * column / STEPS, row))
			_loom.set_uv2(Vector2(row, 0))
			_loom.set_custom(0, Color(opened[index].x, opened[index].y, opened[index].z, 0))
			_loom.set_custom(1, Color(flat.x, flat.y, flat.z, rise))
			_loom.add_vertex(closed[index])
			_join(row, column, STEPS, true)

func _normal(points: PackedVector3Array, index: int, column: int) -> Vector3:
	var along := points[index + (1 if column < STEPS else 1 - STEPS)] - points[index - (1 if column > 0 else 1 - STEPS)]
	var rise := points[index + STEPS + 1 if index + STEPS + 1 < points.size() else index] - points[index - STEPS - 1 if index > STEPS else index]
	return rise.cross(along).normalized()

func _lace(side: int, outlet: Vector3, open_outlet: Vector3) -> void:
	var mirror := Vector3(side, 1, 1)
	var eye := REST * (Vector3(0.144, -0.351, -0.854) * mirror)
	var ring := PackedVector3Array()
	var grommet := PackedVector3Array()
	var released := PackedVector3Array()
	for step in 25:
		var angle := TAU * step / 24
		var edge := Vector3(0.029 * sin(angle), 0.029 * cos(angle), 0.009 * side * sin(angle) - 0.003)
		grommet.append(outlet + edge)
		released.append(open_outlet + REST.basis * edge)
		ring.append(eye + Vector3(0.042 * sin(angle), 0.023 * cos(angle), -0.041 * cos(angle)))
	_tube(grommet, released, 0.008, BRASS, 1)
	_tube(ring, ring, 0.011, BRASS)
	var lead := _curve([
		outlet + Vector3.BACK * 0.024, outlet, outlet + Vector3(0.023, -0.005, -0.061) * mirror,
		eye + Vector3(-0.008, 0.053, 0.006) * mirror, eye
	])
	var loose := _curve([
		open_outlet + Vector3.BACK * 0.024, open_outlet, open_outlet + Vector3(-0.001, -0.026, -0.092) * mirror,
		eye + Vector3(0.007, 0.081, -0.017) * mirror, eye
	])
	_tube(lead, loose, 0.022, FLAX, 1.0, 0.0)
	var belt := _curve([
		eye, REST * (Vector3(0.121, -0.497, -0.875) * mirror), REST * (Vector3(0.073, -0.783, -0.865) * mirror)
	])
	_tube(belt, belt, 0.026, FLAX)
	var line := PackedVector3Array()
	var end := HITCH + Vector3(0.03 * side, 0.091, 0)
	for index in 33:
		var along := index / 32.0
		line.append(belt[-1].lerp(end, along) - Vector3.BACK * 0.022 * sin(PI * along))
	_tube(line, line, 0.026, FLAX, 0.0, -1.0)

func _hitch() -> void:
	var eye := _curve([
		Vector3(-0.03, 0.091, 0), Vector3(-0.041, 0.028, -0.007),
		BRACE, Vector3(-0.057, -0.081, -0.013), Vector3(-0.022, -0.112, 0.031),
		Vector3(0.014, -0.079, 0.061), Vector3(0.014, -0.019, 0.05),
		Vector3(-0.01, 0.029, 0.036), Vector3(-0.036, 0.068, 0.018)
	], HITCH)
	_tube(eye, eye, 0.032, FLAX, -1.0)
	var binding := PackedVector3Array()
	for step in 55:
		var angle := TAU * step / 18
		binding.append(HITCH + Vector3(-0.031 + 0.038 * sin(angle), 0.025 + 0.00087 * step, 0.011 + 0.046 * cos(angle)))
	_tube(binding, binding, 0.01, MADDER, -1.0)
	var bight := _curve([
		Vector3(0.03, 0.091, 0), Vector3(0.039, 0.012, -0.006),
		Vector3(-0.015, -0.021, -0.016), Vector3(-0.103, 0.007, 0.023),
		Vector3(-0.157, -0.028, 0.044), Vector3(-0.136, -0.079, 0.046),
		Vector3(-0.072, -0.072, 0.021), Vector3(-0.008, -0.067, -0.028),
		TAIL, Vector3(0.095, -0.165, -0.043), Vector3(0.113, -0.24, -0.031)
	], HITCH)
	var free := _curve([
		Vector3(0.03, 0.091, 0), Vector3(0.052, 0.055, -0.019),
		Vector3(0.072, 0.026, -0.035), Vector3(0.089, -0.001, -0.051),
		Vector3(0.104, -0.029, -0.067), Vector3(0.119, -0.057, -0.081),
		Vector3(0.132, -0.085, -0.092), Vector3(0.141, -0.112, -0.097),
		DRAWN, Vector3(0.166, -0.205, -0.111), Vector3(0.164, -0.271, -0.11)
	], HITCH)
	_tube(bight, free, 0.029, Color("e1a557"), -1.0)
	for band in 4:
		var start := bight.size() - 11 + band * 2
		_tube(bight.slice(start, start + 3), free.slice(start, start + 3), 0.035, BRASS if band == 2 else MADDER, -1.0)
	for strand in 7:
		var angle := TAU * strand / 7
		var fiber := Vector3(cos(angle), 0, sin(angle))
		var tip := Vector3.DOWN * (0.037 + 0.021 * cos(4 * angle))
		var tuft := PackedVector3Array([fiber * 0.014 + Vector3.UP * 0.026, fiber * 0.021, fiber * 0.034 + tip, fiber * 0.035 + tip * 1.18])
		var flax := PackedVector3Array()
		var fringe := PackedVector3Array()
		for offset in tuft:
			flax.append(bight[-1] + offset)
			fringe.append(free[-1] + offset)
		_tube(flax, fringe, 0.012, HEMP if strand % 3 == 0 else FLAX, -1.0, -1.0, true)

func _curve(points: Array[Vector3], origin := Vector3.ZERO) -> PackedVector3Array:
	var curve := PackedVector3Array()
	for index in points.size() - 1:
		for step in 6:
			curve.append(origin + points[index].cubic_interpolate(points[index + 1], points[maxi(0, index - 1)], points[mini(points.size() - 1, index + 2)], step / 6.0))
	curve.append(origin + points[-1])
	return curve

func _tube(path: PackedVector3Array, opened: PackedVector3Array, radius: float, pigment: Color, mount := 0.0, finish := INF, taper := false) -> void:
	var radial := Vector3.ZERO
	var unfurled := Vector3.ZERO
	var length := 0.0
	var open_length := 0.0
	var closed := path[0].is_equal_approx(path[-1])
	var dye := pigment.srgb_to_linear()
	dye.a = 0.0 if pigment == BRASS else (0.5 if pigment == MADDER else 1.0)
	_loom.set_color(dye)
	for step in path.size():
		var center := path[step]
		if step > 0:
			length += center.distance_to(path[step - 1])
			open_length += opened[step].distance_to(opened[step - 1])
		var next := 1 if closed and step == path.size() - 1 else mini(step + 1, path.size() - 1)
		var before := path.size() - 2 if closed and step == 0 else maxi(0, step - 1)
		var tangent := (path[next] - path[before]).normalized()
		var axis := (opened[next] - opened[before]).normalized()
		if step == 0:
			radial = tangent.cross(Vector3.BACK if absf(tangent.z) < 0.9 else Vector3.UP).normalized()
			unfurled = Quaternion(tangent, axis) * radial
		var lateral := tangent.cross(radial).normalized()
		radial = lateral.cross(tangent)
		var across := axis.cross(unfurled).normalized()
		unfurled = across.cross(axis)
		var loose := opened[step]
		var size := 0.001 if taper and step == path.size() - 1 else radius
		var portion := float(step) / (path.size() - 1)
		var weight := mount if finish == INF else lerpf(mount, finish, smoothstep(0.25, 1.0, portion) if mount > 0 else portion)
		_loom.set_custom(0, Color(loose.x, loose.y, loose.z, size))
		var feeder := finish == -1.0 and mount == 0.0
		var tail := smoothstep(0.03, DRAWN.x, loose.x) if mount == -1.0 else 0.0
		_loom.set_uv2(Vector2(open_length / radius, -1.0 if feeder else tail))
		for side in SIDES + 1:
			var angle := TAU * side / SIDES
			var released := unfurled * cos(angle) + across * sin(angle)
			_loom.set_custom(1, Color(released.x, released.y, released.z, weight))
			_loom.set_uv(Vector2(angle, length / radius))
			_loom.set_normal(radial * cos(angle) + lateral * sin(angle))
			_loom.add_vertex(center)
			_join(step, side, SIDES)

func _join(row: int, column: int, sides: int, reverse := false) -> void:
	if row > 0 and column > 0:
		var previous := _vertices - sides - 1
		var left := previous if reverse else _vertices - 1
		var right := _vertices - 1 if reverse else previous
		for corner in [previous - 1, left, right, right, left, _vertices]:
			_loom.add_index(corner)
	_vertices += 1
