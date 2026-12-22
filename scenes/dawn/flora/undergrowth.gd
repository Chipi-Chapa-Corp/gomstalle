extends Node3D

const Clearing := preload("../clearing.gd")
const Flora := preload("flora.gd")
const Stains := preload("../materials/stains.gd")
const Forest := preload("../forest/forest.gd")
const CELL := 7.0
const DENSITY := 8.0
const FRINGE := 9.0
const HERBS := {
	"fern": {"count": 3, "range": 46.0},
	"hazel": {"count": 2, "range": 60.0},
	"flower": {"count": 2, "range": 30.0},
	"sorrel": {"count": 4, "range": 17.0},
	"seedling": {"count": 4, "range": 17.0},
	"hawkweed": {"count": 4, "range": 17.0},
	"oats": {"count": 4, "range": 24.0},
	"moss": {"count": 4, "range": 20.0},
	"leaf": {"count": 6, "range": 26.0},
}

var _random := RandomNumberGenerator.new()
var _patches := FastNoiseLite.new()
var _beds: Dictionary[String, Dictionary] = {}
var _herbs: Array[ShaderMaterial] = []


func setup(forest: Forest) -> void:
	_random.seed = 31032
	_patches.seed = 77
	_patches.frequency = 1.0
	_patches.fractal_octaves = 2
	for kind: String in HERBS.keys() + ["pebble", "rock"]:
		_beds[kind] = {}
	var extent := Forest.FIELD + Vector2.ONE * FRINGE
	for attempt in roundi(extent.x * extent.y * 4.0 * DENSITY):
		var field := Vector2(_random.randf_range(-extent.x, extent.x), _random.randf_range(-extent.y, extent.y))
		_sow(forest, field, _random.randf(), _random.randf())
	for perch in forest.perches:
		var roll := _random.randf()
		var size := _random.randf()
		if roll < 0.34:
			_settle("fern", perch, lerpf(0.5, 1.1, size))
		elif roll < 0.44:
			_settle("hazel", perch, lerpf(0.5, 1.0, size))
		elif roll < 0.52:
			_settle("rock", perch, lerpf(0.2, 0.7, size * size))
		elif roll < 0.7:
			_settle("moss", perch, lerpf(1.2, 2.6, size))
	var herb := preload("herb.gdshader")
	for kind: String in HERBS:
		var material := Flora.dyed(herb, ["noise"], {&"range": HERBS[kind].range, &"lift": 0.02 if kind == "leaf" else 0.0})
		_herbs.append(material)
		_lay(kind, Flora.strain(kind, HERBS[kind].count), material, kind in ["fern", "hazel"])
	var stone := preload("stone.gdshader")
	var gravel := Flora.dyed(stone, ["noise"], {&"mossy": -0.7, &"range": 18.0})
	var boulder := Flora.dyed(stone, ["noise"], {&"mossy": 0.13})
	Stains.soak(gravel)
	Stains.soak(boulder)
	_lay("pebble", Flora.strain("pebble", 4), gravel, false)
	_lay("rock", Flora.strain("rock", 5), boulder, true)


func set_trail(texture: Texture2D) -> void:
	for herb in _herbs:
		herb.set_shader_parameter(&"trodden", texture)


func _sow(forest: Forest, field: Vector2, roll: float, size: float) -> void:
	var margin := Clearing.rim(field)
	var edge := forest._path(field.x, field.y) - 0.92 + 0.3 * _patches.get_noise_2dv(field * 1.3)
	var clump := _patches.get_noise_2dv(field * 0.33 + Vector2(5.0, 0.0))
	if margin > 0.0:
		if forest._on_scarp(field, 0.2) or forest._reserved(field, 0.4):
			return
		if roll < 0.05:
			_drop(forest, "fern", field, lerpf(0.5, 1.1, size))
		elif roll < 0.062:
			_drop(forest, "hazel", field, lerpf(0.7, 1.5, size))
		elif roll < 0.068:
			_drop(forest, "rock", field, lerpf(0.25, 1.3, size * size * size))
		return
	if not forest._open_ground(field, 0.06):
		return
	if edge < 0.1:
		if roll < 0.3:
			_drop(forest, "pebble", field, lerpf(0.009, 0.055, pow(size, 3.4)))
		elif roll < 0.38:
			_drop(forest, "leaf", field, lerpf(0.5, 1.15, size))
	elif edge < 0.75 and roll > 0.8:
		_drop(forest, "moss", field, lerpf(0.6, 1.7, size))
	elif roll < 0.05:
		_drop(forest, "moss", field, lerpf(0.6, 1.6, size))
	elif roll < 0.12:
		_drop(forest, "leaf", field, lerpf(0.5, 1.1, size))
	elif roll < 0.26:
		if clump > -0.1:
			_drop(forest, "sorrel", field, lerpf(0.8, 1.5, size))
	elif roll < 0.36:
		if clump < 0.15:
			_drop(forest, "seedling", field, lerpf(0.8, 1.5, size))
	elif roll < 0.42:
		_drop(forest, "hawkweed", field, lerpf(0.7, 1.3, size))
	elif roll < 0.45:
		_drop(forest, "oats", field, lerpf(0.8, 1.3, size))
	elif roll < 0.47 + 0.07 * smoothstep(-0.1, 0.3, clump):
		_drop(forest, "fern", field, lerpf(0.3, 0.62, size))
	elif roll > 0.79 and edge > 0.3 and _patches.get_noise_2dv(field * 0.21) > 0.18:
		_drop(forest, "flower", field, lerpf(0.7, 1.1, size))
	elif roll > 0.77 and roll < 0.79 and edge > 0.6:
		_drop(forest, "hazel", field, lerpf(0.28, 0.5, size))


func _drop(forest: Forest, kind: String, field: Vector2, size: float) -> void:
	_settle(kind, Clearing.point(field, forest._height(field.x, field.y)), size)


func _settle(kind: String, spot: Vector3, size: float) -> void:
	var cell := Vector2i((Vector2(spot.x, spot.z) / CELL).floor())
	if not _beds[kind].has(cell):
		var bed: Array[Transform3D] = []
		_beds[kind][cell] = bed
	var basis := Basis(Vector3.UP, _random.randf_range(0.0, TAU)).scaled(Vector3.ONE * size)
	_beds[kind][cell].append(Transform3D(basis, spot))


func _lay(kind: String, shapes: Array[ArrayMesh], material: ShaderMaterial, shadows: bool) -> void:
	for cell: Vector2i in _beds[kind]:
		Flora.plant(self, shapes[posmod(cell.x * 3 + cell.y, shapes.size())], _beds[kind][cell], material, shadows)
