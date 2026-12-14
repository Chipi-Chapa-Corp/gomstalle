extends Node

const ROOMS := [^"Shrines/Laboratory/Receiver", ^"Shrines/Library/Receiver", ^"Shrines/post_skull6/Receiver"]
const KEYS := {&"ui_up": KEY_UP, &"ui_right": KEY_RIGHT, &"ui_down": KEY_DOWN, &"ui_left": KEY_LEFT}
const WOOD := CharacterInventory.InventoryItem.WOOD

var role := OS.get_environment("GOMSTALLE_E2E_ROLE")
var close_up := OS.get_cmdline_args().has("--close-up")
var world: Node3D
var player: CharacterBody3D
var lead: CharacterBody3D

func _ready() -> void:
	_start.call_deferred()

func _start() -> void:
	get_tree().current_scene = null
	get_tree().create_timer(50.0).timeout.connect(func():
		push_error("Rituals timed out on " + role)
		get_tree().quit(1))
	NetworkManager.use_local_backend()
	Settings.outfit_index = 4
	GameState.target_player_count = 4
	seed(176)
	if role == "CLIENT":
		GameState.join_lobby(1, _joined)
	else:
		GameState.create_and_join_lobby(_joined)

func _joined(success: bool) -> void:
	if not success:
		get_tree().quit(1)
		return
	GameState.enter_lobby()
	await get_tree().scene_changed
	world = get_tree().current_scene
	while not world.round_utils.initialized:
		await get_tree().physics_frame
	if multiplayer.is_server():
		var paths: Array[NodePath] = []
		for room in ROOMS:
			paths.append(world.get_node(room).get_path())
		world.shrine_utils.configure_active_shrines(paths)
		if role == "HOST":
			print("RITUAL_HOST_READY")
			while NetworkManager.get_connected_peer_ids().size() < 2 or not world.round_utils.can_start():
				await get_tree().physics_frame
		for actor in world.player_container.get_children():
			if actor.is_bot:
				actor.set_physics_process(false)
		if GameState.start_game(-2) != OK:
			get_tree().quit(1)
			return
	while GameState.game_state == GameState.State.LOBBY:
		await get_tree().physics_frame
	player = world.player_container.get_node(str(multiplayer.get_unique_id()))
	lead = world.player_container.get_node(str(multiplayer.get_peers()[0])) if role == "HOST" else player
	if multiplayer.is_server():
		lead.inventory.add_item(WOOD, 9)
	while lead.inventory.items[WOOD] != 9:
		await get_tree().physics_frame
	for room in ROOMS:
		var station: RitualStation = world.get_node(room)
		await _play(station)
		print("RITUAL ", role, " ", station.task_name, " moves=", station.step, " embers=", lead.inventory.items[WOOD])
	while not GameState.portal_active:
		await get_tree().physics_frame
	var completed: bool = GameState.shrines_completed == 3 and lead.inventory.items[WOOD] == 0
	print("RITUAL ", role, " ", GameState.shrines_completed, "/3 portal=", GameState.portal_active)
	while GameState.portal_cinematic_active:
		await get_tree().physics_frame
	if role == "HOST":
		await get_tree().create_timer(0.3).timeout
	GameState.quit(multiplayer)
	await get_tree().scene_changed
	await CastleAudio.shutdown()
	get_tree().quit(0 if completed else 1)

func _play(station: RitualStation) -> void:
	var reading := station.kind == RitualArtwork.Kind.GRIMOIRE
	if role == "HOST" and not reading:
		await station.filled
		return
	var center := station.artwork.global_position
	player.global_position = center + Vector3(0, 0.12, -1.6 if role == "HOST" else 1.58)
	player.velocity = Vector3.ZERO
	player.model.rotation.y = 0.0 if role == "HOST" else PI
	player.camera_utils.snap_to_character()
	if close_up:
		world.castle_hud.visible = false
		station.artwork.get_node("Meter").layers = 0
		station.artwork.get_node("Prompt").layers = 0
		var close := Camera3D.new()
		world.add_child(close)
		close.fov = 34.0
		close.global_position = center + Vector3(3.53, 3.79, 0.38) if station.kind == RitualArtwork.Kind.CAULDRON else center + Vector3(3.92, 3.05, 2.15)
		close.look_at(center + Vector3(0, 1.21, 0.58))
		close.make_current()
	await get_tree().create_timer(0.64).timeout
	if player.closest_item != station:
		push_error("Cannot target %s from %s, selected %s" % [station.task_name, player.global_position, player.closest_item])
		get_tree().quit(1)
		return
	if role != "HOST":
		await _key(KEY_E)
		await get_tree().create_timer(0.48).timeout
		await _key(KEY_E)
		if station.current_amount != 3:
			push_error("Second offering skipped the ritual")
			get_tree().quit(1)
			return
	while not station.is_filled:
		if OS.get_cmdline_args().has("--manual-stir") and station.kind == RitualArtwork.Kind.CAULDRON:
			print("STIR_READY")
			await station.filled
			break
		var assisting := not role.is_empty() and reading and station.page == 1
		if assisting != (role == "HOST") or station.next_move() == &"":
			await get_tree().physics_frame
			continue
		if reading and not station.recalling:
			await get_tree().create_timer(0.72).timeout
		if station.kind == RitualArtwork.Kind.ORRERY and absf(station.alignment() - station.target) > 0.055:
			await get_tree().physics_frame
			continue
		var action := station.next_move()
		if action == &"":
			continue
		await _key(KEYS[action])
		await get_tree().create_timer(0.245).timeout
	await get_tree().create_timer(0.86).timeout

func _key(code: Key) -> void:
	print("KEY ", Engine.get_process_frames(), " ", OS.get_keycode_string(code))
	for held in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = held
		Input.parse_input_event(event)
		await get_tree().physics_frame
		await get_tree().physics_frame
