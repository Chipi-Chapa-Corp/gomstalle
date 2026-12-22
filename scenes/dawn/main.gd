extends Node

const Night := preload("night.gd")
const Instinct := preload("instinct.gd")
const Abilities := preload("troll/abilities.gd")
const Map := preload("clearing.gd")
const Keys := preload("hud/keys.gd")
const Hints := preload("hud/hints.gd")
const TROLL := Night.TROLL
const GNOME_LOOK := 0.0026
const TROLL_LOOK := 0.0021
const STICK_LOOK := 3.4
const LOOK_SETTLE := 70.0
const GNOME_ACCELERATION := 11.0
const TROLL_ACCELERATION := 7.5
const MAX_LEAD := 0.1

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
var _lessons := 6.0
var last_input := PackedFloat32Array()
var _look := Vector2.ZERO
var _stride := Vector2.ZERO
var _state_tick := 0

func _ready() -> void:
	var args := OS.get_cmdline_args()
	if args.has("--e2e") or args.has("--host") or args.has("--bazaar") or args.has("+connect_lobby"):
		set_physics_process(false)
		get_tree().change_scene_to_file.call_deferred("res://scenes/main/scene.tscn")
		return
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
	front.bazaar.connect(_open_bazaar)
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
	var hats: Array[int] = [0, 1, 2, 3, 4, hat if hunter else randi() % Abilities.COOLDOWN.size()]
	if not hunter:
		hats[0] = hat
		hats[hat] = 0
	roster = 1
	_start(TROLL if hunter else 0, hats)

func _open_bazaar() -> void:
	session.leave()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main/scene.tscn")

func _start(player: int, hats: Array[int]) -> void:
	slot = player
	night = Night.new(randi())
	night.kind = hats[TROLL]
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
	hud.kind = night.kind
	tick = 0
	_state_tick = 0
	_look = Vector2.ZERO
	_stride = Vector2.ZERO
	last_input.clear()
	results = false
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
	_state_tick = tick

func _input(event: InputEvent) -> void:
	if Keys.notice(event):
		get_tree().call_group(&"keys", &"queue_redraw")
		front.offer_focus()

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
	if slot != TROLL and event.is_action_pressed("zoom"):
		_zoom_to(_last_zoom if zoom == 0.0 else 0.0)
		return
	if event.is_action_pressed("menu"):
		paused = true
		_dragging = false
		_look = Vector2.ZERO
		if not session.online():
			grove.process_mode = Node.PROCESS_MODE_DISABLED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.hide()
		front.show_pause()
	if event is InputEventMouseMotion and (slot == TROLL or zoom == 0.0 or _dragging):
		_look += event.screen_relative * (TROLL_LOOK if slot == TROLL else GNOME_LOOK) * Settings.look_speed
	if night.actors[slot].home and event.is_action_pressed("attack"):
		_watch_next()
	if slot != TROLL and event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and zoom > 0.0:
			_dragging = event.pressed
			_update_cursor()
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var direction := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0
			_zoom_to(zoom + direction * 0.2 * (event.factor if event.factor > 0 else 1.0))

func _watch_next() -> void:
	for step in range(1, TROLL):
		var friend := (grove.watching + step) % TROLL
		if not night.actors[friend].home:
			grove.watching = friend
			return

func _walk() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_forward", "move_backward")

func _steer(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	_look += stick * stick.length() * STICK_LOOK * delta * Settings.look_speed
	var turn := _look * (1.0 - exp(-delta * LOOK_SETTLE)) if delta else _look
	_look -= turn
	if slot == TROLL:
		if night.actors[TROLL].remaining <= 0:
			yaw -= turn.x
		grove.pitch = clampf(grove.pitch - turn.y, -1.42, 0.95)
		return
	if _dragging and _walk():
		_orbit = wrapf(_orbit - turn.x, -PI, PI)
	else:
		yaw -= turn.x
	grove.tilt = clampf(grove.tilt - turn.y, -1.12, 1.15)

func _input_frame() -> void:
	var move := Vector2.ZERO
	var aim := Vector2.ZERO
	var flags := 0
	var acceleration := TROLL_ACCELERATION if slot == TROLL else GNOME_ACCELERATION
	_stride = _stride.move_toward(Vector2.ZERO if paused else _walk(), acceleration * get_physics_process_delta_time())
	move = _stride.rotated(-yaw)
	if not paused:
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
		_state_tick = tick
		if session.is_hosting():
			for actor in night.actors:
				actor.flags &= ~session.PRESSES
			if tick % 3 == 0:
				session.broadcast(night.snapshot())
	if night.ending >= 3.4:
		if session.is_hosting():
			session.finish(night.snapshot())
		results = true
		hud.hide()
		spray.clear()
		front.show_results(night, session.online())

func _process(delta: float) -> void:
	if night and is_physics_processing() and not results and not (paused and not session.online()):
		_present(delta)

func _present(delta: float) -> void:
	_steer(delta)
	if not _dragging:
		_orbit = move_toward(_orbit, 0.0, delta * minf(8.0, 0.08 + 11.0 * absf(_orbit)))
	elif not _walk():
		yaw += _orbit
		_orbit = 0.0
	if night.actors[slot].home and night.actors[grove.watching].home:
		_watch_next()
	elif not night.actors[slot].home:
		grove.watching = slot
	var lead := minf(MAX_LEAD, (tick - _state_tick + Engine.get_physics_interpolation_fraction()) / Engine.physics_ticks_per_second)
	grove.calm = Settings.calm_camera
	grove.lights.creases = Settings.quality == Settings.Quality.BEAUTIFUL
	grove.play(night, slot, yaw + _orbit, zoom, delta, sound, lead)
	if night.outcome:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.hide()
		spray.clear()
		return
	var local := night.actors[slot]
	var threat := 0.0
	for index in TROLL:
		var actor := night.actors[index]
		if (slot == TROLL or slot == index) and not actor.away() and not actor.hidden:
			threat = maxf(threat, 1 - smoothstep(2.0, 11.0, actor.pos.distance_to(night.actors[TROLL].pos)))
	var cooldown := 3.0
	var progress := local.progress
	if slot == TROLL:
		cooldown = Abilities.COOLDOWN[night.kind]
		var reach := Map.point(local.pos + local.face * night.reach(), 0.5)
		hud.reach_point = Vector2.INF if grove.lens.is_position_behind(reach) else grove.lens.unproject_position(reach)
		hud.aim(local.remaining <= 0 and local.recovery <= 0 and night.tempting(), 1.0 - local.recovery / Night.GRAB_RECOVERY)
	elif local.captive:
		cooldown = 8.0
		threat = 0.65
	elif local.caged:
		threat = 0.4
	elif local.action == &"pose":
		progress = local.nerve
	if local.action == &"pose":
		_lessons -= delta
	sound.tension(threat)
	spray.approach(local.pos, delta)
	hud.beacons.point_out(night, slot, grove.lens)
	hud.tally(night, slot, order)
	var message := Hints.troll(night) if slot == TROLL else Hints.gnome(night, slot, grove.effects, _lessons > 0.0)
	hud.refresh(delta, local.stamina, minf(1, local.cooldown / cooldown), local.hidden or local.action == &"pose", threat, message, progress, local.action == &"pose")
