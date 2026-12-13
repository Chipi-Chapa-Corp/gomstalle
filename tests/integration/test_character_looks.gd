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

func test_capture_can_be_interrupted_and_restarted_without_leaking_to_another_player() -> void:
	var player := _spawn(81)
	var other := _spawn(82)
	var coat := _costume(player, false)
	var neighbor := _costume(other, false)
	var original := coat.get_surface_override_material(0)
	player.set_dead(true)
	assert_eq(coat.get_surface_override_material(0), CharacterForces.GHOST)
	assert_eq(coat.get_instance_shader_parameter(&"capture_phase"), 0.0)
	assert_eq(neighbor.get_surface_override_material(0), original)
	player.set_dead(false)
	assert_eq(coat.get_surface_override_material(0), original)
	assert_eq(coat.get_instance_shader_parameter(&"capture_phase"), 1.0)
	player.set_dead(true)
	assert_eq(coat.get_instance_shader_parameter(&"capture_phase"), 0.0)
	await get_tree().create_timer(CharacterForces.CAPTURE_SECONDS + 0.1).timeout
	assert_eq(coat.get_instance_shader_parameter(&"capture_phase"), 1.0)
	player.set_dead(false)
	assert_eq(coat.get_surface_override_material(0), original)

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
			for outfit: MeshInstance3D in [model, costume]:
				assert_eq(outfit.get_instance_shader_parameter(&"hunter"), index if hunter else -1)
				assert_almost_eq(outfit.get_instance_shader_parameter(&"stature"), 1.19 if hunter else 1.0, 0.001)
				assert_eq(outfit.scale, Vector3.ONE)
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
			var error := 0.0
			var cape := 0.0
			var skirt := 0.0
			for point in points.size():
				var sample := Vector3(rest[point].x, drape[point].y, rest[point].y)
				error = maxf(error, points[point].distance_squared_to(sample))
				cape = maxf(cape, drape[point].x)
				skirt = minf(skirt, drape[point].x)
			assert_almost_eq(error, 0.0, 0.000001, "%s paint must stay attached while animated" % mesh.resource_name)
			assert_gt(cape, 0.0, "%s needs cape wind weights" % mesh.resource_name)
			assert_lt(skirt, 0.0, "%s needs separate skirt weights while crouching" % mesh.resource_name)

func test_hunter_attack_builds_to_impact_and_fades_after_the_swing() -> void:
	var player := _spawn(-2)
	var hunter := _costume(player, true)
	player.play_action_animation(&"Attack")
	var start: int = player._attack_started_msec
	var impact := CharacterActions.ATTACK_STARTUP
	var recovery: float = impact + player.attack_time
	var samples: Dictionary[float, float] = {
		0.0: 0.0, impact * 0.5: 0.5, impact: 1.0, recovery: 1.0, recovery + 0.19: 0.5, recovery + 0.4: 0.0
	}
	for moment in samples:
		player._attack_started_msec = start - roundi(moment * 1000)
		player.looks._update_shader()
		assert_almost_eq(hunter.get_instance_shader_parameter(&"flare"), samples[moment], 0.001)
	player._attack_started_msec = start - roundi(impact * 1000)
	player.is_stunned = true
	player.looks._update_shader()
	assert_eq(hunter.get_instance_shader_parameter(&"flare"), 0.0)

func test_hunter_expressions_animate_masks_and_cloth_without_moving_hands_or_props() -> void:
	var skin := preload("res://assets/outfits/wardrobe.res") as Skin
	for index in NetworkManager.OUTFIT_COUNT:
		var mesh := load(CharacterLooks.outfit_path(true, index)) as ArrayMesh
		var surface := mesh.surface_get_arrays(0)
		var joints: PackedInt32Array = surface[Mesh.ARRAY_BONES]
		var controls: PackedByteArray = surface[Mesh.ARRAY_CUSTOM0]
		var drape: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV]
		var affected: Dictionary[StringName, bool] = {}
		var expression := 0.0
		for point in drape.size():
			var offset := 8 * point
			var movement := Vector2(controls.decode_half(offset), controls.decode_half(offset + 2))
			if movement.is_zero_approx() and drape[point].x == 0.0:
				continue
			var bone := skin.get_bind_name(joints[point * 4])
			affected[bone] = true
			if bone == &"head":
				expression = maxf(expression, movement.length())
		for bone in affected:
			assert_has([&"head", &"spine", &"chest"], bone, mesh.resource_name)
		if mesh.resource_name in ["Frost Regent", "Harvest Fiend", "Plague Crow", "Veil Witch"]:
			assert_gt(expression, 0.01, mesh.resource_name)

func test_adventurer_blinks_close_the_eyes_and_leave_the_body_still() -> void:
	var skin := preload("res://assets/outfits/wardrobe.res") as Skin
	for index in NetworkManager.OUTFIT_COUNT:
		var mesh := load(CharacterLooks.outfit_path(false, index)) as ArrayMesh
		var surface := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = surface[Mesh.ARRAY_NORMAL]
		var tangents: PackedFloat32Array = surface[Mesh.ARRAY_TANGENT]
		var joints: PackedInt32Array = surface[Mesh.ARRAY_BONES]
		var features: PackedByteArray = surface[Mesh.ARRAY_CUSTOM0]
		var indices: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
		var closed := points.duplicate()
		var gaze := Rect2()
		var moving_bones: Dictionary[StringName, bool] = {}
		for point in points.size():
			var offset := 8 * point
			var blink := Vector2(features.decode_half(offset), features.decode_half(offset + 2))
			gaze = gaze.expand(Vector2(features.decode_half(offset + 4), features.decode_half(offset + 6)))
			if blink.is_zero_approx():
				continue
			var start := point * 4
			moving_bones[skin.get_bind_name(joints[start])] = true
			var tangent := Vector3(tangents[start], tangents[start + 1], tangents[start + 2])
			closed[point] += tangent * blink.x + normals[point] * blink.y
		assert_eq(moving_bones.keys(), [&"head"], mesh.resource_name)
		if mesh.resource_name != CharacterRig.DAWN_KNIGHT:
			assert_true(gaze.encloses(Rect2(-0.5, -0.5, 1, 1)), "%s must show the iris" % mesh.resource_name)
		var open_area := 0.0
		var closed_area := 0.0
		for offset in range(0, indices.size(), 3):
			var first := indices[offset]
			var second := indices[offset + 1]
			var third := indices[offset + 2]
			if points[first] == closed[first] and points[second] == closed[second] and points[third] == closed[third]:
				continue
			open_area += absf((points[second] - points[first]).cross(points[third] - points[first]).z)
			closed_area += absf((closed[second] - closed[first]).cross(closed[third] - closed[first]).z)
		assert_lt(closed_area, open_area * 0.4, "%s must visibly blink" % mesh.resource_name)

func test_local_outline_survives_role_and_appearance_changes() -> void:
	var player := _spawn(multiplayer.get_unique_id())
	for index in [0, 3]:
		NetworkManager.connected_players_metadata = [{"peer_id": player.peer_id, "name": "Sable", "outfit": index}]
		NetworkManager.peer_list_changed.emit(NetworkManager.connected_players_metadata)
		for hunter in [true, false]:
			var costume := _costume(player, hunter)
			assert_eq(costume.get_active_material(0).next_pass, player.wall_through_material_override)
			assert_true(player.hand.is_inside_tree())
