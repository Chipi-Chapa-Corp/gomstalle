extends Control

const TITLE_ART := preload("res://theme/storybook/gomstalle.svg")
const FIRELIGHT_SHADER := preload("res://theme/storybook/firelight.gdshader")
const LOBBY_FETCH_INTERVAL := 3.0

@export var main_section: Control
@export var solo_section: Control
@export var join_section: Control
@export var settings_section: Control
@export var join_lobby_list: VBoxContainer
@export var join_label: Label
@export var lobby_fetch_timer: Timer
@export var content_root: Control
@export var title_banner: TextureRect
@export var settings_panel: SettingsPanel

var _section_tween: Tween

func _ready() -> void:
	theme = StorybookTheme.shared
	if title_banner != null:
		title_banner.texture = TITLE_ART
		var fire := ShaderMaterial.new()
		fire.shader = FIRELIGHT_SHADER
		title_banner.material = fire
	NetworkManager.lobby_match_list_updated.connect(_set_rooms)
	lobby_fetch_timer.wait_time = LOBBY_FETCH_INTERVAL
	lobby_fetch_timer.stop()
	lobby_fetch_timer.timeout.connect(_refresh_rooms)
	_play_intro_fade()
	_handle_dev_autostart.call_deferred()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not main_section.visible:
		_on_back_to_main_pressed()
		get_viewport().set_input_as_handled()

func _play_intro_fade() -> void:
	content_root.modulate.a = 0.0
	var intro_tween := create_tween()
	intro_tween.tween_property(content_root, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _handle_dev_autostart() -> void:
	if not NetworkManager.is_dev_mode():
		return
	var args := OS.get_cmdline_args()
	var connect_index := args.find("+connect_lobby")
	if connect_index != -1 and connect_index + 1 < args.size():
		_on_join_room_pressed({"id": int(args[connect_index + 1])})
	elif args.has("--host"):
		_on_host_pressed()

func _switch_section(target: Control) -> void:
	main_section.visible = target == main_section
	solo_section.visible = target == solo_section
	join_section.visible = target == join_section
	settings_section.visible = target == settings_section
	if _section_tween != null:
		_section_tween.kill()
	target.modulate.a = 0.0
	_section_tween = create_tween()
	_section_tween.tween_property(target, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _refresh_rooms() -> void:
	NetworkManager.refresh_lobby_list()

func _on_join_pressed() -> void:
	_switch_section(join_section)
	join_label.text = "Поиск открытых комнат..."
	_refresh_rooms()
	lobby_fetch_timer.start()

func _on_solo_pressed() -> void:
	lobby_fetch_timer.stop()
	_switch_section(solo_section)

func _on_settings_pressed() -> void:
	lobby_fetch_timer.stop()
	if settings_panel != null:
		settings_panel.refresh()
	_switch_section(settings_section)

func _on_back_to_main_pressed() -> void:
	lobby_fetch_timer.stop()
	_switch_section(main_section)

func _on_refresh_pressed() -> void:
	_refresh_rooms()

func _on_host_pressed() -> void:
	GameState.create_and_join_lobby(func(success):
		if success and is_inside_tree():
			_on_start()
	)

func _on_solo_gnome_pressed() -> void:
	GameState.start_solo_practice(false)

func _on_solo_knight_pressed() -> void:
	GameState.start_solo_practice(true)

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_join_room_pressed(room) -> void:
	GameState.join_lobby(room.id, func(success):
		if success and is_inside_tree():
			_on_start()
	)

func _set_rooms(rooms: Array) -> void:
	var no_rooms := len(rooms) == 0
	join_label.visible = no_rooms
	if no_rooms:
		join_label.text = "Открытых комнат не найдено."

	for child in join_lobby_list.get_children():
		join_lobby_list.remove_child(child)
		child.queue_free()

	for room in rooms:
		var room_button := CozyMenuButton.new()
		room_button.custom_minimum_size = Vector2(0, 42)
		room_button.add_theme_font_size_override("font_size", 18)
		room_button.text = "%s (%s)" % [room.name, room.num_members]
		room_button.pressed.connect(func(): _on_join_room_pressed(room))
		join_lobby_list.add_child(room_button)

func _on_start() -> void:
	GameState.enter_lobby()

func _exit_tree() -> void:
	if is_instance_valid(lobby_fetch_timer):
		lobby_fetch_timer.stop()
	if NetworkManager.lobby_match_list_updated.is_connected(_set_rooms):
		NetworkManager.lobby_match_list_updated.disconnect(_set_rooms)
