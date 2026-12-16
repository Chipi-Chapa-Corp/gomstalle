extends SceneTree

const Gnome := preload("gnome.gd")
const Sleeves := preload("sleeves.gd")
const TICK := 1.0 / 90.0
const Bone := Gnome.Bone
var failures := 0
var parts := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var lens := Camera3D.new()
	root.add_child(lens)
	var sleeves := Sleeves.new()
	lens.add_child(sleeves)
	for index in 5:
		var actor := Gnome.new()
		var twin := Gnome.new()
		root.add_child(actor)
		root.add_child(twin)
		actor.setup(index)
		twin.setup(index)
		var idle := twin.head.global_transform
		_expect(not actor.head.global_transform.is_equal_approx(idle), "matching outfits idle independently")
		for rate in [60, 90, 120]:
			_walk(actor, &"run", 3.45, rate)
			_walk(actor, &"run", 5.8, rate)
			_walk(actor, &"dash", 9.6, rate)
			_walk(actor, &"crouch", 1.72, rate)
		_expect(actor.head.global_position.y < idle.origin.y - 0.1, "sneak lowers head")
		for turn in [0.0, PI * 0.5, PI]:
			_settle(actor, turn)
		for action in [&"rescue", &"jump", &"cheer", &"carried"]:
			for frame in 90:
				actor.animate(TICK, 0.0, action, frame * TICK)
			for joint in actor.knuckles:
				if action == &"rescue":
					_expect(joint.global_position.z > actor.head.global_position.z + 0.12, "reach past face")
				if action == &"carried":
					_expect(joint.global_position.y > 0.4, "hand above sack")
			if action == &"jump":
				for boot in actor.boots:
					_expect(boot.global_position.y > 0.08, "jump tucks feet")
		_capture(actor)
		_untie(actor)
		_plant(actor, sleeves)
		_view(actor, sleeves)
		_expect(twin.head.global_transform == idle, "independent poses")
		actor.free()
		twin.free()
	lens.free()
	print("Dawn gnome failures: ", failures)
	quit(int(failures > 0))


func _capture(actor: Gnome) -> void:
	var widest := 0.0
	var kick := Vector2(INF, -INF)
	var knee := -INF
	for frame in 6 * 33:
		var phase := 0.55 + 0.44 * (frame % 33) / 32.0
		actor.animate(TICK, 0.0, &"carried", 0.0)
		actor.clench(phase)
		if phase >= 0.6 and phase < 0.9:
			for joint in actor.knuckles:
				var hand := actor.to_local(joint.global_position)
				widest = maxf(widest, absf(hand.x))
				_expect(hand.z > 0.12, "captured hands above the belt")
			for shin in actor.shins:
				knee = maxf(knee, actor.torso.to_local(shin.global_position).y)
			var stride := actor.boots[0].global_position.z - actor.boots[1].global_position.z
			kick = Vector2(minf(kick.x, stride), maxf(kick.y, stride))
	_expect(widest < 0.10, "captured arms tucked between fingers")
	_expect(knee < 0.0, "kicking knees stay below the belt")
	_expect(kick.x < -0.08 and kick.y > 0.04, "kicking legs trade places")


func _untie(actor: Gnome) -> void:
	actor.animate(1.0, 0.0, &"idle", 0.0)
	actor.rotation.y = 1.27
	var drift := Vector2.ZERO
	var last := Vector3.ZERO
	var release := 0.0
	for frame in 72:
		var progress := frame / 72.0
		var draw := smoothstep(0.23, 0.77, progress)
		var drop := sin(progress * PI) * 0.028 - 0.62 * smoothstep(0.68, 1.0, progress)
		var brace := actor.to_global(Vector3(-0.066, 0.399 - drop, 0.272))
		var pull := actor.to_global(Vector3(0.054 + 0.093 * draw, 0.337 - drop - 0.052 * draw, 0.239 - 0.035 * draw))
		actor.animate(TICK, 0.0, &"rescue", progress)
		actor.untie(brace, pull, progress)
		if progress > 0.24 and progress < 0.7:
			drift.x = maxf(drift.x, brace.distance_to(_fingers(actor, actor.knuckles, 0)))
		if progress > 0.34 and progress < 0.7:
			drift.y = maxf(drift.y, pull.distance_to(_fingers(actor, actor.knuckles, 1)))
		var hand := actor.knuckles[1].global_position
		if progress > 0.72:
			release = maxf(release, hand.distance_to(last))
		last = hand
	_expect(drift.x < 0.029, "first hand pins the hitch")
	_expect(drift.y < 0.029, "second hand pulls the loose strand")
	_expect(release < 0.07, "fingers release the rising strand without snapping")
	var fresh := Gnome.new()
	actor.add_sibling(fresh)
	fresh.setup(actor.variant)
	actor.untie(actor.to_global(Vector3(-0.07, 0.37, 0.25)), actor.to_global(Vector3(0.1, 0.31, 0.22)), 0.42)
	fresh.age = actor.age
	actor.animate(1.0, 0.0, &"idle", 0.0)
	fresh.animate(1.0, 0.0, &"idle", 0.0)
	for index in 2:
		_expect(actor.elbows[index].basis.x.distance_to(fresh.elbows[index].basis.x) < 0.01, "interrupted pull releases wrist twist")
	fresh.free()


func _plant(actor: Gnome, sleeves: Sleeves) -> void:
	actor.position = Vector3(3.21, 0, -2.34)
	actor.rotation.y = 1.17
	var drift := 0.0
	var speed := 0.0
	var camera_drift := 0.0
	var previous := [actor.peg_position(0), actor.peg_position(1)]
	for frame in 201:
		var phase := frame / 200.0
		actor.animate(2.35 / 200, 0.0, &"plant", phase)
		actor.plant(phase)
		sleeves.pose(actor, &"plant", phase, 0.0, TICK)
		for index in 2:
			var peg := actor.peg_position(index)
			var fingers := _fingers(actor, actor.knuckles, index)
			camera_drift = maxf(camera_drift, fingers.distance_to(_fingers(actor, sleeves._knuckles, index)))
			if phase >= 0.14 and phase <= Gnome.RELEASE[index]:
				drift = maxf(drift, peg.distance_to(fingers))
			if phase == Gnome.RELEASE[index]:
				var launch: Vector3 = Gnome.CAST * Vector3(2 * index - 1, 1, 1)
				_expect(actor.to_local(peg).distance_to(launch) < 0.003, "throw leaves from the palm")
				_expect(peg.distance_to(previous[index]) > 0.02, "release follows a forward swing")
			speed = maxf(speed, peg.distance_to(previous[index]))
			previous[index] = peg
	_expect(drift < 0.02, "drawing hand encloses the peg")
	_expect(camera_drift < 0.001, "throw stays in the same hand in first person")
	_expect(speed < 0.05, "both hands move continuously through release")


func _view(actor: Gnome, sleeves: Sleeves) -> void:
	actor.animate(1.0, 0.0, &"idle", 0.0)
	sleeves.pose(actor, &"idle", 0.0, 0.0, TICK)
	_expect(not sleeves.visible, "idle view starts clear")
	var lens := sleeves.get_parent_node_3d()
	var floor_ray := tan(deg_to_rad(37.0))
	var hands: Array[PackedVector3Array] = [_flesh(sleeves._figure, [Bone.HAND, Bone.TIP]), _flesh(sleeves._figure, [Bone.HAND_RIGHT, Bone.TIP_RIGHT])]
	for pitch in [-1.21, 0.0, 1.06]:
		lens.rotation.x = pitch
		for speed in [3.45, 5.8]:
			var highest := 0.0
			var glimpses := 0
			for frame in 90:
				actor.animate(TICK, speed, &"run", 0.0)
				sleeves.pose(actor, &"run", 0.0, 0.0, TICK)
				if not sleeves.visible:
					continue
				var height := 0.0
				for index in 2:
					var local := lens.global_transform.affine_inverse() * sleeves._knuckles[index].global_transform
					for point in hands[index]:
						var tip := local * point
						if absf(tip.x) < -tip.z * floor_ray * 16.0 / 9.0:
							height = maxf(height, 0.5 - tip.y / (2 * floor_ray * tip.z))
				highest = maxf(highest, height)
				glimpses += int(height > 0.02)
			var case := "outfit %d pitch %.2f speed %.2f peak %.3f seen %d/90" % [actor.variant, pitch, speed, highest, glimpses]
			_expect(highest > 0.07 and highest < 0.31, "a full swing enters below the aiming area " + case)
			_expect(glimpses >= 11 and glimpses < 72, "hands are visible for part of each stride " + case)
	_expect(sleeves._figure.body.mesh.resource_path.get_file() == Gnome.FOLK[actor.variant] + "_arms.res", "first person wears the chosen cuffs")
	for reach in [0.62, 1.2, 2.0]:
		sleeves.pose(actor, &"jump", 0.5, reach, TICK)
		_expect(not sleeves.visible, "view hands hidden in transition and shoulder cameras")


func _fingers(actor: Gnome, knuckles: Array[Node3D], index: int) -> Vector3:
	var bounds := AABB(_flesh(actor.figured, [Bone.HAND + index])[0], Vector3.ZERO)
	for point in _flesh(actor.figured, [Bone.HAND + index, Bone.TIP + index]):
		bounds = bounds.expand(point)
	return knuckles[index].to_global(bounds.get_center())


func _flesh(figure: Gnome.Figure, bones: Array) -> PackedVector3Array:
	var key := [figure.body.mesh, bones]
	if not parts.has(key):
		var surface := figure.body.mesh.surface_get_arrays(0)
		var points := PackedVector3Array()
		for index in surface[Mesh.ARRAY_VERTEX].size():
			var hold := 0.0
			for slot in 4:
				if surface[Mesh.ARRAY_BONES][index * 4 + slot] in bones:
					hold += surface[Mesh.ARRAY_WEIGHTS][index * 4 + slot]
			if hold > 0.6:
				points.append(surface[Mesh.ARRAY_VERTEX][index] - figure.joints[bones[0]])
		parts[key] = points
	return parts[key]


func _settle(actor: Gnome, turn: float) -> void:
	actor.position = Vector3(40, 0, 0)
	actor.rotation.y = 0.0
	var target := actor.position
	var anchors: Array[Vector3] = [Vector3.INF, Vector3.INF]
	var ground := 4.04 * actor.figure.y + 0.0045
	var slide := 0.0
	for tick in 300:
		var heading := Vector3.BACK.rotated(Vector3.UP, turn if tick >= 150 else 0.0)
		var velocity := heading * 3.45 if tick > 60 and (tick < 200 or turn > 0.0) else Vector3.ZERO
		target += velocity * TICK
		actor.position = actor.position.lerp(target, 1.0 - exp(-TICK * 23.0))
		if velocity:
			actor.rotation.y = rotate_toward(actor.rotation.y, atan2(velocity.x, velocity.z), 13.0 * TICK)
		actor.animate(TICK, velocity.length(), &"run", 0.0)
		for index in 2:
			var sole := actor.boots[index].global_position
			if sole.y >= ground:
				anchors[index] = Vector3.INF
				continue
			if anchors[index] == Vector3.INF:
				anchors[index] = sole
			slide = maxf(slide, Vector2(sole.x - anchors[index].x, sole.z - anchors[index].z).length())
	actor.position = Vector3.ZERO
	actor.rotation.y = 0.0
	_expect(slide < (0.07 if turn > 3.0 else 0.04), "planted feet hold through starts, stops and a %.2f turn: outfit %d slide %.3f" % [turn, actor.variant, slide])


func _walk(actor: Gnome, action: StringName, speed: float, rate: int) -> void:
	actor.position = Vector3.ZERO
	var delta := 1.0 / rate
	for tick in rate:
		actor.animate(delta, speed, action, 0.0)
	var contacts := 0
	var slip := 0.0
	var swing := 0.0
	var ground := INF
	var highest_knee := -INF
	var knee_speed := 0.0
	var boot := actor.boots[0]
	var foot := _flesh(actor.figured, [Bone.BOOT])
	var planted := false
	for tick in rate:
		var before := boot.global_position
		var before_knee := actor.shins[0].position
		var previous := planted
		actor.position.z += speed * delta
		actor.animate(delta, speed, action, 0.0)
		knee_speed = maxf(knee_speed, actor.shins[0].position.distance_to(before_knee) / delta)
		for shin in actor.shins:
			highest_knee = maxf(highest_knee, actor.torso.to_local(shin.global_position).y)
		var pose := boot.global_transform
		var lowest := INF
		for vertex in foot:
			lowest = minf(lowest, (pose * vertex).y)
		ground = minf(ground, lowest)
		planted = absf(lowest) < 0.0005 and boot.rotation.x == 0.0
		if previous and planted:
			slip = maxf(slip, absf(pose.origin.z - before.z))
			contacts += 1
		var stride := boot.global_position.z - actor.boots[1].global_position.z
		swing += stride * (actor.knuckles[0].global_position.z - actor.knuckles[1].global_position.z)
	_expect(ground >= -0.0005 and contacts > 0, "soles meet ground during %s: %.5f, %d contacts" % [action, ground, contacts])
	_expect(slip < 0.0001, "stationary planted foot during %s" % action)
	_expect(highest_knee < 5.6, "knees below belt during %s" % action)
	_expect(knee_speed < actor.stride_scale * speed * 1.15, "knee follows the foot without snapping during %s" % action)
	if action == &"run":
		_expect(swing < 0.0, "arms swing opposite the feet")


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
