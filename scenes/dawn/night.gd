extends RefCounted

const Map := preload("clearing.gd")
const TROLL := 5
const DURATION := 100.0
const RUN := 1
const DUCK := 2
const USE := 4
const POWER := 8
const JUMP := 16
const GRAB := 32
const GRAB_TIME := 0.82
const GRAB_RECOVERY := 1.21
const REACH := 2.0
const DASH_TIME := 0.29
const BREATH := 10.0
const REENTRY_DUST := BREATH - 3.0
const WALK_SPEED := 3.45
const AIR_TIME := 0.61
const RESCUE := 4
const SPAWNS := [Vector2(-1, 7.7), Vector2(-4.3, 5.3), Vector2(4, 8), Vector2(-9, 9.2), Vector2(9.8, 5.4), Vector2(0, -4.7)]
const ACTIONS := [&"idle", &"run", &"crouch", &"dash", &"jump", &"rescue", &"carried", &"grab", &"stun", &"cheer", &"stone"]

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

	func pose(name: StringName, duration := 0.0) -> void:
		action = name
		remaining = duration
		phase = 0.0

var paths := preload("paths.gd").new()
var actors: Array[Actor] = []
var sack: Array[int] = []
var lit: Array[bool] = [false, false, false, false]
var elapsed := 0.0
var seconds := DURATION
var outcome := 0
var rescued := 0
var struggle := 0.0
var sniff := 0.0
var ending := 0.0

func _init() -> void:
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

func bag_position() -> Vector2:
	var troll := actors[TROLL]
	return troll.pos - troll.face * 1.03

func step(delta: float) -> void:
	if outcome:
		ending += delta
		actors[TROLL].phase = minf(1, ending / 2.6)
		return
	elapsed += delta
	seconds = maxf(0, seconds - delta)
	struggle = maxf(0, struggle - delta)
	sniff = maxf(0, sniff - delta)
	for actor in actors:
		actor.immune = maxf(0, actor.immune - delta)
		actor.exposed = maxf(0, actor.exposed - delta)
		actor.cooldown = maxf(0, actor.cooldown - delta)
		actor.recovery = maxf(0, actor.recovery - delta)
	for index in TROLL:
		_gnome(actors[index], delta)
	if seconds > 0:
		_hunt(actors[TROLL], delta)
	for slot in sack:
		actors[slot].pos = bag_position()
	if seconds <= 0 or sack.size() == TROLL:
		outcome = 1 if seconds <= 0 else 2
		if outcome == 1:
			while not sack.is_empty():
				_free()
			for index in TROLL:
				actors[index].pose(&"cheer")
				actors[index].hidden = false
		actors[TROLL].pose(&"stone" if outcome == 1 else &"cheer")
		for actor in actors:
			actor.velocity = Vector2.ZERO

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
	return false

func _gnome(actor: Actor, delta: float) -> void:
	if actor.captive:
		if actor.flags & POWER and actor.cooldown <= 0:
			struggle = 1.45
			actor.cooldown = 8.0
		return
	var opening := paths.tunnel_exit(actor.pos)
	var tunnel := opening != Vector2.ZERO
	actor.dust = clampf(actor.dust + (delta if tunnel else -delta), 0.0, BREATH)
	var duck := tunnel or actor.flags & DUCK != 0
	if actor.remaining <= 0 and not duck:
		if actor.flags & POWER and actor.cooldown <= 0:
			actor.pose(&"dash", DASH_TIME)
			actor.cooldown = 3.0
			if actor.move:
				actor.face = actor.move.normalized()
		elif actor.flags & JUMP and actor.stamina >= 0.12:
			actor.pose(&"jump", AIR_TIME)
			actor.stamina -= 0.12
	var active := actor.remaining > 0
	if actor.move and actor.action != &"dash":
		actor.face = actor.move.normalized()
	var sprint := actor.flags & RUN and actor.move and not duck and actor.stamina > 0 and actor.recovery <= 0
	var motion := actor.move * (1.72 if duck else 5.8 if sprint else WALK_SPEED)
	if active:
		actor.remaining = maxf(0, actor.remaining - delta)
		actor.phase = 1 - actor.remaining / (DASH_TIME if actor.action == &"dash" else AIR_TIME)
		if actor.action == &"dash":
			motion = actor.face * 9.6
	else:
		actor.pose(&"crouch" if duck else &"run" if actor.move else &"idle")
	if sprint:
		actor.stamina = maxf(0, actor.stamina - delta * 0.255)
		if actor.stamina == 0:
			actor.recovery = 1.6
	else:
		actor.stamina = minf(1, actor.stamina + delta * 0.15)
	if actor.dust >= BREATH:
		actor.face = opening
		motion = opening * WALK_SPEED
	_move(actor, motion, delta)
	tunnel = paths.tunnel(actor.pos)
	actor.hidden = tunnel or (not active and duck and actor.exposed <= 0 and _sheltered(actor.pos))
	var target := -1 if active or tunnel else _nearby(actor.pos)
	if actor.target != target or not actor.flags & USE:
		actor.progress = 0
	actor.target = target
	if target == -1 or not actor.flags & USE:
		return
	actor.pose(&"rescue")
	actor.hidden = false
	var saving := target == RESCUE
	actor.face = actor.pos.direction_to(bag_position() if saving else Map.STONES[target])
	actor.progress = minf(1.0, actor.progress + delta / (0.8 if saving else 1.35))
	actor.phase = actor.progress
	if actor.progress < 1:
		return
	if saving:
		_free()
		rescued += 1
		actors[TROLL].pose(&"stun", 1.0)
		actor.immune = 1.0
	else:
		lit[target] = true
		actor.exposed = 3.0
		seconds = maxf(0, seconds - 6.0)
	actor.progress = 0
	actor.target = -1

func _nearby(at: Vector2) -> int:
	if not sack.is_empty() and at.distance_to(bag_position()) < 1.28:
		var troll := actors[TROLL]
		if (at - troll.pos).dot(troll.face) < -0.22 and paths.clear(at, troll.pos):
			return RESCUE
	for index in lit.size():
		if not lit[index] and at.distance_to(Map.STONES[index]) < 1.65:
			return index
	return -1

func _free() -> void:
	var slot: int = sack.pop_back()
	var actor := actors[slot]
	actor.captive = false
	actor.cooldown = 0.0
	actor.immune = 2.4
	actor.face = -actors[TROLL].face.rotated((slot - 2) * 0.54)
	actor.pos = paths.slide(actors[TROLL].pos, 1.75 * actor.face, false)
	actor.pose(&"idle")

func _hunt(troll: Actor, delta: float) -> void:
	if troll.remaining <= 0:
		if troll.aim or troll.move:
			troll.face = troll.aim if troll.aim else troll.move.normalized()
		if troll.flags & POWER and troll.cooldown <= 0:
			sniff = 2.5
			troll.cooldown = 10
			for index in TROLL:
				var actor := actors[index]
				if actor.pos.distance_to(troll.pos) <= 13 and not paths.tunnel(actor.pos) and paths.clear(troll.pos, actor.pos):
					actor.exposed = sniff
					actor.hidden = false
		if troll.flags & GRAB and troll.recovery <= 0:
			troll.pose(&"grab", GRAB_TIME)
			troll.recovery = GRAB_RECOVERY
		else:
			troll.pose(&"run" if troll.move else &"idle")
			var speed := (5.65 - sack.size() * 0.12) * (0.54 if struggle > 0 else 1.0)
			_move(troll, troll.move * speed, delta, true)
			return
	troll.velocity = Vector2.ZERO
	var before := troll.phase
	troll.remaining = maxf(0, troll.remaining - delta)
	troll.phase = 1.0 - troll.remaining / (GRAB_TIME if troll.action == &"grab" else 1.0)
	if troll.action != &"grab" or before >= 0.55 or troll.phase < 0.55:
		return
	var victim := in_reach()
	if victim >= 0:
		var actor := actors[victim]
		sack.append(victim)
		actor.captive = true
		actor.hidden = false
		actor.cooldown = 0.65
		actor.target = -1
		actor.progress = 0
		actor.velocity = Vector2.ZERO
		actor.dust = 0.0
		actor.pose(&"carried")

func in_reach(visible_only := false) -> int:
	var troll := actors[TROLL]
	var hand := troll.pos + troll.face * REACH
	var distance := 1.25
	var victim := -1
	for index in TROLL:
		var actor := actors[index]
		if actor.captive or actor.immune > 0 or actor.action == &"dash" or (visible_only and actor.hidden):
			continue
		if hand.distance_to(actor.pos) < distance and paths.clear(troll.pos, actor.pos):
			distance = hand.distance_to(actor.pos)
			victim = index
	return victim

func snapshot() -> PackedFloat32Array:
	var packet := PackedFloat32Array([elapsed, seconds, outcome, ending, rescued, struggle, sniff])
	for lit_stone in lit:
		packet.append(float(lit_stone))
	for index in actors.size():
		var actor := actors[index]
		packet.append_array(PackedFloat32Array([
			actor.pos.x, actor.pos.y, actor.face.x, actor.face.y, actor.velocity.x, actor.velocity.y,
			actor.stamina, actor.cooldown, actor.immune, actor.progress, actor.target, actor.phase,
			ACTIONS.find(actor.action), float(actor.hidden), sack.find(index), actor.exposed, actor.recovery, actor.dust
		]))
	return packet

func restore(packet: PackedFloat32Array) -> void:
	elapsed = packet[0]
	seconds = packet[1]
	outcome = int(packet[2])
	ending = packet[3]
	rescued = int(packet[4])
	struggle = packet[5]
	sniff = packet[6]
	for index in lit.size():
		lit[index] = bool(packet[7 + index])
	sack.clear()
	for index in actors.size():
		var offset := 7 + lit.size() + index * 18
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
		actor.captive = seat >= 0
		if actor.captive:
			if sack.size() <= seat:
				sack.resize(seat + 1)
			sack[seat] = index
