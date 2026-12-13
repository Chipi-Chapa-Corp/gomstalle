extends SceneTree

const Night := preload("night.gd")
const Map := preload("clearing.gd")
const TROLL := Night.TROLL
const STEP := 1.0 / 60.0
const IMPACT := 28

var failures := PackedStringArray()

func _init() -> void:
	_reach()
	_motion()
	_search(Map.CAPS[0], 0.8)
	_search(Map.ROOTS[1], 1.44)
	_rescue()
	_concealment()
	_blocked_scent()
	_dawn()
	_full_sack()
	for message in failures:
		push_error(message)
	print("Dawn round failures: ", failures.size())
	quit(int(not failures.is_empty()))

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _advance(night: Night, ticks: int) -> void:
	for tick in ticks:
		night.step(STEP)

func _swing(night: Night, facing: Vector2) -> void:
	var before := night.sack.size()
	night.control(TROLL, Vector2.ZERO, facing, Night.GRAB)
	night.step(STEP)
	night.control(TROLL, Vector2.ZERO, -facing, 0)
	_advance(night, IMPACT - 2)
	_expect(night.actors[TROLL].face == facing, "The hand turned during the wind-up")
	_expect(night.sack.size() == before, "Grab resolved before impact")
	night.step(STEP)
	night.control(TROLL, Vector2.ZERO, facing, 0)

func _reach() -> void:
	var cases := {
		Vector2(-2, 0): false, Vector2(0, 2): false, Vector2(0.75, 0): false,
		Vector2(0.76, 0): true, Vector2(2, 1.24): true, Vector2(2, 1.25): false,
		Vector2(3.24, 0): true, Vector2(3.25, 0): false
	}
	for offset: Vector2 in cases:
		var night := Night.new()
		night.actors[TROLL].pos = Vector2.ZERO
		night.actors[0].pos = offset
		night.control(TROLL, Vector2.ZERO, Vector2.RIGHT, 0)
		night.step(STEP)
		_expect((night.in_reach(true) == 0) == cases[offset], "Wrong reach marker at %s" % offset)
		_swing(night, Vector2.RIGHT)
		_expect(night.actors[0].captive == cases[offset], "Wrong grab reach at %s" % offset)

func _motion() -> void:
	for flags: int in [0, Night.RUN]:
		var night := Night.new()
		var gnome := night.actors[0]
		night.actors[TROLL].pos = Vector2.ZERO
		gnome.pos = Vector2.DOWN * 2.0
		night.control(0, Vector2.DOWN, Vector2.ZERO, flags)
		_swing(night, Vector2.DOWN)
		_expect(not gnome.captive and gnome.pos.y > 3.25, "Grab caught someone who moved out of reach")
	var incoming := Night.new()
	incoming.actors[TROLL].pos = Vector2.ZERO
	incoming.actors[0].pos = Vector2.DOWN * 4.7
	incoming.control(0, Vector2.UP, Vector2.ZERO, Night.RUN)
	_swing(incoming, Vector2.DOWN)
	_expect(incoming.actors[0].captive, "Grab missed a gnome entering the hand during wind-up")

func _search(center: Vector2, radius: float) -> void:
	var night := Night.new()
	var troll := night.actors[TROLL]
	var gnome := night.actors[0]
	gnome.pos = center + Vector2.RIGHT * radius
	troll.pos = center + Vector2.RIGHT * 3.8
	night.control(0, Vector2.ZERO, Vector2.ZERO, Night.DUCK)
	night.control(TROLL, Vector2.LEFT, Vector2.LEFT, 0)
	_advance(night, 40)
	_expect(gnome.hidden and troll.pos.distance_to(gnome.pos) < 0.75, "Close shelter search at %s" % center)
	_swing(night, Vector2.LEFT)
	_expect(not gnome.captive, "Grab behind the palm at %s" % center)
	_advance(night, 48)
	night.control(TROLL, Vector2.RIGHT, Vector2.LEFT, 0)
	_advance(night, 20)
	_expect(night.in_reach(true) == -1, "The reach marker revealed a hiding gnome at %s" % center)
	_swing(night, Vector2.LEFT)
	_expect(gnome.captive, "A correctly aimed blind grab missed at %s" % center)

func _rescue() -> void:
	var night := Night.new()
	var troll := night.actors[TROLL]
	var friend := night.actors[1]
	var cap: Vector2 = Map.CAPS[0]
	troll.pos = cap + Vector2.LEFT * 1.35
	var blocked := cap + Vector2.RIGHT * 0.8
	night.actors[0].pos = blocked
	_swing(night, Vector2.RIGHT)
	_expect(night.sack.is_empty(), "Grab passed through the mushroom stem")
	_advance(night, 48)
	night.actors[0].pos = troll.pos + Vector2.LEFT * 2.0
	_swing(night, Vector2.LEFT)
	_expect(night.sack == [0] and night.actors[0].pos == night.bag_position(), "Open grab failed")
	night.control(1, Vector2.ZERO, Vector2.ZERO, Night.USE)
	for spot: Vector2 in [blocked, troll.pos + Vector2(0.2, 0.94)]:
		friend.pos = spot
		_advance(night, 50)
		_expect(friend.pos.distance_to(night.bag_position()) < 1.28, "Rescue fixture out of range")
		_expect(friend.target == -1 and friend.progress == 0 and night.sack == [0], "Illegal rescue at %s" % spot)
	friend.pos = troll.pos + Vector2(1.48, 1.1)
	_advance(night, 47)
	_expect(friend.target == Night.RESCUE and friend.progress > 0.95 and night.sack == [0], "Rescue timing")
	night.step(STEP)
	_expect(night.sack.is_empty() and night.rescued == 1 and troll.action == &"stun", "Rescue from behind")
	_expect(night.actors[0].immune > 0 and friend.immune > 0, "Missing rescue immunity")

func _concealment() -> void:
	var night := Night.new()
	night.actors[TROLL].pos = Vector2.ZERO
	night.actors[0].pos = Map.CAPS[0] + Vector2.RIGHT
	night.actors[1].pos = Map.ROOTS[1] + Vector2.RIGHT * 1.6
	night.actors[2].pos = Map.LOGS[0]
	night.actors[3].pos = Map.CAPS[7] + Vector2.LEFT * 0.8
	night.actors[4].pos = Vector2(1.5, 1.3)
	night.step(STEP)
	_expect(not night.actors[0].hidden and night.actors[2].hidden, "Standing cover and tunnel visibility")
	for slot in TROLL:
		night.control(slot, Vector2.ZERO, Vector2.ZERO, Night.DUCK)
	night.step(STEP)
	for slot in TROLL:
		_expect(night.actors[slot].hidden == (slot != 4), "Crouched cover for slot %d" % slot)
	for slot: int in [0, 1, 3]:
		_expect(night.paths.clear(Vector2.ZERO, night.actors[slot].pos), "Obstructed scent fixture at slot %d" % slot)
	night.control(TROLL, Vector2.ZERO, Vector2.ZERO, Night.POWER)
	night.step(STEP)
	night.control(TROLL, Vector2.ZERO, Vector2.ZERO, 0)
	_expect(not night.actors[0].hidden and not night.actors[1].hidden, "Sniff missed nearby cover")
	_expect(night.actors[2].hidden and night.actors[3].hidden, "Sniff revealed tunnel or distant gnome")
	_advance(night, 151)
	_expect(night.actors[0].hidden and night.actors[1].hidden, "Cover did not return after sniff")

func _blocked_scent() -> void:
	var walls := {
		Map.CAPS[0]: Vector2.RIGHT * 0.8,
		Map.ROOTS[1]: Vector2.RIGHT * 1.6,
		Map.STONES[3]: Vector2.RIGHT,
		Map.LOGS[0]: Vector2.RIGHT * 3.0,
		Map.MILL: Vector2.DOWN * 3.0
	}
	for center: Vector2 in walls:
		var night := Night.new()
		var offset: Vector2 = walls[center]
		var troll := night.actors[TROLL]
		var gnome := night.actors[0]
		var exposed := night.actors[1]
		troll.pos = center - offset.normalized() * 3.0
		gnome.pos = center + offset
		exposed.pos = gnome.pos
		exposed.exposed = 1.0
		night.control(0, Vector2.ZERO, Vector2.ZERO, Night.DUCK)
		night.control(TROLL, Vector2.ZERO, Vector2.ZERO, Night.POWER)
		night.step(STEP)
		_expect(not night.paths.clear(troll.pos, gnome.pos) and not night.paths.tunnel(gnome.pos), "Invalid scent obstacle at %s" % center)
		_expect(gnome.exposed == 0.0, "Sniff revealed through obstacle at %s" % center)
		_expect(is_equal_approx(exposed.exposed, 1.0 - STEP), "Blocked sniff refreshed exposure at %s" % center)
		if center in Map.CAPS or center in Map.ROOTS:
			_expect(gnome.hidden, "Blocked sniff broke concealment at %s" % center)

func _dawn() -> void:
	var night := Night.new()
	night.actors[TROLL].pos = Vector2.ZERO
	night.actors[0].pos = Vector2.RIGHT * 2
	_swing(night, Vector2.RIGHT)
	var helper := night.actors[1]
	helper.pos = Map.STONES[1] + Vector2.DOWN
	night.control(1, Vector2.ZERO, Vector2.ZERO, Night.USE)
	_advance(night, 60)
	_expect(helper.progress > 0.7 and not night.lit[1], "Short rune hold")
	night.control(1, Vector2.ZERO, Vector2.ZERO, 0)
	night.step(STEP)
	_expect(helper.progress == 0, "Interrupted rune hold")
	night.control(1, Vector2.ZERO, Vector2.ZERO, Night.USE)
	_advance(night, 170)
	_expect(night.lit[1] and helper.exposed > 0, "Rune activation")
	_expect(is_equal_approx(night.seconds + night.elapsed, Night.DURATION - 6.0), "Rune counted twice")
	var guest := Night.new()
	guest.restore(night.snapshot())
	_expect(guest.sack == [0] and guest.lit[1] and guest.actors[0].captive, "Late guest lost captive or lit rune")
	_expect(is_equal_approx(guest.actors[1].exposed, helper.exposed), "Missing scent warning on guest")
	_advance(night, ceili(night.seconds / STEP) + 205)
	_expect(night.outcome == 1 and night.sack.is_empty() and not night.actors[0].captive, "Dawn failed to free sack")
	_expect(night.actors[TROLL].action == &"stone" and night.actors[0].action == &"cheer", "Dawn poses")
	_ending(night, guest)

func _full_sack() -> void:
	var night := Night.new()
	var guest := Night.new()
	night.actors[TROLL].pos = Vector2.ZERO
	for slot: int in [3, 0, 4, 2, 1]:
		night.actors[slot].pos = Vector2.RIGHT * 2
		_swing(night, Vector2.RIGHT)
		guest.restore(night.snapshot())
		_expect(guest.sack == night.sack and guest.actors[slot].captive, "Snapshot lost sack order at slot %d" % slot)
		_expect(guest.actors[TROLL].recovery > 0, "Missing grab recovery on guest")
		_advance(night, 48)
	_expect(night.outcome == 2 and night.sack == [3, 0, 4, 2, 1], "Fifth grab did not end the round")
	_advance(night, 160)
	_ending(night, guest)

func _ending(night: Night, guest: Night) -> void:
	var packet := night.snapshot()
	guest.restore(packet)
	_expect(guest.snapshot() == packet and guest.ending >= 3.4, "Late ending snapshot")
	_expect(guest.sack == night.sack and guest.actors[0].captive == night.actors[0].captive, "Stale guest captive")
	_expect(guest.actors[TROLL].phase == 1.0, "Incomplete final pose")
