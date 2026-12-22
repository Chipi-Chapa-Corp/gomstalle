extends SceneTree

const Night := preload("../night.gd")
const RUNNER := 0
const RESCUER := 1
const HATS := [3, 4]
const ARENA := {RUNNER: Vector2(-23.6, -8.2), RESCUER: Vector2(-25.8, -9.4), Night.TROLL: Vector2(-23.2, -16.4)}

var _scene: Node
var _night: Night
var _player: int
var _guests: Array[int] = []
var _phase := "starting"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	Engine.max_fps = 60
	create_timer(60.0).timeout.connect(_timeout)
	var args := OS.get_cmdline_user_args()
	_player = Night.TROLL if args.is_empty() else args[0].to_int()
	root.get_node("Settings").player_name = "Player%d" % _player
	_scene = load("res://scenes/dawn/scene.tscn").instantiate()
	root.add_child(_scene)
	current_scene = _scene
	var relay: bool = _scene.multiplayer.server_relay
	if _player == Night.TROLL:
		await _host()
	else:
		_scene.front.select(false, HATS[_player])
		_scene.front.join.emit("127.0.0.1")
	await _until("round start", func(): return _scene.night and _scene.night.elapsed > 0)
	_night = _scene.night
	if _player == Night.TROLL:
		for slot in range(HATS.size(), Night.TROLL):
			_night.actors[slot].bot = false
		for slot: int in ARENA:
			_night.actors[slot].pos = ARENA[slot]
	assert(_scene.slot == _player and _scene.roster == HATS.size() + 1)
	assert(_scene.hud.visible and not _scene.front.visible)
	for slot in HATS.size():
		assert(_scene.grove.villagers[slot].variant == HATS[slot])
	await _encounter()
	await _thicket()
	if _player == Night.TROLL:
		await _until("rescue snapshot", func():
			return _night.actors[RUNNER].immune < 2.0 and _scene.tick % 3 == 0)
		for slot in range(HATS.size(), Night.TROLL):
			_night.actors[slot].home = true
		_night.seconds = 0.0
	await _until("results", func(): return _scene.results)
	assert(_night.outcome == 1 and _night.rescued == 1 and _night.sack.is_empty())
	assert(_scene.front.visible and not _scene.hud.visible)
	for guest in _guests:
		await _until("guest exit", func(): return not OS.is_process_running(guest))
		assert(OS.get_process_exit_code(guest) == 0)
	if _player == Night.TROLL:
		await _until("host reclaiming slots", func(): return _night.actors[RUNNER].bot and _night.actors[RESCUER].bot)
	_scene.front.leave.emit()
	assert(not _scene.session.online() and _scene.night == null and _scene.front.visible)
	assert(_scene.multiplayer.server_relay == relay)
	print("DAWN_ROUND_OK player=", _player)
	quit()

func _host() -> void:
	var port := PacketPeerUDP.new()
	var result := port.bind(0, "127.0.0.1")
	assert(result == OK)
	OS.set_environment("GOMSTALLE_LOCAL_PORT", str(port.get_local_port()))
	port.close()
	_scene.front.select(true, 0)
	_scene.front.host.emit()
	assert(_scene.session.is_hosting())
	for slot in HATS.size():
		var guest := OS.create_process(OS.get_executable_path(), [
			"--dev", "--headless", "--path", ProjectSettings.globalize_path("res://"),
			"--script", get_script().resource_path, "--", str(slot)])
		assert(guest > 0)
		_guests.append(guest)
		await _until("join player %d" % slot, func(): return _scene.roster == slot + 2)
	_scene.front.launch.emit()

func _encounter() -> void:
	var runner := _night.actors[RUNNER]
	var rescuer := _night.actors[RESCUER]
	var troll := _night.actors[Night.TROLL]
	if _player == Night.TROLL:
		Engine.max_fps = 24
		await _until("approach", func():
			return runner.velocity.is_zero_approx() and rescuer.velocity.is_zero_approx() \
				and runner.still_for >= Night.SCENT_AGE \
				and _night.in_reach(true) == RUNNER \
				and rescuer.pos.distance_to(_night.bag_position()) < 1.0)
		assert(not runner.bot and not rescuer.bot and not troll.bot)
		Input.action_press("skill_1")
		await _until("sniff", func(): return _night.sniff > 0)
		Input.action_release("skill_1")
		assert(_night.bearing == Vector2.ZERO)
		await _until("bearing", func(): return _night.sniff <= Night.SCENT_DURATION)
		assert(_night.bearing != Vector2.ZERO and runner.exposed == 0.0)
		Input.action_press("attack")
	else:
		var actor := _night.actors[_player]
		var goal := troll.pos + troll.face * Night.REACH if _player == RUNNER else _night.bag_position()
		_phase = "approach"
		while not runner.captive:
			var offset := goal - actor.pos
			if absf(offset.x) > 1.0:
				offset.y = 0.0
			_steer("move_left", "move_right", offset.x)
			_steer("move_forward", "move_backward", offset.y)
			if _player == RESCUER and absf(offset.y) > 3.0:
				Input.action_press("run")
			else:
				Input.action_release("run")
			await process_frame
	await _until("capture", func(): return runner.captive and _night.sack == [RUNNER])
	assert(runner.action == &"carried" and runner.pos.is_equal_approx(_night.bag_position()))
	assert(runner.exposed == 0.0 and troll.recovery > 0)
	assert(_night.bearing != Vector2.ZERO)
	if _player == Night.TROLL:
		Input.action_release("attack")
	if _player == RUNNER:
		await _until("wriggle ready", func(): return runner.cooldown <= 0.0)
		Input.action_press("skill_1")
	await _until("wriggle", func(): return _night.struggle > 0)
	if _player == RUNNER:
		Input.action_release("skill_1")
	await _vine(rescuer, troll)
	if _player == RESCUER:
		Input.action_press("interact")
	await _until("untying", func(): return rescuer.target == Night.RESCUE and rescuer.progress > 0)
	await _until("rescue", func(): return _night.rescued == 1)
	if _player == RESCUER:
		Input.action_release("interact")
	assert(not runner.captive and runner.immune > 0 and troll.action == &"stun")
	print("DAWN_RESCUE_OK player=", _player, " elapsed=", _night.elapsed)

func _thicket() -> void:
	var center := Night.Map.THICKETS[0]
	var runner := _night.actors[RUNNER]
	if _player == Night.TROLL:
		runner.pos = center
		_night.actors[Night.TROLL].pos = center + Vector2.UP * 1.2
	if _player == RUNNER:
		Input.action_press("crouch")
	await _until("hidden in the thicket", func(): return runner.hidden and runner.pos.is_equal_approx(center))
	assert(_night.in_thicket(center))
	if _player == Night.TROLL:
		Input.action_press("move_forward")
	await _until("trampled thicket", func(): return _night.flattened[0].y > 0.99)
	assert(not runner.hidden and not _night.in_thicket(center))
	if _player == Night.TROLL:
		Input.action_release("move_forward")
	if _player == RUNNER:
		Input.action_release("crouch")
	print("DAWN_THICKET_OK player=", _player, " pressure=", _night.flattened[0])

func _vine(rescuer: Night.Actor, troll: Night.Actor) -> void:
	if _player == RESCUER:
		Input.action_press("move_backward")
		await _until("open ground", func(): return rescuer.pos.y > troll.pos.y + 1.3)
		Input.action_release("move_backward")
		Input.action_press("plant_vine")
	await _until("vine", func(): return _night.vine_left > 0)
	assert(rescuer.action == &"plant" and _night.vine_cooldown > _night.vine_left)
	assert(_night.vine_owner == RESCUER and _night.vine_phase() == rescuer.phase)
	assert(_night.vine_at.is_equal_approx(rescuer.pos + rescuer.face * Night.VINE_REACH))
	var origin := rescuer.pos
	if _player == RESCUER:
		Input.action_release("plant_vine")
		Input.action_press("move_forward")
	await _until("second peg", func(): return _night.vine_phase() >= 0.68)
	assert(not _night.vine_armed() and rescuer.pos == origin and rescuer.face == _night.vine_face)
	await _until("line taut", _night.vine_armed)
	if _player == RESCUER:
		await _until("get behind", func(): return rescuer.pos.y <= troll.pos.y + 0.3)
		Input.action_release("move_forward")
	if _player == Night.TROLL:
		Input.action_press("move_forward")
	await _until("entangled", _night.sack_low)
	if _player == Night.TROLL:
		Input.action_release("move_forward")
	assert(_night.vine_left == 0 and _night.sack == [RUNNER] and troll.velocity == Vector2.ZERO)
	print("DAWN_VINE_OK player=", _player, " at=", _night.vine_at)

func _steer(negative: StringName, positive: StringName, distance: float) -> void:
	Input.action_release(positive if distance < 0 else negative)
	var direction := negative if distance < 0 else positive
	if absf(distance) < 0.3:
		Input.action_release(direction)
	else:
		Input.action_press(direction, clampf(absf(distance) * 0.7, 0.68, 1.0))

func _until(phase: String, condition: Callable) -> void:
	_phase = phase
	while not condition.call():
		await process_frame

func _timeout() -> void:
	push_error("Player %d timed out during %s" % [_player, _phase])
	if _night:
		print("elapsed=", _night.elapsed, " ending=", _night.ending,
			" sack=", _night.sack, " struggle=", _night.struggle)
		for slot in [RUNNER, RESCUER, Night.TROLL]:
			var actor := _night.actors[slot]
			print(slot, " ", actor.pos, " ", actor.action, " flags=", actor.flags)
	quit(1)
