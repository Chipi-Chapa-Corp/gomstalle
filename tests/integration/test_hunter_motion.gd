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

func test_hunters_move_differently_but_share_footwork_grips_and_attacks() -> void:
	var player := preload("res://scenes/player/scene.tscn").instantiate() as CharacterBody3D
	player._on_before_spawn({"peer_id": -2, "position": Vector3.ZERO, "is_bot": true})
	add_child_autofree(player)
	player.set_physics_process(false)
	player.is_hunter = true
	player.playback.start("IW")
	var skeleton := player.model.get_node("Skeleton3D") as Skeleton3D
	var rig := CharacterRig.new(skeleton)
	for state in ["Idle", "Walk", "Attack"]:
		if state == "Walk":
			player.anim_tree.set("parameters/IW/Walk/blend_position", Vector2.UP)
		if state == "Attack":
			player.play_action_animation(&"Attack")
		player.anim_tree.advance(0.15)
		assert_eq(player.anim_tree.get("parameters/IW/Attack_OS/active"), state == "Attack")
		var heads: Array[Transform3D] = []
		var baseline: Array[Transform3D] = []
		for index in CharacterLooks.HUNTERS.size():
			player.looks.outfit_index = index
			skeleton.reset_bone_poses()
			player.anim_tree.advance(0.0)
			player.pose._process_modification_with_delta(0.0)
			var head := skeleton.get_bone_global_pose(rig.head)
			if state != "Attack":
				for other in heads:
					assert_false(head.is_equal_approx(other), state)
				heads.append(head)
			var fixed: Array[Transform3D] = []
			for limb in [rig.left, rig.right]:
				fixed.append(skeleton.get_bone_global_pose(limb.foot))
				for bone in [limb.wrist, limb.hand, limb.grip]:
					fixed.append(skeleton.get_bone_pose(bone))
				if state == "Attack":
					fixed.append(skeleton.get_bone_global_pose(limb.grip))
					fixed.append(head)
			if index == 0:
				baseline = fixed
			else:
				assert_eq(fixed, baseline, state)
