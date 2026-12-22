extends SceneTree

const Map := preload("clearing.gd")
const Paths := preload("paths.gd")
const Night := preload("night.gd")

var paths := Paths.new()
var failures := 0

func _init() -> void:
	_connected(false)
	for stature in Night.Abilities.STATURE:
		paths.fit(stature)
		_connected(true)
	paths.fit(1.0)
	for troll: bool in [false, true]:
		var radius := Paths.TROLL if troll else Paths.GNOME
		var edge := Paths.TROLL_EDGE if troll else radius
		for start: Vector2 in [Vector2(27, -7), Vector2(-3, -19.5), Vector2(-27, -9), Vector2(6, 19)]:
			var heading := Vector2(signf(start.x) if absf(start.x) > 20 else 0.0, signf(start.y) if absf(start.x) < 20 else 0.0)
			var stop := paths.slide(start, heading * 6, troll)
			_expect(absf(Map.rim(stop) + edge) < 0.01 and stop.dot(heading) > start.dot(heading) + 0.5, "cliff %s" % heading)
		_expect(paths.slide(Map.MILL + Vector2(0, 3), Vector2.UP * 5, troll).is_equal_approx(Map.MILL + Vector2(0, 1.56 + radius)), "cabin")
		_expect(paths.slide(Map.MILL + Vector2(6, 0), Vector2.LEFT * 5, troll).is_equal_approx(Map.MILL + Vector2(3.68 + radius, 0)), "wheel")
		_expect(paths.slide(Map.MILL + Vector2(6, -3), Vector2.LEFT * 5, troll).is_equal_approx(Map.MILL + Vector2(4.3 + radius, -3)), "spring")
		_expect(paths.path(Vector2.ZERO, Vector2.ZERO, troll) == Vector2.ZERO, "idle")
		_expect(paths.path(Vector2(-0.5, -2.5), Vector2(1.4, -2.5), troll) == Vector2.RIGHT, "direct")
		_expect(paths.path(Vector2.ZERO, Map.MILL, troll).is_normalized(), "solid goal")
		_expect(paths.path(Map.MILL, Vector2.ZERO, troll).is_normalized(), "solid start")
		for cap: Vector2 in Map.CAPS:
			_circle(cap, Paths.CAP_BRIM if troll else 0.55, troll, radius)
		for index in Map.ROOTS.size():
			if troll:
				_circle(Map.ROOTS[index], Paths.ROOT_ARCH, true, radius)
			else:
				_roots(index)
		_circle(Map.PLAZA, Map.DAIS, troll, radius)
		for statue: Vector2 in Map.STATUES:
			_expect(paths.slide(statue, Vector2.ZERO, troll) != statue, "hollow statue at %s" % statue)
		for index in Map.LOGS.size():
			_log(index, troll, radius)
		_walk(Vector2(-19, -14), Vector2(19, 14), troll)
		_walk(Vector2(-18.5, 0), Vector2(18, 0), troll)
		_walk(Vector2(18, 0), Vector2(-18.5, 0), troll)
		_walk(Vector2(-11, -4), Vector2(-17.5, -12), troll)
		_walk(Vector2(-3.5, -13), Vector2(14.6, -14.2), troll)
		_walk(Vector2(-6, 2.6), Vector2(-2.2, 2.6), troll)
		var random := RandomNumberGenerator.new()
		random.seed = 1234
		for trial in 128:
			var start := Vector2(random.randf_range(-18, 18), random.randf_range(-14, 14))
			var goal := Vector2(random.randf_range(-18, 18), random.randf_range(-14, 14))
			if paths.slide(start, Vector2.ZERO, troll) == start and paths.slide(goal, Vector2.ZERO, troll) == goal:
				_walk(start, goal, troll)
		for start: Vector2 in [Vector2(-11.93, -9.46), Vector2(11.1, -9.3)]:
			var point := paths.slide(start, Vector2.ZERO, troll)
			var next := paths.slide(point, Vector2.ZERO, troll)
			_expect(point != start and point.is_equal_approx(next), "unstable recovery %s" % start)
	_walk(Vector2(-13.4, -1.13), Vector2(-10.28, -6.26), false)
	_walk(Vector2(14.59, -5.47), paths.slide(Vector2(11.68, -10.31), Vector2.ZERO, true), true)
	_walk(Vector2(-18.6, 1.7), Vector2(-19.1, -4), true, 85)
	_walk(Vector2(12, -5), Vector2(17, -12), true, 420)
	var spur := Vector2(18.65, 12.8)
	_expect(paths.slide(spur, Vector2.ZERO, false).distance_to(spur) > 0.15, "South-east root in the gnome's eyes")
	_expect(paths.clear(Vector2(-0.5, -2.5), Vector2(1.4, -2.5)), "open sight")
	for local: Vector2 in [Vector2.ZERO, Vector2(3.67, 1.54), Vector2(4.29, -4.39), Vector2(1.51, -4.39)]:
		var point := Map.MILL + local
		_expect(not paths.clear(point, point + Vector2.RIGHT), "mill sight %s" % local)
	_expect(paths.clear(Map.MILL + Vector2(4.31, -4.5), Map.MILL + Vector2(4.31, 1.6)), "outside mill")
	print("Dawn paths failures: ", failures)
	quit(int(failures > 0))

func _connected(troll: bool) -> void:
	var grid := paths._grid(paths._troll if troll else paths._gnome)
	var start := paths._nearest(grid, Night.SPAWNS[Night.TROLL] if troll else Night.SPAWNS[0])
	var reached := {start: true}
	var frontier: Array[Vector2i] = [start]
	while frontier:
		var cell: Vector2i = frontier.pop_back()
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + side
			if grid.is_in_boundsv(next) and not grid.is_point_solid(next) and not reached.has(next):
				reached[next] = true
				frontier.append(next)
	var stranded := 0
	for column in range(grid.region.position.x, grid.region.end.x):
		for row in range(grid.region.position.y, grid.region.end.y):
			stranded += int(not grid.is_point_solid(Vector2i(column, row)) and not reached.has(Vector2i(column, row)))
	_expect(stranded < 90, "%d cells cut off, troll %s" % [stranded, troll])

func _circle(center: Vector2, size: float, troll: bool, radius: float) -> void:
	var tested := 0
	for axis: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
		var contact := center + axis * (size + radius)
		var start := contact + axis * 0.1
		if not paths.slide(start, Vector2.ZERO, troll).is_equal_approx(start):
			continue
		_expect(paths.slide(start, -axis * 4, troll).is_equal_approx(contact), "circle %s %s" % [center, axis])
		_expect(not paths.clear(start, center - axis * 2), "circle sight %s" % center)
		tested += 1
	_expect(tested > 0, "Inaccessible prop at %s" % center)

func _roots(index: int) -> void:
	var center: Vector2 = Map.ROOTS[index]
	for arch in 3:
		var turn := -index * 2.4 - arch * TAU / 3
		var axis := Vector2.DOWN.rotated(turn)
		var mouth := center + axis * 3.1
		var shelter := center + axis * 1.59
		var stop := paths.slide(mouth, center - mouth, false)
		_expect(stop.distance_to(center + axis * 1.45) < 0.001, "Root arch closed at %s" % mouth)
		_expect(paths.clear(mouth, shelter) and not paths.clear(mouth, center), "Root sight at %s" % mouth)
		_walk(mouth, shelter, false, 20)
		_walk(shelter, mouth, false, 20)
		for bearing: float in [30.0, 80.0]:
			var approach := axis.rotated(-deg_to_rad(bearing))
			_walk(center + approach * 3.1, center + approach * 1.59, false, 100, 0.56)
		for point: Vector2 in [Vector2(1.11, 1.99), Vector2(1.82, 1.8), Vector2(-1.14, 1.89), Vector2(-1.24, 1.23)]:
			var wood := center + point.rotated(turn)
			_expect(paths.slide(wood, Vector2.ZERO, false).distance_to(wood) > 0.19, "Gnome inside root at %s" % wood)

func _log(index: int, troll: bool, radius: float) -> void:
	var center: Vector2 = Map.LOGS[index]
	var along := Vector2.RIGHT.rotated(-Map.ANGLES[index])
	var across := Vector2.DOWN.rotated(-Map.ANGLES[index])
	var distance := 2.0 + maxf(1.0, radius + 0.1)
	var mouth := center - along * distance
	var exit := center + along * distance
	_expect(paths.tunnel(center) and paths.tunnel(center + along * 1.95), "log interior")
	_expect(not paths.tunnel(mouth) and not paths.tunnel(center + across * 0.8), "log exterior")
	_expect(not paths.clear(mouth, center) and not paths.clear(center + across * 2, center - across * 2), "log sight")
	var end := paths.slide(mouth, exit - mouth, troll)
	var expected := center - along * (2.0 + radius) if troll else exit
	var clutter := 0.36 if index >= Map.STALL and troll else 0.001
	_expect(end.distance_to(expected) < clutter and (not troll or absf((end - center).dot(along)) > Paths.LOG_HALF.x), "mouth %s %s %s" % [index, end, expected])
	var outside := paths.slide(center + across * 2.2, -across * 4, troll)
	_expect(index >= Map.STALL or outside.distance_to(center + across * (1.05 + radius)) < 0.001, "log wall %d" % index)
	if not troll:
		var inside := paths.slide(center, across * 4, false)
		_expect(inside.distance_to(center + across * (0.73 - radius)) < 0.001, "log inside")
		_expect(paths.path(mouth, exit, false).is_equal_approx(along), "gnome passage")
	_walk(paths.slide(mouth, Vector2.ZERO, troll), paths.slide(exit, Vector2.ZERO, troll), troll)

func _walk(start: Vector2, goal: Vector2, troll: bool, max_ticks := 800, arrival := 0.11) -> void:
	var at := start
	for tick in max_ticks:
		if at.distance_to(goal) < arrival:
			return
		var direction := paths.path(at, goal, troll)
		if not direction.is_normalized():
			break
		var next := paths.slide(at, direction * 0.1, troll)
		if next.is_equal_approx(at) or (tick > 0 and next.distance_to(at) > 0.1001):
			break
		at = next
	_expect(false, "walk %s -> %s troll %s failed at %s" % [start, goal, troll, at])

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
