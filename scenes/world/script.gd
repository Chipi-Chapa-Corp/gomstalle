extends Node3D

@export var start_button: Button
@export var menu: Control
@export var hud: Control
@export var player_container: Node
@export var player_list: VBoxContainer
@export var player_list_item_sample: Control
@export var grid_map: GridMap
@export var portal_container: Node3D
@export var portal_scene: PackedScene
@export var portal_camera_focus_duration: float = 3.0
@export var portal_tile_slide_duration: float = 1.5
@export var portal_tile_slide_distance_multiplier: float = 1.0
@export var portal_depth_offset: float = 0.05
@export var portal_camera_zoom_fov: float = 31.0
@export var portal_camera_return_duration: float = 1.5
@export var portal_open_hold_duration: float = 1.0

@onready var player_list_utils := WorldPlayerListUtils.new(self)
@onready var portal_utils := WorldPortalUtils.new(self)
@onready var shrine_utils := WorldShrineUtils.new(self)
@onready var round_utils := WorldRoundUtils.new(self)
@onready var castle_hud := CastleHud.new(self)

func _enter_tree() -> void:
	if DisplayServer.get_name() == "headless":
		$Background/ProtonScatter.force_rebuild_on_load = false

func _ready():
	if $CastleDressing.uses_baked_lighting:
		grid_map.visible = false
		$Light/Moonlight.visible = false
		if DisplayServer.get_name() != "headless":
			add_child(preload("res://scenes/world/castle_light.gd").new())
	CastleDressing.spawn_echo_bells(self)
	preload("res://scenes/world/castle_cover.gd").install(self)
	for helper in [player_list_utils, portal_utils, shrine_utils]:
		helper.name = helper.get_script().get_global_name()
		add_child(helper)
	player_list_utils.initialize()
	Spawner.set_path(player_container.get_path())
	NetworkManager.client_world_ready.connect(player_list_utils.handle_client_world_ready)
	NetworkManager.player_left.connect(player_list_utils.handle_player_left)
	NetworkManager.peer_list_changed.connect(player_list_utils.handle_peer_list_changed)
	GameState.state_changed.connect(_on_game_state_changed)
	NetworkManager.session_lost.connect(_on_session_lost)
	shrine_utils.register_shrines()
	player_list_utils.handle_peer_list_changed(NetworkManager.connected_players_metadata)
	if multiplayer.is_server():
		start_button.visible = true
		player_list_utils.spawn_existing_players()
	menu.visible = false
	hud.visible = false
	add_child(round_utils)
	add_child(castle_hud)
	if DisplayServer.get_name() != "headless":
		add_child(preload("res://scenes/world/chart.gd").new(self))
	await round_utils.initialize()
	while not round_utils.initialized or get_viewport().get_camera_3d() == null:
		await get_tree().process_frame
	SceneLoading.visible = false

func _on_start_pressed():
	if not NetworkManager.is_host():
		return
	start_button.visible = false
	var result := round_utils.start_selected_round()
	if result != OK:
		push_error("Error: Failed to start game")

func _on_game_state_changed(state: GameState.State) -> void:
	if state == GameState.State.STARTED:
		start_button.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if GameState.game_state != GameState.State.IDLE and event.is_action_pressed("menu"):
		castle_hud.toggle_pause()

func _on_quit_pressed() -> void:
	GameState.quit(multiplayer)

func _on_session_lost() -> void:
	_on_quit_pressed.call_deferred()

func _exit_tree() -> void:
	NetworkManager.player_joined.disconnect(player_list_utils.handle_player_joined)
	NetworkManager.peer_list_changed.disconnect(player_list_utils.handle_peer_list_changed)
	GameState.state_changed.disconnect(_on_game_state_changed)
	NetworkManager.session_lost.disconnect(_on_session_lost)
	shrine_utils.cleanup()
	player_list_utils.queue_free()
	portal_utils.queue_free()
	shrine_utils.queue_free()

@rpc("authority", "call_local", "reliable")
func spawn_portal(cell: Vector3i, item_id: int) -> void:
	portal_utils.spawn_portal(cell, item_id)

@rpc("authority", "call_remote", "reliable")
func _sync_shrine_amounts(amounts: PackedInt32Array) -> void:
	shrine_utils.apply_shrine_amounts(amounts)
