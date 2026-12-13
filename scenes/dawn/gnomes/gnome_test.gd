extends SceneTree

const Gnome := preload("gnome.gd")
const TICK := 1.0 / 90.0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for index in 5:
		var actor := Gnome.new()
		var twin := Gnome.new()
		root.add_child(actor)
		root.add_child(twin)
		actor.setup(index)
		twin.setup(index)
		var idle := twin.head.global_transform
		_walk(actor, &"run", 3.45)
		_walk(actor, &"run", 5.8)
		_walk(actor, &"dash", 9.6)
		_walk(actor, &"crouch", 1.72)
		_expect(actor.head.global_position.y < idle.origin.y - 0.1, "sneak lowers head")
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
		_expect(twin.head.global_transform == idle and twin.head.material_override != actor.head.material_override, "independent poses")
		actor.free()
		twin.free()
	print("Dawn gnome failures: ", failures)
	quit(int(failures > 0))

func _walk(actor: Gnome, action: StringName, speed: float) -> void:
	actor.position = Vector3.ZERO
	for tick in 90:
		actor.animate(TICK, speed, action, 0.0)
	var contacts := 0
	var slip := 0.0
	var swing := 0.0
	var ground := INF
	var boot := actor.boots[0] as MeshInstance3D
	var foot: PackedVector3Array = boot.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var lowest := INF
	for tick in 90:
		var before := boot.global_position
		var previous := lowest
		actor.position.z += speed * TICK
		actor.animate(TICK, speed, action, 0.0)
		var pose := boot.global_transform
		lowest = INF
		for vertex in foot:
			lowest = minf(lowest, (pose * vertex).y)
		ground = minf(ground, lowest)
		if absf(previous) < 0.00001 and absf(lowest) < 0.00001:
			slip = maxf(slip, absf(pose.origin.z - before.z))
			contacts += 1
		var stride := boot.global_position.z - actor.boots[1].global_position.z
		swing += stride * (actor.knuckles[0].global_position.z - actor.knuckles[1].global_position.z)
	_expect(ground >= -0.0001 and contacts > 0, "soles meet ground during %s" % action)
	_expect(slip < 0.0001, "stationary planted foot during %s" % action)
	if action == &"run":
		_expect(swing < 0.0, "arms swing opposite the feet")

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error(label)
