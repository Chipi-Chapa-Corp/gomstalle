extends GutTest

const PlayerScene := preload("res://scenes/player/scene.tscn")
const Player := preload("res://scenes/player/script.gd")

var _arena: Node3D
var _controller: BotsController
var _knight: Player
var _gnome: Player
var _ally: Player

func before_all() -> void:
	_arena = Node3D.new()
	add_child(_arena)
	_arena.add_child(BazaarMap.new())
	_arena.add_child(InteractablesController.new())
	_controller = BotsController.new()
	_arena.add_child(_controller)
	_knight = _actor(9001, true)
	_gnome = _actor(9002, false)
	_ally = _actor(9003, false)
	_controller.step_bots(0.1, [_knight], {})
	for frame in 30:
		await get_tree().physics_frame
		if _controller._routes.ready():
			break
	assert_true(_controller._routes.ready())

func after_all() -> void:
	_arena.free()

func _actor(peer_id: int, knight: bool) -> Player:
	var player: Player = PlayerScene.instantiate()
	player._on_before_spawn({"peer_id": peer_id, "is_bot": true, "is_hunter": knight})
	_arena.add_child(player)
	player.set_physics_process(false)
	return player

func before_each() -> void:
	_controller.reset_memory()
	for actor: Player in [_knight, _gnome, _ally]:
		actor.set_actor_state(&"free")
		actor.set_carrying_victim(-1)
		actor._clear_bot_latches()
		actor.body_yaw = 0.0
		actor.is_bot = true
		actor.teleport_to(Vector3.ZERO)

func test_replay_does_not_restore_memory_for_retiring_players() -> void:
	var retiring := _actor(9010, false)
	retiring.set_actor_state(&"caged")
	retiring.queue_free()
	_controller.step_bots(0.2, [retiring, _gnome], {})
	assert_false(_controller._bot_memory.has(retiring.peer_id))
	assert_eq(_controller._rescuer, -1)
	assert_eq(_controller._bot_memory[_gnome.peer_id].action, &"charge")

func test_both_roles_can_reach_objectives_on_all_three_levels() -> void:
	var routes := _controller._routes
	for knight in [false, true]:
		var origin := BazaarLayout.KNIGHT_SPAWNS[0] if knight else BazaarLayout.GNOME_SPAWNS[0]
		for stone in BazaarLayout.SUNSTONES:
			assert_true(is_finite(routes.distance(origin, stone.pos, knight)), stone.zone)
		assert_true(is_finite(routes.distance(origin, BazaarLayout.PEN_POS, knight)))
		assert_true(is_finite(routes.distance(BazaarLayout.PEN_POS, BazaarLayout.BURROW_POS, knight)))
		var cellar: Vector3 = BazaarLayout.SUNSTONES[3].pos
		var above := Vector3(cellar.x, 0.0, cellar.z)
		var walk := routes.distance(above, cellar, knight)
		assert_true(is_finite(walk) and walk > 8.0)

func test_runner_looks_into_the_forge_turn_while_climbing_the_last_steps() -> void:
	_gnome.position = Vector3(20.0, 2.5, -13.3)
	var progress := PackedFloat32Array([1.0, 0.0, 0.0, 1.0])
	_controller.step_bots(0.2, [_gnome], {"sunstone_progress": progress})
	assert_eq(_controller._bot_memory[_gnome.peer_id].goal, BazaarLayout.SUNSTONES[2].pos)
	assert_lt(_gnome._bot_move_dir.z, -0.75)
	assert_gt(-sin(_gnome._bot_look_yaw), _gnome._bot_move_dir.x + 0.05)

func test_wall_blocks_a_grab_and_does_not_refresh_last_sighting() -> void:
	_knight.position = Vector3(-21.0, 0.0, -3.0)
	_gnome.position = Vector3(-21.0, 0.0, -5.0)
	_gnome.is_bot = false
	_controller.step_bots(0.2, [_knight, _gnome], {})
	assert_true(_knight._bot_primary)
	var observed := _gnome.position
	_knight._clear_bot_latches()
	_knight.position = Vector3(-21.0, 0.0, -5.0)
	_gnome.position = Vector3(-21.0, 0.0, -7.0)
	_controller.step_bots(0.2, [_knight, _gnome], {})
	assert_false(_knight._bot_primary)
	assert_eq(_controller._bot_memory[_knight.peer_id].last_seen, observed)

func test_burrow_open_does_not_reveal_a_gnome_behind_the_knight() -> void:
	_knight.position = Vector3(-24.0, 0.0, 18.0)
	_gnome.position = Vector3(-24.0, 0.0, 23.0)
	_controller.step_bots(0.2, [_knight, _gnome], {"burrow_open": true})
	assert_eq(_controller._bot_memory[_knight.peer_id].action, &"guard")
	assert_false(_knight._bot_power)

func test_noise_leads_to_its_location_then_expires() -> void:
	_knight.position = Vector3(-21.0, 0.0, -5.0)
	_gnome.position = Vector3(-21.0, 0.0, -7.0)
	var ping := Vector3(-16.0, 0.0, -8.0)
	var state := {"noise_pings": [{"pos": ping, "remaining": 4.0}]}
	_controller.step_bots(0.2, [_knight, _gnome], state)
	assert_eq(_controller._bot_memory[_knight.peer_id].goal, ping)
	assert_false(_knight._bot_primary)
	_controller.step_bots(7.0, [_knight, _gnome], state)
	assert_ne(_controller._bot_memory[_knight.peer_id].goal, ping)

func test_only_active_friendly_reveals_guide_search_behind_walls() -> void:
	_knight.position = Vector3(-21.0, 0.0, -5.0)
	_gnome.position = Vector3(-21.0, 0.0, -7.0)
	var marker := {"viewer_role": "gnome", "target_peer_id": _gnome.peer_id, "remaining": 2.0}
	var state := {"reveals": [marker]}
	_controller.step_bots(0.2, [_knight, _gnome], state)
	var memory := _controller._bot_memory[_knight.peer_id]
	assert_false(memory.last_seen.is_finite())
	marker.viewer_role = "knight"
	_controller.step_bots(0.2, [_knight, _gnome], state)
	assert_eq(memory.action, &"search")
	assert_eq(memory.goal, _gnome.position)
	assert_false(_knight._bot_primary)
	var observed := _gnome.position
	marker.remaining = 0.0
	_gnome.position.z -= 1.0
	_controller.step_bots(0.2, [_knight, _gnome], state)
	assert_eq(memory.last_seen, observed)

func test_one_worker_visits_the_mouse_king_around_the_cask_barricade() -> void:
	_gnome.position = Vector3(-10.0, -3.5, 13.6)
	_ally.position = Vector3(-8.5, -3.5, 15.4)
	_controller.step_bots(0.2, [_gnome, _ally], {})
	assert_eq(_controller._bot_memory[_gnome.peer_id].action, &"mouse")
	assert_eq(_controller._bot_memory[_ally.peer_id].action, &"charge")
	var mouse: Vector3 = BazaarLayout.SIDE_NPCS["mouse_king"]["pos"]
	var path := _controller._routes.path(_gnome.position, mouse, false)
	assert_gt(path.size(), 2)
	var cask := BazaarLayout.CASK_BARRICADES[0]
	var bounds := AABB(cask["pos"] - cask["size"] * 0.5, cask["size"]).grow(0.20)
	for index in range(1, path.size()):
		assert_null(bounds.intersects_segment(path[index - 1], path[index]))

func test_nearby_gnome_can_untie_a_moving_carrier() -> void:
	_knight.position = Vector3(-19.0, 0.0, 20.0)
	_gnome.position = _knight.position + Vector3.BACK * 1.8
	_ally.set_actor_state(&"carried")
	_knight.set_carrying_victim(_ally.peer_id)
	_controller.step_bots(0.2, [_knight, _gnome, _ally], {})
	assert_true(_gnome._bot_interact)
	assert_true(_gnome._bot_move_dir.dot(Vector3.FORWARD) > 0.5)
	assert_true(_ally._bot_power)
	assert_eq(_controller._bot_memory[_knight.peer_id].goal, BazaarLayout.PEN_POS)

func test_last_wriggle_waits_until_clear_of_the_north_stair_wall() -> void:
	_knight.position = Vector3(0.692, -0.634, 2.884)
	_knight.body_yaw = -3.358
	_knight.velocity = Vector3(-1.8, 0.0, 4.0)
	_gnome.set_actor_state(&"carried")
	_knight.set_carrying_victim(_gnome.peer_id, 0.45)
	_controller.step_bots(0.2, [_knight, _gnome], {})
	assert_true(_gnome._bot_power)
	_gnome._clear_bot_latches()
	_knight.set_carrying_victim(_gnome.peer_id, 0.9)
	_controller.step_bots(0.2, [_knight, _gnome], {})
	assert_false(_gnome._bot_power)
	_knight.position = Vector3(0.4, -1.7, 4.1)
	_controller.step_bots(0.2, [_knight, _gnome], {})
	assert_true(_gnome._bot_power)

func test_a_stationary_knight_cannot_block_wriggling_by_backing_up_to_a_wall() -> void:
	_knight.is_bot = false
	_knight.position = Vector3(-21.0, 0.0, -5.0)
	_knight.body_yaw = PI
	_gnome.set_actor_state(&"carried")
	_knight.set_carrying_victim(_gnome.peer_id, 0.9)
	_controller.step_bots(0.2, [_knight, _gnome], {})
	assert_true(_gnome._bot_power)

func test_cage_rescue_keeps_one_worker_on_the_ritual() -> void:
	var prisoner := _actor(9004, false)
	prisoner.set_actor_state(&"caged")
	prisoner.position = BazaarLayout.PEN_POS
	_gnome.position = BazaarLayout.PEN_POS + Vector3.FORWARD * 3.04
	_ally.position = BazaarLayout.SUNSTONES[1].pos + Vector3.RIGHT * 2.0
	_controller.step_bots(0.2, [_gnome, _ally, prisoner], {})
	assert_eq(_controller._bot_memory[_gnome.peer_id].action, &"rescue")
	assert_true(_gnome._bot_interact)
	assert_eq(_controller._bot_memory[_ally.peer_id].action, &"charge")
	assert_true(_ally._bot_interact)
	prisoner.free()

func test_escaping_gnome_runs_for_the_exit_with_a_knight_in_pursuit() -> void:
	_gnome.position = Vector3(26.0, 0.0, 14.0)
	_knight.position = Vector3(26.0, 0.0, 10.0)
	_controller.step_bots(0.2, [_knight, _gnome], {"burrow_open": true})
	assert_true(_gnome._bot_sprint)
	assert_true(_gnome._bot_move_dir.z > 0.5)
	assert_true(_gnome._bot_snare)
	assert_false(_gnome._bot_interact)
