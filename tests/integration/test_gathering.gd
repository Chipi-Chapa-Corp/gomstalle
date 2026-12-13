extends GutTest

const PLAYER := preload("res://scenes/player/scene.tscn")

class Court extends Node3D:
	var player_container := Node3D.new()
	var player_list_item_sample := Control.new()
	@onready var castle_hud := CastleHud.new(self)
	@onready var round_utils := WorldRoundUtils.new(self)
	@onready var player_list_utils := WorldPlayerListUtils.new(self)

	func _ready() -> void:
		add_child(player_container)
		add_child(player_list_item_sample)
		add_child(player_list_utils)
		player_list_utils.initialize()
		NetworkManager.player_left.connect(player_list_utils.handle_player_left)
		add_child(round_utils)
		add_child(castle_hud)

	func _on_start_pressed() -> void:
		round_utils.start_selected_round()

	func _on_quit_pressed() -> void:
		GameState.reset(GameState.State.IDLE)

var _previous_peers: Array[Dictionary]
var _previous_count: int
var _previous_solo: bool
var _previous_state: GameState.State
var _court: Court

func before_each() -> void:
	_previous_peers = NetworkManager.connected_players_metadata
	_previous_count = GameState.target_player_count
	_previous_solo = GameState.solo_session
	_previous_state = GameState.game_state
	NetworkManager.connected_players_metadata = [{"peer_id": 1, "name": "Vale", "outfit": 4}]
	GameState.solo_session = false
	GameState.target_player_count = 4
	GameState.reset(GameState.State.LOBBY)
	_court = Court.new()
	add_child_autofree(_court)
	for peer_id in [1, -2, -3, -4]:
		_spawn(peer_id)
	_court.castle_hud._process(0.1)

func after_each() -> void:
	NetworkManager.connected_players_metadata = _previous_peers
	GameState.solo_session = _previous_solo
	GameState.target_player_count = _previous_count
	GameState.reset(_previous_state)
	await get_tree().process_frame

func _spawn(peer_id: int) -> void:
	var player := PLAYER.instantiate()
	player.name = str(peer_id)
	player._on_before_spawn({"peer_id": peer_id, "position": Vector3.ZERO, "is_bot": peer_id < 0})
	_court.player_container.add_child(player)
	if player.is_bot:
		player.set_physics_process(false)

func _labels() -> Array[String]:
	var labels: Array[String] = []
	for label: Label in _court.castle_hud._menu.find_children("*", "Label", true, false):
		if label.is_visible_in_tree():
			labels.append(label.text)
	return labels

func test_a_guest_replaces_one_bot_and_uses_the_replica_name() -> void:
	var initial := _labels()
	assert_eq(initial.count("Bot"), 3)
	assert_has(initial, "Vale")
	assert_has(initial, "You · Host")
	assert_has(initial, "1 / 4 players")
	assert_does_not_have(initial, "Hunter")
	assert_does_not_have(initial, "Hider")
	_court.player_container.get_node("-4").free()
	_spawn(73)
	NetworkManager.connected_players_metadata.append({"peer_id": 73, "name": "Peregrine", "outfit": 5})
	NetworkManager.peer_list_changed.emit(NetworkManager.connected_players_metadata)
	_court.castle_hud._process(0.1)
	var joined := _labels()
	assert_eq(joined.count("Bot"), 2)
	assert_eq(joined.count("Ready"), 2)
	assert_has(joined, "Peregrine")
	assert_has(joined, "Guest")
	assert_has(joined, "2 / 4 players")
	assert_does_not_have(joined, NetworkManager.get_player_name(-4))
	_court.player_container.get_node("73").free()
	_spawn(-4)
	_court.castle_hud._process(0.1)
	assert_eq(_labels(), initial)

func test_launch_waits_for_the_world_and_restores_control_after_the_guide() -> void:
	var menu := _court.castle_hud._menu
	var local := _court.player_container.get_node("1") as CharacterBody3D
	var start := menu._gathering._start
	assert_false(local.is_physics_processing())
	assert_true(start.disabled)
	_court.round_utils.initialized = true
	_court.castle_hud._process(0.1)
	assert_false(start.disabled)
	_court.castle_hud.toggle_pause()
	assert_false(start.is_visible_in_tree())
	_court.castle_hud.toggle_pause()
	assert_true(start.has_focus())
	start.pressed.emit()
	assert_eq(GameState.game_state, GameState.State.HIDING)
	assert_true(local.is_physics_processing())
	assert_false(menu.visible)
	assert_null(menu._gathering)
