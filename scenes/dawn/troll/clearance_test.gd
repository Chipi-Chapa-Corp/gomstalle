extends SceneTree

const Elder := preload("troll.gd")
const Map := preload("../clearing.gd")
const Night := preload("../night.gd")
const STEP := 1.0 / 60.0
const PALM := Vector3(0, -0.45, -0.2)
const OPEN_GROUND := Vector2(-24, -14)

var elder := Elder.new()
var clearance := preload("clearance.gd").new()
var failures := PackedStringArray()

func _initialize() -> void:
	_exercise.call_deferred()

func _exercise() -> void:
	root.add_child(elder)
	elder.setup()
	clearance.setup(elder)
	var tree: Vector2 = Map.ROOTS[6]
	var cap: Vector2 = Map.CAPS[13]
	var log_angle: float = Map.ANGLES[5]
	var trunk: Vector2 = Map.LOGS[5]
	for speed: float in [0.0, 2.0, 5.65]:
		_pass(tree + Vector2(3, 0), 0.0, speed, 0, true)
		_pass(cap + Vector2(3, 0), 0.0, speed, 0, false)
		_pass(trunk + Vector2(0, 2.51).rotated(-log_angle), PI / 2 + log_angle, speed, 1, false)
	elder.position = Map.point(cap + Vector2(3, 0))
	elder.rotation.y = 0.0
	for frame in 1800:
		elder.animate(STEP, 0.0, &"idle", 0.0)
		clearance.apply(STEP)
	for side in elder._sides:
		_expect(side.hand.global_basis.get_scale().is_equal_approx(Vector3.ONE), "Repeated posing changed the rig scale")
	elder.position = Map.point(OPEN_GROUND)
	for frame in 90:
		elder.animate(STEP, 0.0, &"idle", 0.0)
		var before := elder.grip_position()
		clearance.apply(STEP)
		if frame == 89:
			_expect(elder.grip_position().is_equal_approx(before), "Did not return to free swing")
	for failure in failures:
		push_error(failure)
	print("Arm clearance failures ", failures.size())
	quit(int(not failures.is_empty()))

func _pass(midpoint: Vector2, yaw: float, speed: float, index: int, tree: bool) -> void:
	var night := Night.new()
	var actor := night.actors[Night.TROLL]
	var direction := Vector2.DOWN.rotated(-yaw)
	var side := elder._sides[index]
	actor.pos = midpoint - direction * speed
	elder.rotation.y = yaw
	elder.position = Map.point(actor.pos)
	var previous := Vector3.ZERO
	var passed := false
	for frame in 121:
		night.control(Night.TROLL, direction * speed / 5.65, direction, 0)
		night.step(STEP)
		elder.position = Map.point(actor.pos)
		elder.animate(STEP, actor.velocity.length(), actor.action, actor.phase)
		clearance.apply(0.0 if frame == 0 else STEP)
		var palm := elder.to_local(side.hand.to_global(PALM))
		if frame:
			_expect(palm.distance_to(previous) < 0.55, "Hand snapped during approach or release")
		previous = palm
		if actor.pos.distance_to(midpoint) < 0.45:
			passed = true
			_expect(palm.y > 2.4, "Hand below the crown of the obstacle")
			if tree:
				_expect(absf(palm.x) < 1.3, "Hand extended into the trunk")
				_expect(elder._sides[1].hand.global_position.y < 2.2, "Unobstructed arm raised")
	_expect(passed, "Route missed its obstacle")

func _expect(condition: bool, message: String) -> void:
	if not condition and message not in failures:
		failures.append(message)
