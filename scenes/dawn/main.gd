extends Node

const Night := preload("night.gd")
const Instinct := preload("instinct.gd")
const Map := preload("clearing.gd")
const TROLL := Night.TROLL

var grove := preload("grove.gd").new()
var session := preload("net/session.gd").new()
var front := preload("front/front.gd").new()
var hud := preload("hud/hud.gd").new()
var spray := preload("spray/spray.gd").new()
var sound := preload("sound/sound.gd").new()
var night: Night
var bots: Instinct
var slot := 0
var hunter := false
var hat := 0
var roster := 1
var order: Array[int] = []
var yaw := 0.0
var zoom := 1.0
var _last_zoom := 1.0
var _orbit := 0.0
var _dragging := false
var tick := 0
var paused := false
var results := false
var _rescue_hint := 0.0
var _captives := 0
var last_input := PackedFloat32Array()

func _ready() -> void:
	CastleAudio.set_physics_process(false)
	CastleAudio.music.stop()
	CastleAudio.ambience.stop()
	session.name = "Session"
	add_child(session)
	add_child(sound)
	add_child(grove)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(spray)
	layer.add_child(hud)
	layer.add_child(front)
	hud.hide()
	front.setup()
	front.chosen.connect(_select)
	front.solo.connect(_solo)
	front.replay.connect(_solo)
	front.host.connect(func(): session.host(hunter, hat))
	front.join.connect(func(address: String): session.join(address, hat))
	front.launch.connect(session.launch)
	front.leave.connect(_home)
	front.quit_game.connect(CastleAudio.quit_game)
	front.resume.connect(_resume)
	session.roster_changed.connect(_party)
	session.started.connect(_start)
	session.closed.connect(_home)
	session.snapshot.connect(_receive)
	session.controls.connect(_control)
	session.departed.connect(_depart)
	sound.play(&"menu")

func _select(giant: bool, choice: int) -> void:
	hunter = giant
	hat = choice
	sound.play(&"click")
	grove.stall(hunter, hat)

func _party(names: Array[String], hats: Array[int]) -> void:
	roster = names.size()
	front.show_party(names, hats, session.is_hosting())

func _home(message := "") -> void:
	grove.process_mode = Node.PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	session.leave()
	night = null
	hud.hide()
	spray.clear()
	front.show_home(message)
	grove.stall(hunter, hat)
	sound.play(&"menu")

func _solo() -> void:
	var hats: Array[int] = [0, 1, 2, 3, 4]
	if not hunter:
		hats[0] = hat
		hats[hat] = 0
	roster = 1
	_start(TROLL if hunter else 0, hats)

func _start(player: int, hats: Array[int]) -> void:
	slot = player
	night = Night.new()
	bots = Instinct.new(randi())
	night.actors[slot].bot = false
	for index in roster - 1:
		night.actors[index + int(slot != TROLL)].bot = false
	order = [0, 1, 2, 3, 4]
	if slot < TROLL:
		order.erase(slot)
		order.push_front(slot)
	var portraits: Array[int] = []
	for index in order:
		portraits.append(hats[index])
	hud.setup(slot == TROLL, portraits)
	tick = 0
	last_input.clear()
	results = false
	_rescue_hint = 0.0
	_captives = 0
	yaw = PI if slot == TROLL else 0.0
	_orbit = 0.0
	_dragging = false
	grove.begin(night, hats, slot)
	_resume()
	sound.play(&"night")
	_present(0.0)

func _resume() -> void:
	grove.process_mode = Node.PROCESS_MODE_INHERIT
	_update_cursor()
	paused = false
	front.hide()
	hud.show()

func _update_cursor() -> void:
	var looking := slot == TROLL or zoom == 0.0 or _dragging
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if looking and not night.outcome else Input.MOUSE_MODE_VISIBLE

func _zoom_to(value: float) -> void:
	if zoom > 0.0:
		_last_zoom = zoom
	zoom = clampf(snappedf(value, 0.01), 0.0, 2.4)
	if zoom == 0.0:
		_dragging = false
	_update_cursor()

func _control(player: int, move: Vector2, aim: Vector2, flags: int) -> void:
	var pending := night.actors[player].flags & session.PRESSES
	night.control(player, move, aim, flags | pending)

func _depart(player: int) -> void:
	night.actors[player].bot = true
	night.control(player, Vector2.ZERO, Vector2.ZERO, 0)

func _receive(packet: PackedFloat32Array) -> void:
	night.restore(packet)

func _unhandled_input(event: InputEvent) -> void:
	if not night:
		if not session.online() and not hunter and event.is_action_pressed("attack"):
			var cursor := get_viewport().get_mouse_position()
			for index in grove.villagers.size():
				var center := grove.villagers[index].position + Vector3.UP * 0.54
				if grove.lens.unproject_position(center).distance_to(cursor) < 70:
					front.select(false, index)
					break
		return
	if results or paused or night.outcome:
		return
	if slot != TROLL and event is InputEventKey and event.physical_keycode == KEY_V and event.pressed and not event.echo:
		_zoom_to(_last_zoom if zoom == 0.0 else 0.0)
		return
	if event.is_action_pressed("menu"):
		paused = true
		_dragging = false
		if not session.online():
			grove.process_mode = Node.PROCESS_MODE_DISABLED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.hide()
		front.show_pause()
	if event is InputEventMouseMotion:
		if slot == TROLL:
			if night.actors[TROLL].remaining <= 0:
				yaw -= event.screen_relative.x * 0.0028
			grove.pitch = clampf(grove.pitch - event.screen_relative.y * 0.0028, -1.42, 0.95)
		elif zoom == 0.0 or _dragging:
			var turn: float = event.screen_relative.x * 0.0035
			if _dragging and _walk():
				_orbit = wrapf(_orbit - turn, -PI, PI)
			else:
				yaw -= turn
			grove.tilt = clampf(grove.tilt - event.screen_relative.y * 0.0035, -1.12, 1.15)
	if slot != TROLL and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and zoom > 0.0:
			_dragging = event.pressed
			_update_cursor()
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var direction := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0
			_zoom_to(zoom + direction * 0.2 * (event.factor if event.factor > 0 else 1.0))

func _walk() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_forward", "move_backward")

func _input_frame() -> void:
	var move := Vector2.ZERO
	var aim := Vector2.ZERO
	var flags := 0
	if not paused:
		move = _walk().rotated(-yaw)
		if slot == TROLL:
			aim = Vector2.UP.rotated(-yaw)
		if Input.is_action_pressed("run"):
			flags |= Night.RUN
		if Input.is_action_pressed("crouch"):
			flags |= Night.DUCK
		if Input.is_action_pressed("interact"):
			flags |= Night.USE
		if Input.is_action_just_pressed("skill_1"):
			flags |= Night.POWER
		if slot != TROLL and Input.is_action_just_pressed("plant_vine"):
			flags |= Night.PLANT
		if Input.is_action_just_pressed("jump"):
			flags |= Night.JUMP
		if Input.is_action_just_pressed("attack"):
			flags |= Night.GRAB
	if not session.online() or session.is_hosting():
		night.control(slot, move, aim, flags)
	else:
		var current := PackedFloat32Array([move.x, move.y, aim.x, aim.y, flags])
		if current != last_input or tick % 3 == 0:
			session.send_input(move, aim, flags)
			last_input = current

func _physics_process(delta: float) -> void:
	if not night:
		grove.shop_idle(delta)
		return
	if (paused and not session.online()) or results:
		return
	tick += 1
	if not night.outcome:
		_input_frame()
	if not session.online() or session.is_hosting():
		if not night.outcome:
			bots.think(night, delta)
		night.step(delta)
		if session.is_hosting():
			for actor in night.actors:
				actor.flags &= ~session.PRESSES
			if tick % 3 == 0:
				session.broadcast(night.snapshot())
	_present(delta)
	if night.ending >= 3.4:
		if session.is_hosting():
			session.finish(night.snapshot())
		results = true
		hud.hide()
		spray.clear()
		front.show_results(night.outcome == 1, night.rescued, night.elapsed, session.online())

func _present(delta: float) -> void:
	if not _dragging:
		_orbit = move_toward(_orbit, 0.0, delta * minf(8.0, 0.08 + 11.0 * absf(_orbit)))
	elif not _walk():
		yaw += _orbit
		_orbit = 0.0
	grove.play(night, slot, yaw + _orbit, zoom, delta, sound)
	if night.outcome:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.hide()
		spray.clear()
		return
	var local := night.actors[slot]
	if night.sack.size() > _captives:
		_rescue_hint = 4.0
	_captives = night.sack.size()
	_rescue_hint = maxf(0, _rescue_hint - delta)
	var threat := 0.0
	var captive: Array[bool] = []
	for index in order:
		var actor := night.actors[index]
		captive.append(actor.captive)
		if (slot == TROLL or slot == index) and not actor.captive and not actor.hidden:
			threat = maxf(threat, 1 - smoothstep(2.0, 11.0, actor.pos.distance_to(night.actors[TROLL].pos)))
	var message := ""
	var cooldown := 3.0
	if slot == TROLL:
		cooldown = Night.SNIFF_COOLDOWN
		var reach := Map.point(local.pos + local.face * Night.REACH, 0.5)
		hud.reach_point = Vector2.INF if grove.lens.is_position_behind(reach) else grove.lens.unproject_position(reach)
		hud.aim(local.remaining <= 0 and local.recovery <= 0 and night.in_reach(true) >= 0, 1.0 - local.recovery / Night.GRAB_RECOVERY)
		if local.action == &"stoop":
			message = tr("Entangled  ·  Stand up in %.1fs") % ((1.0 - local.phase) * Night.BOW_TIME)
		elif night.struggle > 0:
			message = tr("The sack is moving!")
		elif night.sniff > Night.SCENT_DURATION:
			message = tr("Stay still  ·  Testing the air")
		elif night.sniff > 0:
			message = tr("A faint scent ahead") if grove.has_trail else tr("No settled scent")
		elif local.flags & Night.POWER and local.move and local.cooldown <= 0:
			message = tr("Stand still to sniff")
	elif local.captive:
		cooldown = 8
		message = tr("F  ·  Wriggle to slow the troll")
		threat = 0.65
	elif local.target == Night.RESCUE:
		message = tr("Hold E  ·  Untie the sack")
	elif local.target >= 0:
		message = tr("Hold E  ·  Wake the stone   −6s")
	elif local.action == &"plant":
		message = tr("Setting the snare…")
	elif night.sack_low():
		message = tr("Get behind the troll and hold E")
	elif night.paths.tunnel(local.pos):
		message = tr("Out of air  ·  Leaving the log") if local.dust >= Night.BREATH else tr("Air left  ·  Choose an exit in %ds") % ceili(Night.BREATH - local.dust)
	elif local.dust > Night.REENTRY_DUST:
		message = tr("Catch your breath outside  ·  %ds") % ceili(local.dust - Night.REENTRY_DUST)
	elif local.exposed > 0:
		message = tr("The rune reveals you")
	elif night.vine_armed():
		message = tr("Lure the troll into the snare")
	elif not local.hidden and night.in_thicket(local.pos):
		message = tr("Hold Ctrl  ·  Hide in the leaves")
	elif _captives > 0 and night.vine_cooldown <= 0:
		message = tr("Q  ·  Set a snare") if night.can_plant(local) else tr("Find open ground for a snare")
	elif _captives > 0 and _rescue_hint > 0:
		message = tr("Approach the sack from behind")
	sound.tension(threat)
	spray.approach(local.pos, delta)
	hud.runes(night.lit.count(true), night.lit.size())
	hud.refresh(night.seconds, Night.DURATION, captive, local.stamina, minf(1, local.cooldown / cooldown), local.hidden, threat, message, local.progress)
