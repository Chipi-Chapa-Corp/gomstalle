extends SceneTree

const Night := preload("night.gd")
const Map := Night.Map
const Paths := preload("paths.gd")
const TROLL := Night.TROLL
const STEP := 1.0 / 60.0
const IMPACT := 28

var failures := 0
var sweeps := 0

func _init() -> void:
	for index in Map.LOGS.size():
		var center: Vector2 = Map.LOGS[index]
		for side: int in [-1, 1]:
			var along := Vector2.RIGHT.rotated(-Map.ANGLES[index]) * side
			_cross(center, along)
			_grab(center, along, false)
			_grab(center, along, true)
			for rate: int in [30, 60, 120]:
				for depth: float in [0.05, 0.9, 1.98]:
					for lateral: float in [-0.54, 0.0, 0.54]:
						_exit(center, along, depth, lateral, 1.0 / rate)
	print("Dawn counterplay sweeps=%d failures=%d" % [sweeps, failures])
	quit(int(failures > 0))

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)

func _cross(center: Vector2, along: Vector2) -> void:
	var night := Night.new()
	var gnome := night.actors[0]
	gnome.pos = center - along * 2.1
	night.control(0, along, Vector2.ZERO, 0)
	for tick in 154:
		night.step(STEP)
		if night.paths.tunnel(gnome.pos):
			_expect(gnome.hidden and gnome.action in [&"run", &"crouch"], "Crossing revealed a gnome")
		elif (gnome.pos - center).dot(along) > Paths.LOG_HALF.x:
			break
	var spent := gnome.dust
	_expect(spent > 2.2 and spent < 2.4 and not night.paths.tunnel(gnome.pos), "Passage blocked")
	night.control(0, -along, Vector2.ZERO, 0)
	for tick in 5:
		night.step(STEP)
	_expect(night.paths.tunnel(gnome.pos) and gnome.dust > spent, "Ordinary crossing denied immediate return or reset the timer")

func _exit(center: Vector2, along: Vector2, depth: float, lateral: float, delta: float) -> void:
	sweeps += 1
	var night := Night.new()
	var gnome := night.actors[0]
	gnome.pos = center + along * depth + along.orthogonal() * lateral
	gnome.dust = Night.BREATH - delta * 0.5
	night.control(0, -along, Vector2.ZERO, Night.DUCK | Night.RUN | Night.POWER | Night.JUMP)
	for tick in ceili(0.61 / delta):
		var before := gnome.pos
		night.step(delta)
		_expect(gnome.pos.distance_to(before) <= Night.WALK_SPEED * delta + 0.0001, "Exit teleported the gnome at %s" % center)
		if not night.paths.tunnel(gnome.pos):
			break
		_expect(gnome.hidden and not gnome.captive, "Visible inside the wood")
	_expect((gnome.pos - center).dot(along) > Paths.LOG_HALF.x, "Wrong mouth or stuck t=%f at %s" % [delta, gnome.pos])
	_expect(not gnome.hidden and gnome.exposed == 0, "Leaving must restore ordinary visibility")
	night.control(0, -along, Vector2.ZERO, Night.POWER)
	night.step(delta)
	night.control(0, -along, Vector2.ZERO, Night.RUN)
	for tick in floori(2.9 / delta):
		night.step(delta)
		if night.paths.tunnel(gnome.pos):
			_expect(false, "Dash or run bypassed recovery")
			break
	for tick in ceili(0.25 / delta):
		night.step(delta)
	_expect(night.paths.tunnel(gnome.pos) and gnome.hidden, "Could not return after recovery")

func _grab(center: Vector2, along: Vector2, dodge: bool) -> void:
	var night := Night.new()
	var gnome := night.actors[0]
	var guest := Night.new()
	gnome.pos = center + along * 1.2
	night.actors[TROLL].pos = center + along * 3.2
	if night.paths.slide(night.actors[TROLL].pos, Vector2.ZERO, true) != night.actors[TROLL].pos:
		return
	for slot in range(1, TROLL):
		night.actors[slot].pos = Vector2.ZERO
	night.control(TROLL, Vector2.ZERO, -along, Night.POWER)
	night.step(STEP)
	night.control(TROLL, Vector2.ZERO, -along, 0)
	for tick in roundi(Night.BREATH / STEP) - 2:
		night.step(STEP)
		if gnome.captive or not gnome.hidden or gnome.exposed > 0:
			_expect(false, "Sniff revealed a gnome inside the log")
			return
	var packet := night.snapshot()
	guest.restore(packet)
	_expect(guest.snapshot() == packet and is_equal_approx(guest.actors[0].dust, gnome.dust), "Guest lost countdown")
	for tick in 40:
		night.step(STEP)
		if not night.paths.tunnel(gnome.pos):
			break
	_expect(night.in_reach(true) == 0, "Reach indicator did not activate outside")
	night.control(TROLL, Vector2.ZERO, -along, Night.GRAB)
	night.step(STEP)
	night.control(TROLL, Vector2.ZERO, -along, 0)
	for tick in range(2, IMPACT + 1):
		if dodge and tick == IMPACT - 2:
			night.control(0, along.orthogonal(), Vector2.ZERO, Night.POWER)
		_expect(not gnome.captive, "Grab before impact")
		night.step(STEP)
	_expect(gnome.captive != dodge, "Grab failed or ignored dodge at %s" % center)
	if not dodge:
		_expect(gnome.dust == 0 and night.sack == [0], "Dust carried into the sack")
