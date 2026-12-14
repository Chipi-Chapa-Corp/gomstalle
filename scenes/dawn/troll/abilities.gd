extends RefCounted

const Night := preload("../night.gd")
const ELDER := 0
const CRAG := 1
const BOG := 2
const COOLDOWN: Array[float] = [Night.SNIFF_COOLDOWN, 18.0, 24.0]
const STATURE: Array[float] = [1.0, 1.08, 0.92]
const PACE: Array[float] = [1.0, 0.95, 1.0]
const POWERS: Array[StringName] = [&"roar", &"leap"]
const ROAR_TIME := 1.7
const ROAR_BLAST := 0.36
const ROAR_RANGE := 7.5
const ROAR_SPEED := 17.0
const ROAR_EXPOSURE := 3.2
const LEAP_TIME := 1.45
const LEAP_TAKEOFF := 0.27
const LEAP_LANDING := 0.74
const LEAP_DISTANCE := 6.4
const QUAKE_RANGE := 3.0

static func unleash(night: Night, troll: Night.Actor) -> void:
	if night.kind == ELDER or not troll.flags & Night.POWER or troll.cooldown > 0 or troll.remaining > 0 or troll.action not in [&"idle", &"run"]:
		return
	if troll.aim:
		troll.face = troll.aim
	troll.pose(POWERS[night.kind - 1], ROAR_TIME if night.kind == CRAG else LEAP_TIME)
	troll.cooldown = COOLDOWN[night.kind]

static func carry(night: Night, troll: Night.Actor, delta: float) -> void:
	var before := troll.phase
	var duration := ROAR_TIME if troll.action == &"roar" else LEAP_TIME
	troll.phase = 1.0 - troll.remaining / duration
	if troll.action == &"roar":
		if before < ROAR_BLAST and troll.phase >= ROAR_BLAST:
			_roar(night, troll)
		return
	var stride := flight(troll.phase) - flight(before)
	if stride > 0.0:
		night._move(troll, troll.face * stride * LEAP_DISTANCE / delta, delta, true)
	if before < LEAP_LANDING and troll.phase >= LEAP_LANDING:
		_quake(night, troll)

static func flight(phase: float) -> float:
	return clampf((phase - LEAP_TAKEOFF) / (LEAP_LANDING - LEAP_TAKEOFF), 0.0, 1.0)

static func lunge(night: Night, troll: Night.Actor, goal: Vector2) -> bool:
	var offset := goal - troll.pos
	return night.kind == BOG and troll.cooldown <= 0 and offset.length() > 3.2 and offset.length() < LEAP_DISTANCE + 0.8 \
		and troll.face.dot(offset.normalized()) > 0.9 and night.paths.clear(troll.pos, goal)

static func shout_radius(phase: float) -> float:
	return minf(ROAR_RANGE, maxf(0.0, phase - ROAR_BLAST) * ROAR_TIME * ROAR_SPEED)

static func _roar(night: Night, troll: Night.Actor) -> void:
	for index in Night.TROLL:
		var gnome := night.actors[index]
		if gnome.captive or gnome.caged or night.paths.tunnel(gnome.pos) or gnome.pos.distance_to(troll.pos) > ROAR_RANGE:
			continue
		gnome.exposed = maxf(gnome.exposed, ROAR_EXPOSURE)
		gnome.hidden = false

static func _quake(night: Night, troll: Night.Actor) -> void:
	for index in Night.TROLL:
		var gnome := night.actors[index]
		var offset := gnome.pos - troll.pos
		if gnome.captive or gnome.caged or gnome.immune > 0 or gnome.action in [&"dash", &"jump"] or night.paths.tunnel(gnome.pos) or offset.length() > QUAKE_RANGE:
			continue
		gnome.pose(&"stun", Night.DAZE)
		gnome.face = offset.normalized() if offset else troll.face
		gnome.hidden = false
		gnome.target = -1
		gnome.progress = 0
		gnome.reset_scent()
