extends "res://scripts/art/build_grounds.gd"

func _initialize() -> void:
	await process_frame
	var bridge := grounds
	bridge.name = "MillBridge"
	rng.seed = 1877
	for row in 40:
		var along := -0.22 - row * 0.44
		for paver in range(-3, 4):
			var offset := 0.36 if row % 2 == 0 else 0.0
			box(Vector3(paver * 0.72 + offset, -0.156, along), Vector3(0.718, 0.31, 0.437), STONE.darkened(rng.randf_range(0.19, 0.5)), 0.018)
		for side in [-1, 1]:
			box(Vector3(1.76 * side, 0.013, along), Vector3(0.18, 0.09, 0.436), CHALK, 0.017)
			if row % 2 == 0:
				box(Vector3(2.07 * side, 0.13, along - 0.22), Vector3(0.39, 0.48, 0.875), SHADE, 0.036)
				box(Vector3(2.07 * side, 0.41, along - 0.22), Vector3(0.46, 0.12, 0.875), STONE, 0.024)
			for leaf in rng.randi_range(0, 4):
				var seed_point := Vector3(side * rng.randf_range(0.64, 1.83), 0.018, along)
				var ray := Vector3.RIGHT.rotated(Vector3.UP, rng.randf_range(-PI, PI)) * 0.078
				var vein := ray.cross(Vector3.UP)
				face([seed_point - ray, seed_point - vein * 0.47, seed_point + ray * 0.67, seed_point + vein * 0.42], COPPER.lightened(rng.randf_range(0, 0.42)))
	for side in [-1, 1]:
		for index in 6:
			var foot := Vector3(side * 2.07, 0, -0.86 - index * 3.08)
			shaft(foot + Vector3.UP * 0.41, 0.342, 0.91, LEAD, 8, 0.22)
			shaft(foot + Vector3.UP * 0.91, 0.296, 0.12, STONE, 8, 0.324)
			shaft(foot + Vector3.UP * 1.04, 0.217, 0.18, GOLD, 8, 0.065)
			if index < 5:
				for link in 12:
					var tip := foot + Vector3.UP * 0.85
					var chain := Vector3.FORWARD * 3.08
					var a := link / 12.0
					var b := (link + 1) / 12.0
					rod(tip + chain * a - Vector3.UP * sin(a * PI) * 0.32, tip + chain * b - Vector3.UP * sin(b * PI) * 0.32, 0.027, BRASS)
			if index % 2 == 0:
				shaft(foot + Vector3.UP * 1.92, 0.134, 2.03, IRON, 8, 0.070)
				shaft(foot + Vector3.UP * 2.98, 0.155, 0.43, GOLD, 8, 0.002)
				frame = Transform3D(Basis(Vector3.UP, -side * PI / 2), foot)
				_lantern(Vector3.UP * 2.81, false, Color("ffbd62"))
				frame = Transform3D.IDENTITY
				var lamp := OmniLight3D.new()
				lamp.position = foot + Vector3(-side * 0.64, 2.19, 0)
				lamp.light_color = Color("ff993b")
				lamp.light_energy = 3.2
				lamp.omni_range = 4.65
				bridge.add_child(lamp)
				lamp.owner = bridge
	finish(bridge, "LanternWalk", 100.0).owner = bridge
	for step in 18:
		box(Vector3(0, -0.22 - 0.16 * step, -17.8 - 0.4 * step), Vector3(4.8, 0.43, 0.4), GRANITE, 0.035)
	for side: int in [-1, 1]:
		frame = Transform3D(Basis.IDENTITY, Vector3(side * 3.42, 4.65 if side < 0 else 3.24, -16.38))
		_spire(1.26)
		frame = Transform3D(Basis(Vector3.UP, -side * 0.32), Vector3(side * 6.27, 1.26, -19.8))
		_tenement()
		for tree in 3:
			frame = Transform3D(Basis.IDENTITY, Vector3(side * 3.18, -0.89, -4.8 - tree * 4.5))
			_thorn()
	finish(bridge, "SouthLanding", 100.0).owner = bridge
	var packed := PackedScene.new()
	var result := packed.pack(bridge)
	if result == OK:
		result = ResourceSaver.save(packed, "res://assets/castle/grounds/crossing.scn", ResourceSaver.FLAG_COMPRESS)
	bridge.free()
	await root.get_node("CastleAudio").shutdown()
	quit(result)
