extends Node3D

const Joinery := preload("res://scenes/dawn/village/joinery.gd")
const HUB := Vector3(2.7, 1.42, 0)
const OAK := Color("995a37")
const CEDAR := Color("79432c")
const HEARTWOOD := Color("522e29")
const BRASS := Color("d98b42")
const IRON := Color("43404a")
const LIGHT := Color("ffae46")
const STONE := Color("696579")
const MOSS := Color("748335")
const MASONRY := Joinery.STONE
const Current := preload("res://scenes/dawn/mill/current.gd")

var _random := RandomNumberGenerator.new()
var _wheel := MeshInstance3D.new()

func setup() -> void:
	_random.seed = 1907
	var ripples := FastNoiseLite.new()
	ripples.frequency = 0.074
	var noise := ripples.get_seamless_image(192, 192)
	noise.generate_mipmaps()
	var field := ImageTexture.create_from_image(noise)
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://scenes/dawn/mill/weather.gdshader")
	finish.set_shader_parameter("field", field)
	var mill := Joinery.new()
	_cabin(mill)
	_roof(mill)
	_axle(mill)
	_stream(mill, field)
	_flour_sign(mill)
	_window_box(mill)
	_bracken(mill)
	_outcrop(mill)
	var house := MeshInstance3D.new()
	house.name = "Millhouse"
	house.mesh = mill.bake()
	house.material_override = finish
	add_child(house)
	_wheel.name = "Waterwheel"
	_wheel.position = HUB
	_wheel.mesh = _waterwheel()
	_wheel.material_override = finish
	add_child(_wheel)

func _process(delta: float) -> void:
	_wheel.rotate_x(delta * 0.57)

func _shade(color: Color, spread := 0.15) -> Color:
	return color.darkened(_random.randf_range(-spread, spread))

func _cabin(mill: Joinery) -> void:
	for side: float in [-1.0, 1.0]:
		mill.frame = Transform3D(Basis(Vector3.UP, PI if side < 0 else 0.0), Vector3.ZERO)
		for wall in 2:
			var length := 3.84 if wall == 0 else 2.88
			var depth := 1.44 if wall == 0 else 1.92
			var boards := 16 if wall == 0 else 12
			for index in boards:
				var offset := 0.24 * (index + 0.5) - length * 0.5
				var top := _pitch(absf(offset)) + 0.012 if wall == 0 else 3.33
				mill.block(Vector3(offset, (top + 0.2) * 0.5, depth - 0.05), Vector3(0.239, top - 0.2, 0.1), _shade(OAK))
				if index % 2 == 0:
					mill.block(Vector3(offset + 0.12, 0.12, depth - 0.04), Vector3(0.48, _random.randf_range(0.34, 0.46), 0.28), _shade(STONE), Basis(Vector3.BACK, _random.randf_range(-0.04, 0.04)), 0.94, MASONRY)
			for level in [0.36, 2.28, 3.07]:
				mill.beam(Vector3(-length * 0.5, level, depth), Vector3(length * 0.5, level, depth), 0.18, 0.18, CEDAR)
			for post: float in [-1.0, 1.0]:
				var edge := length * 0.5 * post
				mill.beam(Vector3(edge, 1.56, depth + 0.01), Vector3(edge - post * 0.67, 2.27, depth + 0.01), 0.13, 0.14, HEARTWOOD)
				mill.beam(Vector3(edge, 2.28, depth), Vector3(edge - post * 0.71, 3.06, depth), 0.13, 0.14, CEDAR)
				mill.block(Vector3(edge * 0.535, 2.67, depth), Vector3(0.15, 0.77, 0.18), CEDAR)
				if wall == 0:
					mill.block(Vector3(edge, 1.75, depth), Vector3(0.22, 3.28, 0.22), HEARTWOOD)
					for level in [0.4, 2.29, 3.07]:
						mill.block(Vector3(edge, level, depth), Vector3(0.245, 0.12, 0.245), IRON, Basis.IDENTITY, 1.0, Joinery.MATTE)
						mill.oval(Vector3(edge, level, depth + 0.12), Vector3(0.036, 0.036, 0.021), BRASS)
			if wall == 0:
				_window(mill, Vector3(0, 3.49, depth), 0.95)
				if side > 0:
					_door(mill)
					_window(mill, Vector3(0.84, 1.36, depth), 0.9)
					_lantern(mill, Vector3(-1.55, 1.59, 1.91))
					_lantern(mill, Vector3(1.91, 1.59, 1.91))
				else:
					_window(mill, Vector3(0, 1.36, depth), 1.15)
				mill.frame.basis = mill.frame.basis.rotated(Vector3.UP, PI * 0.5)
			elif side < 0:
				_window(mill, Vector3(0, 1.34, depth), 1.05)
	mill.frame = Transform3D.IDENTITY

func _flour_sign(mill: Joinery) -> void:
	var center := Vector3(-0.56, 2.62, 1.53)
	mill.rod(center, center + Vector3.BACK * 0.08, 0.368, OAK, 0.94, 12, Joinery.TIMBER)
	mill.rod(center + Vector3.BACK * 0.08, center + Vector3.BACK * 0.101, 0.302, HEARTWOOD, 0.99, 12)
	var stalk := center + Vector3(0, -0.216, 0.115)
	for stem in range(-1, 2):
		var pose := Basis(Vector3.BACK, stem * 0.45)
		var height := 0.4 - absf(stem) * 0.095
		mill.rod(stalk, stalk + pose.y * height, 0.012, BRASS, 0.72, 5)
		for grain in 7:
			var side := 1.0 if grain % 2 == 0 else -1.0
			var base := stalk + pose.y * height * (0.32 + grain * 0.093)
			var end := base + pose.y * 0.086 + pose.x * side * (0.0 if grain == 6 else 0.055)
			mill.leaf(base, end, 0.022, Color("ffbf51"), Vector3.BACK)

func _bracken(mill: Joinery) -> void:
	for root: Vector3 in [Vector3(-1.88, 0, 1.57), Vector3(1.73, 0, 1.65), Vector3(-2, 0, -1.32), Vector3(3.35, 0, -2.72)]:
		for shoot in 7:
			var heading := Vector3.RIGHT.rotated(Vector3.UP, shoot * 2.4)
			var span := _random.randf_range(0.26, 0.51)
			var tip := root + (heading + Vector3.UP) * span
			var spine := (tip - root).normalized()
			mill.rod(root, tip, 0.011, MOSS, 0.26, 5)
			for leaf in 13:
				var progress := 0.18 + leaf * 0.061
				var start := root.lerp(tip, progress)
				var spread := heading.cross(Vector3.UP) * (1.0 if leaf % 2 == 0 else -1.0)
				var end := start + (spread + spine) * span * (0.44 - progress * 0.31)
				mill.leaf(start, end, span * (0.105 - progress * 0.058), _shade(Color("658241")), Vector3.UP - heading * 0.52)
	for root: Vector3 in [Vector3(-1.95, 3.17, 1.66), Vector3(-1.77, 3.28, 1.65), Vector3(1.86, 3.25, 1.65)]:
		var point := root
		for leaf in _random.randi_range(10, 21):
			var next := point + Vector3(_random.randf_range(-0.031, 0.03), -0.087, -0.003)
			mill.rod(point, next, 0.012, MOSS.darkened(0.42), 1.0, 4)
			var side := 1.0 if leaf % 2 == 0 else -1.0
			var tip := next + Vector3(side * _random.randf_range(0.09, 0.174), -0.072, 0.054)
			mill.leaf(point, tip, 0.069, _shade(MOSS, 0.3), Vector3.BACK)
			point = next

func _window_box(mill: Joinery) -> void:
	var rim := Vector3(0.84, 0.9, 1.68)
	mill.block(rim + Vector3.DOWN * 0.128, Vector3(1.11, 0.244, 0.31), CEDAR, Basis.IDENTITY, 1.07)
	mill.beam(rim + Vector3.LEFT * 0.61, rim + Vector3.RIGHT * 0.61, 0.07, 0.356, OAK)
	for side: float in [-1.0, 1.0]:
		mill.block(rim + Vector3(side * 0.46, -0.13, 0.16), Vector3(0.066, 0.245, 0.044), IRON)
		mill.oval(rim + Vector3(side * 0.46, -0.13, 0.18), Vector3.ONE * 0.024, BRASS)
	for index in 15:
		var root := rim + Vector3((index - 7) * 0.073, 0.023, 0.104)
		var tip := root + Vector3(0.083 * cos(index * 2.43), _random.randf_range(0.035, 0.15), 0.069)
		mill.leaf(root, tip, 0.053, _shade(MOSS), Vector3(0, 0.5, 1))
		var length := _random.randf_range(0.05, 0.39)
		for leaf in 3:
			var base := root + Vector3(0, -leaf * length * 0.31, 0.09)
			mill.leaf(base, base + Vector3(0.081 * sin(index + leaf * PI), -length * 0.46, 0.036), 0.049, _shade(MOSS), Vector3.BACK)
		if index % 3 == 1:
			var flower := tip + Vector3.UP * 0.052
			mill.rod(root, flower, 0.008, MOSS, 0.9, 4)
			for petal in 6:
				var end := flower + Vector3.UP.rotated(Vector3.BACK, index + petal * TAU / 6.0) * 0.079
				mill.leaf(flower, end, 0.028, Color("ffeabe"), Vector3.BACK)
			mill.oval(flower + Vector3.BACK * 0.023, Vector3.ONE * 0.025, BRASS, Basis.IDENTITY, 6)

func _door(mill: Joinery) -> void:
	var center := Vector3(-0.56, 1.25, 1.54)
	mill.block(Vector3(-0.56, 0.1, 1.56), Vector3(1.44, 0.2, 0.48), STONE, Basis.IDENTITY, 0.94, MASONRY)
	for index in 6:
		var offset := (index - 2.5) * 0.16
		var height := 1.05 + sqrt(0.25 - offset * offset)
		mill.block(center + Vector3(offset, height * 0.5 - 1.05, 0), Vector3(0.16, height, 0.13), _shade(Color("a43e25")))
	for side in [-0.55, 0.55]:
		mill.block(center + Vector3(side, -0.51, 0.01), Vector3(0.16, 1.1, 0.22), HEARTWOOD)
	for segment in 9:
		var pose := Basis(Vector3.BACK, (segment - 4.0) * PI / 9.0)
		mill.block(center + pose.y * 0.56, Vector3(0.224, 0.19, 0.24), _shade(CEDAR), pose, 1.14)
	var eye := center + Vector3(0, 0.072, 0.07)
	mill.rod(eye, eye + Vector3.BACK * 0.04, 0.233, BRASS, 0.95, 16)
	mill.rod(eye + Vector3.BACK * 0.035, eye + Vector3.BACK * 0.05, 0.182, LIGHT, 1.0, 16, Joinery.GLOW)
	for axis in [Vector3.UP, Vector3.RIGHT]:
		mill.block(eye + Vector3.BACK * 0.06, axis * 0.36 + Vector3.ONE * 0.036, HEARTWOOD)
	for level in [-0.77, -0.15]:
		mill.block(center + Vector3(-0.335, level, 0.08), Vector3(0.34, 0.088, 0.05), IRON, Basis.IDENTITY, 0.78, Joinery.MATTE)
		for offset in [-0.44, -0.23]:
			mill.oval(center + Vector3(offset, level, 0.11), Vector3.ONE * 0.022, BRASS)
	mill.oval(center + Vector3(0.31, -0.36, 0.125), Vector3.ONE * 0.076, BRASS)

func _window(mill: Joinery, center: Vector3, width: float) -> void:
	mill.block(center + Vector3.BACK * 0.032, Vector3(width + 0.19, 1.0, 0.12), HEARTWOOD)
	mill.block(center + Vector3.BACK * 0.132, Vector3(0.06, 0.84, 0.064), CEDAR)
	mill.beam(center + Vector3(-width * 0.48, 0, 0.13), center + Vector3(width * 0.48, 0, 0.13), 0.068, 0.06, CEDAR)
	for side: float in [-1.0, 1.0]:
		for pane: float in [-1.0, 1.0]:
			mill.block(center + Vector3(width * side * 0.234, pane * 0.2, 0.104), Vector3(width * 0.41, 0.344, 0.048), LIGHT if pane > 0 else Color("ff902e"), Basis.IDENTITY, 1.0, Joinery.GLOW)
		mill.block(center + Vector3((width + 0.055) * side * 0.5, 0, 0.134), Vector3(0.12, 0.97, 0.15), CEDAR)
		mill.beam(center + Vector3(-width * 0.5 - 0.18, side * 0.46, 0.11), center + Vector3(width * 0.5 + 0.18, side * 0.46, 0.11), 0.12, 0.29, OAK)

func _lantern(mill: Joinery, center: Vector3) -> void:
	mill.block(center + Vector3(0, 0.49, -0.19), Vector3(0.11, 0.1, 0.7), CEDAR)
	mill.beam(center + Vector3(0, 0.21, -0.46), center + Vector3(0, 0.5, -0.094), 0.069, 0.075, HEARTWOOD, Vector3.RIGHT)
	mill.block(center + Vector3(0, 0.49, 0.058), Vector3(0.117, 0.12, 0.048), IRON)
	mill.rod(center + Vector3.UP * 0.24, center + Vector3.UP * 0.56, 0.026, IRON)
	mill.block(center, Vector3(0.24, 0.31, 0.24), Color("ffcc63"), Basis.IDENTITY, 1.0, Joinery.GLOW)
	for side in [-0.123, 0.123]:
		for offset in [-0.123, 0.123]:
			mill.block(center + Vector3(side, 0, offset), Vector3(0.03, 0.34, 0.03), IRON)
		mill.block(center + Vector3.UP * side * 1.4, Vector3(0.32, 0.058, 0.32), BRASS)
	mill.rod(center + Vector3.UP * 0.19, center + Vector3.UP * 0.31, 0.273, IRON, 0.24, 4)
	var lamp := OmniLight3D.new()
	lamp.position = mill.frame * center
	lamp.light_color = Color("ffae59")
	lamp.light_energy = 1.16
	lamp.light_specular = 0.055
	lamp.omni_range = 2.35
	lamp.omni_attenuation = 1.45
	lamp.light_size = 0.16
	lamp.light_volumetric_fog_energy = 0.25
	add_child(lamp)

func _pitch(distance: float) -> float:
	return 3.08 + 2.08 * pow(1.0 - distance / 2.38, 1.43)

func _roof(mill: Joinery) -> void:
	for side: float in [-1.0, 1.0]:
		for row in 6:
			var inner := row * 0.372
			var outer := inner + 0.372
			var start := Vector3(side * inner, _pitch(inner), 0.0)
			var end := Vector3(side * outer, _pitch(outer), 0.0)
			var direction := start.direction_to(end)
			var axes := Basis(direction.cross(Vector3.BACK), direction, Vector3.BACK)
			for edge in [-1.0, 1.0]:
				var offset := Vector3(0, -0.064, edge * 1.59)
				mill.beam(start + offset - direction * 0.046, end + offset + direction * 0.075, 0.24, 0.41, CEDAR)
			for column in range(-5, 6):
				var width := 0.318
				var depth := column * width + (row % 2 - 0.5) * 0.071
				var center := (start + end) * 0.5 + Vector3(0, 0.105, depth) + direction * 0.046
				var tile := _shade(Color("574958"), 0.21)
				var pose := axes.rotated(Vector3.BACK, 0.104 * side)
				mill.block(center, Vector3(0.114, start.distance_to(end) + _random.randf_range(0.09, 0.21), width), tile, pose, 1.03)
				var drift := cos(row * 0.56 + column * 0.84 + side * 0.87)
				if drift + _random.randf() * 0.61 > 1.075 - 0.4 * float(row == 0):
					var normal := -side * pose.x
					var size := _random.randf_range(0.17, 0.3)
					if row == 5 or absi(column) == 5:
						size *= 0.54
					_moss(mill, center + normal * 0.057, Basis(pose.y, normal, pose.z * side), size)
	for index in 9:
		var center := Vector3(0, 5.2, index * 0.394 - 1.576)
		mill.rod(center - Vector3.BACK * 0.209, center + Vector3.BACK * 0.209, 0.17, _shade(CEDAR), 0.95, 10, Joinery.TIMBER)
		_moss(mill, center + Vector3.UP * 0.13, Basis.IDENTITY, 0.13 if index == 0 or index == 8 else 0.24)

func _moss(mill: Joinery, center: Vector3, pose: Basis, size: float) -> void:
	mill.oval(center, Vector3(size, size * 0.24, size * 0.91), _shade(MOSS), pose)
	for index in 18:
		var angle := index * 2.4
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * size
		var root := center + pose.y * size * 0.22 + pose * offset * _random.randf_range(0.14, 0.78)
		var tip := root + pose * offset * _random.randf_range(0.35, 0.95) - pose.y * size * 0.28
		mill.leaf(root, tip, size * 0.26, _shade(MOSS, 0.24), pose.y)

func _axle(mill: Joinery) -> void:
	mill.rod(HUB + Vector3.LEFT * 0.85, HUB + Vector3.RIGHT * 0.92, 0.15, HEARTWOOD, 1.0, 12, Joinery.TIMBER)
	var support := HUB + Vector3.RIGHT * 0.7
	for side: float in [-1.0, 1.0]:
		mill.beam(support + Vector3(0, -1.42, side * 0.56), support, 0.21, 0.23, CEDAR, Vector3.RIGHT)
		mill.block(support + Vector3(0, -1.34, side * 0.56), Vector3(0.41, 0.36, 0.4), STONE, Basis.IDENTITY, 0.88, MASONRY)
	mill.block(support + Vector3.DOWN * 0.14, Vector3(0.32, 0.2, 0.73), OAK)
	mill.rod(support + Vector3.RIGHT * 0.13, support + Vector3.RIGHT * 0.26, 0.187, IRON, 0.9, 12)
	mill.rod(support + Vector3.RIGHT * 0.24, support + Vector3.RIGHT * 0.28, 0.095, BRASS, 0.8, 8)

func _waterwheel() -> ArrayMesh:
	var rotor := Joinery.new()
	rotor.rod(Vector3.LEFT * 0.57, Vector3.RIGHT * 0.57, 0.28, CEDAR, 1.0, 16, Joinery.TIMBER)
	for index in 20:
		var pose := Basis(Vector3.RIGHT, TAU * index / 20.0)
		rotor.beam(pose.y * 1.33 - Vector3.RIGHT * 0.397, pose.y * 1.33 + Vector3.RIGHT * 0.397, 0.308, 0.081, _shade(OAK), pose.z.rotated(Vector3.RIGHT, 0.13))
		for side: float in [-1.0, 1.0]:
			var hub := Vector3.RIGHT * side * 0.414
			var rim := hub + pose.y * 1.349
			if index % 2 == 0:
				_rim(rotor, hub, TAU * index / 20.0)
				rotor.block(hub + pose.y * 0.703, Vector3(0.126, 1.153, 0.128), _shade(OAK), pose)
				rotor.block(rim, Vector3(0.176, 0.339, 0.106), IRON, pose, 1.0, Joinery.MATTE)
				for radius in [1.27, 1.43]:
					rotor.oval(hub + pose.y * radius + Vector3.RIGHT * side * 0.085, Vector3(0.022, 0.029, 0.029), BRASS)
	for side: float in [-1.0, 1.0]:
		var axis := Vector3.RIGHT * side
		rotor.rod(axis * 0.47, axis * 0.54, 0.31, IRON, 1.0, 16)
		rotor.rod(axis * 0.56, axis * 0.59, 0.231, OAK, 0.96, 12)
	return rotor.bake()

func _rim(rotor: Joinery, hub: Vector3, start: float) -> void:
	const SECTION := [
		Vector4(0.079, 1.235, 1.0, -0.07), Vector4(0.079, 1.469, 1.0, 0.07),
		Vector4(0.059, 1.494, 0.19, 1.0), Vector4(-0.059, 1.494, -0.19, 1.0),
		Vector4(-0.079, 1.469, -1.0, 0.07), Vector4(-0.079, 1.235, -1.0, -0.07),
		Vector4(-0.05, 1.212, -0.16, -1.0), Vector4(0.05, 1.212, 0.16, -1.0)
	]
	var timber := _shade(OAK)
	for step in 9:
		var angle := start + TAU * step / 80.0
		var radial := Vector3(0, cos(angle), sin(angle))
		for corner in 9:
			var profile: Vector4 = SECTION[corner % 8]
			var point := hub + Vector3.RIGHT * profile.x + radial * profile.y
			var normal := Vector3.RIGHT * profile.z + radial * profile.w
			var tint := timber.darkened(0.16 if absf(profile.w) > 0.9 else 0.0)
			var across := profile.y + profile.x * 0.11 if absf(profile.z) > 0.9 else profile.x + profile.y
			rotor.vertex(point, normal.normalized(), Color(tint, Joinery.FINISH[Joinery.TIMBER]), Vector2(across, angle * 1.35))
		if step > 0:
			rotor.strip(8)

func _stream(mill: Joinery, field: Texture2D) -> void:
	_spring(mill)
	var surface := Current.new()
	surface.build()
	var gravel := RandomNumberGenerator.new()
	gravel.seed = 5729
	for index in surface.left.size():
		for cluster in 3:
			var across := gravel.randf_range(0.06, 0.94)
			var center := surface.left[index].lerp(surface.right[index], across)
			var radius := gravel.randf_range(0.021, 0.079) + absf(across - 0.5) * 0.085
			var size := Vector3(radius, radius * gravel.randf_range(0.31, 0.72), radius * 1.28)
			var tint := STONE.lerp(Color("8f7562"), gravel.randf()).lightened(gravel.randf_range(-0.2, 0.18))
			mill.oval(center, size, tint, Basis(Vector3.UP, gravel.randf() * PI), 6, MASONRY)
	for bank: PackedVector3Array in [surface.left, surface.right]:
		for index in range(0, bank.size(), 2):
			var shore := bank[index]
			if shore.x < 2.04 and shore.z < 1.77:
				continue
			var size := _random.randf_range(0.073, 0.22)
			if shore.x > 3.8 or shore.x < -6.68:
				size *= 1.85
			if _random.randf() < 0.76:
				_stone(mill, shore, Vector3(size, size * 0.73, size * 1.14))
			if _random.randf() < 0.7:
				_tuft(mill, shore + Vector3(0.06, 0, 0.09))
			if _random.randf() < 0.16:
				var stalk := Vector3(_random.randf_range(-0.075, 0.075), _random.randf_range(0.28, 0.52), 0.05)
				mill.rod(shore, shore + stalk, 0.013, MOSS, 0.7, 5)
				mill.rod(shore + stalk * 0.86, shore + stalk * 1.12, 0.024, Color("b76b3c"), 0.9, 7)
	var pool := MeshInstance3D.new()
	pool.name = "Millrace"
	pool.mesh = surface.bake()
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var water := ShaderMaterial.new()
	water.shader = preload("res://scenes/dawn/mill/water.gdshader")
	water.set_shader_parameter("ripples", field)
	water.set_shader_parameter("impact", Current.IMPACT)
	pool.material_override = water
	add_child(pool)

func _spring(mill: Joinery) -> void:
	for level in 4:
		var taper := 1.0 - level * 0.082
		for index in 3:
			var center := Vector3(2.79 + (index - 1) * 0.84 * taper, 0.29 + level * 0.91, -2.99 - level * 0.105)
			var slab := Vector3(0.73 * taper, _random.randf_range(0.69, 0.93), 1.27 * taper)
			_stone(mill, center, slab)
	_stone(mill, Vector3(2.69, 3.53, -3.69), Vector3(0.87, 0.51, 0.67))
	_stone(mill, Vector3(2.69, 4.24, -3.98), Vector3(0.79, 0.49, 0.62))
	for side: float in [-1.0, 1.0]:
		_stone(mill, Vector3(2.7 + 0.76 * side, 3.53, -3.17), Vector3(0.44, 0.78, 0.81))
		_stone(mill, Vector3(2.86 + side * 0.91, 0.37, -2.02), Vector3(0.59, 0.91, 0.62))
		var foot := Vector3(2.72 + side * 0.62, 0.02, -1.65)
		var post := foot + Vector3.UP * 3.29
		mill.beam(foot, post, 0.175, 0.19, HEARTWOOD)
		mill.beam(post - Vector3.UP * 1.06, post + Vector3.BACK * 1.03 - Vector3.UP * 0.28, 0.13, 0.13, CEDAR, Vector3.RIGHT)
		var rail := Vector3.RIGHT * side * 0.39
		mill.beam(Current.SILL + rail, Current.LIP + rail, 0.29, 0.091, OAK, Vector3.RIGHT)
	mill.beam(Current.SILL - Vector3.UP * 0.143, Current.LIP - Vector3.UP * 0.143, 0.094, 0.84, CEDAR, Vector3.RIGHT)
	for index in 4:
		var cleat := Current.SILL.lerp(Current.LIP, (index + 0.52) * 0.25)
		mill.beam(cleat + Vector3(-0.71, -0.239, 0), cleat + Vector3(0.71, -0.239, 0), 0.12, 0.14, HEARTWOOD)
		for side: float in [-1.0, 1.0]:
			var strap := cleat + Vector3.RIGHT * side * 0.39
			mill.block(strap, Vector3(0.106, 0.31, 0.075), IRON, Basis.IDENTITY, 1.0, Joinery.MATTE)
			mill.oval(strap + Vector3.RIGHT * side * 0.054, Vector3.ONE * 0.026, BRASS)

func _outcrop(mill: Joinery) -> void:
	var outlet := Vector3(-10.76, 0, 3.74)
	for side: float in [-1.0, 1.0]:
		var bank := outlet + Vector3.BACK * side * 1.37
		_stone(mill, bank, Vector3(1.33, 1.29, 0.73))
		_stone(mill, bank + Vector3(0.82, 0, 0.06), Vector3(0.92, 0.77, 0.54))
		_stone(mill, bank + Vector3(-0.15, 0.87, 0.07), Vector3(1.26, 0.86, 0.75))
		for index in 9:
			_tuft(mill, bank + Vector3(_random.randf_range(0.8, 1.9), 0, _random.randf_range(-0.6, 0.6)))
	_stone(mill, outlet + Vector3(-0.84, 0.04, 0), Vector3(0.63, 1.12, 1.64))
	_stone(mill, outlet + Vector3(0, 1.13, 0), Vector3(1.18, 0.74, 1.93))

func _stone(mill: Joinery, origin: Vector3, size: Vector3) -> void:
	var turn := Basis(Vector3.UP, _random.randf_range(-0.9, 0.9))
	var first := mill.vertices.size()
	mill.oval(origin, size, _shade(STONE, 0.25), turn, 10, MASONRY)
	for index in range(first, mill.vertices.size()):
		var point := mill.vertices[index] - origin
		var cut := Vector3(point.x * (1.0 - point.y * 0.27), point.y + point.z * 0.19, point.z + point.x * 0.23)
		cut.y = minf(cut.y, size.y * 0.82 + point.x * 0.17)
		mill.vertices[index] = origin + cut
		mill.colors[index] = mill.colors[index].darkened(sin(point.dot(Vector3(81, 64, 48))) * 0.14)
	if size.y > 0.31:
		_moss(mill, origin + Vector3.UP * size.y * 0.79, turn, minf(size.x, size.z) * 0.85)

func _tuft(mill: Joinery, origin: Vector3) -> void:
	for index in 9:
		var angle := _random.randf() * TAU
		var facing := Vector3(cos(angle), 0.0, sin(angle))
		var width := _random.randf_range(0.018, 0.043)
		var height := _random.randf_range(0.13, 0.37)
		var tip := origin + (Vector3.UP + facing * 0.71) * height
		mill.leaf(origin + facing * 0.04, tip, width, _shade(Color("77943f"), 0.35), Vector3.UP)
