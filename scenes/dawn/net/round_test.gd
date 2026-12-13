extends SceneTree

const Night := preload("../night.gd")
const RUNNER := 0
const RESCUER := 1
const HATS := [3, 4]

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
	assert(_scene.slot == _player and _scene.roster == HATS.size() + 1)
	assert(_scene.hud.visible and not _scene.front.visible)
	for slot in HATS.size():
		assert(_scene.grove.villagers[slot].variant == HATS[slot])
	await _encounter()
	if _player == Night.TROLL:
		await _until("rescue snapshot", func():
			return _night.actors[RUNNER].immune < 2.0 and _scene.tick % 3 == 0)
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
				and _night.in_reach(true) == RUNNER \
				and rescuer.pos.distance_to(_night.bag_position()) < 1.0)
		assert(not runner.bot and not rescuer.bot and not troll.bot)
		Input.action_press("skill_1")
		await _until("sniff", func(): return _night.sniff > 0)
		Input.action_release("skill_1")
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
	assert(runner.exposed > 0 and troll.recovery > 0)
	if _player == Night.TROLL:
		Input.action_release("attack")
	if _player == RUNNER:
		await _until("wriggle ready", func(): return runner.cooldown <= 0.0)
		Input.action_press("skill_1")
	await _until("wriggle", func(): return _night.struggle > 0)
	if _player == RUNNER:
		Input.action_release("skill_1")
	if _player == RESCUER:
		Input.action_press("interact")
	await _until("untying", func(): return rescuer.target == Night.RESCUE and rescuer.progress > 0)
	await _until("rescue", func(): return _night.rescued == 1)
	if _player == RESCUER:
		Input.action_release("interact")
	assert(not runner.captive and runner.immune > 0 and troll.action == &"stun")
	print("DAWN_RESCUE_OK player=", _player, " elapsed=", _night.elapsed)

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
