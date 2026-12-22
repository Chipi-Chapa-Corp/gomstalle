extends SceneTree

const Night := preload("night.gd")
const Instinct := preload("instinct.gd")
const DELTA := 1.0 / 60.0

var failures := 0
var troll_wins := 0
var kind_wins: Array[int] = [0, 0, 0]
var captures := 0
var rescues := 0
var delivered := 0
var lamps := 0
var poses := 0
var smashed := 0
var sneezes := 0
var escapes: Array[int] = [0, 0, 0, 0, 0, 0]
var grabs := 0
var vines := 0
var trips := 0
var seconds := 0.0
var survivors := 0
var stashes := 0
var slaps := 0
var sniffed := 0

func _init() -> void:
	_controls()
	for log_center: Vector2 in Night.Map.LOGS:
		_escape_log(log_center)
	if _patrol(0) != _patrol(10):
		_fail("The troll tracked an unseen gnome")
	_scent()
	for kind in kind_wins.size():
		for start: Vector2 in [Vector2(-6, -8), Vector2(-6, 0), Vector2(0, -12)]:
			_carry(kind, start)
	for turn in 8:
		_roar_flight(Vector2.from_angle(turn * TAU / 8))
	_reachable()
	for index in Night.Map.LOGS.size():
		_log_abuser(index)
	var options := OS.get_cmdline_user_args()
	var rounds := int(options[0]) if options else 8
	var first := int(options[1]) if options.size() > 1 else 0
	for seed_value in range(first, first + rounds):
		_match(seed_value)
	if rounds >= 32 and (troll_wins == 0 or troll_wins == rounds or rescues == 0 or poses == 0 or smashed == 0):
		_fail("The bots never won on one side, rescued a gnome, posed or smashed a statue")
	var survival := 1.0 - float(troll_wins) / rounds
	if rounds >= 32 and (survival < 0.35 or survival > 0.65 or stashes == 0 or slaps == 0 or sniffed == 0):
		_fail("Gnome survival %.2f outside 0.35..0.65, or the troll never used the den, a log slap or scent" % survival)
	print("Dawn loop survival=%.2f home=%.2f stashes=%d slaps=%d sniff_captures=%d" % [
		survival, float(survivors) / (rounds * Night.TROLL), stashes, slaps, sniffed])
	print("Dawn market lamps=%d delivered=%d poses=%d smashed=%d sneezes=%d escapes=%s" % [lamps, delivered, poses, smashed, sneezes, escapes])
	print("Dawn balance rounds=%d first=%d troll=%d captures=%d rescues=%d grabs=%d vines=%d trips=%d seconds=%.2f failures=%d kinds=%s" % [
		rounds, first, troll_wins, captures, rescues, grabs, vines, trips, seconds, failures, kind_wins])
	quit(int(failures > 0))

func _controls() -> void:
	var night := Night.new()
	var bots := Instinct.new(42)
	for slot in night.actors.size():
		night.actors[slot].bot = false
		night.control(slot, Vector2.LEFT, Vector2.UP, Night.JUMP)
	for tick in 60:
		bots.think(night, DELTA)
	for actor in night.actors:
		if actor.move != Vector2.LEFT or actor.aim != Vector2.UP or actor.flags != Night.JUMP:
			_fail("Bot overrode a player")

func _patrol(hiding_place: int) -> PackedVector2Array:
	var night := Night.new()
	var bots := Instinct.new(24)
	var troll := night.actors[Night.TROLL]
	var trace := PackedVector2Array()
	for slot in Night.TROLL:
		var cap: Vector2 = Night.Map.CAPS[hiding_place if slot == 0 else slot]
		night.actors[slot].bot = false
		night.actors[slot].pos = cap + cap.direction_to(troll.pos)
		night.control(slot, Vector2.ZERO, Vector2.ZERO, Night.DUCK)
	night.step(DELTA)
	troll.cooldown = 2.0
	for tick in 60:
		bots.think(night, DELTA)
		night.step(DELTA)
		trace.append(troll.pos)
	return trace

func _roar_flight(direction: Vector2) -> void:
	var night := Night.new()
	night.kind = Night.Abilities.CRAG
	var bots := Instinct.new(5)
	var troll := night.actors[Night.TROLL]
	var gnome := night.actors[0]
	for slot in range(1, night.actors.size()):
		night.actors[slot].bot = false
	gnome.pos = night.paths.slide(troll.pos + direction * 6.0, Vector2.ZERO, false)
	night.control(Night.TROLL, Vector2.ZERO, direction, Night.POWER)
	for tick in ceili(Night.Abilities.ROAR_TIME / DELTA):
		bots.think(night, DELTA)
		night.step(DELTA)
	if troll.cooldown <= 0.0 or gnome.exposed > 0.0:
		_fail("A gnome %s of the troll stood in the roar's blast" % direction)

func _carry(kind: int, start: Vector2) -> void:
	var night := Night.new()
	night.kind = kind
	var bots := Instinct.new(7)
	var troll := night.actors[Night.TROLL]
	for slot in Night.TROLL:
		night.actors[slot].bot = false
	night.sack.append(0)
	night.actors[0].captive = true
	troll.pos = start
	var limit := start.distance_to(Night.Map.DEN) / 4.0 + Night.STASH_TIME
	while night.den.is_empty() and night.elapsed < limit:
		bots.think(night, DELTA)
		night.step(DELTA)
	if night.den.is_empty():
		_fail("Troll kind %d carried a gnome from %s around the pen" % [kind, start])

func _scent() -> void:
	var cap: Vector2 = Night.Map.CAPS[0]
	var blocked := cap + Vector2.RIGHT
	var open := cap + Vector2.LEFT
	var patrol := _look(blocked, 0.0)
	if _look(blocked, 2.5) != patrol:
		_fail("Exposure allowed the troll to track through a mushroom")
	if _look(open, 2.5) != Vector2.RIGHT:
		_fail("The troll ignored a clear scent")
	if _look(open, 2.5, true) != Vector2.RIGHT:
		_fail("A blind grab did not target the last visible position")

func _look(at: Vector2, exposure: float, lose_contact := false) -> Vector2:
	var night := Night.new()
	var bots := Instinct.new(24)
	var troll := night.actors[Night.TROLL]
	troll.pos = Night.Map.CAPS[0] + Vector2.LEFT * 3.0
	troll.face = Vector2.LEFT
	for slot in Night.TROLL:
		night.actors[slot].bot = false
		night.actors[slot].hidden = true
	var gnome := night.actors[0]
	gnome.pos = at
	gnome.hidden = false
	gnome.exposed = exposure
	if lose_contact:
		gnome.velocity = Vector2.UP * 5.8
	for tick in 60:
		bots.think(night, DELTA)
		if troll.aim:
			if not lose_contact or troll.flags & Night.GRAB:
				return troll.aim
			gnome.pos = Night.Map.CAPS[0] + Vector2.RIGHT
	return Vector2.ZERO

func _escape_log(center: Vector2) -> void:
	var night := Night.new()
	var bots := Instinct.new(13)
	for slot in range(1, night.actors.size()):
		night.actors[slot].bot = false
	night.harvest.loose.clear()
	var gnome := night.actors[0]
	gnome.pos = center
	for tick in 300:
		bots.think(night, DELTA)
		night.step(DELTA)
		if not night.paths.tunnel(gnome.pos):
			return
	_fail("Gnome stalled in log at %s" % center)

func _reachable() -> void:
	var paths := Night.new().paths
	var limit := Night.Map.LIMIT - Vector2.ONE * paths.GNOME
	var spots := 0
	for column in range(ceili(-limit.x / 0.25), floori(limit.x / 0.25) + 1):
		for row in range(ceili(-limit.y / 0.25), floori(limit.y / 0.25) + 1):
			var spot := Vector2(column, row) * 0.25
			if paths.tunnel(spot) or paths.slide(spot, Vector2.ZERO, false) != spot:
				continue
			spots += 1
			if not _grabbable(paths, spot):
				_fail("A troll can never reach a gnome at %s" % spot)
	print("Dawn reach spots=%d" % spots)

func _grabbable(paths: RefCounted, spot: Vector2) -> bool:
	for distance: float in [0.9, 1.4, 1.9, 2.4, 2.9, 3.15]:
		for turn in 24:
			var stand := spot + Vector2.from_angle(turn * TAU / 24) * distance
			if paths.slide(stand, Vector2.ZERO, true) == stand and paths.clear(stand, spot):
				return true
	return false

func _log_abuser(index: int) -> void:
	var night := Night.new()
	var bots := Instinct.new(index)
	var hollow: Vector2 = Night.Map.LOGS[index]
	var along := Vector2.RIGHT.rotated(-Night.Map.ANGLES[index])
	for slot in range(1, Night.TROLL):
		night.actors[slot].bot = false
		night.actors[slot].caged = true
		night.actors[slot].pos = night.den_seat(night.den.size())
		night.den.append(slot)
	var gnome := night.actors[0]
	gnome.bot = false
	gnome.pos = hollow
	var troll := night.actors[Night.TROLL]
	troll.pos = night.paths.slide(hollow + along.orthogonal() * 9.0, Vector2.ZERO, true)
	var hidden_for := 0.0
	var longest := 0.0
	for tick in ceili(60.0 / DELTA):
		var inside := night.paths.tunnel(gnome.pos)
		var door := hollow + along * signf(along.dot(gnome.pos - hollow) + 0.01) * 1.6
		night.control(0, Vector2.ZERO if inside and gnome.dust < Night.BREATH - 0.5 else gnome.pos.direction_to(door), Vector2.ZERO, 0)
		bots.think(night, DELTA)
		night.step(DELTA)
		hidden_for = hidden_for + DELTA if night.paths.tunnel(gnome.pos) or gnome.immune > 0 else 0.0
		longest = maxf(longest, hidden_for)
		if night.outcome:
			break
	print("Dawn log abuser log=%d caught=%s seconds=%.1f longest_safe=%.1f" % [index, night.outcome == 2, night.elapsed, longest])
	if longest > 15.0:
		_fail("Gnome stayed uncatchable for %.1fs in log %d" % [longest, index])

func _match(seed_value: int) -> void:
	var night := Night.new(seed_value)
	night.kind = seed_value % kind_wins.size()
	var bots := Instinct.new(seed_value)
	var captive := 0
	var penned := 0
	var smelled := -INF
	var troll := night.actors[Night.TROLL]
	for tick in ceili((Night.DURATION + Night.FINALE) / DELTA) + 1:
		var action := troll.action
		var jolt := night.jolt
		var cooldown := night.vine_cooldown
		var statues := night.harvest.statues.count(1)
		var acts := night.actors.map(func(actor: Night.Actor) -> StringName: return actor.action)
		bots.think(night, DELTA)
		night.step(DELTA)
		smashed += statues - night.harvest.statues.count(1)
		for slot in Night.TROLL:
			poses += int(acts[slot] != &"pose" and night.actors[slot].action == &"pose")
			sneezes += int(acts[slot] != &"sneeze" and night.actors[slot].action == &"sneeze")
		if action != &"grab" and troll.action == &"grab":
			grabs += 1
		if night.vine_cooldown > cooldown:
			vines += 1
		if action != &"stoop" and troll.action == &"stoop":
			trips += 1
		if night.sack.size() > captive:
			captures += night.sack.size() - captive
			sniffed += int(night.elapsed - smelled < 8.0)
		captive = night.sack.size()
		if night.bearing:
			smelled = night.elapsed
		stashes += int(night.den.size() > penned)
		penned = night.den.size()
		slaps += int(night.jolt > jolt)
		if night.outcome:
			break
	if not night.outcome or (night.outcome == 1) != (night.home_count() >= Night.HOME_NEED):
		_fail("Inconsistent outcome for seed %d" % seed_value)
	for actor in night.actors:
		if not actor.pos.is_finite() or not actor.face.is_finite():
			_fail("Invalid position or facing for seed %d" % seed_value)
	troll_wins += int(night.outcome == 2)
	kind_wins[night.kind] += int(night.outcome == 2)
	seconds += night.elapsed
	delivered += night.harvest.delivered
	lamps += int(night.harvest.full())
	survivors += night.home_count()
	escapes[night.home_count()] += 1
	rescues += night.rescued

func _fail(reason: String) -> void:
	failures += 1
	push_error(reason)
