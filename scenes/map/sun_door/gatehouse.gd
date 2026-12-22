extends Node3D

const Workshop := preload("res://scenes/map/sun_door/workshop.gd")
const HOMELAND_SHADER := preload("res://scenes/map/sun_door/homeland.gdshader")
const STONE := Color("9a8a86")
const MOSS := Color("6f8a3c")
const TILE := Color("2f7f82")
const OAK := Color("8f5638")
const CEDAR := Color("ab6a44")
const WALNUT := Color("6b3d34")
const GOLD := Color("dca04c")
const STRAW := Color("e8b865")
const CORAL := Color("c2483a")
const OCHRE := Color("dc9a35")
const HEART := 1.24
const OPENING := 1.08
const WHEEL := 1.2
const TRACK := 0.68
const TRAVEL := 2.42
const PEAK := 4.15
const SLOPE := 2.45

var _wheel := Node3D.new()
var _view := ShaderMaterial.new()
var _sun := StandardMaterial3D.new()
var _spill := OmniLight3D.new()

func setup(order: int = 0) -> void:
	var carve := Workshop.new()
	carve._random.seed = 811 + order
	_arch(carve)
	_walls(carve)
	_roof(carve)
	_rail(carve)
	carve.finish(self, "Gatehouse")
	var disc := Workshop.new()
	disc._random.seed = 97 + order
	_door(disc)
	disc.finish(_wheel, "Door")
	add_child(_wheel)
	_window()
	_crest()
	_spill.position = Vector3(0, HEART, 1.35)
	_spill.light_color = Color("ffb668")
	_spill.light_specular = 0.0
	_spill.omni_range = 10.5
	_spill.omni_attenuation = 1.2
	add_child(_spill)
	open(0.0, 0.0)

func open(lit: float, share: float) -> void:
	var roll := TRAVEL * share
	_wheel.position = Vector3(roll, WHEEL + 0.08, TRACK)
	_wheel.rotation.z = -roll / WHEEL
	_view.set_shader_parameter(&"strength", lit)
	_sun.emission_energy_multiplier = lerpf(0.15, 1.8, lit)
	_spill.light_energy = lit * lerpf(0.7, 5.2, share)
	_spill.visible = lit > 0.0

func _arch(carve: Workshop) -> void:
	const BLOCKS := 15
	for index in BLOCKS:
		var turn := lerpf(-2.45, 2.45, index / (BLOCKS - 1.0))
		var outward := Vector3(sin(turn), cos(turn), 0)
		var pose := Basis(Vector3.BACK, -turn)
		var key := index == BLOCKS / 2
		var tall := 0.62 if key else carve._random.randf_range(0.38, 0.5)
		var radius := OPENING + tall * 0.5
		var tint := STONE.lerp(MOSS, carve._random.randf_range(0.0, 0.34)).darkened(carve._random.randf_range(0.0, 0.22))
		carve.board(Vector3(0, HEART, 0.18) + outward * radius, Vector3(0.52 if key else 0.47, tall, 0.72 if key else carve._random.randf_range(0.56, 0.66)), tint, 0.075, pose * Basis(Vector3.UP, carve._random.randf_range(-0.05, 0.05)), Workshop.MATTE)
	for slab: Vector4 in [Vector4(0, 0.02, 1.25, 0.62), Vector4(-0.35, -0.02, 2.0, 0.5), Vector4(0.3, -0.03, 2.65, 0.42)]:
		carve.oval(Vector3(slab.x, slab.y, slab.z), Vector3(slab.w * 1.3, 0.07, slab.w * 0.62), STONE.darkened(0.16), Basis(Vector3.UP, slab.x), Workshop.MATTE, 14)

func _eave(share: float) -> Vector2:
	return Vector2(share * SLOPE, PEAK - 2.05 * pow(share, 0.78) + 0.42 * pow(share, 5.0))

func _walls(carve: Workshop) -> void:
	const WIDTH := 0.31
	for lining: Vector4 in [Vector4(0, 2.74, 2.5, 0.36), Vector4(0, 3.1, 1.2, 0.7), Vector4(-1.5, 1.25, 0.7, 2.5), Vector4(1.5, 1.25, 0.7, 2.5)]:
		carve.board(Vector3(lining.x, lining.y, -0.09), Vector3(lining.z, lining.w, 0.04), WALNUT.darkened(0.5), 0.01)
	for index in 12:
		var across := (index - 5.5) * WIDTH
		var top := _eave(absf(across) / SLOPE).y - 0.06
		var gap := (OPENING + 0.3) ** 2 - across * across
		var foot := HEART + sqrt(gap) if gap > 0.0 else 0.0
		carve.board(Vector3(across, (foot + top) * 0.5, 0.0), Vector3(WIDTH - 0.015, top - foot, 0.12), carve._tone(CEDAR, 0.14), 0.03)
		carve.board(Vector3(across, top * 0.5, -0.72), Vector3(WIDTH + 0.06, top, 0.1), WALNUT, 0.02)
	for side: float in [-1.0, 1.0]:
		carve.board(Vector3(1.84 * side, 1.15, -0.34), Vector3(0.12, 2.3, 0.78), carve._tone(WALNUT), 0.03)
		carve._bow(Vector3(1.9 * side, 0, 0.2), Vector3(1.8 * side, 2.72, 0.2), Vector3(0.09 * side, 0, 0), 0.15, carve._tone(OAK))
		carve.oval(Vector3(1.92 * side, 0.08, 0.2), Vector3(0.32, 0.22, 0.32), STONE.darkened(0.1), Basis.IDENTITY, Workshop.MATTE, 12)
		for band in 3:
			carve.ring(Vector3(1.98 * side, 1.5 + band * 0.05, 0.2), 0.165, 0.028, STRAW, Basis.IDENTITY, Workshop.LINEN, 12)
		for clump in 5:
			var center := Vector3(side * carve._random.randf_range(1.8, 2.4), carve._random.randf_range(0.0, 0.2), carve._random.randf_range(-0.7, 0.4))
			carve.oval(center, Vector3.ONE * carve._random.randf_range(0.18, 0.34), MOSS.darkened(carve._random.randf_range(0.0, 0.3)), Basis.IDENTITY, Workshop.MATTE, 10)

func _roof(carve: Workshop) -> void:
	const ROWS := 9
	const ACROSS := 6
	for side: float in [-1.0, 1.0]:
		var under := func(depth: float, share: float) -> Vector3:
			var edge := _eave(share)
			return Vector3(edge.x * side, edge.y - 0.02, depth * -side)
		carve._sheet(1, 14, -0.95, 0.95, under, WALNUT, Workshop.WOOD)
		for row in range(ROWS, 0, -1):
			var share := row / float(ROWS)
			var here := _eave(share - 0.04)
			var along := (_eave(minf(share + 0.03, 1.02)) - _eave(share - 0.07)).normalized()
			var tangent := Vector3(along.x * side, along.y, 0)
			var pose := Basis(tangent, Vector3(-tangent.y, tangent.x, 0) * side, Vector3.BACK)
			for column in ACROSS + row % 2:
				var depth := (column - (ACROSS - 1 + row % 2) * 0.5) * 0.34
				var tint := carve._tone(TILE.lerp(MOSS, carve._random.randf_range(0.0, 0.3)), 0.14)
				var center := Vector3(here.x * side, here.y + 0.05, depth)
				carve.oval(center, Vector3(0.27, 0.05, 0.185), tint, pose.rotated(Vector3.UP, carve._random.randf_range(-0.08, 0.08)), Workshop.MATTE, 10)
		var barge := PackedVector3Array()
		for step in 19:
			var edge := _eave(step / 18.0)
			barge.append(Vector3(edge.x * side, edge.y + 0.02, 1.0))
		var tip := barge[-1]
		for step in range(1, 8):
			var curl := step / 7.0 * 4.2
			barge.append(tip + Vector3(side * sin(curl) * 0.16, (1.0 - cos(curl)) * 0.16, 0))
		carve.cord(barge, 0.095, GOLD, Workshop.BRASS, 9)
	carve.cord(PackedVector3Array([Vector3(0, PEAK + 0.02, -0.95), Vector3(0, PEAK + 0.05, 0.0), Vector3(0, PEAK + 0.12, 1.12)]), 0.13, OAK, Workshop.WOOD, 10)

func _rail(carve: Workshop) -> void:
	carve.board(Vector3(1.2, 0.02, TRACK - 0.21), Vector3(5.0, 0.24, 0.13), carve._tone(OAK), 0.04)
	carve.board(Vector3(1.2, 0.02, TRACK + 0.21), Vector3(5.0, 0.24, 0.13), carve._tone(CEDAR), 0.04)
	carve._bow(Vector3(3.72, 0, TRACK), Vector3(3.84, 1.0, TRACK), Vector3(0.05, 0, 0), 0.14, OAK)
	carve.oval(Vector3(3.84, 1.05, TRACK), Vector3(0.2, 0.17, 0.2), GOLD, Basis.IDENTITY, Workshop.BRASS, 12)

func _door(carve: Workshop) -> void:
	const PLANKS := 7
	for index in PLANKS:
		var width := WHEEL * 2.0 / PLANKS
		var across := (index - (PLANKS - 1) * 0.5) * width
		var reach := sqrt(maxf(WHEEL * WHEEL - (absf(across) + width * 0.25) ** 2, 0.09)) - 0.03
		carve.board(Vector3(across, 0, 0), Vector3(width - 0.012, reach * 2.0, 0.15), carve._tone(CORAL, 0.1), 0.03)
	var upright := Basis(Vector3.RIGHT, PI * 0.5)
	carve.ring(Vector3.ZERO, WHEEL - 0.07, 0.115, OAK, upright, Workshop.WOOD, 48)
	carve.ring(Vector3(0, 0, 0.08), WHEEL - 0.2, 0.03, GOLD, upright, Workshop.BRASS, 48)
	for spoke in 12:
		var outward := Vector3.UP.rotated(Vector3.BACK, TAU * spoke / 12.0)
		carve.oval(outward * (WHEEL - 0.07) + Vector3.BACK * 0.1, Vector3(0.045, 0.045, 0.035), GOLD, Basis.IDENTITY, Workshop.BRASS, 8)
		var long := 0.66 if spoke % 2 == 0 else 0.5
		carve.oval(outward * (0.28 + long * 0.32) + Vector3.BACK * 0.085, Vector3(0.075, long * 0.42, 0.035), OCHRE, Basis(Vector3.BACK, TAU * spoke / 12.0), Workshop.BRASS, 10)
	carve.oval(Vector3(0, 0, 0.09), Vector3(0.32, 0.32, 0.09), GOLD, Basis.IDENTITY, Workshop.BRASS, 24)

func _window() -> void:
	var pane := QuadMesh.new()
	pane.size = Vector2.ONE * (OPENING + 0.22) * 2.0
	_view.shader = HOMELAND_SHADER
	var view := MeshInstance3D.new()
	view.mesh = pane
	view.material_override = _view
	view.position = Vector3(0, HEART, 0.02)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)

func _crest() -> void:
	_sun.albedo_color = Color("ffc45e")
	_sun.emission_enabled = true
	_sun.emission = Color("ff9a35")
	_sun.roughness = 0.9
	var carve := Workshop.new()
	var center := Vector3(0, PEAK + 0.86, 0.85)
	carve.oval(center, Vector3(0.42, 0.42, 0.15), Color.WHITE, Basis.IDENTITY, Workshop.MATTE, 28)
	for ray in 14:
		var turn := TAU * ray / 14.0
		var outward := Vector3.UP.rotated(Vector3.BACK, turn)
		carve.oval(center + outward * 0.6, Vector3(0.075, 0.2 if ray % 2 == 0 else 0.13, 0.055), Color.WHITE, Basis(Vector3.BACK, turn), Workshop.MATTE, 8)
	carve.finish(self, "Sun")
	get_node("Sun").material_override = _sun
