extends RefCounted

const Night := preload("night.gd")
const Map := preload("clearing.gd")
const Paths := preload("paths.gd")
const Abilities := preload("troll/abilities.gd")
const TROLL := Night.TROLL
const GUARD := 0.4
const TRAIL := [Vector2(-19, 4), Vector2(-6.2, 5.2), Vector2(0.6, -2.6), Vector2(-18, -10), Vector2(-3, -13.4), Vector2(7, -14), Vector2(7.4, 3.4), Vector2(18, -11), Vector2(20, 1), Vector2(0.4, 10.6), Vector2(19, 14), Vector2(8.4, 15.6), Vector2(-7.6, 16.4)]
const SUSPICION := 0.05
const FALSE_ALARM := 0.012

enum Task { SEEK, HIDE, ERRAND, FREE, CHASE, PATROL, SCENT, CARRY, SLAP, UNPEN }

class Plan:
	var delay := 0.0
	var task := Task.SEEK
	var goal := Vector2.ZERO
	var last_seen := Vector2.ZERO
	var heard_steps := false
	var focus := -1
	var suspect := -1
	var until := 0.0
	var move := Vector2.ZERO
	var aim := Vector2.ZERO
	var flags := 0

var _random := RandomNumberGenerator.new()
var _plans: Array[Plan] = []
var _waypoint: int
var _turn: int
var _heard := 0

func _init(seed_value: int) -> void:
	_random.seed = seed_value
	_waypoint = _random.randi_range(0, TRAIL.size() - 1)
	_turn = 1 if _random.randf() > 0.5 else -1
	for slot in TROLL + 1:
		var plan := Plan.new()
		plan.delay = _random.randf_range(0.06, 0.37)
		_plans.append(plan)

func think(night: Night, delta: float) -> void:
	for slot in night.actors.size():
		var actor := night.actors[slot]
		if not actor.bot:
			continue
		var plan := _plans[slot]
		plan.delay -= delta
		if plan.delay <= 0.0:
			plan.delay += _random.randf_range(0.11, 0.19)
			plan.flags = 0
			plan.move = Vector2.ZERO
			plan.aim = actor.face
			if slot == TROLL:
				_hunt(night, plan)
			elif actor.away():
				plan.task = Task.SEEK
				if actor.caged:
					plan.flags = Night.USE
				elif actor.cooldown <= 0.0 and _random.randf() < 0.12:
					plan.flags = Night.POWER
			else:
				_evade(night, slot, plan)
		night.control(slot, plan.move, plan.aim, plan.flags)
		plan.flags &= Night.RUN | Night.USE | Night.DUCK

func _suspects(night: Night, plan: Plan, slot: int, distance: float) -> bool:
	var gnome := night.actors[slot]
	if plan.suspect == slot or (plan.focus == slot and gnome.calm < 1.2):
		plan.suspect = slot
		return true
	if distance < 5.5 and night.paths.clear(night.actors[TROLL].pos, gnome.pos):
		var doubt := SUSPICION * (1.0 if distance < 3.2 else 0.35) * (2.5 if gnome.nerve < 0.35 else 1.0)
		if _random.randf() < doubt:
			plan.suspect = slot
			return true
	return false

func _hunt(night: Night, plan: Plan) -> void:
	var troll := night.actors[TROLL]
	var chime := night.harvest.delivered > _heard
	_heard = night.harvest.delivered
	if not night.sack.is_empty():
		plan.task = Task.CARRY
		plan.focus = -1
		plan.move = night.paths.path(troll.pos, _stash_spot(night, troll.pos), true)
		plan.aim = plan.move
		return
	var target := -1
	var best := INF
	var footsteps := false
	for slot in TROLL:
		var gnome := night.actors[slot]
		if gnome.away() or gnome.immune > 0.0 or gnome.hidden:
			continue
		var offset := gnome.pos - troll.pos
		var distance := offset.length()
		if gnome.action == &"pose" and not _suspects(night, plan, slot, distance):
			continue
		var behind := distance > 1.3 and troll.face.dot(offset) < -0.15 * distance
		if gnome.exposed <= 0.0 and (distance > 19.0 or behind):
			if distance < 7 and gnome.action == &"run" and gnome.velocity.length() > 0.1 and night.paths.clear(troll.pos, gnome.pos):
				footsteps = true
			continue
		var cost := distance - (2.1 if slot == plan.focus else 0.0)
		if cost < best and night.paths.clear(troll.pos, gnome.pos):
			target = slot
			best = cost
	if target < 0 and troll.recovery <= 0.0 and _random.randf() < FALSE_ALARM:
		var statue := night.harvest.statue_near(troll.pos, Night.REACH + Night.GRASP - 0.2)
		if statue >= 0:
			plan.aim = troll.pos.direction_to(Map.STATUES[statue])
			plan.flags = Night.GRAB
			return
	var turn := footsteps and plan.heard_steps
	plan.heard_steps = footsteps
	if target >= 0:
		var prey := night.actors[target]
		plan.task = Task.CHASE
		plan.focus = target
		plan.last_seen = prey.pos
		plan.goal = prey.pos + prey.velocity * 0.41
		plan.until = night.elapsed + 2.45
		plan.aim = troll.pos.direction_to(plan.goal)
		var reach := troll.pos.distance_to(plan.goal)
		if Abilities.lunge(night, troll, plan.goal):
			plan.flags = Night.POWER
			return
		if reach < 0.93:
			plan.move = -plan.aim if plan.aim else -troll.face
			return
		if reach < 2.85:
			plan.flags = Night.GRAB
	else:
		if plan.task == Task.CHASE:
			plan.goal = plan.last_seen
			if night.actors[plan.focus].captive:
				plan.until = night.elapsed
			elif _log_at(plan.last_seen, 0.9) >= 0:
				_slap(night, plan, _log_at(plan.last_seen, 0.9))
		if night.sniff > Night.SCENT_DURATION:
			return
		if turn:
			plan.aim = -troll.face
			return
		if night.bearing and plan.task not in [Task.SCENT, Task.SLAP]:
			plan.task = Task.SCENT
			var guess := (1.0 - night.bearing.length()) * 12.0 + 1.5
			plan.goal = troll.pos + night.bearing.normalized() * guess
			plan.until = night.elapsed + night.sniff + 3.0
			for step in range(2, ceili(guess) + 2):
				var hollow := _log_at(troll.pos + night.bearing.normalized() * step, 0.3)
				if hollow >= 0:
					_slap(night, plan, hollow)
					break
		if chime and plan.task == Task.PATROL and troll.pos.distance_to(Map.PLAZA) < 20.0:
			plan.task = Task.SCENT
			plan.goal = Map.PLAZA + Map.PLAZA.direction_to(troll.pos) * (Map.DAIS + Paths.TROLL + 0.2)
			plan.until = night.elapsed + 6.0
		if plan.task == Task.SLAP and night.elapsed < plan.until:
			if troll.action == &"grab":
				plan.until = night.elapsed
			elif troll.pos.distance_to(plan.goal) < 0.9:
				plan.flags = Night.GRAB
				plan.aim = troll.pos.direction_to(Map.LOGS[plan.focus])
				return
		if plan.task in [Task.CHASE, Task.SCENT] and night.elapsed < plan.until and troll.pos.distance_to(plan.goal) < 3.0:
			plan.flags = Night.GRAB
			plan.aim = troll.pos.direction_to(plan.goal)
			return
		if night.elapsed >= plan.until or troll.pos.distance_to(plan.goal) < 0.86:
			plan.task = Task.PATROL
			plan.focus = -1
			plan.suspect = -1
			plan.goal = TRAIL[_waypoint]
			_waypoint = posmod(_waypoint + _turn, TRAIL.size())
			plan.until = night.elapsed + 5.8
			if night.harvest.full():
				plan.goal = Map.EXITS[_random.randi_range(0, Map.EXITS.size() - 1)]
			if not night.den.is_empty() and _random.randf() < GUARD:
				plan.goal = Map.DEN + Vector2.from_angle(_random.randf_range(-1.2, 1.2)) * _random.randf_range(4.0, 7.0)
		if plan.task == Task.PATROL and night.lock > Night.LOCK_ALARM and not night.harvest.full():
			plan.goal = Map.DEN + Map.DEN.direction_to(troll.pos) * (Night.LOCK_WATCH - 0.8)
		if plan.task == Task.PATROL and not night.gates.has(1.0):
			var creak := night.gates[0] - night.gates[1]
			if absf(creak) > 0.12:
				plan.goal = Map.EXITS[int(creak < 0.0)]
		var whiff := night.kind == Abilities.ELDER and plan.task != Task.SLAP and night.scented()
		if (night.kind == Abilities.CRAG and plan.task == Task.PATROL or whiff) and troll.cooldown <= 0.0 and night.elapsed > Night.SCENT_AGE and troll.remaining <= 0:
			plan.flags = Night.POWER
			return
	plan.move = night.paths.path(troll.pos, plan.goal, true)
	if target < 0:
		plan.aim = plan.move

func _stash_spot(night: Night, at: Vector2) -> Vector2:
	var spot := Map.DEN
	var nearest := INF
	for turn in 16:
		var candidate: Vector2 = Map.DEN + Vector2.from_angle(turn * TAU / 16) * (Night.STASH_RANGE - 0.5)
		if candidate.distance_to(at) < nearest and night.paths.slide(candidate, Vector2.ZERO, true) == candidate:
			spot = candidate
			nearest = candidate.distance_to(at)
	return spot

func _log_at(point: Vector2, margin: float) -> int:
	for index in Map.LOGS.size():
		var local: Vector2 = (point - Map.LOGS[index]).rotated(Map.ANGLES[index])
		if absf(local.x) <= Paths.LOG_HALF.x + margin and absf(local.y) <= Paths.LOG_HALF.y + margin:
			return index
	return -1

func _slap(night: Night, plan: Plan, hollow: int) -> void:
	var center: Vector2 = Map.LOGS[hollow]
	var side := Vector2.DOWN.rotated(-Map.ANGLES[hollow])
	if side.dot(night.actors[TROLL].pos - center) < 0.0:
		side = -side
	plan.task = Task.SLAP
	plan.focus = hollow
	plan.goal = center + side * (Paths.LOG_HALF.y + Paths.TROLL + 0.35)
	plan.until = night.elapsed + 7.0

func _evade(night: Night, slot: int, plan: Plan) -> void:
	var actor := night.actors[slot]
	var troll := night.actors[TROLL]
	if actor.target == Night.RESCUE and actor.immune <= 0.0:
		plan.flags = Night.USE | Night.RUN
		plan.move = (troll.velocity + (night.bag_position() - actor.pos) * 3.0) / Night.RUN_SPEED
		plan.aim = actor.pos.direction_to(troll.pos)
		return
	var distance := actor.pos.distance_to(troll.pos)
	var danger := distance < 8.5 and night.paths.clear(actor.pos, troll.pos)
	if troll.action == &"roar" and troll.phase < Abilities.ROAR_BLAST and distance < Abilities.ROAR_RANGE + 1.0 and not night.paths.tunnel(actor.pos):
		plan.move = night.paths.path(actor.pos, actor.pos + troll.pos.direction_to(actor.pos) * Abilities.ROAR_RANGE, false)
		plan.flags = Night.RUN | (Night.POWER if actor.cooldown <= 0.0 else 0)
		return
	if actor.action == &"plant":
		return
	if not actor.hidden and not night.sack.is_empty() and night.vine_cooldown <= 0:
		var approach := actor.pos.direction_to(troll.pos)
		var closing := -troll.velocity.dot(approach)
		var gap := distance - closing * Night.GROW_TIME
		if closing > 3.2 and gap > 3.5 and gap < 5.0 \
				and night.paths.clear(actor.pos, troll.pos) and night.can_plant(actor, approach):
			plan.move = approach
			plan.flags = Night.PLANT
			return
	var behind := danger and (actor.pos - troll.pos).dot(troll.face) < -0.44 * distance
	var tangled := danger and troll.action == &"stoop"
	if plan.task == Task.FREE and (night.sack.is_empty() or actor.immune > 0.0 or not (behind or tangled)):
		plan.task = Task.SEEK
	if actor.action == &"pose":
		plan.flags = Night.DUCK
		var cornered := distance < 3.3 and troll.action == &"grab" and actor.cooldown <= 0.0
		if (cornered and _random.randf() < 0.5) or actor.nerve < 0.16 or (night.elapsed >= plan.until and not danger):
			plan.task = Task.SEEK
			plan.until = night.elapsed
			plan.flags = Night.RUN | (Night.POWER if danger else 0)
			plan.move = troll.pos.direction_to(actor.pos)
		return
	if plan.task == Task.UNPEN and (night.den.is_empty() or danger):
		plan.task = Task.SEEK
	var watched := troll.pos.distance_to(Map.DEN) < 12.0
	if not night.den.is_empty() and not danger and not watched and actor.pos.distance_to(Map.DEN) < 22.0:
		plan.task = Task.UNPEN
		plan.goal = Map.DEN + Map.DEN.direction_to(actor.pos) * (Map.PEN_RADIUS + 0.35)
		plan.aim = actor.pos.direction_to(Map.DEN)
		if actor.pos.distance_to(Map.DEN) < Night.PEN_REACH - 0.1:
			plan.flags = Night.USE
		else:
			plan.move = night.paths.path(actor.pos, plan.goal, false)
			plan.flags = Night.RUN
		return
	if plan.task == Task.HIDE and plan.focus >= 0 and not night.thicket_intact(plan.focus):
		plan.task = Task.SEEK
	if (behind or tangled) and not night.sack.is_empty() and actor.immune <= 0.0 and distance < 6.0:
		if plan.task != Task.FREE and (tangled or _random.randf() < 0.48):
			plan.task = Task.FREE
			plan.until = night.elapsed + 3.6
	if plan.task == Task.FREE and night.elapsed < plan.until:
		plan.goal = night.bag_position()
		if actor.pos.distance_to(plan.goal) <= 2.0:
			plan.flags |= Night.USE
		if actor.pos.distance_to(plan.goal) > 0.49:
			plan.move = night.paths.path(actor.pos, plan.goal, false)
			plan.flags |= Night.RUN
			if distance > 3.7 and actor.cooldown <= 0.0:
				plan.flags |= Night.POWER
		plan.aim = actor.pos.direction_to(troll.pos)
		return
	var approaching := plan.task != Task.HIDE or (plan.goal - actor.pos).dot(troll.pos - actor.pos) > 0.0
	if actor.target >= Night.GATE and (not danger or distance > 4.5 or actor.progress > 0.85):
		plan.task = Task.ERRAND
		plan.flags = Night.USE
		return
	var pressed := danger and distance < 5.0 and night.gates[Map.EXITS.find(plan.goal)] < 1.0 if plan.goal in Map.EXITS else false
	if night.harvest.full() and not pressed and (plan.task != Task.HIDE or night.elapsed >= plan.until or not danger):
		_flee_home(night, actor, plan)
	elif danger and distance < 5.4 and not actor.hidden and approaching:
		_cover(night, actor.pos, plan, troll.pos.direction_to(actor.pos))
	elif plan.task == Task.SEEK or night.elapsed >= plan.until:
		if danger or not _errand(night, slot, plan):
			_cover(night, actor.pos, plan, troll.pos.direction_to(actor.pos) if danger else Vector2.ZERO)
	if plan.task == Task.ERRAND and actor.target == Night.LAMP:
		plan.flags = Night.USE
		plan.until = night.elapsed + 0.5
		return
	if plan.task == Task.HIDE and actor.pos.distance_to(plan.goal) < 0.56:
		plan.flags = Night.DUCK
		return
	plan.move = night.paths.path(actor.pos, plan.goal, false)
	plan.aim = plan.move
	if danger and distance < 5.4:
		plan.flags = Night.RUN
		if distance < 2.6 and actor.cooldown <= 0.0 and _random.randf() < 0.21:
			plan.flags |= Night.POWER

func _flee_home(night: Night, actor: Night.Actor, plan: Plan) -> void:
	var troll := night.actors[TROLL]
	var best := INF
	for index in Map.EXITS.size():
		var exit := Map.EXITS[index]
		var toward := maxf(0.0, actor.pos.direction_to(exit).dot(actor.pos.direction_to(troll.pos)))
		var cost := actor.pos.distance_to(exit) + 14.0 * (1.0 - night.gates[index]) + 16.0 * (1.0 - smoothstep(2.0, 9.0, troll.pos.distance_to(exit)))
		cost += 9.0 * toward * (1.0 - smoothstep(3.0, 9.0, actor.pos.distance_to(troll.pos))) - (2.0 if exit == plan.goal else 0.0)
		if cost < best:
			best = cost
			plan.goal = exit
	plan.task = Task.ERRAND
	plan.flags = Night.RUN

func _errand(night: Night, slot: int, plan: Plan) -> bool:
	var actor := night.actors[slot]
	var troll := night.actors[TROLL]
	var best := INF
	var goal := Vector2.ZERO
	if actor.load < Night.Harvest.CARRY:
		for seed_spot in night.harvest.loose:
			var cost := actor.pos.distance_to(seed_spot) + 10.0 * (1.0 - smoothstep(3.0, 11.0, troll.pos.distance_to(seed_spot)))
			for other in _plans.size():
				if other != slot and _plans[other].task == Task.ERRAND and _plans[other].goal == seed_spot:
					cost += 9.0
			if cost < best:
				best = cost
				goal = seed_spot
	if actor.load > 0:
		var haul := actor.pos.distance_to(Map.PLAZA) + 10.0 * (1.0 - smoothstep(4.0, 11.0, troll.pos.distance_to(Map.PLAZA)))
		if haul < best + 5.0 * (actor.load - 1):
			best = haul
			goal = Map.PLAZA + Map.PLAZA.direction_to(actor.pos) * (Map.DAIS + 0.35)
	if best == INF:
		return false
	plan.task = Task.ERRAND
	plan.focus = -1
	plan.goal = goal
	plan.until = night.elapsed + _random.randf_range(0.9, 1.7)
	return true

func _cover(night: Night, at: Vector2, plan: Plan, away: Vector2) -> void:
	var best := INF
	for group: Array in [Map.CAPS, Map.ROOTS, Map.LOGS, Map.THICKETS]:
		var plants := group == Map.THICKETS
		for index in group.size():
			if plants and not night.thicket_intact(index):
				continue
			var site: Vector2 = group[index]
			var distance := at.distance_to(site)
			if distance < 2.0:
				continue
			var cost := distance - 5.6 * at.direction_to(site).dot(away) + _random.randf_range(0.0, 4.0)
			if cost < best:
				best = cost
				plan.focus = index if plants else -1
				var radius := 1.02 if group == Map.CAPS else 1.59 if group == Map.ROOTS else 0.0
				plan.goal = site + site.direction_to(at) * radius
	if at.distance_to(night.actors[TROLL].pos) > 4.2:
		for index in Map.STATUES.size():
			var distance := at.distance_to(Map.STATUES[index])
			var cost := 1.2 * distance - 4.0 * at.direction_to(Map.STATUES[index]).dot(away) + _random.randf_range(-2.0, 4.0)
			if night.harvest.statues[index] and distance < 7.0 and cost < best:
				best = cost
				plan.focus = -1
				plan.goal = Map.STATUES[index] + Map.STATUES[index].direction_to(at) * 0.6
	plan.task = Task.HIDE
	plan.until = night.elapsed + _random.randf_range(5.5, 11.0)
