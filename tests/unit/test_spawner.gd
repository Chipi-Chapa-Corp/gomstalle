extends GutTest

const SpawnerScript = preload("res://globals/Spawner.gd")

var _created_nodes: Array[Node] = []

func after_each() -> void:
	for node in _created_nodes:
		if is_instance_valid(node):
			node.free()
	_created_nodes.clear()

func test_do_spawn_player_calls_before_spawn() -> void:
	var spawner := SpawnerScript.new()
	_created_nodes.append(spawner)
	add_child(spawner)
	var data := {
		"entity": "player",
		"data": {
			"peer_id": 7,
			"position": Vector3(1, 2, 3),
		},
	}

	var entity = spawner._do_spawn(data)
	_created_nodes.append(entity)
	assert_not_null(entity, "Spawner should instantiate entity")
	assert_eq(entity.position, Vector3(1, 2, 3), "Spawn data should set position")
	assert_eq(entity.peer_id, 7, "Spawn data should set peer id")
	assert_eq(entity.name, "7", "Spawned node should be named by peer id for branch-local lookup")

func test_do_spawn_without_before_spawn_is_safe() -> void:
	var spawner := SpawnerScript.new()
	_created_nodes.append(spawner)
	add_child(spawner)
	var dummy := Node3D.new()
	_created_nodes.append(dummy)
	var packed := PackedScene.new()
	packed.pack(dummy)
	spawner.scenes["dummy"] = packed

	var entity = spawner._do_spawn({"entity": "dummy", "data": {}})
	_created_nodes.append(entity)
	assert_not_null(entity, "Spawner should instantiate dummy entity")

func test_set_path_updates_spawner() -> void:
	var spawner := SpawnerScript.new()
	_created_nodes.append(spawner)
	add_child(spawner)
	var path := NodePath(".")
	spawner.set_path(path)
	assert_eq(spawner.SpawnerNode.spawn_path, path, "set_path should update spawn_path")

func test_set_path_reparents_staged_nodes() -> void:
	var spawner := SpawnerScript.new()
	_created_nodes.append(spawner)
	add_child(spawner)
	var staged: CharacterBody3D = spawner._do_spawn({"entity": "player", "data": {"peer_id": 42, "is_hunter": false}})
	spawner._staging_container.add_child(staged)
	var target_container := Node.new()
	target_container.name = "PlayersContainer"
	add_child(target_container)
	_created_nodes.append(target_container)

	var first_rig: Node3D = staged.visual_root
	spawner.set_path(target_container.get_path())
	assert_eq(staged.get_parent(), target_container, "Staged node should reparent into target container")
	assert_eq(spawner._staging_container.get_child_count(), 0, "Staging container should be empty after reparent")

	assert_same(staged.visual_root, first_rig)
	assert_true(GameState.state_changed.is_connected(staged._on_game_state_changed))
	assert_true(GameState.match_phase_changed.is_connected(staged._on_match_phase_changed))
	var hunters := GameState.hunter_peer_ids
	var positions := GameState.start_positions
	GameState.hunter_peer_ids = [42]
	GameState.start_positions = {42: BazaarLayout.KNIGHT_SPAWNS[0]}
	GameState.state_changed.emit(GameState.State.STARTED)
	assert_true(staged.is_hunter)
	assert_eq(staged.global_position, BazaarLayout.KNIGHT_SPAWNS[0])
	GameState.hunter_peer_ids = [1]
	GameState.start_positions = {42: BazaarLayout.GNOME_SPAWNS[0]}
	GameState.state_changed.emit(GameState.State.STARTED)
	assert_false(staged.is_hunter)
	assert_eq(staged.global_position, BazaarLayout.GNOME_SPAWNS[0])
	GameState.hunter_peer_ids = hunters
	GameState.start_positions = positions
	await wait_process_frames(2)
