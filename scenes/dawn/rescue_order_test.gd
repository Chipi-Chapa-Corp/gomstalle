extends SceneTree

const Night := preload("res://scenes/dawn/night.gd")
const STEP := 1.0 / 60.0
const TROLL := Night.TROLL
const CAPTIVE := 2

var failures := PackedStringArray()

func _init() -> void:
	for helper: int in [1, 3]:
		_release(helper, Night.POWER)
		_release(helper, Night.RUN)
		_release(helper, Night.JUMP)
		_release(helper, Night.USE)
		_overlap(helper, 1)
	_overlap(1, 0)
	_double_rescue()
	_interruption()
	_chain()
	for message in failures:
		push_error(message)
	print("Rescue order failures: ", failures.size())
	quit(int(not failures.is_empty()))

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _advance(night: Night, ticks: int) -> void:
	for tick in ticks:
		night.step(STEP)

func _capture(night: Night, slot: int) -> void:
	night.actors[slot].pos = Vector2.DOWN * Night.REACH
	night.control(TROLL, Vector2.ZERO, Vector2.DOWN, Night.GRAB)
	night.step(STEP)
	night.control(TROLL, Vector2.ZERO, Vector2.DOWN, 0)
	_advance(night, 27)
	_expect(night.actors[slot].captive and night.sack.back() == slot, "Grab fixture failed")

func _round(two := false) -> Night:
	var night := Night.new()
	night.actors[TROLL].pos = Vector2.ZERO
	if two:
		_capture(night, 0)
		_advance(night, 48)
	_capture(night, CAPTIVE)
	return night

func _untie(night: Night, slot: int) -> void:
	night.actors[slot].pos = Vector2((slot - CAPTIVE) * 0.3, -1.7)
	night.control(slot, Vector2.ZERO, Vector2.ZERO, Night.USE)

func _release(helper: int, flags: int) -> void:
	var night := _round(true)
	var actor := night.actors[CAPTIVE]
	_untie(night, helper)
	_advance(night, 47)
	_expect(actor.captive and actor.cooldown == 0 and night.actors[helper].progress > 0.95, "Release fixture failed")
	night.control(CAPTIVE, Vector2.RIGHT, Vector2.ZERO, flags)
	night.step(STEP)
	var label := "helper=%d flags=%d" % [helper, flags]
	_expect(night.sack == [0] and night.rescued == 1 and not actor.captive, label + " wrong release")
	_expect(actor.action == &"idle" and actor.cooldown == 0 and actor.progress == 0 and actor.velocity == Vector2.ZERO,
		"%s captive input became %s, cooldown=%.2f progress=%.3f velocity=%s" % [label, actor.action, actor.cooldown, actor.progress, actor.velocity])
	_expect((night.struggle > 0) == (flags == Night.POWER), label + " wriggle mismatch")
	var origin := actor.pos
	night.control(CAPTIVE, Vector2.RIGHT, Vector2.ZERO, 0)
	night.step(STEP)
	_expect(actor.pos.is_equal_approx(origin + Vector2.RIGHT * Night.WALK_SPEED * STEP), label + " failed to walk after release")

func _overlap(first: int, delay: int) -> void:
	var night := _round()
	_advance(night, 2)
	_untie(night, first)
	_advance(night, delay)
	_untie(night, 4 - first)
	_advance(night, 48 - delay)
	_expect(roundi(night.elapsed / STEP) % 3 == 0, "Missed the host snapshot tick")
	var guest := Night.new()
	guest.restore(night.snapshot())
	_expect(guest.sack.is_empty() and guest.rescued == 1 and guest.actors[TROLL].action == &"stun", "Overlapping holds counted twice")
	for slot: int in [1, 3]:
		var actor := guest.actors[slot]
		_expect(actor.target == -1 and actor.progress == 0, "Empty sack on guest, slot %d still targeting %d at %.3f" % [slot, actor.target, actor.progress])

func _double_rescue() -> void:
	var night := _round(true)
	_untie(night, 1)
	_untie(night, 3)
	_advance(night, 48)
	_expect(night.sack.is_empty() and night.rescued == 2, "Two completed holds did not free two captives")

func _interruption() -> void:
	var night := _round()
	_advance(night, 48)
	_untie(night, 1)
	_advance(night, 32)
	var helper := night.actors[1]
	_expect(helper.progress > 0.6, "Interruption fixture failed")
	night.control(TROLL, Vector2.ZERO, Vector2.UP, Night.GRAB)
	night.step(STEP)
	night.control(TROLL, Vector2.ZERO, Vector2.UP, 0)
	_advance(night, 27)
	_expect(night.sack == [CAPTIVE, 1] and helper.target == -1 and helper.progress == 0 and night.rescued == 0, "Grab failed to interrupt the hold")

func _chain() -> void:
	var night := _round(true)
	_untie(night, 3)
	_advance(night, 48)
	var freed := night.actors[CAPTIVE]
	var deadline := night.elapsed + freed.immune
	night.control(3, Vector2.DOWN, Vector2.ZERO, 0)
	night.control(CAPTIVE, Vector2.ZERO, Vector2.ZERO, Night.USE)
	_advance(night, 48)
	_expect(night.rescued == 2, "Chain fixture failed")
	night.control(CAPTIVE, Vector2.ZERO, Vector2.ZERO, 0)
	while night.actors[TROLL].remaining > 0:
		night.step(STEP)
	night.control(TROLL, Vector2.ZERO, Vector2.UP, Night.GRAB)
	night.step(STEP)
	night.control(TROLL, Vector2.ZERO, Vector2.UP, 0)
	_advance(night, 27)
	_expect(night.elapsed < deadline and not freed.captive, "Recaptured at %.3f before immunity expired at %.3f" % [night.elapsed, deadline])
