extends GutTest

const PLAYER := preload("res://scenes/player/scene.tscn")
const STEP := 1.0 / 60.0

var arena: Node3D
var hunter: CharacterBody3D
var hider: CharacterBody3D
var _original_state: GameState.State

func before_each() -> void:
	_original_state = GameState.game_state
	GameState.reset(GameState.State.STARTED)
	GameState.hunter_peer_id = 1
	GameState.participant_peer_ids = [1, -3]
	arena = Node3D.new()
	add_child_autofree(arena)
	_box(Vector3(0, -0.5, 0), Vector3(80, 1, 80))
	hunter = _actor(1, Vector3.ZERO)
	hider = _actor(-3, Vector3(0, 0, 5))
	await _step(3)

func after_each() -> void:
	Input.action_release("crouch")
	GameState.reset(_original_state)

func _actor(peer_id: int, location: Vector3) -> CharacterBody3D:
	var player := PLAYER.instantiate()
	player._on_before_spawn({"peer_id": peer_id, "position": location, "is_bot": peer_id != 1})
	arena.add_child(player)
	player.set_physics_process(false)
	player.camera_utils.camera_yaw_offset = 0.0
	return player

func _box(center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = center
	arena.add_child(body)
	return body

func _step(count: int, crouch := false, direction := Vector2.ZERO) -> void:
	for index in count:
		await get_tree().physics_frame
		hider.forces.handle(STEP)
		hider.movement._apply_movement(STEP, direction, true, crouch)
		hider.pose.face_focus(STEP)
		hider.move_and_slide()
		hider.movement.finish_physics(STEP)

func test_barrel_occludes_a_crouching_player_and_label_until_they_step_clear() -> void:
	_box(Vector3(0, 0.55, 3.9), Vector3(1.05, 1.1, 1.05))
	await _step(2)
	assert_true(hunter.can_see_hider(hider))
	assert_true(hider.label.is_visible_in_tree())
	await _step(5, true)
	assert_true(hider.is_concealed)
	assert_false(hunter.can_see_hider(hider))
	assert_false(hider.model.is_visible_in_tree())
	assert_false(hider.label.is_visible_in_tree())
	await _step(43, true, Vector2.RIGHT)
	assert_true(hider.is_crouching)
	assert_false(hider.is_concealed)
	assert_true(hunter.can_see_hider(hider))
	assert_true(hider.model.is_visible_in_tree())
	assert_true(hider.label.is_visible_in_tree())
	assert_lt(hider.velocity.x, hider.base_move_speed * 0.5)
	assert_eq(hider.stamina, float(hider.max_stamina))

func test_facing_range_walls_and_hiding_grace_bound_hunter_vision_and_capture() -> void:
	hider.position.z = 1.6
	assert_true(hunter.can_reach_attack(hider))
	hunter.model.rotation.y = PI * 0.5
	await _step(2)
	assert_false(hunter.can_see_hider(hider))
	assert_false(hunter.can_reach_attack(hider))
	assert_false(hider.label.is_visible_in_tree())
	hunter.model.rotation.y = 0.0
	var wall := _box(Vector3(0, 1.5, 0.8), Vector3(3, 3, 0.2))
	await _step(2)
	assert_false(hunter.can_see_hider(hider))
	assert_false(hider.model.is_visible_in_tree())
	wall.queue_free()
	hider.position.z = 25.0
	await _step(2)
	assert_false(hunter.can_see_hider(hider))
	hider.position.z = 1.6
	GameState.game_state = GameState.State.HIDING
	await _step(2)
	assert_false(hider.model.is_visible_in_tree())
	assert_false(hunter.can_see_hider(hider))

func test_crouch_has_a_physical_ceiling_and_can_spring_into_a_jump() -> void:
	Input.action_press("crouch")
	hider.movement.handle(STEP)
	hunter.movement.handle(STEP)
	assert_true(hider.is_crouching)
	assert_false(hunter.is_crouching)
	var ceiling := _box(Vector3(0, 1.75, 5), Vector3(4, 0.45, 4))
	await _step(3)
	assert_true(hider.is_crouching)
	assert_true(hider.regular_collider.disabled)
	assert_true(hider.dash_collider.disabled)
	var ray := PhysicsRayQueryParameters3D.create(Vector3(0, 3, 5), Vector3(0, 0, 5), 2)
	var contact: Dictionary = hider.space.intersect_ray(ray)
	assert_eq(contact.collider, hider)
	assert_between(contact.position.y, 1.0, 1.5)
	ceiling.queue_free()
	await _step(2, true)
	hider.movement.request_jump()
	await _step(1, true)
	assert_false(hider.is_crouching)
	assert_gt(hider.velocity.y, 5.0)

func test_rig_folds_with_planted_feet_and_capture_restores_the_original_skin() -> void:
	var skeleton := hider.model.get_node("Skeleton3D") as Skeleton3D
	var head := skeleton.find_bone("head")
	var toe := skeleton.find_bone("toes.l")
	var standing := skeleton.get_bone_global_pose(head).origin
	var toe_heights: Array[float] = []
	var sample := func() -> void: toe_heights.append(skeleton.get_bone_global_pose(toe).origin.y)
	skeleton.skeleton_updated.connect(sample)
	await _step(23, true)
	await skeleton.skeleton_updated
	skeleton.skeleton_updated.disconnect(sample)
	assert_gt(toe_heights.min(), 0.0)
	var lowered := skeleton.get_bone_global_pose(head).origin
	assert_lt(lowered.y, standing.y - 0.42)
	assert_gt(lowered.z, standing.z + 0.25)
	assert_between(skeleton.get_bone_global_pose(toe).origin.y, -0.01, 0.08)
	assert_gt(skeleton.get_bone_global_pose(skeleton.find_bone("handslot.l")).basis.x.y, 0.8)
	_assert_grip(skeleton, false, true)
	await get_tree().physics_frame
	_box(Vector3(0, 0.55, 3.9), Vector3(1.05, 1.1, 1.05))
	await _step(24, true)
	await skeleton.skeleton_updated
	assert_lt(skeleton.get_bone_global_pose(head).origin.y, lowered.y - 0.04)
	await get_tree().physics_frame
	var parts: Array[Node] = hider.hider_parts.find_children("*", "MeshInstance3D", true, false)
	var visible_parts := parts.filter(func(part: MeshInstance3D) -> bool: return part.visible)
	assert_gt(visible_parts.size(), 0)
	var mesh := visible_parts.front() as MeshInstance3D
	var original := mesh.get_active_material(0)
	hider.set_dead(true)
	assert_false(hunter.can_see_hider(hider))
	assert_false(hider.label.is_visible_in_tree())
	assert_ne(mesh.get_active_material(0), original)
	hider.set_dead(false)
	assert_eq(mesh.get_active_material(0), original)

func _assert_grip(skeleton: Skeleton3D, right: bool, shield: bool) -> void:
	var suffix := ".r" if right else ".l"
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone("hand" + suffix))
	var bone := skeleton.find_bone("handslot" + suffix)
	var slot := skeleton.get_bone_global_pose(bone)
	var axis := slot.basis.x if shield else slot.basis.y
	assert_lt(slot.origin.distance_to(hand * skeleton.get_bone_rest(bone).origin), 0.0001)
	assert_gt(axis.dot(-hand.basis.x if right else hand.basis.x), 0.9999)

func test_hunter_keeps_the_handle_in_the_palm_during_the_swing() -> void:
	var skeleton := hunter.model.get_node("Skeleton3D") as Skeleton3D
	hunter.play_action_animation(&"Attack")
	var swung := false
	for tick in 32:
		await skeleton.skeleton_updated
		_assert_grip(skeleton, true, false)
		swung = swung or skeleton.get_bone_global_pose(skeleton.find_bone("handslot.r")).basis.y.x > 0.65
		await get_tree().physics_frame
	assert_true(swung)

func test_wardrobe_pose_plants_both_feet_and_presents_role_specific_gear() -> void:
	var actor := preload("res://assets/models/Skeleton_Minion.glb").instantiate()
	arena.add_child(actor)
	var animation := actor.get_node("AnimationPlayer") as AnimationPlayer
	animation.play(&"Idle")
	var skeleton := actor.get_node("Rig/Skeleton3D") as Skeleton3D
	var pose := WardrobePose.new()
	skeleton.add_child(pose)
	for choice in NetworkManager.OUTFIT_COUNT * 2:
		pose.hunter = choice >= NetworkManager.OUTFIT_COUNT
		pose.outfit_index = choice % NetworkManager.OUTFIT_COUNT
		await skeleton.skeleton_updated
		var left := skeleton.get_bone_global_pose(skeleton.find_bone("handslot.l"))
		var right := skeleton.get_bone_global_pose(skeleton.find_bone("handslot.r"))
		var raised := right if pose.hunter else left
		var resting := left if pose.hunter else right
		assert_gt(raised.origin.y, resting.origin.y + 0.12)
		var shield: bool = not pose.hunter and CharacterLooks.ADVENTURERS[pose.outfit_index] == CharacterRig.DAWN_KNIGHT
		assert_gt(raised.basis.x.y if shield else raised.basis.y.y, 0.8)
		_assert_grip(skeleton, pose.hunter, shield)
		for foot in ["toes.l", "toes.r"]:
			assert_between(skeleton.get_bone_global_pose(skeleton.find_bone(foot)).origin.y, 0.0, 0.07)
		await get_tree().physics_frame

func test_client_crouch_and_standing_replicate_to_the_hunters_physics_world() -> void:
	var server := ENetMultiplayerPeer.new()
	server.set_bind_ip("127.0.0.1")
	assert_eq(server.create_server(0, 1), OK)
	var client := ENetMultiplayerPeer.new()
	assert_eq(client.create_client("127.0.0.1", server.host.get_local_port()), OK)
	var branches: Array[Node3D] = []
	for peer in [server, client]:
		var branch := Node3D.new()
		arena.add_child(branch)
		branches.append(branch)
		get_tree().set_multiplayer(SceneMultiplayer.new(), branch.get_path())
		branch.multiplayer.multiplayer_peer = peer
	assert_true(await wait_for_signal(branches[1].multiplayer.connected_to_server, 2.0))
	GameState.participant_peer_ids.append(client.get_unique_id())
	var copies: Array[CharacterBody3D] = []
	for branch in branches:
		var actor := Spawner._do_spawn({"entity": &"player", "data": {"peer_id": client.get_unique_id(), "position": Vector3(3, 0, 6)}}) as CharacterBody3D
		branch.add_child(actor)
		actor.set_physics_process(false)
		copies.append(actor)
	var replica := copies[0]
	var owner := copies[1]
	_box(Vector3(2.5, 0.55, 5), Vector3(1.0, 1.1, 1.0))
	await _step(3)
	assert_true(hunter.can_see_hider(replica))
	for crouch in [true, false]:
		for index in 60:
			await get_tree().physics_frame
			owner.forces.handle(STEP)
			owner.movement._apply_movement(STEP, Vector2.ZERO, false, crouch)
			owner.move_and_slide()
			owner.movement.finish_physics(STEP)
			if replica.is_crouching == crouch:
				break
		assert_eq(replica.is_crouching, crouch)
		assert_eq(hunter.can_see_hider(replica), not crouch)
	for actor in copies:
		actor.free()
	for branch in branches:
		branch.multiplayer.multiplayer_peer.close()
		get_tree().set_multiplayer(null, branch.get_path())
