extends Node3D

const Joinery := preload("../village/joinery.gd")
const GRANITE := Color("716e72")
const IVORY := Color("ead3a5")
const OAK := Color("584337")
const IRON := Color("473631")
const MOSS := Color("819343")
const HEARTH := Vector3(1.31, 1.57, 0.56)
const FIREPIT := Vector3(-0.49, 0.45, -1.96)

var _random := RandomNumberGenerator.new()
var _fire := OmniLight3D.new()
var _time := 0.0

func setup() -> void:
	_random.seed = 7386
	var barrow := Joinery.new()
	_vault(barrow)
	_crags(barrow)
	_overgrowth(barrow)
	_stag(barrow)
	_banner(barrow)
	_lantern(barrow)
	_embers(barrow)
	var stone := MeshInstance3D.new()
	stone.name = "Barrow"
	stone.mesh = barrow.bake()
	var surface := ShaderMaterial.new()
	surface.shader = preload("weathering.gdshader")
	var noise := FastNoiseLite.new()
	noise.frequency = 0.055
	noise.fractal_octaves = 5
	var image := noise.get_seamless_image(256, 256)
	image.generate_mipmaps()
	surface.set_shader_parameter(&"grain", ImageTexture.create_from_image(image))
	surface.set_shader_parameter(&"firepit", FIREPIT)
	stone.material_override = surface
	add_child(stone)
	_fire.position = HEARTH + Vector3(-0.24, 0.02, 0.29)
	_fire.light_color = Color("ff912f")
	_fire.omni_range = 4.1
	_fire.omni_attenuation = 1.19
	_fire.light_size = 0.38
	_fire.light_specular = 0.12
	add_child(_fire)

func _process(delta: float) -> void:
	_time += delta
	_fire.light_energy = 4.2 + 0.34 * sin(_time * 6.4) + 0.21 * sin(_time * 15.7)

func _rock(stone: Joinery, center: Vector3, radius: Vector3, tilt: float, color := GRANITE, wedge := 0.0) -> void:
	var axes := Basis(Vector3.BACK, tilt) * Basis(Vector3.UP, _random.randf_range(-0.16, 0.16))
	var bevel := _random.randf_range(0.54, 0.78)
	var tint := color * _random.randf_range(0.85, 1.13)
	var start := stone.vertices.size()
	var sides := [Vector2(-bevel, 1), Vector2(bevel, 1), Vector2(1, bevel), Vector2(1, -bevel),
			Vector2(bevel, -1), Vector2(-bevel, -1), Vector2(-1, -bevel), Vector2(-1, bevel)]
	var lean := _random.randf_range(-0.18, 0.18)
	for ring in 4:
		var cap := ring == 0 or ring == 3
		var height: float = [-1.0, -0.74, 0.63, 1.0][ring]
		var width := 0.76 if cap else 1.0
		for index in 9:
			if index == 8:
				var seam := stone.vertices.size() - 8
				stone.vertex(stone.vertices[seam], stone.normals[seam], stone.colors[seam], Vector2.ZERO)
				continue
			var edge: Vector2 = sides[index]
			var corner := Vector3(edge.x * width * (1.0 + height * wedge) + height * lean, height, edge.y * width)
			corner += Vector3(_random.randf_range(-0.12, 0.12), _random.randf_range(-0.13, 0.13), _random.randf_range(-0.095, 0.095))
			var normal := Vector3(edge.x, height * (2.1 if cap else 0.32), edge.y)
			var shade := tint * (0.86 + 0.12 * height + _random.randf_range(-0.055, 0.055))
			stone.vertex(center + axes * (corner * radius), axes * normal, Color(shade, 0.89 if wedge > 0 else 0.84), Vector2.ZERO)
		if ring > 0:
			stone.strip(8)
	for corner in range(1, 7):
		stone.indices.append_array(PackedInt32Array([start, start + corner, start + corner + 1, start + 27, start + 28 + corner, start + 27 + corner]))

func _vault(stone: Joinery) -> void:
	for row in 3:
		var depth := 0.55 - row * 1.72
		var shade := GRANITE.darkened(row * 0.3)
		for side: int in [-1, 1]:
			_rock(stone, Vector3(side * 2.67, 0.42, depth), Vector3(0.88, 0.92, 1.06), side * -0.15, shade)
			_rock(stone, Vector3(side * 2.57, 1.77, depth), Vector3(0.75, 0.67, 1.0), side * 0.05, shade)
		for index in range(-3, 4):
			var angle := index * 0.413 + _random.randf_range(-0.035, 0.035)
			var center := Vector3(2.55 * sin(angle), 1.68 + 2.83 * cos(angle), depth)
			_rock(stone, center, Vector3(0.62, 0.78, _random.randf_range(1.0, 1.18)), -angle, shade, 0.24)
	_rock(stone, Vector3(0.0, 2.5, -4.18), Vector3(3.55, 3.13, 1.2), 0.1, Color("19141a"))
	for step in 5:
		for side: int in [-1, 1]:
			var depth := 2.15 - 0.98 * step
			_rock(stone, Vector3(side * 0.93, -0.018 + step * 0.085, depth), Vector3(1.07, 0.118, 0.635), 0.0, Color("736054"))

func _crags(stone: Joinery) -> void:
	_rock(stone, Vector3(0.27, 5.26, -1.42), Vector3(2.54, 1.33, 2.31), -0.19)
	_rock(stone, Vector3(-1.06, 5.32, -0.75), Vector3(1.56, 1.07, 1.87), 0.36)
	for side: int in [-1, 1]:
		_rock(stone, Vector3(side * 2.79, 2.91, -1.42), Vector3(1.34, 2.93, 2.4), side * 0.31)
		_rock(stone, Vector3(side * 3.35, 1.16, 0.36), Vector3(0.98, 2.37, 1.15), side * 0.19)
		_rock(stone, Vector3(side * 3.17, 0.32, 1.71), Vector3(0.94, 1.48, 0.84), side * -0.18)
		_rock(stone, Vector3(side * 3.91, 0.04, 1.45), Vector3(0.65, 1.12, 0.85), side * 0.37)
		for index in 34:
			var size := _random.randf_range(0.035, 0.31)
			var center := Vector3(side * _random.randf_range(1.62, 4.52), 0.05, _random.randf_range(1.42, 2.6))
			_rock(stone, center, Vector3(size, size * _random.randf_range(0.6, 1.82), size), _random.randf_range(-0.7, 0.7))

func _overgrowth(barrow: Joinery) -> void:
	var shell := barrow.indices.size()
	barrow.limb([Vector4(1.25, 6.21, -1.61, 0.44), Vector4(1.98, 5.94, 0.14, 0.29), Vector4(2.08, 5.08, 1.15, 0.205),
			Vector4(2.87, 4.26, 1.21, 0.143), Vector4(3.21, 3.38, 1.04, 0.128), Vector4(3.01, 2.92, 1.56, 0.102),
			Vector4(2.69, 2.12, 1.73, 0.084), Vector4(2.51, 1.61, 2.07, 0.06), Vector4(2.34, 0.23, 2.45, 0.012)], OAK, 11)
	barrow.limb([Vector4(1.94, 5.63, 0.81, 0.117), Vector4(2.15, 5.02, 1.33, 0.095), Vector4(2.69, 4.31, 1.34, 0.087),
			Vector4(3.09, 3.84, 1.29, 0.07), Vector4(3.09, 3.32, 1.2, 0.054), Vector4(2.74, 3.05, 1.25, 0.023),
			Vector4(2.44, 2.72, 1.13, 0.009)], OAK.darkened(0.25), 7)
	barrow.limb([Vector4(2.94, 2.82, 1.56, 0.065), Vector4(3.14, 2.41, 1.56, 0.057), Vector4(2.82, 1.96, 1.67, 0.046),
			Vector4(2.91, 1.69, 2.29, 0.036), Vector4(3.34, 1.41, 2.41, 0.029), Vector4(3.61, 0.77, 2.45, 0.004)], OAK, 6)
	barrow.limb([Vector4(2.75, 4.43, 1.17, 0.13), Vector4(3.34, 3.97, 0.84, 0.106), Vector4(3.83, 3.02, 0.94, 0.081),
			Vector4(3.79, 2.42, 1.22, 0.058), Vector4(4.22, 1.35, 1.46, 0.024), Vector4(4.29, 0.42, 1.4, 0.005)], OAK, 8)
	barrow.limb([Vector4(-0.4, 6.13, -0.91, 0.36), Vector4(-0.78, 6.21, 0.4, 0.24), Vector4(-1.65, 5.58, 1.06, 0.18),
			Vector4(-2.51, 4.88, 1.01, 0.15), Vector4(-2.98, 3.69, 1.18, 0.086), Vector4(-3.39, 3.08, 1.35, 0.013)], OAK, 10)
	barrow.limb([Vector4(-1.35, 5.96, 0.98, 0.14), Vector4(-2.31, 5.59, 0.25, 0.09), Vector4(-2.83, 4.92, 0.36, 0.064),
			Vector4(-3.72, 4.08, 0.32, 0.054), Vector4(-3.97, 2.68, 0.53, 0.014)], OAK, 7)
	for index in range(0, shell, 3):
		var first := barrow.vertices[barrow.indices[index]]
		var second := barrow.vertices[barrow.indices[index + 1]]
		var third := barrow.vertices[barrow.indices[index + 2]]
		var normal := (third - first).cross(second - first)
		if normal.y < 0.07 or first.z < -0.58 or first.y < 0.62 or first.y < 4.12 and absf(first.x) < 2.48:
			continue
		for tuft in mini(6, floori(normal.y * 4.8 + _random.randf())):
			var position := first.lerp(second, _random.randf()).lerp(third, _random.randf())
			var size := _random.randf_range(0.18, 0.39)
			if absf(position.x) > 4.52 or position.z > 2.38 or position.z < 0.24 or position.y > 6.92:
				continue
			var shade := MOSS.darkened(_random.randf_range(0.03, 0.27))
			var droop := _random.randf_range(0.46, 1.23)
			for layer in 3:
				for blade in 8:
					var along := 1.0 - blade / 7.0
					var arc := sin(along * PI)
					var height := 0.35 * arc - 0.07
					var offset := -0.75
					if layer == 1:
						offset = 0.18 + 0.49 * arc
						height += _random.randf_range(-0.13, 0.23)
					elif layer == 2:
						offset = 0.36 + 0.45 * arc
						height = -_random.randf_range(0.2, 1.12) * droop
						along += _random.randf_range(-0.081, 0.081)
					var point := position + Vector3(along * 2.0 - 1.0, height, offset) * size
					var outward := Vector3(along - 0.5, 1.0 - layer * 0.45, layer * 0.51)
					barrow.vertex(point, outward, Color(shade.darkened(0.19 * absf(layer - 1) + _random.randf_range(-0.14, 0.13)), 0.1), Vector2(along, layer))
				if layer > 0:
					barrow.strip(7)
	for side: int in [-1, 1]:
		for clump in 6:
			var base := Vector3(side * _random.randf_range(1.55, 4.1), 0.069, _random.randf_range(2.31, 2.71))
			for frond in 5:
				var radial := Vector3.RIGHT.rotated(Vector3.UP, _random.randf_range(-0.19, PI + 0.19))
				var size := _random.randf_range(0.23, 0.68)
				var end := base + (radial + Vector3.UP * _random.randf_range(0.41, 1.04)) * size
				var elbow := base.lerp(end, 0.44) + Vector3.UP * size * 0.28
				var tone := MOSS.darkened(_random.randf_range(0.08, 0.36))
				barrow.leaf(base, elbow, size * 0.037, tone, Vector3.UP)
				barrow.leaf(elbow, end, size * 0.035, tone, Vector3.UP)
				for pair in 6:
					var along := pair / 6.0
					var start := base.lerp(elbow, along * 2.0) if along < 0.5 else elbow.lerp(end, along * 2.0 - 1.0)
					for direction: int in [-1, 1]:
						var reach := (radial + radial.cross(Vector3.UP) * direction) * (1.45 - along) * size * 0.143
						barrow.leaf(start, start + reach, size * 0.042, tone, Vector3.UP)

func _stag(relics: Joinery) -> void:
	relics.frame = Transform3D(Basis(Vector3.BACK, -0.055), Vector3(0.0, 4.62, 1.88))
	relics.rod(Vector3(0.0, 0.14, -0.96), Vector3(0.0, 0.14, -0.14), 0.27, OAK, 1.25, 9, Joinery.TIMBER)
	for side: int in [-1, 1]:
		for binding in 5:
			var start := Vector3((0.434 + 0.033 * binding) * side, 0.262, 0.067)
			relics.rod(start, start + Vector3(side * 0.031, 0.003, 0.004), 0.151 - binding * 0.003, Color("976a3a"), 1.02, 10, Joinery.TIMBER)
	var crown: Array[Vector4] = [Vector4(-0.86, 0.135, 0.105, 0.37), Vector4(-0.72, 0.19, 0.17, 0.31),
			Vector4(-0.38, 0.205, 0.195, 0.23), Vector4(-0.2, 0.34, 0.23, 0.135),
			Vector4(-0.06, 0.419, 0.28, 0.105), Vector4(0.11, 0.424, 0.31, 0.074),
			Vector4(0.29, 0.362, 0.34, 0.008), Vector4(0.46, 0.23, 0.235, 0.0), Vector4(0.52, 0.009, 0.01, 0.0)]
	for row in 33:
		var level := mini(row >> 2, crown.size() - 2)
		var section := crown[level].lerp(crown[level + 1], row * 0.25 - level)
		for index in 49:
			var angle := TAU * (index / 48.0 - 0.5)
			var normal := Vector3(sin(angle), pow(float(row) / 32.0, 5.0) - 0.08, cos(angle))
			var point := Vector3(normal.x * section.y, section.x, normal.z * section.z + section.w)
			var lateral := absf(angle) - 0.81
			var eye := Vector2(lateral * 2.45, (section.x - 0.18 * lateral) * 8.0).length()
			var nose := Vector2((absf(angle) - 0.56 - 1.15 * (section.x + 0.74)) * 3.2, (section.x + 0.76) * 5.6).length()
			var cavity := minf(eye, nose)
			point += normal * (0.054 * smoothstep(1.63, 1.05, cavity) - 0.16 * smoothstep(1.0, 0.46, cavity))
			point.y += 0.11 * smoothstep(-0.66, -0.86, section.x) * (0.6 + 0.42 * cos(angle * 5.0))
			var shade := IVORY.darkened(0.13 - section.x * 0.16).lerp(Color("25171a"), smoothstep(1.03, 0.77, cavity))
			relics.vertex(point, normal, Color(shade, 0.0), Vector2(angle, section.x))
		if row > 0:
			relics.strip(48)
	var horn_start := relics.vertices.size()
	for side: int in [-1, 1]:
		var first := relics.indices.size()
		var mirror := Basis.IDENTITY.scaled(Vector3(side, 1, 1))
		var mount := relics.frame
		relics.frame = mount * Transform3D(mirror, Vector3.ZERO)
		relics.limb([Vector4(0.157, -0.33, 0.135, 0.059), Vector4(0.331, -0.227, 0.119, 0.049), Vector4(0.421, -0.07, 0.082, 0.046), Vector4(0.391, 0.135, 0.023, 0.02)], IVORY, 8)
		relics.limb([Vector4(0.225, 0.23, 0, 0.156), Vector4(0.54, 0.26, 0.074, 0.12), Vector4(1.11, 0.34, 0.17, 0.105),
				Vector4(1.61, 0.57, 0.25, 0.089), Vector4(1.89, 0.98, 0.19, 0.058), Vector4(1.81, 1.42 + side * 0.08, 0.11, 0.005)], IVORY, 12)
		relics.limb([Vector4(1.01, 0.32, 0.16, 0.089), Vector4(1.27, 0.64, 0.21, 0.07), Vector4(1.29, 1.0, 0.24, 0.043), Vector4(1.18, 1.22, 0.21, 0.004)], IVORY, 9)
		relics.limb([Vector4(1.57, 0.55, 0.25, 0.081), Vector4(1.97, 0.66, 0.31, 0.053), Vector4(2.21, 0.96 - side * 0.1, 0.26, 0.004)], IVORY, 9)
		relics.limb([Vector4(0.56, 0.26, 0.071, 0.087), Vector4(0.73, 0.51, 0.24, 0.065), Vector4(0.75, 0.8, 0.4, 0.035), Vector4(0.65, 0.96 - side * 0.1, 0.455, 0.003)], IVORY, 9)
		relics.limb([Vector4(1.87, 0.88, 0.209, 0.06), Vector4(2.08, 1.1, 0.1, 0.044), Vector4(2.11, 1.34 + side * 0.14, -0.08, 0.004)], IVORY, 8)
		if side < 0:
			for index in range(first, relics.indices.size(), 3):
				var corner := relics.indices[index]
				relics.indices[index] = relics.indices[index + 1]
				relics.indices[index + 1] = corner
		relics.frame = mount
	for index in range(horn_start, relics.vertices.size()):
		relics.colors[index].a = 0.0
	relics.frame = Transform3D.IDENTITY

func _banner(relics: Joinery) -> void:
	var pole := Vector3(-2.87, 3.85, 1.88)
	var axis := Vector3(1.87, 0.46, -0.18)
	relics.rod(pole, pole + axis, 0.066, OAK, 1.27, 9, Joinery.TIMBER)
	for along: float in [0.14, 0.84]:
		var knot := pole + axis * along
		relics.rod(knot, knot - Vector3.BACK * 1.24, 0.061, OAK, 1.2, 8, Joinery.TIMBER)
		for wrap in 5:
			var start := knot + axis * (wrap - 2) * 0.019
			relics.rod(start, start + axis * 0.017, 0.096, Color("a58050"), 1.07, 10, Joinery.TIMBER)
	for row in 15:
		var down := row / 14.0
		for index in 37:
			var along := 1.0 - index / 36.0
			var fold := sin(along * TAU * 3 + down * 2.0) + 0.4 * cos(along * TAU * 5 - down * 3.4)
			var drape := sin(PI * along)
			var point := pole + axis * (0.17 + along * 0.65) + Vector3(0.14 * down, -0.21 * drape, 0.11 * fold * minf(down * 5 + drape, 1.0))
			point.y -= down * (1.91 + 0.38 * sin(along * 7.1 + 1.4) + 0.24 * sin(index * 2.1) * pow(down, 5))
			var shade := Color("934747").darkened(0.17 * down - 0.081 * fold)
			relics.vertex(point, Vector3(-cos(along * TAU * 3.0 + down * 2.0), down * 0.15, 0.68), Color(shade, 0.22), Vector2(along, down))
		if row > 0:
			relics.strip(36)

func _lantern(relics: Joinery) -> void:
	var hook := HEARTH + Vector3.UP * 0.79
	relics.beam(hook, hook + Vector3(1.0, 0.21, -0.12), 0.13, 0.16, OAK)
	relics.rod(hook, HEARTH, 0.023, IRON, 1.0, 7, Joinery.METAL)
	relics.rod(HEARTH - Vector3.UP * 0.235, HEARTH + Vector3.UP * 0.235, 0.15, Color("ffcd68"), 1.12, 6, Joinery.GLOW)
	for side: int in [-1, 1]:
		var base := HEARTH + Vector3.UP * 0.218 * side
		relics.rod(base, base + Vector3.UP * 0.062 * side, 0.204, IRON, 1.0, 6, Joinery.METAL)
		relics.rod(base + Vector3.UP * 0.062 * side, base + Vector3.UP * 0.178 * side, 0.218, IRON, 0.28, 6, Joinery.METAL)
	for index in 6:
		var offset := Vector3(cos(index * PI / 3), 0.0, sin(index * PI / 3)) * 0.156
		relics.rod(HEARTH + offset - Vector3.UP * 0.22, HEARTH + offset + Vector3.UP * 0.22, 0.016, IRON, 1.0, 5, Joinery.METAL)

func _embers(barrow: Joinery) -> void:
	for index in 13:
		var radial := Vector3.RIGHT.rotated(Vector3.UP, TAU * index / 13)
		_rock(barrow, FIREPIT + radial * 0.59, Vector3(0.153, _random.randf_range(0.124, 0.21), 0.16), index * 2.23)
	for index in 7:
		var offset := Vector3.RIGHT.rotated(Vector3.UP, index * 1.27) * 0.514
		barrow.rod(FIREPIT + offset, FIREPIT - offset * 0.12 + Vector3.UP * 0.43, 0.089, Color("332024"), 0.75, 7, Joinery.BARK)
	for index in 13:
		var offset := Vector3.RIGHT.rotated(Vector3.UP, index * 2.4) * _random.randf_range(0.045, 0.32)
		var height := 0.83 - offset.length() * 1.41
		var base := FIREPIT + offset
		for ring in 6:
			var along := ring * 0.2
			for side in 8:
				var radial := Vector3.RIGHT.rotated(Vector3.UP, TAU * side / 7)
				var point := base + Vector3.UP * (0.117 + height * along) + radial * 0.102 * (1.0 - along)
				barrow.vertex(point, radial, Color(1.0, 0.73 - along * 0.59, 0.09, 1.0), Vector2(index, along))
			if ring > 0:
				barrow.strip(7)
