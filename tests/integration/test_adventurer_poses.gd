extends GutTest

const PLAYER := preload("res://scenes/player/scene.tscn")
const GUEST := preload("res://theme/castle/gathering_pose.gd")
const STEP := 1.0 / 30.0

func test_cover_keeps_the_head_over_the_body_and_the_grip_still_through_a_look() -> void:
	var stores := preload("res://assets/castle/cover/stores.scn").instantiate()
	add_child_autofree(stores)
	var players := Node3D.new()
	add_child_autofree(players)
	var barrel: CollisionShape3D
	for shape: CollisionShape3D in stores.get_node("Cartography").find_children("*", "CollisionShape3D"):
		if shape.shape is CylinderShape3D:
			barrel = shape
	var normal := barrel.global_basis.x
	var start: Vector3 = barrel.global_position * Vector3(1, 0, 1) + normal * (barrel.shape.radius + 0.51)
	for index in CharacterLooks.ADVENTURERS.size():
		var player := PLAYER.instantiate()
		player._on_before_spawn({"peer_id": -index - 1, "position": start, "is_bot": true})
		players.add_child(player)
		player.set_physics_process(false)
		player.model.rotation.y = Vector3.BACK.signed_angle_to(normal.cross(Vector3.UP), Vector3.UP)
		player.playback.start("IW")
		player.is_crouching = true
		var rig := CharacterRig.new(player.model.get_node("Skeleton3D"))
		var skeleton := rig.skeleton
		var outfit: String = CharacterLooks.ADVENTURERS[index]
		var contact := Vector3.ZERO
		var previous := Vector3.ZERO
		var drift := 0.0
		var speed := 0.0
		var lead := 0.0
		var yaw: Array[float] = []
		for frame in 270:
			skeleton.reset_bone_poses()
			player.anim_tree.advance(STEP)
			player.pose._process_modification_with_delta(STEP)
			if frame < 15:
				continue
			var hand := skeleton.get_bone_global_pose(rig.right.grip).origin
			var head := skeleton.get_bone_global_pose(rig.head)
			if frame == 15:
				contact = hand
				previous = head.basis.z
			drift = maxf(drift, contact.distance_to(hand))
			speed = maxf(speed, previous.angle_to(head.basis.z) / STEP)
			lead = maxf(lead, head.origin.z - skeleton.get_bone_global_pose(rig.hips).origin.z)
			previous = head.basis.z
			if frame >= 45:
				yaw.append(atan2(previous.x, previous.z))
		assert_lt(drift, 0.001, outfit)
		assert_lt(speed, deg_to_rad(100), outfit)
		assert_lt(lead, 0.32, outfit)
		if outfit == "Bear Barbarian":
			assert_lt(yaw.max() - yaw.min(), deg_to_rad(5))
		if outfit == "Moss Rogue":
			assert_gt(yaw.max() - yaw.min(), deg_to_rad(25))
		player.free()

func test_gathering_keeps_the_free_hand_clear_of_the_face_through_gestures_and_hover() -> void:
	var actor := preload("res://assets/models/Skeleton_Minion.glb").instantiate()
	add_child_autofree(actor)
	var animation := actor.get_node("AnimationPlayer") as AnimationPlayer
	animation.play(&"Idle")
	var skeleton := actor.get_node("Rig/Skeleton3D") as Skeleton3D
	var pose := GUEST.new(0, 0.61)
	skeleton.add_child(pose)
	var rig := CharacterRig.new(skeleton)
	for index in CharacterLooks.ADVENTURERS.size():
		var mesh := CharacterLooks.dress_preview(actor, false, index)
		var face := _vertices(mesh, &"head")
		var glove := _vertices(mesh, &"hand.r")
		pose.outfit_index = index
		pose.welcome(index + 1)
		var clearance := INF
		for frame in 48:
			skeleton.reset_bone_poses()
			animation.seek(fmod(frame * 0.1, animation.current_animation_length), true)
			if frame == 10:
				pose.consider()
			pose.attention = frame >= 24 and frame < 33
			pose._process_modification_with_delta(0.1)
			var head := skeleton.get_bone_global_pose(rig.head) * face
			var hand := skeleton.get_bone_global_pose(rig.right.hand) * glove
			var chin := INF
			var fingertips := -INF
			for point in head:
				chin = minf(chin, point.y)
			for point in hand:
				fingertips = maxf(fingertips, point.y)
			clearance = minf(clearance, chin - fingertips)
		assert_gt(clearance, 0.04, CharacterLooks.ADVENTURERS[index])

func _vertices(mesh: MeshInstance3D, bone: StringName) -> PackedVector3Array:
	var surface := mesh.mesh.surface_get_arrays(0)
	var indices: PackedInt32Array = surface[Mesh.ARRAY_BONES]
	var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var points := PackedVector3Array()
	for bind in mesh.skin.get_bind_count():
		if mesh.skin.get_bind_name(bind) != bone:
			continue
		var rest := mesh.skin.get_bind_pose(bind)
		for index in vertices.size():
			if indices[index * 4] == bind:
				points.append(rest * vertices[index])
	assert_false(points.is_empty(), bone)
	return points
