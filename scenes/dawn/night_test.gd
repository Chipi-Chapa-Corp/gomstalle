extends SceneTree

const Night := preload("night.gd")
const Instinct := preload("instinct.gd")
const Map := preload("clearing.gd")
const TROLL := Night.TROLL
const STEP := 1.0 / 60.0
const IMPACT := 28
const GROW_TICKS := roundi(Night.GROW_TIME / STEP)
const ARENA := Vector2(-24, -16.7)
const FIELD := Vector2(-24, -12)

var failures := PackedStringArray()

func _init() -> void:
	_reach()
	_motion()
	_search(Map.CAPS[8], 1.55, 0.8)
	_search(Map.ROOTS[1], 2.0, 1.44)
	for index in Map.THICKETS.size():
		_thicket(index)
	_rescue()
	_vine()
	_avoid_vine()
	_interrupt_vine()
	_bot_rescue()
	_concealment()
	_scent_sources()
	_inhale()
	_blocked_scent()
	_expect(_bot_search(0.8) == _bot_search(1.2), "Bot tracked a hidden position within the same scent sector")
	_pose()
	_lamp()
	_full_sack()
	_slap()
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
		night.actors[TROLL].pos = FIELD
		night.actors[0].pos = FIELD + offset
		night.control(TROLL, Vector2.ZERO, Vector2.RIGHT, 0)
		night.step(STEP)
		_expect((night.in_reach(true) == 0) == cases[offset], "Wrong reach marker at %s" % offset)
		_swing(night, Vector2.RIGHT)
		_expect(night.actors[0].captive == cases[offset], "Wrong grab reach at %s" % offset)

func _motion() -> void:
	for flags: int in [0, Night.RUN]:
		var night := Night.new()
		var gnome := night.actors[0]
		night.actors[TROLL].pos = FIELD
		gnome.pos = FIELD + Vector2.DOWN * 2.0
		night.control(0, Vector2.DOWN, Vector2.ZERO, flags)
		_swing(night, Vector2.DOWN)
		_expect(not gnome.captive and gnome.pos.y - FIELD.y > 3.25, "Grab caught someone who moved out of reach")
	var incoming := Night.new()
	incoming.actors[TROLL].pos = FIELD
	incoming.actors[0].pos = FIELD + Vector2.DOWN * 4.7
	incoming.control(0, Vector2.UP, Vector2.ZERO, Night.RUN)
	_swing(incoming, Vector2.DOWN)
	_expect(incoming.actors[0].captive, "Grab missed a gnome entering the hand during wind-up")

func _search(center: Vector2, rim: float, inner: float) -> void:
	var night := Night.new()
	var troll := night.actors[TROLL]
	var gnome := night.actors[0]
	gnome.pos = center + Vector2.RIGHT * rim
	troll.pos = center + Vector2.RIGHT * 3.8
	night.control(0, Vector2.ZERO, Vector2.ZERO, Night.DUCK)
	night.control(TROLL, Vector2.LEFT, Vector2.LEFT, 0)
	_advance(night, 40)
	_expect(gnome.hidden and troll.pos.distance_to(gnome.pos) < 0.75, "Close shelter search at %s" % center)
	_swing(night, Vector2.LEFT)
	_expect(not gnome.captive, "Grab behind the palm at %s" % center)
	gnome.pos = center + Vector2.RIGHT * inner
	_advance(night, 48)
	_expect(gnome.hidden and night.in_reach() == 0, "Inner shelter search at %s" % center)
	_expect(night.in_reach(true) == -1, "The reach marker revealed a hiding gnome at %s" % center)
	_swing(night, Vector2.LEFT)
	_expect(gnome.captive, "A correctly aimed blind grab missed at %s" % center)

func _thicket(index: int) -> void:
	var center := Map.THICKETS[index]
	var radius := Map.thicket_radius(index)
	var night := Night.new()
	var troll := night.actors[TROLL]
	var gnome := night.actors[0]
	gnome.pos = center
	troll.pos = center + Vector2.UP * 1.25
	night.step(STEP)
	_expect(not gnome.hidden and gnome.target == -1, "Standing in a thicket at %s" % center)
	night.control(0, Vector2.ZERO, Vector2.ZERO, Night.DUCK)
	for side in 8:
		var ray := Vector2.from_angle(side * TAU / 8.0)
		var edge := center + ray * radius
		_expect(night.paths.slide(center, ray * radius, true).is_equal_approx(edge), "Blocked troll in thicket at %s" % edge)
		gnome.pos = edge - ray * 0.01
		night.step(STEP)
		_expect(gnome.hidden, "Missing cover inside thicket at %s" % edge)
		gnome.pos = edge + ray * 0.01
		night.step(STEP)
		_expect(not gnome.hidden, "Cover outside thicket at %s" % edge)
	gnome.pos = center
	_advance(night, 301)
	_sniff(night, Vector2.DOWN)
	night.step(STEP)
	_expect(night.bearing == Vector2.DOWN and gnome.hidden, "Scent in thicket at %s" % center)
	_expect(night.in_reach(true) == -1, "Reach marker gave away thicket at %s" % center)
	var search := Night.new()
	search.restore(night.snapshot())
	search.control(0, Vector2.ZERO, Vector2.ZERO, Night.DUCK)
	_swing(search, Vector2.DOWN)
	_expect(search.actors[0].captive, "Blind grab in thicket at %s" % center)
	night.control(TROLL, Vector2.DOWN, Vector2.DOWN, 0)
	for offset: float in [0.96, 0.72, 0.0]:
		troll.pos = center + Vector2(radius * offset, -0.28)
		_advance(night, 6)
		var pressure := night.flattened[index].y
		if offset > 0.9:
			_expect(pressure == 0, "Near miss flattened thicket at %s" % center)
		elif offset > 0:
			_expect(pressure > 0 and pressure < 0.5 and gnome.hidden, "Grazing contact at %s" % center)
		else:
			_expect(pressure == 1 and not gnome.hidden, "Trampled cover at %s" % center)
	night.control(TROLL, Vector2.UP, Vector2.UP, 0)
	_advance(night, 13)
	var guest := Night.new()
	guest.restore(night.snapshot())
	_expect(guest.flattened[index] == Vector2.DOWN and not guest.in_thicket(center), "Guest lost trampled cover at %s" % center)
	_expect(not gnome.hidden and Night.new().in_thicket(center), "Trampling did not last one round at %s" % center)

func _rescue() -> void:
	var night := Night.new()
	var troll := night.actors[TROLL]
	var friend := night.actors[1]
	var post := Map.LANTERNS[5]
	troll.pos = post + Vector2(-1.67, -0.1)
	var blocked := post + Vector2(0.61, -0.1)
	night.actors[0].pos = blocked
	_swing(night, Vector2.RIGHT)
	_expect(night.sack.is_empty(), "Grab passed through a lantern post")
	_advance(night, 48)
	night.actors[0].pos = troll.pos + Vector2.LEFT * 2.0
	_swing(night, Vector2.LEFT)
	_expect(night.sack == [0] and night.actors[0].pos == night.bag_position(), "Open grab failed")
	_expect(night.actors[0].still_for == 0, "A carried gnome left a scent")
	night.control(1, Vector2.ZERO, Vector2.ZERO, Night.USE)
	for spot: Vector2 in [blocked, troll.pos + Vector2(0.2, -0.94)]:
		friend.pos = spot
		_advance(night, 50)
		_expect(friend.pos.distance_to(night.bag_position()) < 1.28, "Rescue fixture out of range")
		_expect(friend.target == -1 and friend.progress == 0 and night.sack == [0], "Illegal rescue at %s" % spot)
	friend.pos = troll.pos + Vector2(1.48, -1.1)
	_advance(night, 47)
	_expect(friend.target == Night.RESCUE and friend.progress > 0.95 and night.sack == [0], "Rescue timing")
	night.step(STEP)
	_expect(night.sack.is_empty() and night.rescued == 1 and troll.action == &"stun", "Rescue from behind")
	_expect(night.actors[0].immune > 0 and friend.immune > 0, "Missing rescue immunity")
	_expect(night.actors[0].rest_at == night.actors[0].pos and night.actors[0].still_for == 0, "Rescue kept the old scent")

func _plant() -> Night:
	var night := Night.new()
	var troll := night.actors[TROLL]
	var friend := night.actors[1]
	troll.pos = ARENA
	night.actors[0].pos = troll.pos + troll.face * Night.REACH
	_expect(not night.can_plant(friend), "Planted with an empty sack")
	_swing(night, troll.face)
	_advance(night, 25)
	_expect(night.sack == [0] and not night.can_plant(night.actors[0]), "A captive can plant")
	for blocked: Vector2 in [Map.LOGS[0], Map.PLAZA + Vector2.DOWN * 2.0, Map.LIMIT, troll.pos + Vector2.DOWN * 2.3]:
		friend.pos = blocked
		_expect(not night.can_plant(friend), "Vine allowed at %s" % blocked)
	friend.pos = FIELD
	friend.reset_scent()
	var guest := Night.new()
	night.control(1, Vector2.ZERO, Vector2.ZERO, Night.DUCK)
	night.step(STEP)
	guest.restore(night.snapshot())
	_expect(not night.can_plant(friend) and not guest.can_plant(guest.actors[1]), "Guest offered a vine while crouched")
	night.control(1, Vector2.ZERO, Vector2.ZERO, 0)
	night.step(STEP)
	night.actors[2].pos = FIELD + Vector2.RIGHT * 0.2
	night.control(1, Vector2.UP, Vector2.ZERO, Night.PLANT | Night.RUN)
	night.control(2, Vector2.UP, Vector2.ZERO, Night.PLANT)
	night.step(STEP)
	night.control(1, Vector2.ZERO, Vector2.ZERO, 0)
	night.control(2, Vector2.ZERO, Vector2.ZERO, 0)
	_expect(friend.action == &"plant" and night.actors[2].action != &"plant", "Simultaneous casts replaced the vine")
	_expect(night.vine_at == FIELD + Vector2.UP * Night.VINE_REACH and night.vine_face == Vector2.UP, "Wrong vine transform")
	guest.restore(night.snapshot())
	_expect(guest.vine_owner == 1 and not guest.vine_armed() and guest.vine_phase() == guest.actors[1].phase, "Guest lost the planter or hand phase")
	_expect(guest.vine_left > 0 and guest.vine_cooldown > 0 and guest.snapshot() == night.snapshot(), "Guest lost the planting animation or timer")
	return night

func _vine() -> void:
	var night := _plant()
	var troll := night.actors[TROLL]
	var friend := night.actors[1]
	night.control(1, Vector2.LEFT, Vector2.ZERO, Night.RUN)
	night.control(TROLL, Vector2.DOWN, Vector2.DOWN, 0)
	var approach := roundi((troll.pos.distance_to(night.vine_at)) / (5.53 * Night.Abilities.PACE[0] * STEP))
	_advance(night, approach)
	_expect(friend.pos == FIELD and friend.face == Vector2.UP and friend.stamina == 1, "Planting slid or exhausted the gnome")
	_expect(friend.still_for > 0.6, "Planting erased a stationary scent")
	night.control(TROLL, Vector2.ZERO, Vector2.DOWN, 0)
	_advance(night, GROW_TICKS - approach - 2)
	_expect(not night.vine_armed() and night.vine_phase() > 0.98, "Vine armed before tensioning")
	night.step(STEP)
	_expect(friend.pos == FIELD and friend.face == night.vine_face and night.vine_armed(), "The throw moved or turned before the line was taut")
	night.control(1, Vector2.ZERO, Vector2.ZERO, 0)
	_expect(troll.pos.distance_to(night.vine_at) < 0.1 and troll.action == &"idle", "A growing vine caught the troll beneath it")
	night.control(TROLL, Vector2.DOWN, Vector2.DOWN, 0)
	_advance(night, 10)
	_expect(troll.action == &"run", "Leaving the vine triggered it")
	night.control(TROLL, Vector2.UP, Vector2.UP, 0)
	_advance(night, 10)
	var caught := troll.pos
	night.control(TROLL, Vector2.RIGHT, Vector2.RIGHT, Night.GRAB | Night.POWER)
	_advance(night, 33)
	_expect(night.sack_low() and night.vine_left == 0 and troll.pos == caught and troll.face == Vector2.UP, "Crossing did not stop the troll and lower the sack")
	_expect(night.sniff == 0 and troll.cooldown == 0 and night.sack == [0], "Entanglement allowed a sniff, grab or free rescue")
	var guest := Night.new()
	guest.restore(night.snapshot())
	_expect(guest.sack_low() and guest.bag_position().is_equal_approx(night.bag_position()) and guest.snapshot() == night.snapshot(), "Guest disagrees about lowered sack")
	night.control(TROLL, Vector2.ZERO, troll.face, 0)
	night.control(1, Vector2.ZERO, Vector2.ZERO, Night.USE)
	_advance(night, 50)
	_expect(night.sack.is_empty() and night.rescued == 1, "The planter could not untie the lowered sack")

func _avoid_vine() -> void:
	var night := _plant()
	var troll := night.actors[TROLL]
	var friend := night.actors[1]
	troll.pos.x = Night.VINE_SIZE.x + 0.3
	_advance(night, GROW_TICKS)
	night.control(TROLL, Vector2.DOWN, Vector2.DOWN, 0)
	_advance(night, 49)
	night.control(TROLL, Vector2.ZERO, Vector2.DOWN, 0)
	_expect(troll.action == &"run" and night.vine_left > 0, "Going around the outside triggered a vine")
	_advance(night, ceili(night.vine_left / STEP) + 1)
	troll.pos = ARENA
	_expect(night.vine_left == 0 and not night.can_plant(friend), "Team could replant as soon as the vine expired")
	_advance(night, ceili(night.vine_cooldown / STEP) + 1)
	_expect(night.can_plant(friend) and night.vine_owner == -1, "Team cooldown did not restore the kit")
	night.control(1, Vector2.ZERO, Vector2.ZERO, Night.PLANT)
	_advance(night, GROW_TICKS)
	night.control(TROLL, Vector2.DOWN, Vector2.DOWN, 0)
	_advance(night, 45)
	night.control(TROLL, Vector2.ZERO, Vector2.DOWN, 0)
	_advance(night, ceili(Night.BOW_TIME / STEP))
	_expect(troll.action == &"idle" and night.sack == [0] and night.vine_left == 0 and night.vine_cooldown > 0, "Unassisted vine freed a captive or chained a stun")

func _interrupt_vine() -> void:
	for impact: int in [roundi(0.43 * GROW_TICKS), roundi(0.72 * GROW_TICKS), GROW_TICKS - 1, GROW_TICKS, GROW_TICKS + 8]:
		var night := _plant()
		_advance(night, impact - IMPACT - 1)
		night.actors[TROLL].pos = FIELD + Vector2.UP * Night.REACH
		_swing(night, Vector2.DOWN)
		var guest := Night.new()
		guest.restore(night.snapshot())
		var finished := impact >= GROW_TICKS
		_expect(not guest.actors[1].captive and guest.sack == [0] and guest.vine_armed() == finished, "A full sack grabbed the planter at tick %d" % impact)
		_expect(guest.vine_owner == 1 and guest.snapshot() == night.snapshot(), "Wrong kit owner on grab at tick %d" % impact)
	var saved := _plant()
	saved.actors[2].pos = saved.bag_position()
	saved.control(2, Vector2.ZERO, Vector2.ZERO, Night.USE)
	_advance(saved, 50)
	_expect(saved.sack.is_empty() and saved.vine_left == 0 and saved.actors[1].action == &"idle", "Last rescue left the planter stuck")

func _bot_rescue() -> void:
	var night := Night.new()
	var bots := Instinct.new(24)
	var troll := night.actors[TROLL]
	var helper := night.actors[1]
	for slot in night.actors.size():
		night.actors[slot].bot = slot == 1
	troll.pos = ARENA
	night.actors[0].pos = troll.pos + troll.face * Night.REACH
	_swing(night, troll.face)
	_advance(night, 48)
	helper.pos = night.bag_position() - troll.face * 0.3
	for tick in 90:
		if helper.progress > 0:
			night.control(TROLL, Vector2.DOWN, Vector2.DOWN, 0)
		bots.think(night, STEP)
		night.step(STEP)
		if night.rescued:
			break
	_expect(troll.pos.distance_to(ARENA) > 3 and night.rescued == 1, "Bot dropped a reachable moving knot")

func _sniff(night: Night, facing: Vector2) -> void:
	night.control(TROLL, Vector2.ZERO, facing, Night.POWER)
	night.step(STEP)
	night.control(TROLL, Vector2.ZERO, facing, 0)
	_expect(night.sniff == Night.SNIFF_DURATION and night.actors[TROLL].cooldown == Night.SNIFF_COOLDOWN, "Sniff did not start")
	_advance(night, 50)
	_expect(night.sniff > Night.SCENT_DURATION and not night.bearing, "Early scent reading")

func _concealment() -> void:
	var night := Night.new()
	night.actors[0].pos = Map.CAPS[8] + Vector2.RIGHT
	night.actors[TROLL].pos = night.actors[0].pos + Vector2(1, -1).normalized() * 3.6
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
	_expect(night.paths.clear(night.actors[TROLL].pos, night.actors[0].pos), "Obstructed scent fixture")
	night.actors[4].pos = Night.SPAWNS[4]
	_advance(night, 300)
	_sniff(night, Vector2.DOWN)
	night.step(STEP)
	var reading := Vector2(-1, 1).normalized() * 0.66
	_expect(night.bearing == reading and is_equal_approx(night.sniff, 1.65), "No coarse bearing to nearby cover")
	for slot in 4:
		_expect(night.actors[slot].hidden and night.actors[slot].exposed == 0, "Sniff revealed slot %d" % slot)
	var guest := Night.new()
	guest.restore(night.snapshot())
	_expect(guest.bearing.is_equal_approx(reading) and is_equal_approx(guest.actors[0].still_for, night.actors[0].still_for) and guest.actors[0].hidden, "A remote troll lost the scent reading")
	night.control(0, Vector2.RIGHT, Vector2.ZERO, Night.RUN)
	night.control(TROLL, Vector2.UP, Vector2.RIGHT, 0)
	_advance(night, 98)
	_expect(night.bearing == reading and night.actors[0].still_for < 1, "The bearing followed movement")
	night.step(STEP)
	_expect(night.bearing == Vector2.ZERO and night.sniff == 0, "Scent outlived its pulse")

func _scent_sources() -> void:
	var night := Night.new()
	var gnome := night.actors[0]
	night.actors[TROLL].pos = FIELD
	for slot in range(1, TROLL):
		night.actors[slot].pos = Map.LOGS[slot - 1]
	gnome.pos = FIELD + Vector2.DOWN * 3.35
	_advance(night, 248)
	gnome.pos = FIELD + Vector2.DOWN * 3.95
	_sniff(night, Vector2.UP)
	night.step(STEP)
	_expect(night.bearing == Vector2.DOWN * 0.66, "Missed a five-second scent behind the troll at the edge of range")
	_expect(night.scent_reach(night.actors[1]) > 0.0 and night.paths.tunnel(night.actors[1].pos), "A tunnel hid a lingering scent")
	gnome.pos += Vector2.DOWN * 0.01
	night.step(STEP)
	_expect(gnome.still_for == 0 and gnome.rest_at == gnome.pos, "Small steps did not reset the rest point")
	for wait: int in [300, 540]:
		var distant := Night.new()
		distant.actors[TROLL].pos = FIELD
		for slot in range(1, TROLL):
			distant.actors[slot].pos = Map.LOGS[slot - 1]
		distant.actors[0].pos = FIELD + Vector2.DOWN * 8.0
		_advance(distant, wait)
		_sniff(distant, Vector2.DOWN)
		distant.step(STEP)
		_expect(distant.bearing == (Vector2.DOWN * 0.33 if wait == 540 else Vector2.ZERO), "Scent reach did not grow with lingering after %d ticks" % wait)

func _inhale() -> void:
	var night := Night.new()
	var troll := night.actors[TROLL]
	troll.pos = FIELD
	night.actors[0].pos = FIELD + Vector2.DOWN * 2
	_advance(night, 247)
	_sniff(night, Vector2.DOWN)
	_advance(night, 2)
	_expect(not night.bearing and troll.cooldown > Night.SNIFF_COOLDOWN - 1.0, "An empty sniff sampled again or refunded its cost")
	night.actors[1].pos = FIELD + Vector2(1.0, 1.4)
	_advance(night, ceili((Night.SNIFF_COOLDOWN - 0.86) / STEP))
	_sniff(night, Vector2.UP)
	night.control(TROLL, Vector2.ZERO, Vector2.DOWN, 0)
	night.step(STEP)
	_expect(night.bearing == Vector2.ONE.normalized(), "Sniff missed the closest source at the end of the inhale")
	for action: int in [0, Night.GRAB]:
		var attempt := Night.new()
		attempt.actors[TROLL].pos = FIELD
		attempt.actors[0].pos = FIELD + Vector2.DOWN * 2
		attempt.control(TROLL, Vector2.RIGHT, Vector2.DOWN, Night.POWER)
		attempt.step(STEP)
		_expect(attempt.sniff == 0 and attempt.actors[TROLL].cooldown == 0, "Sniff started while moving")
		attempt.control(TROLL, Vector2.ZERO, Vector2.DOWN, 0)
		_advance(attempt, 300)
		_sniff(attempt, Vector2.DOWN)
		attempt.control(TROLL, Vector2.ZERO if action else Vector2.RIGHT, Vector2.DOWN, action)
		attempt.step(STEP)
		_expect(attempt.sniff == 0 and not attempt.bearing and attempt.actors[TROLL].cooldown > 11, "Inhale was not interrupted")

func _blocked_scent() -> void:
	var walls := {
		Map.CAPS[8]: Vector2.RIGHT * 0.8,
		Map.ROOTS[1]: Vector2.RIGHT * 1.6,
		Map.LANTERNS[5]: Vector2.RIGHT,
		Map.LOGS[0]: Vector2.DOWN.rotated(-Map.ANGLES[0]) * 2.0,
		Map.MILL: Vector2.DOWN * 2.3
	}
	for center: Vector2 in walls:
		var night := Night.new()
		var offset: Vector2 = walls[center]
		var troll := night.actors[TROLL]
		var gnome := night.actors[0]
		var exposed := night.actors[1]
		for slot in range(2, TROLL):
			night.actors[slot].pos = Map.LOGS[2]
		troll.pos = center - offset.normalized() * 3.0
		gnome.pos = center + offset
		exposed.pos = gnome.pos
		night.control(0, Vector2.ZERO, Vector2.ZERO, Night.DUCK)
		_advance(night, 420)
		_sniff(night, offset)
		exposed.exposed = 1.0
		night.step(STEP)
		_expect(not night.paths.clear(troll.pos, gnome.pos) and gnome.still_for >= 5 and troll.pos.distance_to(gnome.pos) <= 6, "Invalid scent obstacle at %s" % center)
		_expect(night.bearing.normalized() == Vector2.from_angle(snappedf(offset.angle(), PI / 4)).round().normalized() and gnome.exposed == 0.0, "Scent did not drift around cover at %s" % center)
		_expect(is_equal_approx(exposed.exposed, 1.0 - STEP), "Sniff refreshed exposure at %s" % center)
		if center in Map.CAPS or center in Map.ROOTS:
			_expect(gnome.hidden, "Sniff broke concealment at %s" % center)

func _bot_search(offset: float) -> PackedVector2Array:
	var night := Night.new()
	var bots := Instinct.new(24)
	var troll := night.actors[TROLL]
	troll.pos = Map.CAPS[8] + Vector2(2.4, -1.9)
	for slot in TROLL:
		night.actors[slot].bot = false
		night.actors[slot].pos = Map.CAPS[8] + Vector2.RIGHT * offset if slot == 0 else Map.LOGS[slot - 1]
		night.control(slot, Vector2.ZERO, Vector2.ZERO, Night.DUCK)
	_advance(night, 300)
	var trace := PackedVector2Array()
	for tick in 160:
		bots.think(night, STEP)
		night.step(STEP)
		trace.append(troll.pos)
		trace.append(troll.face)
		if troll.action == &"grab":
			_expect(night.bearing.normalized().is_equal_approx(Vector2(-1, 1).normalized()) and night.actors[0].hidden, "Bot missed the scent reading")
			return trace
	_expect(false, "Bot never investigated the scent")
	return trace

func _pose() -> void:
	var night := Night.new()
	var gnome := night.actors[0]
	var troll := night.actors[TROLL]
	gnome.pos = FIELD
	gnome.load = 2
	troll.pos = FIELD + Vector2.DOWN * (Night.NERVE_RANGE + 0.5)
	var loose := night.harvest.loose.size()
	night.control(0, Vector2.ZERO, Vector2.ZERO, Night.DUCK)
	_advance(night, ceili(Night.SETTLE / STEP) + 1)
	_expect(gnome.action == &"pose" and not gnome.hidden and gnome.load == 0 and night.harvest.loose.size() == loose + 2, "Freezing did not set the seeds down")
	_advance(night, 240)
	_expect(gnome.nerve == 1.0, "A distant troll frayed the nerve")
	troll.pos = FIELD + Vector2.DOWN * (Night.LOOMING + 0.5)
	_advance(night, ceili((Night.NERVE - 0.1) / STEP))
	_expect(gnome.action == &"pose" and gnome.nerve < 0.1, "The nerve broke early")
	_advance(night, 12)
	_expect(gnome.action == &"sneeze" and gnome.exposed > Night.SNEEZE, "The nerve never broke")
	var guest := Night.new()
	guest.restore(night.snapshot())
	_expect(guest.snapshot() == night.snapshot() and guest.actors[0].action == &"sneeze", "Guest missed the sneeze")
	_advance(night, ceili((Night.SNEEZE + 0.8) / STEP))
	gnome.nerve = 1.0
	night.control(TROLL, Vector2.UP, Vector2.UP, 0)
	_advance(night, 60)
	_expect(gnome.action == &"sneeze", "The troll walked through a frozen gnome")
	var statue := Map.STATUES[-1]
	var hall := Night.new()
	var giant := hall.actors[TROLL]
	giant.pos = hall.paths.slide(statue + Vector2(0.9, -1.8), Vector2.ZERO, true)
	var facing := giant.pos.direction_to(statue)
	hall.control(TROLL, Vector2.ZERO, facing, 0)
	hall.step(STEP)
	_expect(hall.tempting(), "The hand ignored a statue")
	_swing(hall, facing)
	_expect(hall.harvest.statues[-1] == 0 and giant.action == &"stun" and hall.sack.is_empty(), "A smashed statue did not stagger the troll")
	guest.restore(hall.snapshot())
	_expect(guest.harvest.statues == hall.harvest.statues and guest.smashed == Map.STATUES.size() - 1, "Guest kept a broken statue")

func _lamp() -> void:
	var night := Night.new()
	night.actors[TROLL].pos = FIELD
	night.actors[0].pos = FIELD + Vector2.RIGHT * 2
	_swing(night, Vector2.RIGHT)
	for slot in range(2, TROLL):
		night.actors[slot].pos = Map.LOGS[slot]
	var helper := night.actors[1]
	helper.pos = Night.Map.SPROUTS[0]
	night.harvest.loose = PackedVector2Array([helper.pos])
	night.step(STEP)
	_expect(helper.load == 1 and night.harvest.gathered == 1, "Walking over a seed did not pick it up")
	helper.pos = Map.PLAZA + Vector2.UP * (Map.DAIS + 0.4)
	night.control(1, Vector2.ZERO, Vector2.ZERO, Night.USE)
	_advance(night, ceili(Night.POUR_TIME / STEP) - 2)
	_expect(helper.target == Night.LAMP and helper.progress > 0.9 and night.harvest.delivered == 0 and helper.exposed > 0, "Pouring time")
	night.control(1, Vector2.ZERO, Vector2.ZERO, 0)
	night.step(STEP)
	_expect(helper.progress == 0 and helper.load == 1, "An interrupted pour spent the seed")
	night.control(1, Vector2.ZERO, Vector2.ZERO, Night.USE)
	_advance(night, ceili(Night.POUR_TIME / STEP) + 1)
	_expect(night.harvest.delivered == 1 and helper.load == 0, "The lamp ignored a seed")
	helper.pos = Map.EXITS[0]
	night.step(STEP)
	_expect(not helper.home, "An exit opened before the lamp was lit")
	var guest := Night.new()
	guest.restore(night.snapshot())
	_expect(guest.sack == [0] and guest.harvest.delivered == 1 and guest.harvest.loose == night.harvest.loose and guest.actors[0].captive, "Late guest lost the captive or the harvest")
	var idle := Night.new()
	idle.restore(night.snapshot())
	idle.seconds = STEP
	idle.step(STEP)
	_expect(idle.outcome == 2, "Moonset with a dark lamp was not the troll's night")
	helper.pos = Map.PLAZA + Vector2.UP * (Map.DAIS + 0.4)
	helper.load = 2
	night.harvest.delivered = Night.Harvest.NEED - 1
	night.control(1, Vector2.ZERO, Vector2.ZERO, Night.USE)
	_advance(night, ceili(Night.POUR_TIME / STEP) + 1)
	_expect(night.harvest.full() and absf(night.seconds - Night.FINALE) < 0.05 and night.actors[TROLL].action == &"stun", "The last seed did not light the lamp")
	helper.pos = Map.EXITS[0]
	night.step(STEP)
	_expect(not helper.home and helper.target == Night.GATE, "A shut door let a gnome through")
	_advance(night, ceili(Night.GATE_TIME * 0.5 / STEP))
	helper.pos = FIELD
	night.step(STEP)
	guest.restore(night.snapshot())
	_expect(absf(night.gates[0] - 0.5) < 0.01 and guest.gates == night.gates, "A half-open door slipped back or never reached the guest")
	night.gates.fill(1.0)
	for slot in range(1, TROLL):
		_expect(night.outcome == 0, "The round ended before every free gnome got home")
		night.actors[slot].pos = Map.EXITS[slot % 2]
		night.step(STEP)
		_expect(night.actors[slot].home and night.home_count() == slot, "Exit %d stayed shut" % (slot % 2))
	_expect(night.outcome == 1 and night.sack.is_empty() and not night.actors[0].captive, "Dawn failed to free the sack")
	_expect(night.actors[TROLL].action == &"stone" and night.actors[0].action == &"cheer", "Dawn poses")
	_advance(night, 210)
	_ending(night, guest)

func _full_sack() -> void:
	var night := Night.new()
	var guest := Night.new()
	var troll := night.actors[TROLL]
	var lair := Map.DEN + Vector2.RIGHT * 2.4
	troll.pos = FIELD
	night.actors[1].pos = FIELD + Vector2.RIGHT * 2
	_swing(night, Vector2.RIGHT)
	_advance(night, 48)
	night.actors[2].pos = FIELD + Vector2.RIGHT * 2
	_swing(night, Vector2.RIGHT)
	_expect(night.sack == [1] and not night.actors[2].captive and night.in_reach() == -1, "A full sack took a second gnome")
	night.actors[2].pos = Night.SPAWNS[2]
	_advance(night, 48)
	for slot: int in [1, 3, 0, 4]:
		if slot != 1:
			troll.pos = FIELD
			night.actors[slot].pos = FIELD + Vector2.RIGHT * 2
			_swing(night, Vector2.RIGHT)
			_advance(night, 48)
		troll.pos = lair
		night.step(STEP)
		_expect(troll.action == &"stash" and night.actors[slot].captive, "The troll did not start emptying the sack at the den for slot %d" % slot)
		_advance(night, ceili(Night.STASH_TIME / STEP))
		guest.restore(night.snapshot())
		_expect(guest.den == night.den and guest.actors[slot].caged and not guest.actors[slot].captive and guest.sack.is_empty(), "Snapshot lost den order at slot %d" % slot)
		_expect(night.actors[slot].pos == night.den_seat(night.den.size() - 1) and night.actors[slot].action == &"caged", "Captive not seated in the pen at slot %d" % slot)
		if night.den.size() == 1:
			_pick_lock(night, slot)
			var friend := night.actors[0]
			friend.pos = Map.DEN + Vector2.UP * (Map.PEN_RADIUS + 0.3)
			troll.pos = FIELD
			night.control(0, Vector2.ZERO, Vector2.ZERO, Night.USE)
			_advance(night, ceili(Night.PEN_TIME / STEP) - 2)
			_expect(night.den == [slot] and friend.target == Night.PEN, "Pen opened too early")
			_advance(night, 3)
			_expect(night.den.is_empty() and not night.actors[slot].caged and night.actors[slot].immune > 0 and night.rescued == 1, "A friend could not open the pen")
			_expect(night.paths.slide(night.actors[slot].pos, Vector2.ZERO, false) == night.actors[slot].pos, "Freed gnome stuck in the fence")
			night.control(0, Vector2.ZERO, Vector2.ZERO, 0)
			night.actors[slot].immune = 0.0
			troll.pos = FIELD
			night.actors[slot].pos = FIELD + Vector2.RIGHT * 2
			_swing(night, Vector2.RIGHT)
			_advance(night, 48)
			troll.pos = lair
			night.step(STEP)
			_advance(night, ceili(Night.STASH_TIME / STEP))
	troll.pos = FIELD
	night.actors[2].pos = FIELD + Vector2.RIGHT * 2
	_swing(night, Vector2.RIGHT)
	_expect(night.outcome == 2 and night.den == [1, 3, 0, 4] and night.sack == [2], "Catching the last free gnome did not end the round")
	_advance(night, 210)
	_ending(night, guest)

func _pick_lock(night: Night, slot: int) -> void:
	var fork := Night.new()
	fork.restore(night.snapshot())
	var troll := fork.actors[TROLL]
	troll.pos = Map.DEN + Vector2.RIGHT * (Night.LOCK_WATCH - 0.3)
	fork.control(slot, Vector2.ZERO, Vector2.ZERO, Night.USE)
	_advance(fork, 120)
	_expect(fork.lock < 0.01, "The lock gave way under the troll's nose")
	troll.pos = FIELD
	_advance(fork, ceili(Night.LOCK_TIME / STEP) - 2)
	_expect(fork.den == [slot] and fork.lock > 0.99, "The lock opened too early")
	var guest := Night.new()
	guest.restore(fork.snapshot())
	_expect(is_equal_approx(guest.lock, fork.lock), "The guest lost the lock progress")
	_advance(fork, 3)
	_expect(fork.den.is_empty() and not fork.actors[slot].caged and fork.lock == 0.0 and fork.rescued == 0, "A picked lock did not free the captive")

func _slap() -> void:
	for index in Map.LOGS.size():
		var night := Night.new()
		var center: Vector2 = Map.LOGS[index]
		var along := Vector2.RIGHT.rotated(-Map.ANGLES[index])
		var side := along.orthogonal()
		var gnome := night.actors[0]
		var troll := night.actors[TROLL]
		gnome.pos = center + along * 0.8
		troll.pos = night.paths.slide(center + side * 2.45, Vector2.ZERO, true)
		night.step(STEP)
		_expect(gnome.hidden, "Log fixture %d" % index)
		night.control(TROLL, Vector2.ZERO, troll.pos.direction_to(center), Night.GRAB)
		night.step(STEP)
		night.control(TROLL, Vector2.ZERO, Vector2.ZERO, 0)
		_advance(night, IMPACT)
		var guest := Night.new()
		guest.restore(night.snapshot())
		_expect(gnome.action == &"stun" and night.slapped == index and is_equal_approx(guest.jolt, night.jolt) and guest.jolt > 0, "Slap did not shake log %d" % index)
		_advance(night, ceili(Night.TUMBLE / STEP) + 2)
		_expect(not night.paths.tunnel(gnome.pos) and not gnome.hidden and (gnome.pos - center).dot(along) > 0, "Gnome did not tumble out of the near mouth of log %d" % index)
		night.control(0, -along, Vector2.ZERO, Night.RUN)
		_advance(night, 30)
		_expect(not night.paths.tunnel(gnome.pos) and gnome.action == &"stun", "A dazed gnome slipped back into log %d" % index)

func _ending(night: Night, guest: Night) -> void:
	var packet := night.snapshot()
	guest.restore(packet)
	_expect(guest.snapshot() == packet and guest.ending >= 3.4, "Late ending snapshot")
	_expect(guest.sack == night.sack and guest.actors[0].captive == night.actors[0].captive, "Stale guest captive")
	_expect(guest.actors[TROLL].phase == 1.0, "Incomplete final pose")
