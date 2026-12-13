extends SceneTree

const Map := preload("clearing.gd")
const Paths := preload("paths.gd")

var paths := Paths.new()
var failures := 0

func _init() -> void:
	for troll: bool in [false, true]:
		var radius := Paths.TROLL if troll else Paths.GNOME
		var edge := Map.LIMIT - Vector2.ONE * radius
		_expect(paths.slide(Vector2(19, 0), Vector2(4, 0), troll).is_equal_approx(Vector2(edge.x, 0)), "east bound")
		_expect(paths.slide(Vector2(0, -9.6), Vector2(0, -6), troll).is_equal_approx(Vector2(0, -10.8 + radius)), "deck")
		_expect(paths.slide(Vector2(1, -9.6), Vector2(3, -2), troll).is_equal_approx(Vector2(4, -10.8 + radius)), "deck slide")
		_expect(paths.slide(Map.MILL + Vector2(0, 3), Vector2.UP * 5, troll).is_equal_approx(Map.MILL + Vector2(0, 1.56 + radius)), "cabin")
		_expect(paths.slide(Map.MILL + Vector2(6, 0), Vector2.LEFT * 5, troll).is_equal_approx(Map.MILL + Vector2(3.68 + radius, 0)), "wheel")
		_expect(paths.slide(Map.MILL + Vector2(6, -3), Vector2.LEFT * 5, troll).is_equal_approx(Map.MILL + Vector2(4.3 + radius, -3)), "spring")
		_expect(paths.path(Vector2.ZERO, Vector2.ZERO, troll) == Vector2.ZERO, "idle")
		_expect(paths.path(Vector2.ZERO, Vector2(2, 0), troll) == Vector2.RIGHT, "direct")
		_expect(paths.path(Vector2.ZERO, Map.MILL, troll).is_normalized(), "solid goal")
		_expect(paths.path(Map.MILL, Vector2.ZERO, troll).is_normalized(), "solid start")
		for cap: Vector2 in Map.CAPS:
			_circle(cap, 0.55, troll, radius)
		for root: Vector2 in Map.ROOTS:
			_circle(root, 1.18, troll, radius)
		for stone: Vector2 in Map.STONES:
			_circle(stone, 0.72, troll, radius)
		for index in Map.LOGS.size():
			_log(index, troll, radius)
		_walk(Vector2(-19, -14), Vector2(19, 14), troll)
		_walk(Vector2(-18.5, 0), Vector2(18, 0), troll)
		_walk(Vector2(18, 0), Vector2(-18.5, 0), troll)
		_walk(Vector2(-11, -4), Vector2(-17.5, -12), troll)
		_walk(Vector2(-3.5, -13), Vector2(13, -13), troll)
		_walk(Vector2(-6, 2.6), Vector2(0, 2.6), troll)
		var random := RandomNumberGenerator.new()
		random.seed = 1234
		for trial in 128:
			var start := Vector2(random.randf_range(-18, 18), random.randf_range(-14, 14))
			var goal := Vector2(random.randf_range(-18, 18), random.randf_range(-14, 14))
			if paths.slide(start, Vector2.ZERO, troll) == start and paths.slide(goal, Vector2.ZERO, troll) == goal:
				_walk(start, goal, troll)
		for start: Vector2 in [Vector2(-11.93, -9.46), Vector2(9.31, -10.12)]:
			var point := paths.slide(start, Vector2.ZERO, troll)
			var next := paths.slide(point, Vector2.ZERO, troll)
			_expect(point != start and point.is_equal_approx(next), "unstable recovery %s" % start)
	_walk(Vector2(-13.4, -1.13), Vector2(-10.28, -6.26), false)
	_walk(Vector2(14.59, -5.47), Vector2(11.68, -10.31), true)
	_expect(paths.clear(Vector2.ZERO, Vector2(3, 0)), "open sight")
	_expect(not paths.clear(Vector2(0, -10), Vector2(0, -11)), "deck sight")
	for local: Vector2 in [Vector2.ZERO, Vector2(3.67, 1.54), Vector2(4.29, -4.39), Vector2(1.51, -4.39)]:
		var point := Map.MILL + local
		_expect(not paths.clear(point, point + Vector2.RIGHT), "mill sight %s" % local)
	_expect(paths.clear(Map.MILL + Vector2(4.31, -4.5), Map.MILL + Vector2(4.31, 1.6)), "outside mill")
	print("Dawn paths failures: ", failures)
	quit(int(failures > 0))

func _circle(center: Vector2, size: float, troll: bool, radius: float) -> void:
	var start := center + Vector2.LEFT * (size + radius + 0.1)
	var end := paths.slide(start, Vector2.RIGHT * 4, troll)
	_expect(is_equal_approx(center.distance_to(end), size + radius), "circle %s %s" % [center, end])
	_expect(not paths.clear(start, center + Vector2.RIGHT * 2), "circle sight %s" % center)

func _log(index: int, troll: bool, radius: float) -> void:
	var center: Vector2 = Map.LOGS[index]
	var along := Vector2.RIGHT.rotated(-Map.ANGLES[index])
	var across := Vector2.DOWN.rotated(-Map.ANGLES[index])
	var mouth := center - along * 3
	var exit := center + along * 3
	_expect(paths.tunnel(center) and paths.tunnel(center + along * 1.95), "log interior")
	_expect(not paths.tunnel(mouth) and not paths.tunnel(center + across * 0.8), "log exterior")
	_expect(not paths.clear(mouth, center) and not paths.clear(center + across * 2, center - across * 2), "log sight")
	var end := paths.slide(mouth, exit - mouth, troll)
	var expected := center - along * (2.0 + radius) if troll else exit
	_expect(end.distance_to(expected) < 0.001, "mouth %s %s %s" % [index, end, expected])
	var outside := paths.slide(center + across * 2, -across * 4, troll)
	_expect(outside.distance_to(center + across * (1.05 + radius)) < 0.001, "log wall")
	if not troll:
		var inside := paths.slide(center, across * 4, false)
		_expect(inside.distance_to(center + across * (0.73 - radius)) < 0.001, "log inside")
		_expect(paths.path(mouth, exit, false).is_equal_approx(along), "gnome passage")
	_walk(mouth, exit, troll)

func _walk(start: Vector2, goal: Vector2, troll: bool) -> void:
	var at := start
	for tick in 800:
		if at.distance_to(goal) < 0.11:
			return
		var direction := paths.path(at, goal, troll)
		if not direction.is_normalized():
			break
		var next := paths.slide(at, direction * 0.1, troll)
		if next.is_equal_approx(at):
			break
		at = next
	_expect(false, "walk %s -> %s troll %s stalled at %s" % [start, goal, troll, at])

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
