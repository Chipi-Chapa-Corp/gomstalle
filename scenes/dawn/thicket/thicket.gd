extends Node3D

const Map := preload("../clearing.gd")
const Shape := preload("../forest/forest.gd").Shape
const Stains := preload("../materials/stains.gd")
const DOCK := 0.35
const FROND := 0.65
const REED := 1.0
const GILT := Color("ceb65e")

var _random := RandomNumberGenerator.new()
var _pressure := PackedVector2Array()

class Canopy extends Shape:
	var roots := PackedVector2Array()

	func attach(foot: Vector3) -> void:
		var start := roots.size()
		roots.resize(points.size())
		for index in range(start, roots.size()):
			roots[index] = Vector2(foot.x, foot.z)

	func mesh() -> ArrayMesh:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = colors
		data[Mesh.ARRAY_TEX_UV] = coordinates
		data[Mesh.ARRAY_TEX_UV2] = roots
		data[Mesh.ARRAY_INDEX] = indices
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		return result

func setup() -> void:
	_random.seed = 42047
	var leaves := ShaderMaterial.new()
	leaves.shader = preload("canopy.gdshader")
	Stains.soak(leaves)
	leaves.set_shader_parameter(&"grain", ImageTexture.create_from_image(preload("../forest/grain.res")))
	_pressure.resize(Map.THICKETS.size())
	for index in Map.THICKETS.size():
		_random.seed = 42047 + 7919 * index
		var plant := Canopy.new()
		_grow(plant, index % 3)
		var patch := MeshInstance3D.new()
		patch.mesh = plant.mesh()
		patch.material_override = leaves
		patch.position = Map.point(Map.THICKETS[index])
		patch.rotation.y = _random.randf_range(0, TAU)
		var spread := Map.thicket_radius(index) + 0.31
		patch.scale = Vector3(spread, _random.randf_range(0.98, 1.08), spread)
		patch.extra_cull_margin = 1.24
		add_child(patch)

func flatten(pressure: PackedVector2Array, delta: float) -> void:
	var speed := 1.0 - exp(-delta * 18.0)
	for index in pressure.size():
		var target := pressure[index]
		if _pressure[index] == target:
			continue
		var next := _pressure[index].slerp(target, speed)
		if delta == 0.0 or next.distance_squared_to(target) < 0.000001:
			next = target
		_pressure[index] = next
		var patch := get_child(index) as MeshInstance3D
		patch.set_instance_shader_parameter(&"tread", next)

func _stem(plant: Shape, spine: PackedVector3Array, width: float, tint: Color) -> void:
	var rings: Array[Vector4] = []
	for index in spine.size():
		var center := spine[index]
		var along := float(index) / (spine.size() - 1)
		rings.append(Vector4(center.x, center.y, center.z, width * (1.0 - 0.61 * along)))
	plant.timber(rings, tint, 5)

func _grow(plant: Canopy, kind: int) -> void:
	var bearing := _random.randf() * TAU
	var companion := Vector3.RIGHT.rotated(Vector3.UP, bearing)
	var other := companion.rotated(Vector3.UP, _random.randf_range(2.0, 3.6))
	if kind == 0:
		_burdock(plant, Vector3.ZERO, _random.randi_range(20, 27), 1.0)
		_bracken(plant, companion * 0.52, _random.randi_range(4, 6), 0.72, 1)
		_sedge(plant, other * 0.6, 3, 0.85)
	elif kind == 1:
		_bracken(plant, Vector3.ZERO, _random.randi_range(24, 30), 1.0, _random.randi_range(2, 5))
		_burdock(plant, companion * 0.46, _random.randi_range(6, 9), 0.62)
		_sedge(plant, other * 0.62, 3, 0.8)
	else:
		_sedge(plant, Vector3.ZERO, _random.randi_range(12, 15), 1.0)
		_bracken(plant, companion * 0.5, _random.randi_range(4, 6), 0.7, 1)
		_burdock(plant, other * 0.52, _random.randi_range(5, 7), 0.55)

func _burdock(plant: Canopy, origin: Vector3, count: int, size: float) -> void:
	for index in count:
		var tier := index * 3 / count
		var axis := Vector3.RIGHT.rotated(Vector3.UP, index * 2.4 + _random.randf_range(-0.15, 0.15))
		var side := axis.cross(Vector3.UP)
		var foot := origin + (axis * _random.randf_range(0.06, 0.30) + Vector3.DOWN * 0.028) * size
		var reach := _random.randf_range(0.34, 0.68) - tier * 0.192
		var height := _random.randf_range(0.2, 0.55) + tier * 0.2
		var joint := origin + (axis * reach + side * _random.randf_range(-0.19, 0.19) + Vector3.UP * height) * size
		var path := PackedVector3Array()
		for step in 7:
			var along := step / 6.0
			path.append(foot.lerp(joint, along) - axis * (0.094 * size * sin(PI * along)))
		_stem(plant, path, 0.026 * size, Color("7d8746"))
		var age := _random.randf_range(0.5, 1.05)
		var length := (_random.randf_range(0.87, 0.99) - reach * 0.78 - tier * 0.081) * size * age
		var breadth := length * _random.randf_range(0.46, 0.61)
		var droop := _random.randf_range(0.08, 0.42) * size * age
		var twist := _random.randf_range(-0.38, 0.38)
		var tint := Color("367c59").lerp(Color("96af50"), _random.randf()).lerp(Color("8f8a3c"), _random.randf_range(0.0, 0.55) * (1.0 - age * 0.6))
		var bite_at := _random.randf_range(0.2, 0.85)
		var bite_side := -1.0 if _random.randf() < 0.5 else 1.0
		var bite_depth := maxf(0.0, _random.randf_range(-0.5, 0.75))
		for step in 21:
			var along := step / 20.0
			var width := breadth * pow(sin(0.032 + 3.105 * along), 0.62) * (1.38 - 0.69 * along)
			var crest := 0.147 * size * age * sin(PI * along) - droop * along * along
			var center := joint + axis * length * along + Vector3.UP * crest
			var slope := (0.46 * cos(PI * along) - 2.0 * droop * along) / length
			var notch := bite_depth * maxf(0.0, 1.0 - absf(along - bite_at) / 0.12)
			for rib in range(-5, 6):
				var across := rib / 5.0
				var edge := absf(across)
				var ripple := sin(31.0 * along + 1.93 * across + index) + 0.6 * sin(13.0 * along - 2.7 * across + 3.1 * index)
				var wing := across * width * (1.0 + 0.066 * edge * ripple) * (1.0 - notch * edge * float(across * bite_side > 0.0))
				var lobe := edge * edge * width * (1.15 * exp(-along * 6.0) + 0.13)
				var lip := wing * (twist - across * (0.48 + ripple * edge * 0.11)) + width * 0.084 * edge
				var point := center + side * wing - axis * lobe + Vector3.UP * lip
				var normal := Vector3.UP - axis * slope - side * (twist - across * (0.86 + 0.28 * ripple))
				var color := tint * (0.78 + 0.22 * along + 0.078 * ripple * edge + 0.062 * tier)
				plant.point(point, normal.normalized(), color, DOCK, Vector2(across, along))
			if step > 0:
				plant.strip(plant.points.size() - 22, 11)
		plant.attach(foot)

func _blade(plant: Shape, root: Vector3, tip: Vector3, arch: Vector3, across: Vector3, breadth: float, tint: Color, species: float) -> void:
	var steps := 6 if species == FROND else 12
	var twist := _random.randf_range(-0.49, 0.49)
	for step in steps:
		var along := float(step) / steps
		var spine := root.lerp(tip, along) + arch * sin(PI * along)
		var axis := (tip - root + arch * PI * cos(PI * along)).normalized()
		var side := across.rotated(axis, twist * along)
		var normal := side.cross(axis).normalized()
		if normal.y < 0.0:
			normal = -normal
		normal = (normal + Vector3.UP * 0.36).normalized()
		var width := breadth * sin(0.34 + 2.80 * along)
		if species == REED:
			width = breadth * sin(1.05 + 2.09 * along)
		var shade := tint * (0.61 + 0.45 * along)
		plant.point(spine - side * width, normal - side * 0.26, shade * 0.93, species, Vector2(-1, along))
		plant.point(spine + normal * width * 0.17, normal, shade * 1.06, species, Vector2(0, along))
		plant.point(spine + side * width, normal + side * 0.26, shade, species, Vector2(1, along))
		if step > 0:
			plant.strip(plant.points.size() - 6, 3)
	var end := plant.points.size()
	plant.point(tip, plant.normals[end - 2], tint.lerp(GILT, 0.25), species, Vector2(0, 1))
	plant.indices.append_array(PackedInt32Array([end - 3, end, end - 2, end - 2, end, end - 1]))

func _bracken(plant: Canopy, origin: Vector3, count: int, size: float, fiddleheads: int) -> void:
	for index in count:
		var tier := index * 3 / count
		var axis := Vector3.RIGHT.rotated(Vector3.UP, index * 2.4 + _random.randf_range(-0.18, 0.18))
		var side := axis.cross(Vector3.UP)
		var foot := origin + (axis * _random.randf_range(0.02, 0.28) + Vector3.DOWN * 0.026) * size
		var height := (_random.randf_range(0.49, 0.65) + tier * 0.212) * size * _random.randf_range(0.8, 1.15)
		var reach := (_random.randf_range(0.86, 1.04) - tier * 0.19) * size
		var turn := _random.randf_range(2.44, 2.91) - tier * 0.31
		var twist := _random.randf_range(-0.29, 0.29)
		var tint := Color("2c7351").lerp(Color("91b640"), _random.randf())
		var spine := PackedVector3Array()
		for step in 16:
			var along := step / 15.0
			var point := foot.lerp(origin + axis * reach, pow(along, 1.68))
			point += Vector3.UP * height * sin(turn * along) + side * twist * along * along
			spine.append(point)
		_stem(plant, spine, 0.016, tint.lerp(GILT, 0.64))
		for step in range(2, 15):
			var along := step / 15.0
			var forward := spine[step].direction_to(spine[step + 1])
			var width := sin(0.12 + 2.82 * along)
			for signum: int in [-1, 1]:
				var base := spine[step].lerp(spine[step + 1], 0.27 if signum < 0 else 0.0)
				var wing := side * signum + Vector3.UP * (twist * signum - 0.27)
				var tip := base + (wing * (0.23 * width) + forward * (0.047 + 0.062 * along)) * size
				var arch := (Vector3.UP * 0.029 * width - forward * 0.021) * size
				var shade := tint * _random.randf_range(0.82, 1.08) * (0.68 + 0.41 * along)
				_blade(plant, base, tip, arch, forward, (0.022 + 0.048 * width) * size, shade, FROND)
		_blade(plant, spine[-2], spine[-1] + spine[-2].direction_to(spine[-1]) * 0.091 * size, Vector3.UP * 0.021 * size, side, 0.033 * size, tint, FROND)
		plant.attach(foot)
	for shoot in fiddleheads:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, shoot * 2.4 + _random.randf_range(0.0, 2.4))
		var side := axis.cross(Vector3.UP)
		var height := _random.randf_range(0.98, 1.18) * size
		var radius := (0.059 + 0.007 * shoot) * size
		var spine := PackedVector3Array([origin + (axis * 0.11 + Vector3.DOWN * 0.02) * size, origin + (axis * 0.16 + Vector3.UP * 0.61) * size])
		for segment in 27:
			var angle := segment * 0.38
			var coil_size := radius * (1.0 - 0.031 * segment)
			var coil := origin + axis * (0.38 * size - coil_size * cos(angle)) + Vector3.UP * (height + coil_size * sin(angle))
			spine.append(coil)
		_stem(plant, spine, 0.012, Color("98af49"))
		for sprout in 11:
			var along := sprout / 10.0
			var joint := spine[1].lerp(spine[2], 0.48 + 0.49 * along)
			var wing := side * (-1 if sprout % 2 else 1)
			var tip := joint + (wing * (0.104 - 0.077 * along) + Vector3.UP * 0.043) * size
			_blade(plant, joint, tip, axis * 0.012 * size, axis, (0.027 - 0.019 * along) * size, Color("92b743"), FROND)
		plant.attach(spine[0])

func _sedge(plant: Canopy, origin: Vector3, clumps: int, size: float) -> void:
	for clump in clumps:
		var axis := Vector3.RIGHT.rotated(Vector3.UP, clump * 2.4 + _random.randf_range(-0.3, 0.3))
		var radial := sqrt(float(clump) / clumps)
		var foot := origin + axis * (0.64 * radial * size) + Vector3.DOWN * 0.024
		for blade in 25:
			var direction := axis.rotated(Vector3.UP, _random.randf_range(-PI, PI))
			var height := (_random.randf_range(0.59, 1.33) - 0.13 * radial) * size
			var lean := _random.randf_range(0.11, 0.47) * size
			var base := foot + direction * _random.randf_range(0.01, 0.11) * size
			var tip := base + direction * lean + Vector3.UP * (height - 1.06 * lean * lean)
			var arch := (Vector3.UP * 0.59 - direction * 0.21) * lean
			var tint := Color("38764f").lerp(Color("b2b54d"), _random.randf())
			if blade >= 18:
				tip = base + direction * (0.21 + 0.65 * lean) + Vector3.UP * (0.03 + 0.15 * lean)
				arch = Vector3.UP * (0.16 + 0.18 * lean) - direction * 0.038
				tint = tint.lerp(Color("977439"), _random.randf_range(0.0, 0.54))
			_blade(plant, base, tip, arch, direction.cross(Vector3.UP), _random.randf_range(0.015, 0.033), tint, REED)
			plant.attach(base)
		var rise := _random.randf_range(1.03, 1.32) * size
		var spine := PackedVector3Array()
		for step in 8:
			var along := step / 7.0
			spine.append(foot + axis * (0.27 * along * along) + Vector3.UP * rise * along)
		_stem(plant, spine, 0.01, Color("9baa47"))
		for branch in 8:
			var reach := 0.165 - 0.014 * branch
			var sway := axis.rotated(Vector3.UP, 2.4 * branch)
			var start := spine[-2].lerp(spine[-1], 0.14 * branch)
			var tip := start + sway * reach + Vector3.UP * (0.064 + branch * 0.009)
			var path := PackedVector3Array()
			for step in 6:
				var along := step / 5.0
				var seed := start.lerp(tip, along) + Vector3.UP * 0.041 * sin(PI * along)
				path.append(seed)
				if step > 1:
					var husk_size := 0.012 - step * 0.0011
					var tint := Color("986332").lerp(Color("d5bd71"), _random.randf())
					var wing := sway.rotated(Vector3.UP, 0.55 if step % 2 else -0.55)
					var awn := wing + Vector3.UP * (1.64 - 0.31 * step)
					var husk: Array[Vector4] = []
					for ring in 4:
						var grain := seed + awn * husk_size * (1.7 * ring)
						var width := husk_size * (0.12 + sin(PI * ring / 3.0))
						husk.append(Vector4(grain.x, grain.y, grain.z, width))
					plant.timber(husk, tint, 4)
			_stem(plant, path, 0.003, GILT)
		plant.attach(foot)
