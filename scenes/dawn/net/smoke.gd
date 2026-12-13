extends SceneTree

var _session: Node
var _network: Node
var _names: Array[String]
var _hats: Array[int]
var _slot := -1
var _errors: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	create_timer(25.0).timeout.connect(func():
		push_error("Dawn session timed out with %s in slot %d, errors %s" % [_names, _slot, _errors])
		quit(1))
	_network = root.get_node("NetworkManager")
	_session = load("res://scenes/dawn/net/session.gd").new()
	_session.name = "Session"
	root.add_child(_session)
	_session.roster_changed.connect(func(names: Array[String], hats: Array[int]):
		_names = names
		_hats = hats)
	_session.started.connect(func(slot: int, hats: Array[int]):
		_slot = slot
		_hats = hats)
	_session.closed.connect(func(reason: String): _errors.append(reason))
	var args := OS.get_cmdline_user_args()
	var player := "Host" if args.is_empty() else args[0]
	root.get_node("Settings").player_name = player
	match player:
		"Host": await _host()
		"Guest": await _guest()
		_: await _teammate(player)
	assert(not _session.online() and not _session.is_hosting())
	assert(_network.protocol_version == _network.PROTOCOL_VERSION)
	assert(root.get_node("Session") == _session and current_scene == null)
	if player == "Host":
		_session.host(false, 4)
		_session.launch()
		assert(_slot == 0 and _hats.slice(0, 5) == [4, 1, 2, 3, 4] and _hats[5] in [0, 1, 2])
	print("DAWN_NETWORK_OK ", player)
	quit()

func _spawn(player: String) -> int:
	return OS.create_process(OS.get_executable_path(), [
		"--dev", "--headless", "--script", get_script().resource_path, "--", player])

func _host() -> void:
	var probe := PacketPeerUDP.new()
	var result := probe.bind(0, "127.0.0.1")
	assert(result == OK)
	OS.set_environment("GOMSTALLE_LOCAL_PORT", str(probe.get_local_port()))
	probe.close()
	_session.host(true, 2)
	assert(_session.is_hosting() and _names == ["Host"] and _hats == [2])
	var guests: Array[int] = [_spawn("Guest")]
	await _session.roster_changed
	assert(_names == ["Host", "Guest"] and _hats == [2, 1])
	guests.append(_spawn("Teammate0"))
	await _session.roster_changed
	assert(_names == ["Host", "Guest", "Teammate0"])
	await _session.roster_changed
	assert(_names == ["Host", "Teammate0"])
	await _session.roster_changed
	assert(_names == ["Host", "Teammate0", "Guest"] and _hats == [2, 1, 3])
	for index in range(1, 4):
		guests.append(_spawn("Teammate%d" % index))
	while _names.size() < 6:
		await _session.roster_changed
	await process_frame
	_session.launch()
	assert(_slot == 5 and _hats == [1, 3, 1, 1, 1, 2])
	var input: Array = await _session.controls
	assert(input == [1, Vector2.RIGHT, Vector2.UP, 17])
	_session.broadcast(PackedFloat32Array([1.25, -2.0, 7.0]))
	var dropped: int = await _session.departed
	assert(dropped == 1)
	_session.broadcast(PackedFloat32Array([0]))
	var remaining := [0, 2, 3, 4]
	while not remaining.is_empty():
		input = await _session.controls
		assert(remaining.has(input[0]) and input[0] == input[3])
		remaining.erase(input[0])
	await process_frame
	_session.host(false, 2)
	await _session.roster_changed
	await process_frame
	_session.launch()
	assert(_slot == 0 and _hats.slice(0, 5) == [2, 3, 2, 3, 4] and _hats[5] in [0, 1, 2])
	input = await _session.controls
	assert(input == [1, Vector2.DOWN, Vector2.ZERO, 9])
	await process_frame
	_session.leave()
	await create_timer(0.2).timeout
	_session.join("127.0.0.1", 2)
	await _session.started
	assert(_slot == 0 and _hats == [2, 1, 2, 3, 4, 1])
	_session.send_input(Vector2.ZERO, Vector2.RIGHT, 5)
	await _session.closed
	assert(_errors.size() == 1 and not _errors[0].is_empty())
	for guest in guests:
		while OS.is_process_running(guest):
			await process_frame
		assert(OS.get_process_exit_code(guest) == 0)

func _teammate(player: String) -> void:
	_session.join("127.0.0.1", 1)
	if player == "Teammate0":
		await _session.roster_changed
		await _session.roster_changed
		assert(_names == ["Host", "Teammate0"])
	await _session.started
	assert(_names.size() == 6 and _names[_slot + 1] == player)
	await _session.snapshot
	var state: PackedFloat32Array = await _session.snapshot
	assert(state == PackedFloat32Array([0]))
	_session.send_input(Vector2.ZERO, Vector2.UP, _slot)
	await _session.closed
	assert(_errors.size() == 1)

func _guest() -> void:
	_network.join_lobby(1)
	var mismatch: Variant = await _network.lobby_joined
	assert(mismatch != null and mismatch.contains("version"))
	await process_frame
	_session.join("127.0.0.1", 1)
	await _session.roster_changed
	assert(_names == ["Host", "Guest"] and _hats == [2, 1])
	await _session.roster_changed
	await process_frame
	_session.leave()
	await create_timer(0.1).timeout
	_session.join("127.0.0.1", 3)
	await _session.started
	assert(_slot == 1 and _hats == [1, 3, 1, 1, 1, 2])
	_session.send_input(Vector2(2, 0), Vector2(0, -3), 17)
	var state: PackedFloat32Array = await _session.snapshot
	assert(state == PackedFloat32Array([1.25, -2.0, 7.0]))
	await process_frame
	_session.leave()
	await create_timer(0.2).timeout
	_session.join("127.0.0.1", 3)
	await _session.started
	assert(_slot == 1 and _hats.slice(0, 5) == [2, 3, 2, 3, 4] and _hats[5] in [0, 1, 2])
	_session.send_input(Vector2.DOWN, Vector2.ZERO, 9)
	await _session.closed
	assert(_errors.size() == 1 and not _session.online())
	await process_frame
	_session.host(true, 1)
	await _session.roster_changed
	assert(_names == ["Guest", "Host"])
	await process_frame
	_session.launch()
	var input: Array = await _session.controls
	assert(input == [0, Vector2.ZERO, Vector2.RIGHT, 5])
	await process_frame
	_session.leave()
