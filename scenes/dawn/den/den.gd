extends Node3D

const Workshop := preload("../market/workshop.gd")
const Stall := preload("../bazaar/stall.gd")
const RADIUS := preload("../clearing.gd").PEN_RADIUS
const BARS := 14
const SPRING := 1.32
const CROWN := 2.12
const MAST := Vector3(-0.95, 0.0, -0.75)
const IRON := Color("6d5a63")

func setup() -> void:
	var carve := Workshop.new()
	carve._random.seed = 4117
	_floor(carve)
	_bars(carve)
	_lock(carve)
	_mast(carve)
	carve.finish(self, "Pen")
	get_node("Pen").add_to_group(&"thin")
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, CROWN - 0.42, 0)
	lamp.light_color = Stall.FLAME
	lamp.light_energy = 2.6
	lamp.light_specular = 0.0
	lamp.omni_range = 4.2
	lamp.omni_attenuation = 1.1
	add_child(lamp)

func _ring(angle: float, radius: float, height: float) -> Vector3:
	return Vector3(sin(angle) * radius, height, cos(angle) * radius)

func _floor(carve: Workshop) -> void:
	for plank in 7:
		var across := (plank - 3) * 0.27
		var reach := sqrt((RADIUS + 0.08) ** 2 - across * across)
		carve.board(Vector3(across, 0.05, 0), Vector3(0.255, 0.09, reach * 2.0), carve._tone(Stall.WALNUT, 0.16), 0.025)
	for straw in 90:
		var foot := _ring(carve._random.randf() * TAU, sqrt(carve._random.randf()) * 0.72, 0.1)
		var lean := _ring(carve._random.randf() * TAU, carve._random.randf_range(0.1, 0.22), carve._random.randf_range(0.0, 0.07))
		carve.rod(foot, foot + lean, 0.009, carve._tone(Stall.STRAW, 0.2), Workshop.LINEN, 4)

func _bars(carve: Workshop) -> void:
	for bar in BARS:
		var angle := TAU * (bar + 0.5) / BARS
		var path := PackedVector3Array()
		for step in 17:
			var share := step / 16.0
			var rise := minf(share * 2.0, 1.0)
			var turn := maxf(share * 2.0 - 1.0, 0.0) * PI * 0.5
			path.append(_ring(angle, (RADIUS + 0.05 * sin(rise * PI)) * cos(turn) + 0.05 * sin(turn), lerpf(0.06, SPRING, rise) + (CROWN - SPRING) * sin(turn)))
		carve.cord(path, 0.036, carve._tone(Stall.CEDAR, 0.12), Workshop.WOOD, 7)
	for band: Vector3 in [Vector3(0.12, 0.0, 0.055), Vector3(0.72, 0.05, 0.032), Vector3(SPRING, 0.0, 0.05)]:
		carve.ring(Vector3.UP * band.x, RADIUS + band.y, band.z, Stall.OAK, Basis.IDENTITY, Workshop.WOOD, 40)
		for bar in BARS:
			carve.oval(_ring(TAU * (bar + 0.5) / BARS, RADIUS + band.y, band.x), Vector3.ONE * (band.z + 0.026), Stall.STRAW, Basis.IDENTITY, Workshop.LINEN, 8)
	carve.oval(Vector3.UP * (CROWN + 0.02), Vector3(0.15, 0.11, 0.15), Stall.OAK, Basis.IDENTITY, Workshop.WOOD, 14)
	carve.ring(Vector3.UP * (CROWN + 0.24), 0.14, 0.032, IRON, Basis(Vector3.RIGHT, PI * 0.5), Workshop.BRASS, 20)

func _lock(carve: Workshop) -> void:
	var pose := Basis(Vector3.UP, PI * 0.25)
	var center := pose * Vector3(0, 0.72, RADIUS + 0.16)
	carve.board(center, Vector3(0.3, 0.27, 0.12), Stall.GOLD, 0.05, pose, Workshop.WOOD)
	carve.ring(center + Vector3.UP * 0.14, 0.1, 0.028, IRON, pose * Basis(Vector3.RIGHT, PI * 0.5), Workshop.BRASS, 16)
	carve.oval(center + pose * Vector3(0, 0.02, 0.06), Vector3(0.036, 0.036, 0.015), Stall.IRON, pose, Workshop.MATTE, 10)
	carve.board(center + pose * Vector3(0, -0.05, 0.06), Vector3(0.026, 0.09, 0.02), Stall.IRON, 0.005, pose, Workshop.MATTE)

func _mast(carve: Workshop) -> void:
	var path := PackedVector3Array()
	for mark: Vector3 in [MAST + Vector3.DOWN * 0.1, Vector3(-1.05, 1.0, -0.86), Vector3(-1.0, 2.0, -0.84), Vector3(-0.72, 2.86, -0.6), Vector3(-0.3, 3.18, -0.24), Vector3(0.0, 3.1, 0.0), Vector3(0.12, 2.92, 0.1)]:
		path.append(mark)
	var smooth := Curve3D.new()
	for index in path.size():
		var pull := (path[mini(index + 1, path.size() - 1)] - path[maxi(index - 1, 0)]) / 6.0
		smooth.add_point(path[index], -pull, pull)
	carve.cord(smooth.tessellate_even_length(4, 0.12), 0.1, Stall.OAK, Workshop.WOOD, 9)
	carve.oval(MAST + Vector3.UP * 0.06, Vector3(0.3, 0.22, 0.3), Color("8d7f78"), Basis.IDENTITY, Workshop.MATTE, 12)
	for link in 5:
		carve.ring(Vector3(0, 2.46 + link * 0.13, 0), 0.062, 0.02, IRON, Basis(Vector3.UP, link * PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Workshop.BRASS, 12)
