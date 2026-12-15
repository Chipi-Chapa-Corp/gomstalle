extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var troll := preload("res://scenes/dawn/troll/troll.gd").new()
	root.add_child(troll)
	troll.setup()
	var lamp := preload("res://scenes/dawn/troll/lantern.gd").new()
	troll.add_child(lamp)
	lamp.setup(troll, troll._sides[0].hand)
	troll.dress(troll.Abilities.CRAG)
	for load_count in [0, 3]:
		troll.set_captives(load_count)
		troll.animate(0.8, 0, &"idle", 0)
		for action in [&"idle", &"run", &"grab", &"roar", &"stoop", &"leap"]:
			for tick in 61:
				troll.animate(1.0 / 60.0, 3.3 if action == &"run" else 0.0, action, tick / 60.0)
				lamp.pose(1.0 / 60.0)
				if tick % 3 != 0:
					continue
				var body: Transform3D = troll._body.global_transform
				var sample := {"height": [body.basis.x.y, body.basis.y.y, body.basis.z.y, body.origin.y]}
				for part: Node3D in [troll._sides[0].thigh, troll._sides[1].thigh, troll._sack, troll._braid]:
					var pose: Transform3D = troll._body.global_transform.affine_inverse() * part.global_transform
					var rows := []
					for axis: Vector3 in [pose.basis.x, pose.basis.y, pose.basis.z, pose.origin]:
						rows.append([axis.x, axis.y, axis.z])
					sample[part.name] = rows
				print("CRAG ", action, "-", load_count, "-", tick, " ", JSON.stringify(sample))
	quit()
