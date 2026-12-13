extends GutTest

const Menu := preload("res://scenes/main/script.gd")
const PLAYER := preload("res://scenes/player/scene.tscn")
const STATION := preload("res://scenes/shrine/scene.tscn")

class Arena extends Node3D:
	var player_container := Node3D.new()

	func _init() -> void:
		add_child(player_container)

var _previous_state: GameState.State
var _previous_role: int
var _previous_count: int
var _previous_solo: bool

func before_each() -> void:
	_previous_role = Settings.preferred_role
	_previous_count = GameState.target_player_count
	_previous_state = GameState.game_state
	_previous_solo = GameState.solo_session

func after_each() -> void:
	Settings.preferred_role = _previous_role
	GameState.target_player_count = _previous_count
	GameState.solo_session = _previous_solo
	GameState.reset(_previous_state)
	await get_tree().process_frame

func test_role_buttons_match_the_host_choice_and_outfit_roster() -> void:
	var menu := Menu.new()
	add_child_autofree(menu)
	for role in [1, 0]:
		var button := menu._role_buttons[role]
		button.pressed.emit()
		assert_eq(button.text, "Hunter" if role == 1 else "Hider")
		assert_eq(Settings.preferred_role, role)
		assert_true(button.button_pressed)
		assert_false(menu._role_buttons[1 - role].button_pressed)
		var outfits := CharacterLooks.outfit_names(role == 1)
		assert_eq(menu._outfits.get_child_count(), outfits.size())
		assert_eq(menu._outfit_name.text, outfits[Settings.outfit_index])

func test_steam_lobbies_display_each_hosts_actual_capacity() -> void:
	var menu := Menu.new()
	add_child_autofree(menu)
	menu._show_multiplayer()
	menu._room_list.get_parent().show()
	menu._set_rooms([
		{"id": 11, "name": "Vale", "num_members": 2, "max_members": 4},
		{"id": 12, "name": "Ivy", "num_members": 3, "max_members": 6},
	])
	assert_string_contains(menu._room_list.get_child(0).text, "2/4")
	assert_string_contains(menu._room_list.get_child(1).text, "3/6")
	menu._set_rooms([])
	assert_eq(menu._room_list.get_child_count(), 1)
	assert_is(menu._room_list.get_child(0), Label)
	menu._close_modal()
	menu._set_rooms([{"id": 13, "name": "Ash", "num_members": 1, "max_members": 5}])
	assert_is(menu._room_list.get_child(0), Label)

func _start_round(hunter: int) -> CastleHud:
	GameState.solo_session = true
	GameState.target_player_count = 4
	GameState.reset(GameState.State.LOBBY)
	var world := Arena.new()
	add_child_autofree(world)
	for peer_id in [1, -2, -3, -4]:
		var player := PLAYER.instantiate() as CharacterBody3D
		player._on_before_spawn({"peer_id": peer_id, "position": Vector3.ZERO, "is_bot": peer_id < 0})
		world.player_container.add_child(player)
		player.set_physics_process(false)
	var hud := CastleHud.new(world)
	world.add_child(hud)
	assert_eq(GameState.start_game(hunter), OK)
	hud._process(0.1)
	return hud

func test_hunter_has_no_hider_portraits_even_after_captures() -> void:
	var hud := _start_round(1)
	assert_eq(hud._team.get_child_count(), 0)
	assert_false(hud._abilities.visible)
	assert_false(hud._map.visible)
	GameState.advance_round(GameState.HIDING_SECONDS)
	GameState.record_capture(-2)
	hud._process(0.1)
	assert_true(hud._abilities.visible)
	assert_true(hud._map.visible)
	assert_eq(hud._stance.key.text, "RMB")
	assert_eq(hud._stance.caption.text, "Aim")
	assert_eq(hud._skill.key.text, "LMB")
	assert_eq(hud._skill.caption.text, "Strike")
	assert_true(hud._power.visible)
	assert_eq(hud._power.key.text, "F")
	assert_eq(hud._power.caption.text, HunterPower.TITLES[hud._local_player.looks.outfit_index])
	assert_eq(hud._team.get_child_count(), 0)
	assert_string_contains(hud._counter.text, "1 caught")
	assert_string_contains(hud._counter.text, "2 left")
	GameState.portal_active = true
	GameState.record_escape(-3)
	hud._process(0.1)
	assert_string_contains(hud._counter.text, "1 escaped")
	assert_eq(hud._objective.text, "Guard the portal")

func test_hider_sees_remaining_time_ritual_progress_and_the_portal_transition() -> void:
	var hud := _start_round(-2)
	assert_eq(hud._clock.text, "0:12")
	assert_eq(hud._stance.key.text, "C")
	assert_eq(hud._stance.caption.text, "Crouch")
	GameState.advance_round(GameState.HIDING_SECONDS)
	GameState.set_shrine_progress(2, 3)
	hud._process(0.1)
	assert_eq(hud._clock.text, "3:00")
	assert_eq(hud._progress.text, "2/3")
	assert_true(hud._ritual_meter.visible)
	GameState.advance_round(GameState.HUNT_SECONDS - 29.1)
	GameState.portal_active = true
	hud._process(0.1)
	assert_eq(hud._clock.text, "0:30")
	assert_eq(hud._clock.self_modulate, CastleTheme.DANGER)
	assert_eq(hud._objective.text, "Reach the portal")
	assert_false(hud._progress.visible)
	assert_false(hud._ritual_meter.visible)

func test_a_concealed_hider_is_shown_their_own_status_then_spectator_controls() -> void:
	var hud := _start_round(-2)
	var hider := hud._local_player
	hider.is_crouching = true
	hider.is_concealed = true
	hud._process(0.1)
	assert_eq(hud._context.text, "Concealed")
	GameState.advance_round(GameState.HIDING_SECONDS)
	hider.apply_kill()
	GameState.record_capture(hider.peer_id)
	hider.camera_utils.update(0.1)
	hud._process(0.1)
	assert_false(hud._supplies.visible)
	assert_false(hud._abilities.visible)
	assert_string_contains(hud._prompt.text, "Caught")
	assert_string_contains(hud._prompt.text, "←")
	assert_string_contains(hud._prompt.text, hider.camera_utils.watching.label.text)

func test_hiders_get_a_sight_warning_only_while_in_view() -> void:
	var hud := _start_round(-2)
	var hunter: CharacterBody3D = hud.world.player_container.get_child(1)
	var hider := hud._local_player
	GameState.advance_round(GameState.HIDING_SECONDS)
	for direction in [1.0, -1.0]:
		hider.position = hunter.position + hunter.model.global_basis.z * 3.0 * direction
		hunter.sight._physics_process(0.016)
		hud._process(0.1)
		assert_eq(hud._context.text == "Spotted", direction > 0)
		assert_eq(hud._eye.visible, direction > 0)
		assert_false(hud._hidden_eye.visible)

func test_depleted_vessel_clears_the_interaction_hint_without_removing_the_prop() -> void:
	var hud := _start_round(-2)
	GameState.advance_round(GameState.HIDING_SECONDS)
	var pile := preload("res://scenes/pile/scene.tscn").instantiate()
	hud.world.add_child(pile)
	var receiver := pile.get_node("Receiver")
	receiver.current_amount = 1
	hud._local_player.closest_item = receiver
	hud._process(0.1)
	assert_eq(hud._prompt.text, "Hold E  ·  Draw 1 ember")
	receiver.do_interact(true, {"caller": hud._local_player, "peer_id": 1})
	hud._process(0.1)
	assert_string_contains(hud._prompt.text, "Drawing embers")
	receiver.do_interact(false, {"caller": hud._local_player, "peer_id": 1, "amount": 1})
	assert_true(is_instance_valid(pile))
	hud._process(0.1)
	assert_false(hud._interact_key.visible)
	assert_false(hud._prompt.visible)

func test_hider_prompts_follow_embers_and_ritual_progress_and_hide_during_cinematics() -> void:
	var hud := _start_round(-2)
	assert_eq(hud._team.get_child_count(), 2)
	var floor_body := StaticBody3D.new()
	var floor_collision := CollisionShape3D.new()
	floor_collision.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(floor_collision)
	hud.world.add_child(floor_body)
	var shrine := STATION.instantiate() as RitualArtwork
	hud.world.add_child(shrine)
	var receiver := shrine.get_node("Receiver") as RitualStation
	await get_tree().physics_frame
	var player := hud._local_player
	player.position = Vector3(1.5, 0.01, 0)
	player.velocity = Vector3.DOWN * 5
	player.move_and_slide()
	assert_true(player.is_on_floor())
	player.closest_item = receiver
	hud._process(0.1)
	assert_string_contains(hud._prompt.text, "Gather 3 embers")
	assert_eq(hud._skill.key.text, "F")
	assert_eq(hud._skill.caption.text, "Roll")
	player.inventory.add_item(CharacterInventory.InventoryItem.WOOD, 3)
	hud._process(0.1)
	assert_string_contains(hud._prompt.text, receiver.interaction_prompt())
	player.inventory.remove_item(CharacterInventory.InventoryItem.WOOD, 3)
	receiver.current_amount = receiver.required_amount_per_use
	player.stamina = 0.0
	player.ability_cooldown_timer.start()
	hud._process(0.1)
	assert_eq(hud._skill.caption.text, "Ritual")
	assert_eq(hud._skill.key.text, "←↑↓→")
	assert_eq(hud._skill.key.self_modulate, Color.WHITE)
	assert_string_contains(hud._prompt.text, receiver.skill_prompt())
	assert_false(hud._prompt.text.contains("Offer"))
	player.closest_item = null
	player.ability_cooldown_timer.stop()
	hud._process(0.1)
	assert_eq(hud._skill.caption.text, "Roll")
	assert_eq(hud._skill.key.self_modulate, CastleTheme.DANGER)
	GameState.portal_cinematic_active = true
	hud._process(0.1)
	assert_false(hud._play.visible)
