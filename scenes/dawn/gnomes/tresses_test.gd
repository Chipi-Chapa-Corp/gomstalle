extends SceneTree

const Gnome := preload("gnome.gd")
const TICK := 1.0 / 60.0

var failures := 0


func _initialize() -> void:
	_check.call_deferred()


func _check() -> void:
	for index in Gnome.FOLK.size():
		var actor := Gnome.new()
		root.add_child(actor)
		actor.setup(index)
		_rest(actor)
		_contact(actor)
		_rates(actor)
		_jumps(actor)
		actor.free()
	print("Tresses: %d failures" % failures)
	quit(mini(failures, 1))


func _rest(actor: Gnome) -> void:
	var farthest := 0.0
	actor.torso.transform = Transform3D(Basis.IDENTITY, actor.figured.joints[Gnome.Bone.TORSO])
	actor.head.rotation = Vector3.ZERO
	actor.hat.rotation = Vector3.ZERO
	for index in 2:
		actor.thighs[index].transform = actor.figured.get_bone_rest(Gnome.Bone.THIGH + index)
		actor.shins[index].transform = actor.figured.get_bone_rest(Gnome.Bone.SHIN + index)
		actor.arms[index].rotation = Vector3.ZERO
		actor.elbows[index].rotation = Vector3.ZERO
	_show(actor, 0.0)
	for tick in 240:
		_show(actor, TICK, Vector3.ZERO)
	for link in actor.tresses.links:
		farthest = maxf(farthest, link.pose.origin.distance_to(actor.figured.joints[link.bone]) + 8.0 * link.pose.basis.get_rotation_quaternion().get_angle())
	_expect(farthest < 0.15, "parts hang as sculpted on a still gnome: outfit %d, off by %.3f cm" % [actor.variant, farthest])


func _show(actor: Gnome, delta: float, wind := Vector3.ZERO) -> void:
	var home := actor.frame.global_transform.affine_inverse()
	var figure := actor.figured
	figure.set_bone_pose(Gnome.Bone.TORSO, home * actor.torso.global_transform)
	figure.set_bone_pose(Gnome.Bone.HEAD, home * actor.head.global_transform)
	figure.set_bone_pose(Gnome.Bone.HAT, home * actor.hat.global_transform)
	for index in 2:
		figure.set_bone_pose(Gnome.Bone.ARM + index, home * actor.arms[index].global_transform)
		figure.set_bone_pose(Gnome.Bone.FORE + index, home * actor.elbows[index].global_transform)
		figure.set_bone_pose(Gnome.Bone.THIGH + index, actor.thighs[index].transform)
		figure.set_bone_pose(Gnome.Bone.SHIN + index, actor.shins[index].transform)
	actor.tresses.sway(figure, delta, wind)


func _contact(actor: Gnome) -> void:
	var scale := actor.frame.basis.y.length()
	var deepest := 0.0
	var stretch := 0.0
	for action: StringName in [&"idle", &"lounge", &"run", &"crouch", &"dash", &"jump", &"carried", &"rescue", &"cheer", &"caged", &"stun"]:
		var speed := 5.0 if action in [&"run", &"dash"] else 0.0
		for tick in 240:
			actor.rotation.y = 2.0 * sin(tick * 0.05)
			actor.position += actor.basis.z * speed * TICK
			actor.animate(TICK, speed, action, fmod(tick / 60.0, 1.0))
			actor._flesh()
			for link in actor.tresses.links:
				stretch = maxf(stretch, absf(link.tail.distance_to(link.root) - link.length * scale))
				if not link.skirt:
					for index in link.shapes.size():
						deepest = maxf(deepest, link.depths[index] - (link.shapes[index].inward * link.tail).length())
	_expect(stretch < 0.0001, "parts keep their length: outfit %d, %.5f m" % [actor.variant, stretch])
	_expect(deepest < 0.4, "hair and cloth stay outside the body through every move: outfit %d, %.3f of its radius" % [actor.variant, deepest])


func _swing(actor: Gnome, rate: int) -> Array[float]:
	actor.transform = Transform3D.IDENTITY
	_show(actor, 0.0)
	var highest := 0.0
	var last := 0.0
	for tick in rate * 3:
		var time := float(tick) / rate
		actor.position.z = 3.0 * minf(time, 1.0)
		_show(actor, 1.0 / rate)
		var lag := 0.0
		for link in actor.tresses.links:
			lag = maxf(lag, link.pose.basis.get_rotation_quaternion().get_angle())
		highest = maxf(highest, lag)
		last = lag if time > 2.6 else last
	return [highest, last]


func _rates(actor: Gnome) -> void:
	actor.animate(0.0, 0.0, &"idle", 0.0)
	_rest(actor)
	var usual := _swing(actor, 60)
	for rate in [30, 144]:
		var other := _swing(actor, rate)
		_expect(absf(other[0] - usual[0]) < 0.25 * usual[0], "swing is alike at %d and 60 frames: outfit %d, %.2f and %.2f" % [rate, actor.variant, other[0], usual[0]])
	_expect(usual[0] > 0.3, "a run and a stop swing the hair: outfit %d, %.2f" % [actor.variant, usual[0]])
	_expect(usual[1] < 0.08, "swings die out: outfit %d, %.3f left" % [actor.variant, usual[1]])


func _jumps(actor: Gnome) -> void:
	var settled := _pose(actor)
	actor.position += Vector3(10, 0, 10)
	_show(actor, TICK)
	_expect(_gap(settled, _pose(actor)) < 0.12, "a teleport leaves the hair in place: outfit %d" % actor.variant)
	actor.position += Vector3(0.4, 0, 0)
	_show(actor, 0.25)
	for link in actor.tresses.links:
		_expect(link.tail.is_finite() and link.speed.length() < 20.0, "a hitch stays bounded: outfit %d" % actor.variant)


func _pose(actor: Gnome) -> Array[Quaternion]:
	var turns: Array[Quaternion] = []
	for link in actor.tresses.links:
		turns.append(link.pose.basis.get_rotation_quaternion())
	return turns


func _gap(from: Array[Quaternion], to: Array[Quaternion]) -> float:
	var widest := 0.0
	for index in from.size():
		widest = maxf(widest, from[index].angle_to(to[index]))
	return widest


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
