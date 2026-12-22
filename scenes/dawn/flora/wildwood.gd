extends Node3D

const Clearing := preload("../clearing.gd")
const Flora := preload("flora.gd")
const Forest := preload("../forest/forest.gd")
const Stains := preload("../materials/stains.gd")
const STEP := 3.4
const REACH := 58.0
const CELL := 16.0
const BREEDS := {
	"fir": {"young": Vector3(1.25, 1.55, 1.62), "old": Vector3(1.75, 1.72, 1.3)},
	"spire": {"young": Vector3(1.1, 1.45, 1.62), "old": Vector3(1.5, 1.62, 1.38), "crust": 0.9},
	"giant": {"young": Vector3(1.25, 1.55, 1.45), "old": Vector3(1.25, 1.55, 1.45), "crust": 1.25},
	"amber": {"young": Vector3(1.35, 1.2, 0.8), "old": Vector3(1.5, 1.75, 1.1), "glow": 0.6},
	"rust": {"young": Vector3(0.72, 0.27, 0.17), "old": Vector3(0.95, 0.48, 0.19), "crust": 0.9, "glow": 0.6},
	"birch": {"young": Vector3(0.86, 0.6, 0.12), "old": Vector3(0.62, 0.62, 0.16), "glow": 0.65},
}
const ELDERS: Array[Vector2] = [
	Vector2(34.2, -13.3), Vector2(-31.6, 21.4), Vector2(8.7, 27.6), Vector2(-8.2, 27.2), Vector2(-34.0, -13.1), Vector2(33.6, 8.7),
	Vector2(-19.7, 27.0), Vector2(23.2, -25.6), Vector2(-24.9, -26.0), Vector2(34.0, -2.4), Vector2(0.8, 27.4), Vector2(22.6, 26.0),
]

var _random := RandomNumberGenerator.new()


static func shaded(field: Vector2, radius: float) -> bool:
	return ELDERS.any(func(elder: Vector2) -> bool: return elder.distance_to(field) < 1.8 + radius)


func setup(forest: Forest) -> void:
	_random.seed = 7077
	var stands: Dictionary[String, Dictionary] = {}
	for breed: String in BREEDS:
		stands[breed] = {}
	for elder in ELDERS:
		_stand(stands.giant, forest, elder, _random.randf_range(27.0, 38.0))
	for site in forest.BRIDGE_GROVE:
		_stand(stands.fir, forest, Vector2(site.x, site.z), 15.6 * site.y)
	var groves := FastNoiseLite.new()
	groves.seed = 12
	groves.frequency = 1.0 / 30.0
	var extent := Vector2i(((Forest.FIELD + Vector2.ONE * REACH) / STEP).ceil())
	for row in range(-extent.y, extent.y):
		for column in range(-extent.x, extent.x):
			var field := (Vector2(column, row) + Vector2(_random.randf(), _random.randf()) * 0.76) * STEP
			var roll := _random.randf()
			var size := _random.randf()
			var gap := _random.randf()
			var margin := Clearing.rim(field)
			if margin < 2.0 or gap > 0.8 - 0.25 * smoothstep(30.0, REACH, margin):
				continue
			var valley := forest._valley(field.x, field.y)
			if field.y < -23.0 and absf(field.x) < 14.0 and field.y > -49.0 or valley > 0.6 and field.length() < 62.0:
				continue
			if forest._reserved(field, 2.0) or shaded(field, 1.4) or forest._on_scarp(field, 0.5):
				continue
			var warm := groves.get_noise_2dv(field)
			var breed := "spire" if roll < 0.36 else "fir"
			if warm > 0.16 and roll < 0.8:
				breed = "amber" if warm > 0.3 else "rust"
			elif warm < -0.3 and roll < 0.3:
				breed = "birch"
			elif warm < -0.05 and roll > 0.62 and margin > 5.0:
				breed = "giant"
			var height := lerpf(8.0, 20.0, pow(size, 1.2))
			if breed == "giant":
				height = lerpf(22.0, 36.0, size)
			elif breed in ["amber", "rust", "birch"]:
				height = lerpf(6.0, 11.5, size)
			_stand(stands[breed], forest, field, height * (1.0 - 0.35 * valley))
	var shader := preload("tree.gdshader")
	for breed: String in BREEDS:
		var material := Flora.dyed(shader, ["noise", "foliage"], BREEDS[breed])
		Stains.soak(material)
		var shapes := Flora.strain(breed, 2)
		for cell: Vector2i in stands[breed]:
			var near := Clearing.rim((Vector2(cell) + Vector2.ONE * 0.5) * CELL) < 14.0
			Flora.plant(self, shapes[posmod(cell.x + cell.y, 2)], stands[breed][cell], material, near)


func _stand(stand: Dictionary, forest: Forest, field: Vector2, height: float) -> void:
	var cell := Vector2i((field / CELL).floor())
	if not stand.has(cell):
		var trees: Array[Transform3D] = []
		stand[cell] = trees
	var basis := Basis(Vector3.UP, _random.randf_range(0.0, TAU)).scaled(Vector3.ONE * height)
	stand[cell].append(Transform3D(basis, Clearing.point(field, forest._height(field.x, field.y) - 0.15)))
