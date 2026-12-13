extends GutTest

const PLAYER := preload("res://scenes/player/scene.tscn")
const PREVIEW := preload("res://assets/models/Skeleton_Minion.glb")

var _previous_peers: Array[Dictionary]

func before_each() -> void:
	_previous_peers = NetworkManager.connected_players_metadata
	NetworkManager.connected_players_metadata = []

func after_each() -> void:
	NetworkManager.connected_players_metadata = _previous_peers

func _spawn(peer_id: int) -> CharacterBody3D:
	var player := PLAYER.instantiate() as CharacterBody3D
	player._on_before_spawn({"peer_id": peer_id, "position": Vector3.ZERO, "is_bot": peer_id < 0})
	add_child_autofree(player)
	player.set_physics_process(false)
	return player

func _costume(player: CharacterBody3D, hunter: bool) -> MeshInstance3D:
	player.is_hunter = hunter
	player.looks.sync_skin()
	var model := player.model as Node3D
	var visible_meshes := model.find_children("*", "MeshInstance3D", true, false).filter(func(part: Node3D): return part.is_visible_in_tree())
	assert_eq(visible_meshes.size(), 1)
	return visible_meshes[0]

func test_every_menu_choice_matches_both_in_game_roles_after_peer_sync() -> void:
	var preview := PREVIEW.instantiate() as Node3D
	add_child_autofree(preview)
	var remote := _spawn(81)
	var seen: Dictionary[Mesh, bool] = {}
	for index in NetworkManager.OUTFIT_COUNT:
		NetworkManager.connected_players_metadata = [{"peer_id": 81, "name": "Vale", "outfit": index}]
		NetworkManager.peer_list_changed.emit(NetworkManager.connected_players_metadata)
		assert_eq(remote.looks.outfit_index, index)
		for hunter in [false, true]:
			var names := CharacterLooks.outfit_names(hunter)
			assert_eq(names.size(), NetworkManager.OUTFIT_COUNT)
			var model := CharacterLooks.dress_preview(preview, hunter, index)
			var costume := _costume(remote, hunter)
			assert_eq(model.mesh, costume.mesh)
			assert_eq(costume.mesh.resource_name, names[index])
			assert_false(seen.has(costume.mesh))
			seen[costume.mesh] = true
			assert_null(costume.get_active_material(0).next_pass)
			var skeleton := costume.get_node(costume.skeleton) as Skeleton3D
			assert_eq(skeleton, remote.model.get_node("Skeleton3D"))
			var vertices := costume.mesh.surface_get_arrays(0)
			var joints: PackedInt32Array = vertices[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = vertices[Mesh.ARRAY_WEIGHTS]
			var used: Dictionary[StringName, bool] = {}
			for element in joints.size():
				if weights[element] > 0.0:
					used[costume.skin.get_bind_name(joints[element])] = true
			for joint in used:
				assert_ne(skeleton.find_bone(joint), -1)
			for joint in [&"head", &"chest", &"spine", &"hand.l", &"hand.r", &"foot.l", &"foot.r"]:
				assert_true(used.has(joint), "%s must animate %s" % [names[index], joint])
	assert_eq(preview.find_children("*", "MeshInstance3D", true, false).size(), 1)

func test_bot_costumes_are_distinct_and_stable_across_respawns() -> void:
	var choices: Array[int] = []
	for peer_id in range(-2, -7, -1):
		var bot := _spawn(peer_id)
		assert_false(choices.has(bot.looks.outfit_index))
		choices.append(bot.looks.outfit_index)
		for hunter in [false, true]:
			var costume := _costume(bot, hunter)
			assert_null(costume.get_active_material(0).next_pass)
			assert_eq(costume.mesh.resource_name, CharacterLooks.outfit_names(hunter)[bot.looks.outfit_index])
	for peer_id in range(-6, -1):
		assert_eq(_spawn(peer_id).looks.outfit_index, choices[-peer_id - 2])

func test_every_baked_costume_fits_the_preview_and_keeps_its_paint_and_cloth_coordinates() -> void:
	for hunter in [false, true]:
		for index in NetworkManager.OUTFIT_COUNT:
			var mesh := load(CharacterLooks.outfit_path(hunter, index)) as ArrayMesh
			var bounds := mesh.get_aabb()
			assert_between(bounds.end.y, 1.8, 2.55, "%s must fit the wardrobe camera" % mesh.resource_name)
			var surface := mesh.surface_get_arrays(0)
			var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
			var drape: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV]
			var rest: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV2]
			var features: PackedByteArray = surface[Mesh.ARRAY_CUSTOM0]
			var error := 0.0
			var cape := 0.0
			var skirt := 0.0
			var animated_lids := false
			for point in points.size():
				var sample := Vector3(rest[point].x, drape[point].y, rest[point].y)
				error = maxf(error, points[point].distance_squared_to(sample))
				cape = maxf(cape, drape[point].x)
				skirt = minf(skirt, drape[point].x)
				if not hunter and not animated_lids:
					var offset := 8 * point
					var blink := Vector3(features.decode_half(offset), features.decode_half(offset + 2), features.decode_half(offset + 4))
					animated_lids = blink.length() > 0.02
			assert_almost_eq(error, 0.0, 0.000001, "%s paint must stay attached while animated" % mesh.resource_name)
			assert_gt(cape, 0.0, "%s needs cape wind weights" % mesh.resource_name)
			assert_lt(skirt, 0.0, "%s needs separate skirt weights while crouching" % mesh.resource_name)
			if not hunter:
				assert_true(animated_lids, "%s needs eyelid movement" % mesh.resource_name)

func test_local_outline_survives_role_and_appearance_changes() -> void:
	var player := _spawn(multiplayer.get_unique_id())
	for index in [0, 3]:
		NetworkManager.connected_players_metadata = [{"peer_id": player.peer_id, "name": "Sable", "outfit": index}]
		NetworkManager.peer_list_changed.emit(NetworkManager.connected_players_metadata)
		for hunter in [true, false]:
			var costume := _costume(player, hunter)
			assert_eq(costume.get_active_material(0).next_pass, player.wall_through_material_override)
			assert_true(player.hand.is_inside_tree())
