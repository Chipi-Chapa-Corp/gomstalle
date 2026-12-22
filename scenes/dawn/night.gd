extends RefCounted

const Map := preload("clearing.gd")
const Abilities := preload("troll/abilities.gd")
const Harvest := preload("bazaar/harvest.gd")
const TROLL := 5
const DURATION := 180.0
const FINALE := 50.0
const FURY := 1.12
const HOME_NEED := 3
const EXIT_REACH := 1.25
const POUR_TIME := 1.3
const POUR_REACH := 0.85
const BURDEN := 0.09
const SETTLE := 0.3
const NERVE := 9.0
const NERVE_RANGE := 6.5
const LOOMING := 2.7
const SNEEZE := 0.9
const JOSTLE := 1.12
const BLUNDER := 1.0
const PEN_TIME := 5.0
const LOCK_TIME := 24.0
const LOCK_WATCH := 3.6
const LOCK_ALARM := 0.4
const PEN_REACH := 1.55
const STASH_TIME := 0.9
const STASH_RANGE := 2.7
const DAZE := 1.5
const TUMBLE := 0.4
const SLAP_JOLT := 0.6
const RUN := 1
const DUCK := 2
const USE := 4
const POWER := 8
const JUMP := 16
const GRAB := 32
const PLANT := 64
const GROW_TIME := 2.35
const VINE_LIFE := 10.0
const VINE_COOLDOWN := 16.0
const VINE_REACH := 1.06
const VINE_SIZE := Vector2(1.36, 0.58)
const BOW_TIME := 3.25
const GRAB_TIME := 0.82
const GRAB_RECOVERY := 1.21
const REACH := 2.0
const GRASP := 1.25
const SNIFF_COOLDOWN := 22.0
const SNIFF_DURATION := 2.5
const SCENT_DURATION := 1.65
const SCENT_RANGE := 4.0
const SCENT_GROWTH := 1.0
const SCENT_LIMIT := 14.0
const SCENT_AGE := 5.0
const SCENT_RADIUS := 0.6
const DASH_TIME := 0.29
const BREATH := 10.0
const REENTRY_DUST := BREATH - 3.0
const WALK_SPEED := 3.45
const RUN_SPEED := 5.8
const AIR_TIME := 0.61
const LAMP := 3
const RESCUE := 4
const PEN := 5
const GATE := 6
const GATE_TIME := 11.0
const GATE_REACH := 1.9
const SPAWNS := [Vector2(3.4, -18.4), Vector2(5, -17.8), Vector2(6.6, -18.4), Vector2(4.2, -19.4), Vector2(5.8, -19.4), Vector2(-12, -3)]
const ACTIONS := [&"idle", &"run", &"crouch", &"dash", &"jump", &"rescue", &"carried", &"grab", &"stun", &"cheer", &"stone", &"plant", &"stoop", &"caged", &"stash", &"roar", &"leap", &"pose", &"sneeze", &"pour"]

class Actor:
	var bot := true
	var pos: Vector2
	var face := Vector2.UP
	var velocity := Vector2.ZERO
	var move := Vector2.ZERO
	var aim := Vector2.ZERO
	var flags := 0
	var hidden := false
	var captive := false
	var caged := false
	var stamina := 1.0
	var cooldown := 0.0
	var immune := 0.0
	var action: StringName = &"idle"
	var phase := 0.0
	var progress := 0.0
	var target := -1
	var remaining := 0.0
	var exposed := 0.0
	var dust := 0.0
	var recovery := 0.0
	var rest_at: Vector2
	var still_for := 0.0
	var home := false
	var load := 0
	var nerve := 1.0
	var calm := 0.0

	func away() -> bool:
		return captive or caged or home

	func reset_scent() -> void:
		rest_at = pos
		still_for = 0.0

	func pose(name: StringName, duration := 0.0) -> void:
		action = name
		remaining = duration
		phase = 0.0

var paths := preload("paths.gd").new()
var actors: Array[Actor] = []
var sack: Array[int] = []
var den: Array[int] = []
var harvest: Harvest
var smashed := -1
var lock := 0.0
var gates := PackedFloat32Array([0.0, 0.0])
var _cranked := PackedByteArray([0, 0])
var slapped := -1
var jolt := 0.0
var elapsed := 0.0
var seconds := DURATION
var kind := Abilities.ELDER:
	set(chosen):
		kind = chosen
		paths.fit(Abilities.STATURE[chosen])
var outcome := 0
var rescued := 0
var struggle := 0.0
var sniff := 0.0
var bearing := Vector2.ZERO
var ending := 0.0
var vine_left := 0.0
var vine_cooldown := 0.0
var vine_owner := -1
var vine_at := Vector2.ZERO
var vine_face := Vector2.UP
var flattened := PackedVector2Array()

func _init(seed_value := 0) -> void:
	harvest = Harvest.new(seed_value)
	flattened.resize(Map.THICKETS.size())
	for start: Vector2 in SPAWNS:
		var actor := Actor.new()
		actor.pos = start
		actors.append(actor)
	actors[TROLL].face = Vector2.DOWN

func control(slot: int, move: Vector2, aim: Vector2, flags: int) -> void:
	var actor := actors[slot]
	actor.move = move.limit_length()
	actor.aim = aim.normalized()
	actor.flags = flags

static func bow_amount(phase: float) -> float:
	return smoothstep(0.0, 0.15, phase) * (1.0 - smoothstep(0.85, 1.0, phase))

func home_count() -> int:
	var count := 0
	for index in TROLL:
		count += int(actors[index].home)
	return count

func free_gnomes() -> int:
	return TROLL - sack.size() - den.size() - home_count()

func carried() -> int:
	var count := 0
	for index in TROLL:
		count += actors[index].load
	return count

static func scent_reach(actor: Actor) -> float:
	var settled := actor.still_for >= SCENT_AGE or is_equal_approx(actor.still_for, SCENT_AGE)
	return minf(SCENT_LIMIT, SCENT_RANGE + (actor.still_for - SCENT_AGE) * SCENT_GROWTH) if settled else 0.0

func scented() -> bool:
	var troll := actors[TROLL]
	for index in TROLL:
		var actor := actors[index]
		if not actor.away() and actor.pos.distance_to(troll.pos) <= scent_reach(actor):
			return true
	return false

func den_seat(order: int) -> Vector2:
	return Map.DEN + Vector2.from_angle(order * TAU / TROLL + 0.4) * Map.PEN_RADIUS * 0.5

func sack_low() -> bool:
	var troll := actors[TROLL]
	return troll.action == &"stoop" and troll.phase >= 0.16 and troll.phase < 0.85

func bag_position() -> Vector2:
	var troll := actors[TROLL]
	var bend := bow_amount(troll.phase) if troll.action == &"stoop" else 0.0
	return troll.pos - troll.face * (1.03 + 0.3 * bend) + troll.face.orthogonal() * 0.71 * bend

func can_plant(actor: Actor, facing := Vector2.ZERO) -> bool:
	if sack.is_empty() or vine_cooldown > 0 or actors[TROLL].action in [&"stoop", &"stun"]:
		return false
	if actor.captive or actor.action not in [&"idle", &"run"] or paths.tunnel(actor.pos):
		return false
	var face := facing if facing else actor.face
	var center := actor.pos + face * VINE_REACH
	return face != Vector2.ZERO and center.distance_to(actors[TROLL].pos) > 2.0 \
		and paths.clear(actor.pos, center) and paths.open_ground(center, face, VINE_SIZE)

func vine_phase() -> float:
	if vine_left <= 0.0:
		return 0.0
	var planter := actors[vine_owner]
	return planter.phase if planter.action == &"plant" else 1.0

func vine_armed() -> bool:
	return vine_phase() == 1.0

func _cancel_planting() -> void:
	if vine_left > 0.0 and not vine_armed():
		actors[vine_owner].pose(&"idle")
		vine_left = 0.0
		vine_cooldown = GROW_TIME

func _vine_local(at: Vector2) -> Vector2:
	var offset := at - vine_at
	return Vector2(offset.cross(vine_face), offset.dot(vine_face)) / VINE_SIZE

func _crossed_vine(start: Vector2, end: Vector2) -> bool:
	if not vine_armed():
		return false
	var first := _vine_local(start)
	if first.length_squared() <= 1.0:
		return false
	var nearest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, first, _vine_local(end))
	return nearest.length_squared() <= 1.0

func step(delta: float) -> void:
	if outcome:
		ending += delta
		actors[TROLL].phase = minf(1, ending / 2.6)
		return
	elapsed += delta
	seconds = maxf(0, seconds - delta)
	struggle = maxf(0, struggle - delta)
	vine_left = maxf(0, vine_left - delta)
	vine_cooldown = maxf(0, vine_cooldown - delta)
	jolt = maxf(0, jolt - delta)
	if vine_cooldown == 0:
		vine_owner = -1
	for actor in actors:
		actor.immune = maxf(0, actor.immune - delta)
		actor.exposed = maxf(0, actor.exposed - delta)
		actor.cooldown = maxf(0, actor.cooldown - delta)
		actor.recovery = maxf(0, actor.recovery - delta)
	_cranked.fill(0)
	if den.is_empty():
		lock = 0.0
	elif actors[TROLL].pos.distance_to(Map.DEN) < LOCK_WATCH:
		lock = maxf(0.0, lock - delta * 0.5)
	var folk: Array[Vector2] = []
	for index in TROLL:
		_gnome(index, delta)
		if not actors[index].away():
			folk.append(actors[index].pos)
	harvest.grow(delta, carried(), folk)
	if not sack.is_empty() or not den.is_empty():
		_resolve_rescues()
	if seconds > 0:
		_hunt(actors[TROLL], delta)
		_sniff(actors[TROLL], delta)
	for slot in sack:
		actors[slot].pos = bag_position()
	if seconds <= 0 or free_gnomes() == 0:
		_cancel_planting()
		vine_left = 0.0
		sniff = 0.0
		bearing = Vector2.ZERO
		outcome = 1 if home_count() >= HOME_NEED else 2
		if outcome == 1:
			while not sack.is_empty():
				_free()
			while not den.is_empty():
				_unpen(Map.DEN + Vector2.RIGHT.rotated(den.size() * 0.8 - 1.6))
			for index in TROLL:
				actors[index].pose(&"cheer")
				actors[index].hidden = false
		actors[TROLL].pose(&"stone" if outcome == 1 else &"cheer")
		for actor in actors:
			actor.velocity = Vector2.ZERO

func _ignite() -> void:
	seconds = FINALE
	sniff = 0.0
	bearing = Vector2.ZERO
	actors[TROLL].pose(&"stun", 1.0)

func _drop(actor: Actor) -> void:
	harvest.spill(actor.pos, actor.load)
	actor.load = 0

func _startle(actor: Actor) -> void:
	actor.pose(&"sneeze", SNEEZE)
	actor.exposed = SNEEZE + 0.7
	actor.nerve = 0.4
	actor.calm = 0.0

func _hold_still(actor: Actor, delta: float) -> void:
	if actor.action != &"pose":
		_drop(actor)
	actor.pose(&"pose")
	var gap := actor.pos.distance_to(actors[TROLL].pos)
	if gap > NERVE_RANGE:
		return
	actor.nerve -= delta / NERVE * (2.0 if gap < LOOMING else 1.0)
	if actor.nerve <= 0.0:
		_startle(actor)

func _move(actor: Actor, motion: Vector2, delta: float, giant := false) -> void:
	var outdoors := actor.dust > REENTRY_DUST and not paths.tunnel(actor.pos)
	var destination := paths.slide(actor.pos, motion * delta, giant, outdoors)
	actor.velocity = (destination - actor.pos) / delta
	actor.pos = destination

func _sheltered(at: Vector2) -> bool:
	for cap: Vector2 in Map.CAPS:
		if at.distance_squared_to(cap) < 1.68 * 1.68:
			return true
	for root: Vector2 in Map.ROOTS:
		if at.distance_squared_to(root) < 2.17 * 2.17:
			return true
	return in_thicket(at)

func thicket_intact(index: int) -> bool:
	return flattened[index].length_squared() < 0.25

func in_thicket(at: Vector2) -> bool:
	var index := Map.thicket_at(at)
	return index >= 0 and thicket_intact(index)

func _trample(start: Vector2, end: Vector2) -> void:
	if start == end:
		return
	var direction := start.direction_to(end)
	for index in Map.THICKETS.size():
		var center := Map.THICKETS[index]
		var nearest := Geometry2D.get_closest_point_to_segment(center, start, end)
		var radius := Map.thicket_radius(index)
		var distance := nearest.distance_to(center) / radius
		if distance >= 0.9:
			continue
		var pressure := 1.0 - smoothstep(0.1, 0.9, distance)
		var previous := flattened[index].length()
		if pressure <= previous or is_equal_approx(previous, pressure):
			continue
		var intact := thicket_intact(index)
		flattened[index] = direction * pressure
		if intact and not thicket_intact(index):
			for actor in actors:
				if actor.hidden and actor.pos.distance_squared_to(center) < radius * radius:
					actor.hidden = false

func _gnome(slot: int, delta: float) -> void:
	var actor := actors[slot]
	if actor.home:
		return
	if actor.caged:
		if actor.flags & USE:
			lock = minf(1.0, lock + delta / LOCK_TIME)
		actor.progress = lock
		return
	if actor.captive:
		if actor.flags & POWER and actor.cooldown <= 0:
			struggle = 1.45
			actor.cooldown = 8.0
		return
	var opening := paths.tunnel_exit(actor.pos)
	var tunnel := opening != Vector2.ZERO
	actor.dust = clampf(actor.dust + (delta if tunnel else -delta), 0.0, BREATH)
	var duck := tunnel or actor.flags & DUCK != 0
	if actor.move and (actor.remaining <= 0 or actor.action == &"jump"):
		actor.face = actor.move.normalized()
	if actor.remaining <= 0 and not duck:
		if actor.flags & PLANT and can_plant(actor):
			actor.pose(&"plant", GROW_TIME)
			vine_owner = slot
			vine_at = actor.pos + actor.face * VINE_REACH
			vine_face = actor.face
			vine_left = VINE_LIFE - delta
			vine_cooldown = VINE_COOLDOWN
		elif actor.flags & POWER and actor.cooldown <= 0:
			actor.pose(&"dash", DASH_TIME)
			actor.cooldown = 3.0
		elif actor.flags & JUMP and actor.stamina >= 0.12:
			actor.pose(&"jump", AIR_TIME)
			actor.stamina -= 0.12
	var active := actor.remaining > 0
	var sprint := actor.flags & RUN and actor.move and not duck and actor.stamina > 0 and actor.recovery <= 0
	var motion := actor.move * (1.72 if duck else RUN_SPEED if sprint else WALK_SPEED) * (1.0 - BURDEN * actor.load)
	var still := duck and not tunnel and not active and not actor.move and actor.exposed <= 0.0
	actor.calm = actor.calm + delta if still else 0.0
	if active:
		actor.remaining = maxf(0, actor.remaining - delta)
		var duration := AIR_TIME
		if actor.action == &"dash":
			duration = DASH_TIME
			motion = actor.face * 9.6
		elif actor.action == &"plant":
			duration = GROW_TIME
			if is_zero_approx(actor.remaining):
				actor.remaining = 0.0
			sprint = false
			motion = Vector2.ZERO
		elif actor.action == &"stun":
			duration = DAZE
			sprint = false
			motion = actor.face * (6.0 if DAZE - actor.remaining < TUMBLE else 0.0)
		elif actor.action == &"sneeze":
			duration = SNEEZE
			sprint = false
			motion = Vector2.ZERO
		actor.phase = 1 - actor.remaining / duration
	elif actor.calm >= SETTLE and not _sheltered(actor.pos):
		_hold_still(actor, delta)
	else:
		actor.pose(&"crouch" if duck else &"run" if actor.move else &"idle")
	if actor.action != &"pose":
		actor.nerve = minf(1.0, actor.nerve + delta * 0.14)
		if actor.load < Harvest.CARRY and not harvest.full() and harvest.pick(actor.pos):
			actor.load += 1
	if sprint:
		actor.stamina = maxf(0, actor.stamina - delta * 0.255)
		if actor.stamina == 0:
			actor.recovery = 1.6
	else:
		actor.stamina = minf(1, actor.stamina + delta * 0.15)
	if actor.dust >= BREATH:
		actor.face = opening
		motion = opening * WALK_SPEED
	if actor.still_for == 0:
		actor.rest_at = actor.pos
	_move(actor, motion, delta)
	tunnel = paths.tunnel(actor.pos)
	var drift := actor.pos.distance_to(actor.rest_at)
	if drift > SCENT_RADIUS and not is_equal_approx(drift, SCENT_RADIUS):
		actor.reset_scent()
	else:
		actor.still_for += delta
	actor.hidden = tunnel or (not active and duck and actor.exposed <= 0 and _sheltered(actor.pos))
	for index in gates.size():
		if gates[index] >= 1.0 and actor.pos.distance_to(Map.EXITS[index]) < EXIT_REACH:
			actor.home = true
			actor.hidden = false
			actor.target = -1
			actor.progress = 0.0
			actor.velocity = Vector2.ZERO
			return
	var target := -1 if active or tunnel or actor.action == &"pose" else _nearby(actor)
	if actor.target != target or not actor.flags & USE:
		actor.progress = 0
	actor.target = target
	if target == -1 or not actor.flags & USE:
		return
	actor.pose(&"rescue")
	actor.hidden = false
	if target == RESCUE:
		actor.face = actor.pos.direction_to(bag_position())
		actor.progress = minf(1.0, actor.progress + delta / 0.8)
	elif target == PEN:
		actor.face = actor.pos.direction_to(Map.DEN)
		actor.progress = minf(1.0, actor.progress + delta / PEN_TIME)
	elif target >= GATE:
		var gate := target - GATE
		if not _cranked[gate]:
			_cranked[gate] = 1
			gates[gate] = minf(1.0, gates[gate] + delta / GATE_TIME)
		actor.face = actor.pos.direction_to(Map.EXITS[gate])
		actor.progress = gates[gate]
		actor.exposed = maxf(actor.exposed, 0.5)
	else:
		actor.pose(&"pour")
		actor.face = actor.pos.direction_to(Map.PLAZA)
		actor.progress = minf(1.0, actor.progress + delta / POUR_TIME)
		actor.exposed = maxf(actor.exposed, 0.5)
		if actor.progress == 1.0:
			actor.load -= 1
			actor.progress = 0
			harvest.delivered += 1
			if harvest.full():
				_drop(actor)
				_ignite()
	actor.phase = actor.progress

func _resolve_rescues() -> void:
	if lock == 1.0:
		lock = 0.0
		while not den.is_empty():
			_unpen(Map.PLAZA)
	for actor in actors:
		if actor.target == PEN and actor.progress == 1 and not den.is_empty():
			_unpen(actor.pos)
			rescued += 1
			actor.progress = 0
			actor.target = -1
	for actor in actors:
		if actor.target != RESCUE or actor.progress < 1 or sack.is_empty():
			continue
		_free()
		rescued += 1
		actors[TROLL].pose(&"stun", 1.0)
		actor.immune = maxf(actor.immune, 1.0)
		if sack.is_empty():
			_cancel_planting()
			vine_left = 0.0
			break
	for actor in actors:
		if actor.target == RESCUE and (sack.is_empty() or actor.progress == 1):
			actor.progress = 0
			actor.target = -1

func _nearby(actor: Actor) -> int:
	var at := actor.pos
	if not sack.is_empty() and at.distance_to(bag_position()) < 1.28:
		var troll := actors[TROLL]
		if (at - troll.pos).dot(troll.face) < -0.22 and paths.clear(at, troll.pos):
			return RESCUE
	if not den.is_empty() and at.distance_to(Map.DEN) < PEN_REACH:
		return PEN
	if actor.load > 0 and not harvest.full() and at.distance_to(Map.PLAZA) < Map.DAIS + POUR_REACH:
		return LAMP
	if harvest.full():
		for index in gates.size():
			if gates[index] < 1.0 and at.distance_to(Map.EXITS[index]) < GATE_REACH:
				return GATE + index
	return -1

func _unpen(toward: Vector2) -> void:
	var slot: int = den.pop_back()
	var actor := actors[slot]
	actor.caged = false
	actor.progress = 0.0
	actor.immune = 2.4
	actor.face = Map.DEN.direction_to(toward)
	actor.pos = paths.slide(Map.DEN + actor.face * (Map.PEN_RADIUS + 0.4), Vector2.ZERO, false)
	actor.reset_scent()
	actor.pose(&"idle")

func _free() -> void:
	var slot: int = sack.pop_back()
	var actor := actors[slot]
	actor.captive = false
	actor.cooldown = 0.0
	actor.immune = 2.4
	actor.face = -actors[TROLL].face.rotated((slot - 2) * 0.54)
	actor.pos = paths.slide(actors[TROLL].pos, 1.75 * actor.face, false)
	actor.reset_scent()
	actor.pose(&"idle")

func _sniff(troll: Actor, delta: float) -> void:
	var ready := troll.action == &"idle" and not troll.flags & GRAB
	if sniff == 0:
		if ready and troll.flags & POWER and troll.cooldown <= 0 and kind == Abilities.ELDER:
			sniff = SNIFF_DURATION
			troll.cooldown = SNIFF_COOLDOWN
		return
	var inhaling := sniff > SCENT_DURATION
	sniff = maxf(0.0, sniff - delta)
	if is_zero_approx(sniff) or (inhaling and not ready):
		sniff = 0.0
		bearing = Vector2.ZERO
	elif inhaling and (sniff <= SCENT_DURATION or is_equal_approx(sniff, SCENT_DURATION)):
		sniff = minf(sniff, SCENT_DURATION)
		bearing = _sample(troll)

func _sample(troll: Actor) -> Vector2:
	var nearest := INF
	var direction := Vector2.ZERO
	for index in TROLL:
		var actor := actors[index]
		if actor.away():
			continue
		var offset := actor.pos - troll.pos
		var distance := offset.length()
		if distance > scent_reach(actor) or distance >= nearest or distance == 0:
			continue
		nearest = distance
		direction = offset
	if not direction:
		return Vector2.ZERO
	var strength := 1.0 if nearest < 3.0 else 0.66 if nearest < 6.0 else 0.33
	return Vector2.from_angle(snappedf(direction.angle(), PI / 4)).round().normalized() * strength

func _hunt(troll: Actor, delta: float) -> void:
	Abilities.unleash(self, troll)
	if troll.remaining <= 0:
		if troll.aim or troll.move:
			troll.face = troll.aim if troll.aim else troll.move.normalized()
		if not sack.is_empty() and troll.pos.distance_to(Map.DEN) < STASH_RANGE:
			troll.pose(&"stash", STASH_TIME)
			troll.face = troll.pos.direction_to(Map.DEN)
		elif troll.flags & GRAB and troll.recovery <= 0:
			troll.pose(&"grab", GRAB_TIME)
			troll.recovery = GRAB_RECOVERY
		else:
			troll.pose(&"run" if troll.move else &"idle")
			var speed := (5.65 - sack.size() * 0.12) * (0.54 if struggle > 0 else 1.0) * Abilities.PACE[kind] * (FURY if harvest.full() else 1.0)
			var previous := troll.pos
			_move(troll, troll.move * speed, delta, true)
			_trample(previous, troll.pos)
			for index in TROLL:
				var actor := actors[index]
				if actor.action == &"pose" and actor.pos.distance_to(troll.pos) < JOSTLE * Abilities.STATURE[kind]:
					_startle(actor)
			if _crossed_vine(previous, troll.pos):
				vine_left = 0.0
				troll.pose(&"stoop", BOW_TIME)
				troll.velocity = Vector2.ZERO
			return
	troll.velocity = Vector2.ZERO
	var before := troll.phase
	troll.remaining = maxf(0, troll.remaining - delta)
	if troll.action in Abilities.POWERS:
		Abilities.carry(self, troll, delta)
		return
	if troll.action == &"stoop":
		troll.phase = 1.0 - troll.remaining / BOW_TIME
		return
	troll.phase = 1.0 - troll.remaining / (GRAB_TIME if troll.action == &"grab" else STASH_TIME if troll.action == &"stash" else 1.0)
	if before >= 0.55 or troll.phase < 0.55:
		return
	if troll.action == &"stash":
		var slot: int = sack.pop_back()
		var penned := actors[slot]
		penned.captive = false
		penned.caged = true
		penned.pos = den_seat(den.size())
		penned.pose(&"caged")
		penned.progress = 0.0
		lock = 0.0
		den.append(slot)
		_cancel_planting()
		vine_left = 0.0
		return
	if troll.action != &"grab":
		return
	var victim := in_reach()
	var hand := troll.pos + troll.face * reach()
	var statue := harvest.statue_near(hand, GRASP if victim < 0 else hand.distance_to(actors[victim].pos))
	if statue >= 0:
		harvest.statues[statue] = 0
		smashed = statue
		troll.pose(&"stun", BLUNDER)
	elif victim < 0:
		_slap(hand)
	else:
		if victim == vine_owner:
			_cancel_planting()
		var actor := actors[victim]
		_drop(actor)
		sack.append(victim)
		actor.captive = true
		actor.hidden = false
		actor.cooldown = 0.65
		actor.target = -1
		actor.progress = 0
		actor.velocity = Vector2.ZERO
		actor.dust = 0.0
		actor.reset_scent()
		actor.pose(&"carried")

func _slap(hand: Vector2) -> void:
	var reach := paths.LOG_HALF + Vector2.ONE * 0.6
	for index in Map.LOGS.size():
		var local: Vector2 = (hand - Map.LOGS[index]).rotated(Map.ANGLES[index])
		if absf(local.x) > reach.x or absf(local.y) > reach.y:
			continue
		slapped = index
		jolt = SLAP_JOLT
		for gnome in TROLL:
			var actor := actors[gnome]
			var exit := paths.tunnel_exit(actor.pos)
			if not exit or actor.captive or (actor.pos - Map.LOGS[index]).length() > paths.LOG_HALF.x + 0.1:
				continue
			actor.pose(&"stun", DAZE)
			actor.face = exit
			actor.hidden = false
			actor.target = -1
			actor.progress = 0
			actor.dust = BREATH - TUMBLE
			actor.reset_scent()
		return

func reach() -> float:
	return REACH * Abilities.STATURE[kind]

func tempting() -> bool:
	var troll := actors[TROLL]
	return sack.is_empty() and (in_reach(true) >= 0 or harvest.statue_near(troll.pos + troll.face * reach(), GRASP) >= 0)

func in_reach(visible_only := false) -> int:
	var troll := actors[TROLL]
	var hand := troll.pos + troll.face * reach()
	var distance := GRASP
	var victim := -1
	if not sack.is_empty():
		return victim
	for index in TROLL:
		var actor := actors[index]
		if actor.away() or actor.immune > 0 or actor.action == &"dash" or (visible_only and actor.hidden):
			continue
		if hand.distance_to(actor.pos) < distance and paths.clear(troll.pos, actor.pos):
			distance = hand.distance_to(actor.pos)
			victim = index
	return victim

func snapshot() -> PackedFloat32Array:
	var packet := PackedFloat32Array([elapsed, seconds, outcome, ending, rescued, struggle, sniff, bearing.x, bearing.y, slapped, jolt, smashed, gates[0], gates[1]])
	packet.append_array(harvest.snapshot())
	for index in actors.size():
		var actor := actors[index]
		packet.append_array(PackedFloat32Array([
			actor.pos.x, actor.pos.y, actor.face.x, actor.face.y, actor.velocity.x, actor.velocity.y,
			actor.stamina, actor.cooldown, actor.immune, actor.progress, actor.target, actor.phase,
			ACTIONS.find(actor.action), float(actor.hidden), sack.find(index), actor.exposed, actor.recovery, actor.dust,
			den.find(index), actor.still_for, float(actor.home), actor.load, actor.nerve
		]))
	for pressure in flattened:
		packet.append(pressure.x)
		packet.append(pressure.y)
	packet.append_array(PackedFloat32Array([vine_owner, vine_cooldown, vine_left, vine_at.x, vine_at.y, vine_face.x, vine_face.y]))
	return packet

func restore(packet: PackedFloat32Array) -> void:
	elapsed = packet[0]
	seconds = packet[1]
	outcome = int(packet[2])
	ending = packet[3]
	rescued = int(packet[4])
	struggle = packet[5]
	sniff = packet[6]
	bearing = Vector2(packet[7], packet[8])
	slapped = int(packet[9])
	jolt = packet[10]
	vine_owner = int(packet[-7])
	vine_cooldown = packet[-6]
	vine_left = packet[-5]
	vine_at = Vector2(packet[-4], packet[-3])
	vine_face = Vector2(packet[-2], packet[-1])
	smashed = int(packet[11])
	gates = packet.slice(12, 14)
	var offset := harvest.restore(packet, 14)
	sack.clear()
	den.clear()
	for index in actors.size():
		var actor := actors[index]
		actor.pos = Vector2(packet[offset], packet[offset + 1])
		actor.face = Vector2(packet[offset + 2], packet[offset + 3])
		actor.velocity = Vector2(packet[offset + 4], packet[offset + 5])
		actor.stamina = packet[offset + 6]
		actor.cooldown = packet[offset + 7]
		actor.immune = packet[offset + 8]
		actor.progress = packet[offset + 9]
		actor.target = int(packet[offset + 10])
		actor.phase = packet[offset + 11]
		actor.action = ACTIONS[int(packet[offset + 12])]
		actor.hidden = bool(packet[offset + 13])
		var seat := int(packet[offset + 14])
		actor.exposed = packet[offset + 15]
		actor.recovery = packet[offset + 16]
		actor.dust = packet[offset + 17]
		var pen := int(packet[offset + 18])
		actor.still_for = packet[offset + 19]
		actor.home = bool(packet[offset + 20])
		actor.load = int(packet[offset + 21])
		actor.nerve = packet[offset + 22]
		actor.captive = seat >= 0
		actor.caged = pen >= 0
		if actor.captive:
			if sack.size() <= seat:
				sack.resize(seat + 1)
			sack[seat] = index
		if actor.caged:
			if den.size() <= pen:
				den.resize(pen + 1)
			den[pen] = index
			lock = actor.progress
		offset += 23
	for index in flattened.size():
		flattened[index] = Vector2(packet[offset], packet[offset + 1])
		offset += 2
