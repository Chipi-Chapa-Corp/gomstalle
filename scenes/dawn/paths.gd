extends RefCounted

const Map := preload("clearing.gd")
const LIMIT := Map.LIMIT
const GNOME := 0.19
const TROLL := 1.04
const TROLL_EDGE := 0.76
const CAP_BRIM := 1.12
const ROOT_ARCH := 1.6
const STEP := 0.24
const TROLL_STEP := 0.25
const MARGIN := 0.04
const CONTACT := 0.00001
const LOG_HALF := Vector2(2.0, 1.05)
const OPENING := 0.73
const POST := 0.14
const SPRUCE_ROOTS := [Vector4(-0.25, -1.75, 1.75, 0.25), Vector4(-1.75, -1.25, 3.75, 0.25), Vector4(4.25, -1.25, 1.25, 0.25), Vector4(0.0, -0.75, 5.5, 0.25),
	Vector4(0.0, -0.25, 5.0, 0.25), Vector4(0.25, 0.25, 4.25, 0.25), Vector4(0.0, 0.75, 5.0, 0.25), Vector4(0.0, 1.25, 6.0, 0.25), Vector4(-3.5, 1.75, 2.5, 0.25),
	Vector4(3.25, 1.75, 2.25, 0.25), Vector4(-4.5, 2.25, 0.5, 0.25), Vector4(-2.0, 2.25, 1.0, 0.25), Vector4(3.25, 2.25, 1.75, 0.25)]
const SPRING := Vector4(-12.0, 3.8, 1.2, 2.0)
const GATEHOUSE := Vector2(2.0, 0.75)
const GUTTER := Vector2(2.6, 0.9)
const HEARTH := Vector4(-1.05, -0.1, 2.95, 1.9)

class Solid:
	var center: Vector2
	var half: Vector2
	var angle: float
	var radius: float
	var bounds: Rect2

	func _init(origin: Vector2, extent: Vector2, rotation := 0.0, size := 0.0) -> void:
		center = origin
		half = extent
		angle = rotation
		radius = size
		var span := Vector2(half.x, 0).rotated(-angle).abs() + Vector2(0, half.y).rotated(-angle).abs()
		bounds = Rect2(center - span, 2 * span).grow(radius)

	func push(at: Vector2, body: float) -> Vector2:
		if not bounds.grow(body).has_point(at):
			return at
		var local := (at - center).rotated(angle)
		var offset := local - local.clamp(-half, half)
		var reach := radius + body
		if offset.length_squared() >= reach * reach:
			return at
		if offset == Vector2.ZERO:
			var depth := half - local.abs()
			if depth.x < depth.y:
				local.x = (half.x + reach) * (-1 if local.x < 0 else 1)
			else:
				local.y = (half.y + reach) * (-1 if local.y < 0 else 1)
		else:
			local += offset.normalized() * reach - offset
		return center + local.rotated(-angle)

	func blocks(start: Vector2, end: Vector2, body: float) -> bool:
		if radius > 0:
			var closest := Geometry2D.get_closest_point_to_segment(center, start, end)
			return center.distance_squared_to(closest) <= (radius + body) * (radius + body)
		var local := (start - center).rotated(angle)
		var delta := (end - start).rotated(angle) * 0.5
		var middle := local + delta
		var extent := half + Vector2.ONE * body
		var gap := middle.abs() - delta.abs()
		if gap.x > extent.x or gap.y > extent.y:
			return false
		if absf(middle.cross(delta)) > half.dot(delta.orthogonal().abs()) + body * delta.length():
			return false
		if body == 0:
			return true
		var offset := local - local.clamp(-half, half)
		if offset.dot(delta) >= 0:
			return offset.length_squared() <= body * body
		var finish := middle + delta
		offset = finish - finish.clamp(-half, half)
		return offset.dot(delta) > 0 or offset.length_squared() <= body * body

class Roots extends Solid:
	const SPURS := [
		Vector3(1.0, 2.02, 0.65), Vector3(1.82, 1.83, 0.23),
		Vector3(-1.19, 2.09, 0.56), Vector3(-1.09, 1.49, 0.4)
	]
	var pieces: Array[Solid] = []

	func _init(origin: Vector2, rotation: float) -> void:
		super(origin, Vector2(3.2, 3.2))
		pieces.append(Solid.new(origin, Vector2.ZERO, 0.0, 1.26))
		for arch in 3:
			var turn := -rotation - arch * TAU / 3
			for spur: Vector3 in SPURS:
				var offset := Vector2(spur.x, spur.y).rotated(turn)
				pieces.append(Solid.new(origin + offset, Vector2.ZERO, 0.0, spur.z))

	func push(at: Vector2, body: float) -> Vector2:
		if bounds.grow(body).has_point(at):
			for piece in pieces:
				at = piece.push(at, body)
		return at

	func blocks(start: Vector2, end: Vector2, body: float) -> bool:
		for piece in pieces:
			if piece.blocks(start, end, body):
				return true
		return false

class Field:
	var body: float
	var edge: float
	var solids: Array[Solid] = []
	var grid: AStarGrid2D

	func _init(radius: float, boundary := radius) -> void:
		body = radius
		edge = boundary

var _gnome := Field.new(GNOME)
var _outdoors := Field.new(GNOME)
var _troll := Field.new(TROLL, TROLL_EDGE)
var _sight: Array[Solid] = []

func _init() -> void:
	var common := _gnome.solids
	for cap: Vector2 in Map.CAPS:
		common.append(Solid.new(cap, Vector2.ZERO, 0.0, 0.55))
		_troll.solids.append(Solid.new(cap, Vector2.ZERO, 0.0, CAP_BRIM))
	_sight.assign(common)
	for index in Map.ROOTS.size():
		var root: Vector2 = Map.ROOTS[index]
		common.append(Roots.new(root, index * 2.4))
		_sight.append(Solid.new(root, Vector2.ZERO, 0.0, 1.18))
		_troll.solids.append(Solid.new(root, Vector2.ZERO, 0.0, ROOT_ARCH))
	var fixed: Array[Solid] = []
	fixed.append(Solid.new(Map.PLAZA, Vector2.ZERO, 0.0, Map.DAIS))
	for post: Vector2 in Map.LANTERNS + Map.MASTS:
		fixed.append(Solid.new(post, Vector2.ZERO, 0.0, POST))
	fixed.append(Solid.new(Map.LAIR + Vector2(-0.5, -3.6), Vector2(3.1, 1.45)))
	fixed.append(Solid.new(Map.LAIR + Vector2(-0.5, 3.35), Vector2(3.1, 1.45)))
	fixed.append(Solid.new(Map.LAIR + Vector2(HEARTH.x, HEARTH.y), Vector2(HEARTH.z, HEARTH.w)))
	fixed.append(Solid.new(Map.BURROW, Vector2.ZERO, 0.0, 2.05))
	fixed.append(Solid.new(Map.MILL, Vector2(2.04, 1.56)))
	fixed.append(Solid.new(Map.MILL + Vector2(2.89, 0), Vector2(0.79, 1.55)))
	fixed.append(Solid.new(Map.MILL + Vector2(2.9, -2.975), Vector2(1.4, 1.425)))
	for index in Map.EXITS.size():
		var across := Map.HOMEWARD[index].orthogonal()
		fixed.append(Solid.new(Map.gate(index), GATEHOUSE, across.angle()))
		fixed.append(Solid.new(Map.gate(index) + across * GUTTER.x - Map.HOMEWARD[index] * 0.6, Vector2(GUTTER.y, 0.2), across.angle()))
	common.append_array(fixed)
	_troll.solids.append_array(fixed)
	_sight.append_array(fixed)
	var pen := Solid.new(Map.DEN, Vector2.ZERO, 0.0, Map.PEN_RADIUS)
	common.append(pen)
	_troll.solids.append(pen)
	for statue in Map.STATUES:
		var figure := Solid.new(statue, Vector2.ZERO, 0.0, Map.STATUE)
		common.append(figure)
		_troll.solids.append(figure)
	for root: Vector4 in SPRUCE_ROOTS:
		var spur := Solid.new(Map.SPRUCE + Vector2(root.x, root.y), Vector2(root.z, root.w))
		common.append(spur)
		_troll.solids.append(spur)
	var spring := Solid.new(Map.MILL + Vector2(SPRING.x, SPRING.y), Vector2(SPRING.z, SPRING.w))
	common.append(spring)
	_troll.solids.append(spring)
	var wall := Vector2(LOG_HALF.x, (LOG_HALF.y - OPENING) * 0.5)
	for index in Map.LOGS.size():
		var center: Vector2 = Map.LOGS[index]
		var angle: float = Map.ANGLES[index]
		var log_body := Solid.new(center, LOG_HALF, angle)
		_troll.solids.append(log_body)
		_sight.append(log_body)
		var offset := Vector2(0, OPENING + wall.y).rotated(-angle)
		_gnome.solids.append(Solid.new(center + offset, wall, angle))
		_gnome.solids.append(Solid.new(center - offset, wall, angle))
	_outdoors.solids.assign(_gnome.solids)
	for index in Map.LOGS.size():
		_outdoors.solids.append(Solid.new(Map.LOGS[index], Vector2(LOG_HALF.x - GNOME + CONTACT, OPENING), Map.ANGLES[index]))

func fit(stature: float) -> void:
	_troll.body = TROLL * stature
	_troll.grid = null

func tunnel(at: Vector2) -> bool:
	return tunnel_exit(at) != Vector2.ZERO

func tunnel_exit(at: Vector2) -> Vector2:
	for index in Map.LOGS.size():
		var center: Vector2 = Map.LOGS[index]
		var local := (at - center).rotated(Map.ANGLES[index])
		if absf(local.x) <= LOG_HALF.x and absf(local.y) <= OPENING:
			return (Vector2.LEFT if local.x < 0 else Vector2.RIGHT).rotated(-Map.ANGLES[index])
	return Vector2.ZERO

func slide(at: Vector2, motion: Vector2, troll: bool, outdoors := false) -> Vector2:
	var field := _troll if troll else _outdoors if outdoors else _gnome
	var steps := maxi(1, ceili(motion.length() / field.body))
	var step := motion / steps
	at = Map.inside(at, field.edge)
	for index in steps:
		var desired := Map.inside(at + step, field.edge)
		var next := desired
		for solid in field.solids:
			next = solid.push(next, field.body)
		next = Map.inside(next, field.edge)
		if next != desired and not _visible(next, next, field.solids, field.body - CONTACT):
			if _visible(at, at, field.solids, field.body - CONTACT):
				return at
			var grid := _grid(field)
			return grid.get_point_position(_nearest(grid, at))
		at = next
	return at

func clear(at: Vector2, target: Vector2) -> bool:
	return _visible(at, target, _sight, 0.0)

func open_ground(center: Vector2, face: Vector2, radii: Vector2) -> bool:
	var extent := face.orthogonal() * radii.x
	return Map.rim(center) <= -radii.length() \
		and _visible(center, center, _troll.solids, TROLL) \
		and _visible(center - extent, center + extent, _sight, radii.y)

func _visible(at: Vector2, target: Vector2, solids: Array[Solid], body: float) -> bool:
	var span := Rect2(at, target - at).abs().grow(body)
	for solid in solids:
		if span.intersects(solid.bounds, true) and solid.blocks(at, target, body):
			return false
	return true

func path(at: Vector2, destination: Vector2, troll: bool) -> Vector2:
	var field := _troll if troll else _gnome
	var goal := Map.inside(destination, field.edge)
	if at == goal or _visible(at, goal, field.solids, field.body - CONTACT):
		return at.direction_to(goal)
	var grid := _grid(field)
	var start := _nearest(grid, at)
	var finish := _nearest(grid, goal)
	if start == finish:
		return at.direction_to(goal)
	var route := grid.get_point_path(start, finish, true)
	for index in range(route.size() - 1, 0, -1):
		if _visible(at, route[index], field.solids, field.body - CONTACT):
			return at.direction_to(route[index])
	return at.direction_to(grid.get_point_position(start))

func _grid(field: Field) -> AStarGrid2D:
	if field.grid:
		return field.grid
	var grid := AStarGrid2D.new()
	var step := TROLL_STEP if field == _troll else STEP
	var edge := Vector2i(LIMIT / step)
	grid.region = Rect2i(-edge, edge * 2 + Vector2i.ONE)
	grid.cell_size = Vector2.ONE * step
	grid.jumping_enabled = true
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	var padding := field.body + MARGIN
	for column in range(-edge.x, edge.x + 1):
		for row in range(-edge.y, edge.y + 1):
			var cell := Vector2i(column, row)
			if Map.rim(grid.get_point_position(cell)) > -field.edge - MARGIN:
				grid.set_point_solid(cell)
	for solid in field.solids:
		var area := solid.bounds.grow(padding)
		var first := Vector2i((area.position / step).ceil()).max(-edge)
		var last := Vector2i((area.end / step).floor()).min(edge)
		for column in range(first.x, last.x + 1):
			for row in range(first.y, last.y + 1):
				var cell := Vector2i(column, row)
				var point := grid.get_point_position(cell)
				if solid.blocks(point, point, padding):
					grid.set_point_solid(cell)
	field.grid = grid
	return grid

func _nearest(grid: AStarGrid2D, point: Vector2) -> Vector2i:
	var cell := Vector2i((point / grid.cell_size).round()).clamp(grid.region.position, grid.region.end - Vector2i.ONE)
	if not grid.is_point_solid(cell):
		return cell
	var nearest := cell
	var best := INF
	var ring := 1
	while best == INF:
		for offset in range(-ring, ring):
			var side := Vector2i(offset, -ring)
			for turn in 4:
				var candidate := cell + side
				if grid.is_in_boundsv(candidate) and not grid.is_point_solid(candidate):
					var distance := point.distance_squared_to(grid.get_point_position(candidate))
					if distance < best:
						nearest = candidate
						best = distance
				side = Vector2i(-side.y, side.x)
		ring += 1
	return nearest
