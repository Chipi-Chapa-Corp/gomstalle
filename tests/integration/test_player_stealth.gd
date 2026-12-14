extends GutTest

const PLAYER := preload("res://scenes/player/scene.tscn")
const STEP := 1.0 / 60.0

var arena: Node3D
var hunter: CharacterBody3D
var hider: CharacterBody3D
var _original_state: GameState.State
var _original_simulation_seconds: float

func before_each() -> void:
	_original_state = GameState.game_state
	_original_simulation_seconds = GameState._simulation_seconds
	GameState._simulation_seconds = 0.0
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
	GameState._simulation_seconds = _original_simulation_seconds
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

func test_icefall_is_interruptible_without_refunding_the_cast_and_walls_stop_it() -> void:
	hunter.looks.outfit_index = HunterPower.Kind.FROST
	var power: HunterPower = hunter.hunter_power
	hider.hunter_power.request_cast()
	assert_eq(hider.hunter_power.cooldown, 0.0)
	power.request_cast()
	assert_gt(power.cooldown, 0.0)
	assert_eq(hider.hunter_power.status, -1)
	hunter.is_stunned = true
	await _step(2)
	hunter.is_stunned = false
	GameState._simulation_seconds += 0.6
	power.request_cast()
	await _step(2)
	assert_eq(hider.hunter_power.status, -1)
	assert_gt(power.cast_age, 0.5)
	var wall := _box(Vector3(0, 1, 2), Vector3(4, 2, 0.3))
	await _step(2)
	GameState._simulation_seconds += power.cooldown + 0.1
	power.request_cast()
	GameState._simulation_seconds += 0.6
	await _step(2)
	assert_eq(hider.hunter_power.status, -1)
	wall.queue_free()
	await _step(2)
	GameState._simulation_seconds += power.cooldown + 0.1
	power.request_cast()
	GameState._simulation_seconds += 0.6
	await _step(2)
	assert_eq(hider.hunter_power.status, HunterPower.Kind.FROST)
	assert_lt(hider.hunter_power.speed_scale, 0.2)
	GameState._simulation_seconds += 2.0
	await _step(2)
	assert_eq(hider.hunter_power.speed_scale, 1.0)

func test_cast_counterplay_and_distinct_hunter_rushes() -> void:
	var power: HunterPower = hunter.hunter_power
	var rates: Array[float] = []
	for kind in [HunterPower.Kind.WARDEN, HunterPower.Kind.CROW]:
		hunter.looks.outfit_index = kind
		power.request_cast()
		rates.append(power.rush_velocity.length())
		GameState._simulation_seconds += power.cooldown + 0.1
		assert_eq(power.rush_velocity, Vector3.ZERO)
	assert_gt(rates[0], hunter.run_move_speed)
	assert_gt(rates[1], rates[0])
	hunter.looks.outfit_index = HunterPower.Kind.LORD
	power.request_cast()
	await _step(3, true)
	assert_true(hider.is_crouching)
	GameState._simulation_seconds += 0.6
	await _step(2, true)
	assert_eq(hider.hunter_power.status, -1)
	for kind in [HunterPower.Kind.LORD, HunterPower.Kind.HARVEST, HunterPower.Kind.WITCH]:
		await _step(3)
		hunter.looks.outfit_index = kind
		GameState._simulation_seconds += power.cooldown + 0.1
		power.request_cast()
		GameState._simulation_seconds += 0.8
		await _step(2)
		assert_eq(hider.hunter_power.status, kind)
		assert_lt(hider.hunter_power.speed_scale, 1.0)
	assert_lt(hider.stamina, 30.0)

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

func test_free_hand_plants_on_the_barrel_and_rotated_crate_even_in_plain_sight() -> void:
	var stores := preload("res://assets/castle/cover/stores.scn").instantiate()
	add_child_autofree(stores)
	var skeleton := hider.model.get_node("Skeleton3D") as Skeleton3D
	var hand := skeleton.find_bone("handslot.r")
	var shoulder := skeleton.find_bone("upperarm.r")
	var head := skeleton.find_bone("head")
	var obstacles := stores.get_node("Cartography").find_children("*", "CollisionShape3D")
	assert_eq(obstacles.size(), 2)
	for obstacle: CollisionShape3D in obstacles:
		var shape := obstacle.shape
		var barrel := shape is CylinderShape3D
		var normal := obstacle.global_basis.x if barrel else obstacle.global_basis.z
		var tangent := normal.cross(Vector3.UP)
		var width: float = shape.radius if barrel else shape.size.z * 0.5
		var height: float = obstacle.global_position.y + (shape.height if barrel else shape.size.y) * 0.5
		hider.global_position = obstacle.global_position * Vector3(1, 0, 1) + normal * (width + 0.51)
		hunter.global_position = hider.global_position + normal * 4.0
		hunter.model.rotation.y = atan2(-normal.x, -normal.z)
		await _step(3)
		await skeleton.skeleton_updated
		await _step(26, true)
		await skeleton.skeleton_updated
		var contact := skeleton.global_transform * skeleton.get_bone_global_pose(hand)
		_assert_finger_contacts(skeleton, obstacle)
		var tip := contact * Vector3(0.116, 0.0, -0.0625)
		var radial := (tip - obstacle.global_position) * Vector3(1, 0, 1)
		assert_almost_eq(tip.y, height, 0.032)
		if barrel:
			assert_between(radial.length(), width * 0.55, width * 0.79)
		else:
			assert_between(width - radial.dot(normal), 0.015, 0.09)
		var raised := skeleton.get_bone_global_pose(shoulder).origin.y
		await _step(16, true)
		await skeleton.skeleton_updated
		assert_lt(skeleton.get_bone_global_pose(shoulder).origin.y, raised - 0.09)
		var facing := skeleton.get_bone_global_pose(head).basis.z
		await _step(23, true)
		await skeleton.skeleton_updated
		assert_gt(facing.angle_to(skeleton.get_bone_global_pose(head).basis.z), 0.5)
		assert_false(hider.is_concealed)
		assert_true(hunter.can_see_hider(hider))
		var start := hider.global_position
		await _step(6, true, Vector2(tangent.x, tangent.z))
		await skeleton.skeleton_updated
		var planted := skeleton.global_transform * skeleton.get_bone_global_pose(hand)
		assert_gt(hider.global_position.distance_to(start), 0.10)
		assert_lt(planted.origin.distance_to(contact.origin), 0.001)
		assert_gt(planted.basis.x.dot(contact.basis.x), 0.999)
		_assert_finger_contacts(skeleton, obstacle)
		_assert_grip(skeleton, false, true)
		await _step(25)
		await skeleton.skeleton_updated
		assert_gt(skeleton.to_global(skeleton.get_bone_global_pose(hand).origin).distance_to(contact.origin), 0.28)
		assert_eq(hider.hider_parts.get_node("Outfit").get_instance_shader_parameter(&"finger_flex"), Vector4.ZERO)
		hider.global_position = start
		hider.model.rotation.y = atan2(normal.x, normal.z)
		await _step(11, true)
		await skeleton.skeleton_updated
		var wrist := skeleton.find_bone("wrist.r")
		var reaching := skeleton.to_global(skeleton.get_bone_global_pose(wrist).origin)
		await _step(1)
		await skeleton.skeleton_updated
		assert_lt(skeleton.to_global(skeleton.get_bone_global_pose(wrist).origin).distance_to(reaching), 0.15)
		await _step(24)

func _assert_finger_contacts(skeleton: Skeleton3D, obstacle: CollisionShape3D) -> void:
	var prop := obstacle.get_parent().get_node("Freight") as MeshInstance3D
	var top := prop.mesh.generate_triangle_mesh()
	var costume := hider.hider_parts.get_node("Outfit") as MeshInstance3D
	var curl: Vector4 = costume.get_instance_shader_parameter(&"finger_flex")
	var hand := skeleton.get_bone_global_pose(skeleton.find_bone("hand.r"))
	var frame := prop.global_transform.affine_inverse() * skeleton.global_transform * hand
	var arrays := costume.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var gaps := Vector4.ONE
	for index in points.size():
		var point := points[index]
		var bind := bones[index * 4]
		if point.x > -0.935 or costume.skin.get_bind_name(bind) != &"hand.r":
			continue
		var digit := floori(1.96 - point.z * 20.0)
		var pad := frame * (costume.skin.get_bind_pose(bind) * point) + Vector3.UP * curl[digit] * smoothstep(0.934, 0.955, -point.x)
		var hit := top.intersect_segment(pad + Vector3.UP * 0.07, pad - Vector3.UP * 0.07)
		if hit:
			gaps[digit] = minf(gaps[digit], pad.y - hit.position.y)
	for digit in 4:
		assert_almost_eq(gaps[digit], 0.0, 0.0005, "%s finger %d" % [obstacle.shape.get_class(), digit])

func test_removing_a_player_mid_grip_stops_contact_and_focus_updates() -> void:
	var stores := Node3D.new()
	stores.name = "CastleCover"
	add_child_autofree(stores)
	_box(Vector3(0, 0.5, 4), Vector3.ONE).reparent(stores)
	var cover := preload("res://scenes/player/cover_pose.gd").new()
	var rig := CharacterRig.new(hider.model.get_node("Skeleton3D"))
	cover.advance(hider, true, 0.0, 0.5)
	assert_eq(cover.weight, 1.0)
	hider.task_focus = hunter
	var yaw: float = hider.model.rotation.y
	var wrist := rig.skeleton.get_bone_pose_rotation(rig.right.wrist)
	arena.remove_child(hider)
	hider.pose.face_focus(STEP)
	cover.advance(hider, false, 0.0, 0.5)
	cover.plant(rig)
	assert_eq(hider.model.rotation.y, yaw)
	assert_eq(cover.weight, 1.0)
	assert_eq(rig.skeleton.get_bone_pose_rotation(rig.right.wrist), wrist)
	hider.free()

func test_arm_reach_respects_bone_lengths_even_when_the_elbow_pole_is_aligned() -> void:
	var skeleton := hider.model.get_node("Skeleton3D") as Skeleton3D
	var rig := CharacterRig.new(skeleton)
	for side: CharacterRig.Limbs in [rig.left, rig.right]:
		var shoulder := skeleton.get_bone_global_pose(side.arm).origin
		var upper := skeleton.get_bone_rest(side.forearm).origin.length()
		var lower := skeleton.get_bone_rest(side.wrist).origin.length()
		for distance: float in [0.0, 0.26, 0.85]:
			rig.reach(side, shoulder + Vector3.DOWN * distance, Vector3.DOWN, Basis.IDENTITY)
			var wrist := skeleton.get_bone_global_pose(side.wrist)
			var elbow := skeleton.get_bone_global_pose(side.forearm).origin
			assert_almost_eq(shoulder.distance_to(elbow), upper, 0.0001)
			assert_almost_eq(elbow.distance_to(wrist.origin), lower, 0.0001)
			assert_almost_eq(shoulder.distance_to(wrist.origin), clampf(distance, absf(upper - lower), upper + lower), 0.0001)
			assert_true(wrist.basis.is_equal_approx(Basis.IDENTITY))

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
	var grip := skeleton.find_bone("handslot.r")
	var reach := Vector3.UP * 0.8
	var start := skeleton.get_bone_global_pose(grip) * reach
	hunter.play_action_animation(&"Attack")
	var travel := 0.0
	for tick in 32:
		await skeleton.skeleton_updated
		_assert_grip(skeleton, true, false)
		travel = maxf(travel, start.distance_to(skeleton.get_bone_global_pose(grip) * reach))
		await get_tree().physics_frame
	assert_gt(travel, 0.75)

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
		var outfit := CharacterLooks.outfit_names(pose.hunter)[pose.outfit_index]
		var shield := outfit == CharacterRig.DAWN_KNIGHT
		var grip := right if pose.hunter else left
		match outfit:
			"Horned Warden":
				var support := right.affine_inverse() * left.origin
				assert_between(support.y, 0.25, 0.45)
				assert_lt(Vector2(support.x, support.z).length(), 0.04)
			"Moss Rogue":
				assert_lt(left.basis.y.x, -0.75)
				assert_gt(left.origin.z, 0.4)
			_:
				assert_gt(grip.basis.x.y if shield else grip.basis.y.y, 0.8)
		if not pose.hunter and outfit != "Moss Rogue":
			assert_gt(left.origin.y, right.origin.y + 0.12)
		if outfit == "Star Mage":
			assert_gt(left.basis.y.z, 0.0)
		if shield:
			assert_gt(left.basis.z.z, 0.6)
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
