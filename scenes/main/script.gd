extends NinePatchRect

@export var main_section: VBoxContainer
@export var join_section: VBoxContainer
@export var join_lobby_list: VBoxContainer
@export var join_label: Label
@export var lobby_fetch_timer: Timer

const LOBBY_FETCH_INTERVAL := 3.0

func _ready() -> void:
	NetworkManager.lobby_match_list_updated.connect(_set_rooms)
	lobby_fetch_timer.wait_time = LOBBY_FETCH_INTERVAL
	lobby_fetch_timer.stop()
	lobby_fetch_timer.timeout.connect(func(): NetworkManager.refresh_lobby_list())
	_handle_dev_autostart.call_deferred()

func _handle_dev_autostart() -> void:
	if not NetworkManager.is_dev_mode():
		return
	var args := OS.get_cmdline_args()
	var connect_index := args.find("+connect_lobby")
	if connect_index != -1 and connect_index + 1 < args.size():
		_on_join_room_pressed({"id": int(args[connect_index + 1])})
	elif args.has("--host"):
		_on_host_pressed()

func _on_join_pressed() -> void:
	join_section.visible = true
	main_section.visible = false
	NetworkManager.refresh_lobby_list()
	lobby_fetch_timer.start()

func _on_join_back_pressed() -> void:
	lobby_fetch_timer.stop()
	join_section.visible = false
	main_section.visible = true

func _on_host_pressed() -> void:
	GameState.create_and_join_lobby(func(success):
		if success and is_inside_tree():
			_on_start()
	)

func _on_join_room_pressed(room) -> void:
	GameState.join_lobby(room.id, func(success):
		if success and is_inside_tree():
			_on_start()
	)

func _set_rooms(rooms: Array) -> void:
	var no_rooms := len(rooms) == 0
	join_label.visible = no_rooms

	for child in join_lobby_list.get_children():
		join_lobby_list.remove_child(child)
		child.queue_free()

	for room in rooms:
		var button = Button.new()
		button.text = "%s (%s)" % [room.name, room.num_members]
		button.pressed.connect(func(): _on_join_room_pressed(room))
		join_lobby_list.add_child(button)

func _on_start() -> void:
	GameState.enter_lobby()

func _exit_tree() -> void:
	if is_instance_valid(lobby_fetch_timer):
		lobby_fetch_timer.stop()
	if NetworkManager.lobby_match_list_updated.is_connected(_set_rooms):
		NetworkManager.lobby_match_list_updated.disconnect(_set_rooms)