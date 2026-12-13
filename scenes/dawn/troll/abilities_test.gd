extends SceneTree

const Night := preload("../night.gd")
const Abilities := preload("abilities.gd")
const Troll := preload("troll.gd")
const STEP := 1.0 / 60.0

var failures := PackedStringArray()

func _initialize() -> void:
	_exercise.call_deferred()

func _exercise() -> void:
	_roar()
	_leap()
	_kinds()
	for failure in failures:
		push_error(failure)
	print("Troll abilities failures=%d" % failures.size())
	quit(int(not failures.is_empty()))

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _night(kind: int) -> Night:
	var night := Night.new()
	night.kind = kind
	for actor in night.actors:
		actor.bot = false
	return night

func _press(night: Night, ticks: int) -> void:
	night.control(Night.TROLL, Vector2.ZERO, night.actors[Night.TROLL].face, Night.POWER)
	night.step(STEP)
	night.control(Night.TROLL, Vector2.ZERO, night.actors[Night.TROLL].face, 0)
	for tick in ticks:
		night.step(STEP)

func _shout(shelter: Vector2) -> Night:
	var night := _night(Abilities.CRAG)
	var troll := night.actors[Night.TROLL]
	troll.pos = night.paths.slide(shelter, Vector2.RIGHT * 4.0, true)
	night.actors[0].pos = shelter
	night.actors[1].pos = troll.pos + Vector2.UP * 12.0
	night.control(0, Vector2.ZERO, Vector2.ZERO, Night.DUCK)
	for tick in 30:
		night.step(STEP)
	_expect(night.actors[0].hidden, "The gnome did not hide before the roar at %s" % shelter)
	_press(night, ceili(Abilities.ROAR_TIME * Abilities.ROAR_BLAST / STEP) + 2)
	_expect(troll.action == &"roar" and troll.cooldown > Abilities.COOLDOWN[Abilities.CRAG] - 1.0, "The crag troll did not roar")
	_expect(night.sniff == 0.0, "The crag troll sniffed instead of roaring")
	_expect(night.actors[1].exposed == 0.0, "The roar reached beyond its range")
	return night

func _roar() -> void:
	var night := _shout(Night.Map.THICKETS[0])
	_expect(not night.actors[0].hidden and night.actors[0].exposed > 2.0, "The roar left a thicket gnome hidden")
	var guest := Night.new()
	guest.restore(night.snapshot())
	_expect(guest.actors[Night.TROLL].action == &"roar", "The roar did not survive a snapshot")
	for tick in ceili(Abilities.ROAR_TIME / STEP):
		night.step(STEP)
	_expect(night.actors[Night.TROLL].action == &"idle", "The roar never ended")
	_expect(_shout(Night.Map.LOGS[0]).actors[0].hidden, "The roar reached into a log")
	var elder := _night(Abilities.ELDER)
	_press(elder, 1)
	_expect(elder.sniff > 0.0 and elder.actors[Night.TROLL].action == &"idle", "The elder lost its sniff")

func _leap() -> void:
	var longest := 0.0
	var clear := Vector2.ZERO
	for turn in 8:
		var night := _night(Abilities.BOG)
		var troll := night.actors[Night.TROLL]
		troll.face = Vector2.UP.rotated(turn * TAU / 8)
		var start := troll.pos
		var landing := start + troll.face * Abilities.LEAP_DISTANCE
		var gnome := night.actors[0]
		gnome.pos = night.paths.slide(landing, Vector2.ZERO, false)
		_press(night, ceili(Abilities.LEAP_TIME * Abilities.LEAP_LANDING / STEP) + 1)
		var travelled := start.distance_to(troll.pos)
		_expect(travelled <= Abilities.LEAP_DISTANCE + 0.05, "The leap overshot")
		if travelled > Abilities.LEAP_DISTANCE - 0.1:
			_expect(gnome.action == &"stun" and not gnome.hidden, "The landing did not stun a gnome beside it")
		if travelled > longest:
			longest = travelled
			clear = troll.face
		_expect(troll.cooldown > Abilities.COOLDOWN[Abilities.BOG] - Abilities.LEAP_TIME, "The leap cost no cooldown")
	_expect(longest > Abilities.LEAP_DISTANCE - 0.1, "The bog troll never leapt its full distance")
	var night := _night(Abilities.BOG)
	var troll := night.actors[Night.TROLL]
	troll.face = clear
	var gnome := night.actors[0]
	gnome.pos = troll.pos + clear * Abilities.LEAP_DISTANCE
	var landing := ceili(Abilities.LEAP_TIME * Abilities.LEAP_LANDING / STEP)
	_press(night, landing - 20)
	night.control(0, Vector2.ZERO, Vector2.ZERO, Night.JUMP)
	night.step(STEP)
	night.control(0, Vector2.ZERO, Vector2.ZERO, 0)
	for tick in 22:
		night.step(STEP)
	_expect(gnome.action != &"stun", "A jumping gnome was stunned by the landing")

func _kinds() -> void:
	var troll := Troll.new()
	root.add_child(troll)
	troll.setup()
	var model := troll.get_child(0)
	var parts := model.find_children("*", "MeshInstance3D")
	for kind in Troll.KINS.size():
		var source := Troll.KINS[kind].instantiate()
		_expect(source.find_children("*", "MeshInstance3D").size() == parts.size(), "Troll %d has a different rig" % kind)
		source.free()
		troll.dress(kind)
	for power in Abilities.POWERS:
		for step in 61:
			troll.animate(STEP, 0.0, power, step / 60.0)
			for part: MeshInstance3D in parts:
				_expect(part.global_transform.is_finite(), "%s broke %s at %.2f" % [power, part.name, step / 60.0])
	troll.queue_free()
