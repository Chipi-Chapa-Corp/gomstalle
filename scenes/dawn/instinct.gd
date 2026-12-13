extends RefCounted

const Night := preload("night.gd")
const Map := preload("clearing.gd")
const TROLL := Night.TROLL
const TRAIL := [Vector2(-13, 6), Vector2(-8, -5), Vector2(1, -3), Vector2(13, -6), Vector2(14, 9), Vector2(-2, 9)]

enum Task { SEEK, HIDE, RUNE, FREE, CHASE, PATROL, SCENT }

class Plan:
	var delay := 0.0
	var task := Task.SEEK
	var goal := Vector2.ZERO
	var last_seen := Vector2.ZERO
	var heard_steps := false
	var focus := -1
	var until := 0.0
	var move := Vector2.ZERO
	var aim := Vector2.ZERO
	var flags := 0

var _random := RandomNumberGenerator.new()
var _plans: Array[Plan] = []
var _waypoint: int
var _turn: int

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
			elif actor.captive:
				plan.task = Task.SEEK
				if actor.cooldown <= 0.0 and _random.randf() < 0.12:
					plan.flags = Night.POWER
			else:
				_evade(night, slot, plan)
		night.control(slot, plan.move, plan.aim, plan.flags)
		plan.flags &= Night.RUN | Night.USE | Night.DUCK

func _hunt(night: Night, plan: Plan) -> void:
	var troll := night.actors[TROLL]
	var target := -1
	var best := INF
	var footsteps := false
	for slot in TROLL:
		var gnome := night.actors[slot]
		if gnome.captive or gnome.immune > 0.0 or gnome.hidden:
			continue
		var offset := gnome.pos - troll.pos
		var distance := offset.length()
		var behind := distance > 1.3 and troll.face.dot(offset) < -0.15 * distance
		if gnome.exposed <= 0.0 and (distance > 19.0 or behind):
			if distance < 7 and gnome.action == &"run" and gnome.velocity.length() > 0.1 and night.paths.clear(troll.pos, gnome.pos):
				footsteps = true
			continue
		var cost := distance - (2.1 if slot == plan.focus else 0.0)
		if cost < best and night.paths.clear(troll.pos, gnome.pos):
			target = slot
			best = cost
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
		if night.sniff > Night.SCENT_DURATION:
			return
		if turn:
			plan.aim = -troll.face
			return
		if night.bearing and plan.task == Task.PATROL:
			plan.task = Task.SCENT
			plan.goal = troll.pos + night.bearing * 4.0
			plan.until = night.elapsed + night.sniff
		if plan.task in [Task.CHASE, Task.SCENT] and night.elapsed < plan.until and troll.pos.distance_to(plan.goal) < 3.0:
			plan.flags = Night.GRAB
			plan.aim = troll.pos.direction_to(plan.goal)
			return
		if night.elapsed >= plan.until or troll.pos.distance_to(plan.goal) < 0.86:
			plan.task = Task.PATROL
			plan.focus = -1
			plan.goal = TRAIL[_waypoint]
			_waypoint = posmod(_waypoint + _turn, TRAIL.size())
			plan.until = night.elapsed + 5.8
		if plan.task == Task.PATROL and troll.cooldown <= 0.0 and night.elapsed > Night.SCENT_AGE and troll.remaining <= 0:
			plan.flags = Night.POWER
			return
	plan.move = night.paths.path(troll.pos, plan.goal, true)
	if target < 0:
		plan.aim = plan.move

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
	if plan.task == Task.RUNE and night.lit[plan.focus]:
		plan.task = Task.SEEK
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
	if danger and distance < 5.4 and not actor.hidden and approaching:
		_cover(night, actor.pos, plan, troll.pos.direction_to(actor.pos))
	elif plan.task == Task.SEEK or night.elapsed >= plan.until:
		if danger or not _rune(night, actor.pos, plan):
			_cover(night, actor.pos, plan, troll.pos.direction_to(actor.pos) if danger else Vector2.ZERO)
	if plan.task == Task.RUNE and actor.pos.distance_to(plan.goal) < 1.55:
		plan.flags = Night.USE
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

func _rune(night: Night, at: Vector2, plan: Plan) -> bool:
	var best := 12.0
	var focus := -1
	for index in Map.STONES.size():
		if night.lit[index]:
			continue
		var cost := at.distance_to(Map.STONES[index])
		for other in _plans:
			if other.task == Task.RUNE and other.focus == index:
				cost += 7.0
		if cost < best:
			best = cost
			focus = index
	if focus < 0:
		return false
	plan.task = Task.RUNE
	plan.focus = focus
	plan.goal = Map.STONES[focus]
	plan.until = night.elapsed + 7.0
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
	plan.task = Task.HIDE
	plan.until = night.elapsed + _random.randf_range(5.5, 11.0)
