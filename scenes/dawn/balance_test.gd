extends SceneTree

const Night := preload("night.gd")
const Instinct := preload("instinct.gd")
const DELTA := 1.0 / 60.0

var failures := 0
var troll_wins := 0
var captures := 0
var rescues := 0
var runes := 0
var grabs := 0
var vines := 0
var trips := 0
var seconds := 0.0

func _init() -> void:
	_controls()
	for log_center: Vector2 in Night.Map.LOGS:
		_escape_log(log_center)
	if _patrol(0) != _patrol(10):
		_fail("The troll tracked an unseen gnome")
	_scent()
	var options := OS.get_cmdline_user_args()
	var rounds := int(options[0]) if options else 8
	var first := int(options[1]) if options.size() > 1 else 0
	for seed_value in range(first, first + rounds):
		_match(seed_value)
	if rounds >= 32 and (troll_wins == 0 or troll_wins == rounds or rescues == 0 or runes == 0):
		_fail("The bots never won on one side, rescued a gnome, or lit a rune")
	print("Dawn balance rounds=%d first=%d troll=%d captures=%d rescues=%d runes=%d grabs=%d vines=%d trips=%d seconds=%.2f failures=%d" % [
		rounds, first, troll_wins, captures, rescues, runes, grabs, vines, trips, seconds, failures])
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
	night.lit.fill(true)
	var gnome := night.actors[0]
	gnome.pos = center
	for tick in 300:
		bots.think(night, DELTA)
		night.step(DELTA)
		if not night.paths.tunnel(gnome.pos):
			return
	_fail("Gnome stalled in log at %s" % center)

func _match(seed_value: int) -> void:
	var night := Night.new()
	var bots := Instinct.new(seed_value)
	var captive := 0
	var troll := night.actors[Night.TROLL]
	for tick in ceili(Night.DURATION / DELTA) + 1:
		var action := troll.action
		var cooldown := night.vine_cooldown
		bots.think(night, DELTA)
		night.step(DELTA)
		if action != &"grab" and troll.action == &"grab":
			grabs += 1
		if night.vine_cooldown > cooldown:
			vines += 1
		if action != &"stoop" and troll.action == &"stoop":
			trips += 1
		if night.sack.size() > captive:
			captures += night.sack.size() - captive
		captive = night.sack.size()
		if night.outcome:
			break
	if not night.outcome or (night.outcome == 2) != (captive == Night.TROLL):
		_fail("Inconsistent outcome for seed %d" % seed_value)
	for actor in night.actors:
		if not actor.pos.is_finite() or not actor.face.is_finite():
			_fail("Invalid position or facing for seed %d" % seed_value)
	troll_wins += int(night.outcome == 2)
	seconds += night.elapsed
	runes += night.lit.count(true)
	rescues += night.rescued

func _fail(reason: String) -> void:
	failures += 1
	push_error(reason)
