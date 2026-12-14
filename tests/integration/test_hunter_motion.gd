extends GutTest

func test_wardrobe_gestures_keep_their_footing_and_wrist_alignment() -> void:
	var actor := preload("res://assets/models/Skeleton_Minion.glb").instantiate()
	add_child_autofree(actor)
	var animation := actor.get_node("AnimationPlayer") as AnimationPlayer
	animation.play(&"Idle")
	var skeleton := actor.get_node("Rig/Skeleton3D") as Skeleton3D
	var rig := CharacterRig.new(skeleton)
	var pose := WardrobePose.new()
	skeleton.add_child(pose)
	pose.hunter = true
	for index in CharacterLooks.HUNTERS.size():
		pose.outfit_index = index
		var outfit: String = CharacterLooks.HUNTERS[index]
		var left := Vector3.ZERO
		var right := Vector3.ZERO
		var travel := 0.0
		var bend := 0.0
		var gesture := AABB()
		var grip := AABB()
		var tilt := AABB()
		for frame in 64:
			var time := frame * 0.1
			skeleton.reset_bone_poses()
			animation.seek(fmod(time, animation.current_animation_length), true)
			pose._time = time
			pose._process_modification_with_delta(0.0)
			var palm := skeleton.get_bone_global_pose(rig.left.grip).origin
			var handle := skeleton.get_bone_global_pose(rig.right.grip)
			var head := skeleton.get_bone_global_pose(rig.head).basis.y
			if frame == 0:
				left = skeleton.get_bone_global_pose(rig.left.foot).origin
				right = skeleton.get_bone_global_pose(rig.right.foot).origin
				gesture.position = palm
				grip.position = handle.origin
				tilt.position = head
			gesture = gesture.expand(palm)
			grip = grip.expand(handle.origin)
			tilt = tilt.expand(head)
			travel = maxf(travel, left.distance_to(skeleton.get_bone_global_pose(rig.left.foot).origin))
			travel = maxf(travel, right.distance_to(skeleton.get_bone_global_pose(rig.right.foot).origin))
			for limb in [rig.left, rig.right]:
				var arm := skeleton.get_bone_global_pose(limb.forearm)
				var hand := skeleton.get_bone_global_pose(limb.hand)
				bend = maxf(bend, arm.basis.y.angle_to(hand.basis.y))
		assert_lt(travel, 0.0001, outfit)
		assert_lt(bend, deg_to_rad(30.0), outfit)
		match outfit:
			"Horned Warden":
				assert_gt(grip.size.y, 0.1, "The heavy guard rises with the shoulders")
			"Bone Lord":
				assert_gt(gesture.size.y, 0.5, "The summoning hand sweeps upward")
			"Frost Regent":
				assert_lt(gesture.end.z, -0.3, "The free hand stays behind the back")
			"Harvest Fiend":
				assert_gt(tilt.size.x, 0.3, "The head snaps out of its crooked lean")
			"Plague Crow":
				assert_gt(grip.position.z, 0.5, "The lantern leads the hunched body")
			"Veil Witch":
				assert_gt(grip.size.x, 0.16, "The crescent sweeps from side to side")

func _hunter() -> CharacterBody3D:
	var player := preload("res://scenes/player/scene.tscn").instantiate() as CharacterBody3D
	player._on_before_spawn({"peer_id": -2, "position": Vector3.ZERO, "is_bot": true})
	add_child_autofree(player)
	player.set_physics_process(false)
	player.is_hunter = true
	player.playback.start("IW")
	return player

func test_hunters_move_differently_but_share_footwork_and_grips() -> void:
	var player := _hunter()
	var skeleton := player.model.get_node("Skeleton3D") as Skeleton3D
	var rig := CharacterRig.new(skeleton)
	for state in ["Idle", "Walk"]:
		if state == "Walk":
			player.anim_tree.set("parameters/IW/Walk/blend_position", Vector2.UP)
		player.anim_tree.advance(0.15)
		var heads: Array[Transform3D] = []
		var baseline: Array[Transform3D] = []
		for index in CharacterLooks.HUNTERS.size():
			player.looks.outfit_index = index
			skeleton.reset_bone_poses()
			player.anim_tree.advance(0.0)
			player.pose._process_modification_with_delta(0.0)
			var head := skeleton.get_bone_global_pose(rig.head)
			for other in heads:
				assert_false(head.is_equal_approx(other), state)
			heads.append(head)
			var fixed: Array[Transform3D] = []
			for limb in [rig.left, rig.right]:
				fixed.append(skeleton.get_bone_global_pose(limb.foot))
				for bone in [limb.wrist, limb.hand, limb.grip]:
					fixed.append(skeleton.get_bone_pose(bone))
			if index == 0:
				baseline = fixed
			else:
				assert_eq(fixed, baseline, state)

func test_strikes_have_distinct_paths_and_keep_the_same_running_feet_and_hitbox() -> void:
	var player := _hunter()
	var rig := CharacterRig.new(player.model.get_node("Skeleton3D"))
	var collider := player.attack_hitbox.get_child(0) as CollisionShape3D
	var hitbox := collider.global_transform
	player.anim_tree.set("parameters/IW/Walk/blend_position", Vector2.UP)
	player.anim_tree.advance(0.15)
	player.play_action_animation(&"Attack")
	var paths: Array[PackedVector3Array] = []
	paths.resize(CharacterLooks.HUNTERS.size())
	var previous := 0.0
	for phase in [0.0, 0.42, 0.83]:
		var elapsed: float = CharacterActions.ATTACK_STARTUP + phase * player.attack_time
		player._attack_started_msec = GameState.simulation_msec - roundi(elapsed * 1000)
		player.anim_tree.advance(elapsed - previous)
		previous = elapsed
		var feet: Array[Transform3D] = []
		for index in CharacterLooks.HUNTERS.size():
			player.looks.outfit_index = index
			rig.skeleton.reset_bone_poses()
			player.anim_tree.advance(0.0)
			player.pose._process_modification_with_delta(0.0)
			var handle := rig.skeleton.get_bone_global_pose(rig.right.grip)
			paths[index].append(handle.origin + handle.basis.y * 0.8)
			var stride: Array[Transform3D] = [rig.skeleton.get_bone_global_pose(rig.left.foot), rig.skeleton.get_bone_global_pose(rig.right.foot)]
			if index == 0:
				feet = stride
			else:
				assert_eq(stride, feet)
			assert_eq(collider.global_transform, hitbox)
	var kind := HunterPower.Kind
	assert_gt(paths[kind.WARDEN][0].y - paths[kind.WARDEN][2].y, 1.0, "Downward chop")
	assert_lt(paths[kind.LORD][1].y, paths[kind.LORD][2].y, "Upturned conducting arc")
	assert_gt(paths[kind.FROST][1].z - paths[kind.FROST][0].z, 0.5, "Forward thrust")
	assert_gt(paths[kind.HARVEST][0].x - paths[kind.HARVEST][2].x, 1.5, "Cross-body reap")
	assert_gt(paths[kind.CROW][2].x - paths[kind.CROW][0].x, 1.5, "Low wing sweep")
	assert_gt(paths[kind.WITCH][2].y - paths[kind.WITCH][0].y, 0.6, "Rising crescent")

func test_cast_gestures_move_both_arms_without_folding_the_wrist_and_settle_to_idle() -> void:
	var player := _hunter()
	var rig := CharacterRig.new(player.model.get_node("Skeleton3D"))
	var power: HunterPower = player.hunter_power
	player.anim_tree.advance(0.15)
	for index in CharacterLooks.HUNTERS.size():
		player.looks.outfit_index = index
		power.kind = index as HunterPower.Kind
		var resting: Array[Vector3] = []
		var travel := Vector2.ZERO
		var bend := 0.0
		for tick in range(-1, 69):
			power._cast_at = GameState.simulation_msec - (60000 if tick < 0 else roundi(tick * 1000.0 / 60.0))
			rig.skeleton.reset_bone_poses()
			player.anim_tree.advance(0.0)
			player.pose._process_modification_with_delta(0.0)
			for side in 2:
				var limb := rig.right if side else rig.left
				var hand := rig.skeleton.get_bone_global_pose(limb.grip).origin
				if tick == -1:
					resting.append(hand)
				elif tick == 68:
					assert_almost_eq(hand, resting[side], Vector3.ONE * 0.001)
				travel[side] = maxf(travel[side], resting[side].distance_to(hand))
			var forearm := rig.skeleton.get_bone_global_pose(rig.right.forearm)
			var palm := rig.skeleton.get_bone_global_pose(rig.right.hand)
			bend = maxf(bend, forearm.basis.y.angle_to(palm.basis.y))
		assert_gt(minf(travel.x, travel.y), 0.23, CharacterLooks.HUNTERS[index])
		assert_lt(bend, deg_to_rad(60.0), CharacterLooks.HUNTERS[index])
