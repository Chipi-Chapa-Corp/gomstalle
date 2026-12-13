extends "res://scripts/art/tracery_detail.gd"

const LEATHER := Color("472425")
const FLAX := Color("d4a467")
const AMBER := Color("ffb04e")
const INK := Color("182234")
const RUSSET := Color("a86138")
const FACE_FRONT := Basis(Vector3.RIGHT, PI / 2)

func _seal(at: Vector3, radius: float, enamel: Color) -> void:
	shaft(at, radius, 0.028, BRASS, 12, radius * 0.94)
	shaft(at + Vector3.UP * 0.016, radius * 0.82, 0.009, enamel, 12)
	star(at + Vector3.UP * 0.023, radius * 0.793, radius * 0.347, GOLD, 8, 0.13)
	shaft(at + Vector3.UP * 0.027, radius * 0.168, 0.012, BRASS, 5)

func _claim_tag(at: Vector3) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Vector3.BACK, -0.24), at)
	rod(Vector3.ZERO, Vector3.DOWN * 0.127, 0.012, FLAX, 5)
	panel([Vector2(-0.104, -0.37), Vector2(0.104, -0.37), Vector2(0.104, -0.163),
		Vector2(0.039, -0.093), Vector2(-0.039, -0.093), Vector2(-0.104, -0.163)], 0.007, 0.009, PARCHMENT)
	rod(Vector3.DOWN * 0.129, Vector3(0, -0.129, 0.022), 0.023, BRASS)
	for line in 3:
		box(Vector3(0.0, -0.191 - line * 0.029, 0.014), Vector3(0.137 - 0.009 * line, 0.014, 0.009), WALNUT)
	frame *= Transform3D(FACE_FRONT, Vector3(0.028, -0.312, 0.023))
	shaft(Vector3.ZERO, 0.053, 0.022, WINE, 7)
	star(Vector3.UP * 0.012, 0.041, 0.019, GOLD, 4)
	frame = saved

func _coffer(width: float, depth: float, height: float, hide: Color) -> void:
	var saved := frame
	var half := width * 0.5
	var side := depth * 0.5
	var lip := height * 0.8
	box(Vector3.UP * (lip * 0.5), Vector3(width, lip, depth), hide, 0.035)
	for level: float in [0.072, lip - 0.068]:
		box(Vector3.UP * level, Vector3(width + 0.034, 0.118, depth + 0.034), LEATHER, 0.018)
		box(Vector3.UP * (level + 0.026), Vector3(width + 0.04, 0.022, depth + 0.04), BRASS)
	var profile := PackedVector2Array()
	for arc in 9:
		var angle := arc * PI / 8
		profile.append(Vector2(cos(angle) * side, lerpf(lip, height, sin(angle))))
	for end: int in [-1, 1]:
		frame = saved * Transform3D(Basis(Vector3.UP, PI * end / 2), Vector3.RIGHT * end * half)
		panel(profile, 0.01, 0.05, hide, 0.012)
		var rail := side - 0.114
		box(Vector3(0, lip * 0.5, 0), Vector3(rail * 2.0, lip - 0.28, 0.016), hide.darkened(0.26), 0.012)
		for level: float in [0.147, lip - 0.147, lip + 0.013]:
			box(Vector3(0, level, 0.016), Vector3(rail * 2.0, 0.016, 0.018), BRASS)
		for index in range(1, profile.size()):
			var a := profile[index - 1]
			var b := profile[index]
			rod(Vector3(a.x, a.y, 0.022), Vector3(b.x, b.y, 0.022), 0.029, BRASS)
		for corner: int in [-1, 1]:
			var edge := rail * corner
			box(Vector3(edge, lip * 0.5, 0.016), Vector3(0.019, lip - 0.28, 0.018), BRASS)
			for sign_y: int in [-1, 1]:
				var foot := Vector3(edge, lip * 0.5 + sign_y * (lip * 0.5 - 0.147), 0.021)
				var tip := foot - Vector3(corner * 0.16, sign_y * 0.143, 0)
				rod(foot, tip, 0.013, GOLD, 5)
				rod(tip, tip + Vector3.BACK * 0.014, 0.032, BRASS, 4)
				rod(foot - Vector3.RIGHT * corner * 0.132, foot - Vector3.UP * sign_y * 0.116, 0.019, BRASS)
			var post := Vector3((side - 0.046) * corner, lip * 0.5, 0)
			box(post, Vector3(0.126, lip, 0.051), LEATHER, 0.012)
			for level: float in [0.079, lip - 0.079]:
				box(Vector3(post.x, level, 0), Vector3(0.158, 0.138, 0.085), BRASS, 0.017)
			rod(Vector3(0.128 * corner, 0.6 * lip, 0.007), Vector3(0.128 * corner, 0.6 * lip, 0.071), 0.06, BRASS)
		frame *= Transform3D(FACE_FRONT, Vector3(0, 0.6 * lip - 0.091, 0.058))
		shaft(Vector3.UP * -0.034, 0.14, 0.022, LEATHER, 8)
		_seal(Vector3.DOWN * 0.017, 0.105, hide)
		ring(Vector3.ZERO, 0.157, 0.038, GOLD, 10)
		frame = saved * Transform3D(Basis(Vector3.UP, 0.0 if end > 0 else PI), Vector3.BACK * end * side)
		for band: int in [-1, 1]:
			var strap := Vector3(half * 0.626 * band, lip * 0.5, 0.017)
			box(strap, Vector3(0.133, lip, 0.045), LEATHER, 0.009)
			box(strap + Vector3.BACK * 0.024, Vector3(0.079, lip, 0.011), BRASS)
			var buckle := strap + Vector3.BACK * 0.034
			box(buckle, Vector3(0.171, 0.137, 0.018), GOLD, 0.007)
			box(buckle + Vector3.BACK * 0.011, Vector3(0.107, 0.086, 0.018), LEATHER)
			for course in 4:
				var nail := Vector3((course + 0.5) * half * 0.115 * band, 0.212, 0.007)
				rod(nail, nail + Vector3.BACK * 0.008, 0.012, BRASS, 4)
			for level: float in [0.087, lip * 0.52, lip - 0.09]:
				rod(Vector3(strap.x, level, 0.045), Vector3(strap.x, level, 0.068), 0.027, GOLD)
		frame *= Transform3D(FACE_FRONT, Vector3(0, lip - 0.09, 0.067))
		shaft(Vector3.ZERO, 0.149, 0.096, BRASS, 8, 0.126)
		shaft(Vector3.UP * 0.049, 0.095, 0.017, GOLD, 8)
		shaft(Vector3(0, 0.061, 0.024), 0.037, 0.01, LEAD, 7)
		box(Vector3(0, 0.061, -0.02), Vector3(0.037, 0.013, 0.078), LEAD)
		_seal(Vector3(0, -0.065, 0.209), 0.092, hide.darkened(0.38))
	for index in range(1, profile.size()):
		var start := profile[index - 1]
		var finish := profile[index]
		var direction := start.direction_to(finish)
		var middle := (start + finish) * 0.5
		frame = saved * Transform3D(Basis(Vector3.RIGHT, atan2(direction.y, -direction.x)), Vector3(0, middle.y, middle.x))
		var span := start.distance_to(finish)
		box(Vector3.DOWN * 0.022, Vector3(width, 0.042, span), hide.lightened(0.022 * (index % 2)))
		for end: int in [-1, 1]:
			var belt := Vector3(half * 0.626 * end, 0.012, 0)
			box(belt, Vector3(0.142, 0.036, span + 0.014), LEATHER)
			box(belt + Vector3.UP * 0.021, Vector3(0.061, 0.013, span + 0.016), BRASS)
			box(Vector3(half * 0.463 * end, 0.003, 0), Vector3(0.016, 0.012, span + 0.003), FLAX)
			box(Vector3((half - 0.027) * end, 0.006, 0), Vector3(0.086, 0.029, span + 0.009), BRASS)
			if index in [1, 3, 6, 8]:
				shaft(belt + Vector3.UP * 0.035, 0.025, 0.019, GOLD, 6)
	frame = saved
	_seal(Vector3.UP * (height + 0.008), minf(width * 0.185, depth * 0.224), INK)

func _hand_lamp(at: Vector3) -> void:
	shaft(at + Vector3.UP * 0.041, 0.207, 0.082, LEAD, 8, 0.186)
	shaft(at + Vector3.UP * 0.089, 0.174, 0.028, GOLD, 6)
	shaft(at + Vector3.UP * 0.268, 0.121, 0.338, Color("ffd87a"), 6, 0.147, 4.65)
	for index in 6:
		var spoke := Vector3.RIGHT.rotated(Vector3.UP, PI * (index + 0.5) / 3)
		rod(at + spoke * 0.126 + Vector3.UP * 0.092, at + spoke * 0.159 + Vector3.UP * 0.436, 0.017, INK, 4)
	shaft(at + Vector3.UP * 0.431, 0.184, 0.032, BRASS, 6)
	shaft(at + Vector3.UP * 0.51, 0.206, 0.136, LEAD, 6, 0.074)
	shaft(at + Vector3.UP * 0.589, 0.08, 0.043, BRASS, 6, 0.051)
	var saved := frame
	frame *= Transform3D(FACE_FRONT, at + Vector3.UP * 0.675)
	ring(Vector3.ZERO, 0.091, 0.022, GOLD, 10)
	frame = saved

func _balance(at: Vector3) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Vector3.UP, -0.68), at)
	shaft(Vector3.UP * 0.032, 0.195, 0.065, LEAD, 10, 0.173)
	shaft(Vector3.UP * 0.092, 0.156, 0.056, GOLD, 10, 0.09)
	shaft(Vector3.UP * 0.412, 0.064, 0.616, BRASS, 8, 0.042)
	for level: float in [0.208, 0.629, 0.763]:
		shaft(Vector3.UP * level, 0.081, 0.041, GOLD, 8)
	shaft(Vector3.UP * 0.851, 0.096, 0.16, GOLD, 6, 0.009)
	for end: int in [-1, 1]:
		var hook := Vector3(0.43 * end, 0.71 - end * 0.047, 0)
		rod(Vector3.UP * 0.71, hook, 0.032, GOLD)
		shaft(hook, 0.051, 0.077, BRASS)
		var pan := hook + Vector3.DOWN * 0.438
		for chain in 3:
			rod(hook, pan + Vector3.RIGHT.rotated(Vector3.UP, chain * TAU / 3) * 0.169, 0.009, FLAX, 4)
		shaft(pan + Vector3.DOWN * 0.049, 0.095, 0.097, BRASS, 12, 0.19)
		ring(pan + Vector3.UP * 0.003, 0.193, 0.023, GOLD, 12)
		if end < 0:
			shaft(pan + Vector3.UP * 0.079, 0.087, 0.159, IRON, 8, 0.047)
			shaft(pan + Vector3.UP * 0.16, 0.062, 0.037, BRASS)
		else:
			for purse in 3:
				var coin := pan + Vector3.RIGHT.rotated(Vector3.UP, purse * TAU / 3) * 0.073
				for layer in range(purse + 2):
					shaft(coin + Vector3.UP * (0.008 + layer * 0.017), 0.058, 0.015, GOLD, 8, 0.05, 0.21)
	frame = saved

func _wheel(center: Vector3, radius: float, end: int) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Vector3.RIGHT, end * PI / 2), center)
	shaft(Vector3.ZERO, 0.128, 0.263, RUSSET, 10)
	shaft(Vector3.UP * 0.124, 0.117, 0.06, IRON, 10, 0.096)
	shaft(Vector3.UP * 0.161, 0.071, 0.028, BRASS, 6)
	var axle := frame
	for index in 12:
		frame = axle * Transform3D(Basis(Vector3.UP, index * TAU / 12), Vector3.ZERO)
		var tread := 2.0 * radius * tan(PI / 12)
		box(Vector3.RIGHT * (radius - 0.061), Vector3(0.102, 0.126, tread - 0.019), RUSSET)
		box(Vector3.RIGHT * (radius - 0.014), Vector3(0.032, 0.146, tread), IRON)
		shaft(Vector3(radius - 0.071, 0.069, 0), 0.023, 0.017, GOLD, 6)
		rod(Vector3.RIGHT * 0.096, Vector3.RIGHT * (radius - 0.071), 0.032, FLAX)
		rod(Vector3.RIGHT * 0.121, Vector3.RIGHT * 0.176, 0.045, BRASS)
	frame = saved

func _bedroll(at: Vector3, width: float, dye: Color, yaw: float) -> void:
	var saved := frame
	frame *= Transform3D(Basis(Vector3.UP, yaw), at + Vector3.UP * 0.149)
	var half := width * 0.5
	rod(Vector3.LEFT * half, Vector3.RIGHT * half, 0.152, dye, 14)
	for end: int in [-1, 1]:
		var axis := Vector3.RIGHT * end
		var strap := axis * (half - 0.185)
		rod(strap, strap + axis * 0.067, 0.166, LEATHER, 12)
		box(strap + axis * 0.032 + Vector3.UP * 0.163, Vector3(0.081, 0.022, 0.084), GOLD)
		rod(axis * (half - 0.048), axis * (half - 0.028), 0.155, BRASS, 14)
		for weave in 4:
			var rim := axis * (half + weave * 0.003)
			rod(rim, rim + axis * 0.005, 0.128 - 0.032 * weave, dye.darkened(0.48) if weave % 2 else dye.lightened(0.25), 12)
	frame = saved

func _rope(at: Vector3, radius: float) -> void:
	var saved := frame
	frame *= Transform3D(Basis.IDENTITY, at)
	var previous := Vector3.RIGHT * radius
	for step in range(1, 73):
		var point := Vector3.RIGHT.rotated(Vector3.UP, step * TAU / 18) * (radius - 0.0026 * step)
		point.z *= 0.82
		point.y += 0.006 * sin(step * 1.24)
		rod(previous, point, 0.023, FLAX if step % 2 else BRASS, 5)
		previous = point
	frame = saved

func _packing_straw(at: Vector3) -> void:
	var saved := frame
	for blade in 36:
		var point := at + Vector3(rng.randfn(0, 0.155), rng.randf_range(0, 0.007), rng.randfn(0, 0.09))
		frame = Transform3D(Basis(Vector3.UP, rng.randf_range(-1.165, 1.165)), point)
		var length := rng.randf_range(0.03, 0.143)
		var tint := FLAX.lerp(RUSSET, rng.randf())
		face([Vector3(-length, 0, 0), Vector3(-0.013, 0.007, 0.012), Vector3(length, 0.003, -0.004),
			Vector3(0, 0.008, -0.014)], tint)
	frame = saved

func _mat(center: Vector3, width: float, depth: float, dye: Color) -> void:
	var saved := frame
	frame = Transform3D(Basis.IDENTITY, center + Vector3.UP * 0.024)
	var edge := width * 0.5
	var end := depth * 0.5
	box(Vector3.ZERO, Vector3(width, 0.004, depth), LEATHER)
	box(Vector3.UP * 0.003, Vector3(width - 0.068, 0.002, depth - 0.062), dye)
	for direction: int in [-1, 1]:
		for inset: float in [0.062, 0.197]:
			var trim := FLAX if inset < 0.1 else BRASS
			box(Vector3((edge - inset) * direction, 0.005, 0), Vector3(0.026, 0.001, depth - 2 * inset), trim)
			box(Vector3(0, 0.005, (end - inset) * direction), Vector3(width - 2 * inset, 0.001, 0.026), trim)
		for index in 17:
			var along := lerpf(-end + 0.132, end - 0.132, index / 16.0)
			star(Vector3((edge - 0.129) * direction, 0.006, along), 0.063, 0.03, GOLD, 4)
		for fringe in 33:
			var offset := lerpf(-edge + 0.058, edge - 0.058, fringe / 32.0)
			box(Vector3(offset, 0, (end + 0.032) * direction), Vector3(0.043, 0.004, rng.randf_range(0.076, 0.176)), FLAX if fringe % 3 else BRASS)
	frame = saved
