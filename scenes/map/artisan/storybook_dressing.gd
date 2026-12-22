extends Node3D
class_name StorybookDressing

const Stall := preload("res://scenes/map/artisan/stall.gd")
const Sunlamp := preload("res://scenes/map/artisan/sunlamp.gd")
const Flora := preload("res://scenes/map/flora/flora.gd")
const Stains := preload("res://scenes/map/materials/stains.gd")
const TREE_SHADER := preload("res://scenes/map/flora/tree.gdshader")
const HERB_SHADER := preload("res://scenes/map/flora/herb.gdshader")
const STONE_SHADER := preload("res://scenes/map/flora/stone.gdshader")

const SUNLAMP_POS := Vector3(0.0, 0.0, 18.2)

const STALL_SPOTS: Array[Dictionary] = [
	{"name": "ArtisanPottery", "trade": Stall.Trade.POTTERY, "pos": Vector3(-26.5, 0.0, 25.8), "rot_y": PI},
	{"name": "ArtisanHats", "trade": Stall.Trade.HATS, "pos": Vector3(-14.8, 0.0, 25.8), "rot_y": PI},
	{"name": "ArtisanLanterns", "trade": Stall.Trade.LANTERNS, "pos": Vector3(14.8, 0.0, 25.8), "rot_y": PI},
	{"name": "ArtisanPumpkins", "trade": Stall.Trade.PUMPKINS, "pos": Vector3(28.2, 0.0, 25.8), "rot_y": PI},
	{"name": "ArtisanPotions", "trade": Stall.Trade.POTIONS, "pos": Vector3(-29.8, 0.0, 16.8), "rot_y": PI * 0.5},
	{"name": "ArtisanMushrooms", "trade": Stall.Trade.MUSHROOMS, "pos": Vector3(30.4, 0.0, -1.5), "rot_y": -PI * 0.5},
]

const TREE_BREEDS := {
	"fir": {"young": Vector3(1.25, 1.55, 1.62), "old": Vector3(1.75, 1.72, 1.3)},
	"spire": {"young": Vector3(1.1, 1.45, 1.62), "old": Vector3(1.5, 1.62, 1.38), "crust": 0.9},
	"giant": {"young": Vector3(1.25, 1.55, 1.45), "old": Vector3(1.25, 1.55, 1.45), "crust": 1.25},
	"amber": {"young": Vector3(1.35, 1.2, 0.8), "old": Vector3(1.5, 1.75, 1.1), "glow": 0.6},
	"rust": {"young": Vector3(0.72, 0.27, 0.17), "old": Vector3(0.95, 0.48, 0.19), "crust": 0.9, "glow": 0.6},
	"birch": {"young": Vector3(0.86, 0.6, 0.12), "old": Vector3(0.62, 0.62, 0.16), "glow": 0.65},
}

const HERB_SPECS := {
	"fern": {"count": 3, "range": 52.0},
	"hazel": {"count": 2, "range": 58.0},
	"flower": {"count": 2, "range": 38.0},
	"sorrel": {"count": 4, "range": 26.0},
	"hawkweed": {"count": 4, "range": 26.0},
	"oats": {"count": 4, "range": 30.0},
	"moss": {"count": 4, "range": 32.0},
	"leaf": {"count": 6, "range": 34.0},
}

var sunlamp: Node3D
var stalls_root: Node3D
var wildwood_root: Node3D
var flora_root: Node3D
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_build_sunlamp()
	_build_stalls()
	_build_wildwood()
	_build_courtyard_flora()

func kindle(fill: float) -> void:
	if sunlamp != null:
		sunlamp.kindle(fill)

func fade(daylight: float) -> void:
	if sunlamp != null:
		sunlamp.fade(daylight)

func _build_sunlamp() -> void:
	sunlamp = Sunlamp.new()
	sunlamp.name = "PlazaSunlamp"
	sunlamp.position = SUNLAMP_POS
	sunlamp.scale = Vector3.ONE * 0.78
	add_child(sunlamp)
	sunlamp.setup()
	var body := StaticBody3D.new()
	body.name = "SunlampBody"
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.4
	cyl.height = 4.4
	shape.shape = cyl
	shape.position.y = 2.2
	body.add_child(shape)
	sunlamp.add_child(body)

func _build_stalls() -> void:
	stalls_root = Node3D.new()
	stalls_root.name = "ArtisanStalls"
	add_child(stalls_root)
	for spec in STALL_SPOTS:
		var holder := Node3D.new()
		holder.name = spec["name"]
		holder.position = spec["pos"]
		holder.rotation.y = spec["rot_y"]
		stalls_root.add_child(holder)
		Stall.new().build(holder, spec["trade"])

func _build_wildwood() -> void:
	wildwood_root = Node3D.new()
	wildwood_root.name = "StorybookWildwood"
	add_child(wildwood_root)
	_rng.seed = 7077
	var stands: Dictionary[String, Array] = {}
	for breed: String in TREE_BREEDS:
		stands[breed] = []

	var elder_ring: Array[Vector2] = [
		Vector2(-44.0, -36.0), Vector2(-22.0, -39.0), Vector2(4.0, -40.0), Vector2(28.0, -38.0),
		Vector2(45.0, -24.0), Vector2(46.0, 2.0), Vector2(44.0, 26.0), Vector2(24.0, 40.0),
		Vector2(-2.0, 41.0), Vector2(-26.0, 39.0), Vector2(-45.0, 24.0), Vector2(-46.0, -4.0),
	]
	for spot in elder_ring:
		_place_tree(stands["giant"], spot, _rng.randf_range(22.0, 31.0))

	var noise := FastNoiseLite.new()
	noise.seed = 19
	noise.frequency = 1.0 / 26.0
	for gx in range(-14, 15):
		for gz in range(-13, 14):
			var field := Vector2(gx * 5.4 + _rng.randf_range(-1.9, 1.9), gz * 5.4 + _rng.randf_range(-1.9, 1.9))
			var dx := maxf(absf(field.x) - 36.5, 0.0)
			var dz := maxf(absf(field.y) - 31.5, 0.0)
			var margin := Vector2(dx, dz).length()
			if margin < 1.8 or margin > 42.0:
				continue
			if _rng.randf() > lerpf(0.82, 0.45, margin / 42.0):
				continue
			var warm := noise.get_noise_2dv(field)
			var roll := _rng.randf()
			var size := _rng.randf()
			var breed := "spire" if roll < 0.36 else "fir"
			if warm > 0.14 and roll < 0.78:
				breed = "amber" if warm > 0.28 else "rust"
			elif warm < -0.22 and roll < 0.36:
				breed = "birch"
			elif roll > 0.82 and margin > 10.0:
				breed = "giant"
			var height := lerpf(10.0, 21.0, pow(size, 1.15))
			if breed == "giant":
				height = lerpf(21.0, 32.0, size)
			elif breed in ["amber", "rust", "birch"]:
				height = lerpf(8.5, 14.5, size)
			_place_tree(stands[breed], field, height)

	for breed: String in TREE_BREEDS:
		var places: Array = stands[breed]
		if places.is_empty():
			continue
		var material := Flora.dyed(TREE_SHADER, ["noise", "foliage"], TREE_BREEDS[breed])
		Stains.soak(material)
		var shapes := Flora.strain(breed, 2)
		var split_a: Array[Transform3D] = []
		var split_b: Array[Transform3D] = []
		for idx in places.size():
			if idx % 2 == 0:
				split_a.append(places[idx])
			else:
				split_b.append(places[idx])
		if not split_a.is_empty():
			Flora.plant(wildwood_root, shapes[0], split_a, material, false)
		if not split_b.is_empty():
			Flora.plant(wildwood_root, shapes[1], split_b, material, false)

func _place_tree(target: Array, field: Vector2, height: float) -> void:
	var dx := maxf(absf(field.x) - 36.0, 0.0)
	var dz := maxf(absf(field.y) - 31.0, 0.0)
	var radial := Vector2(dx, dz).length()
	var hill_y := clampf(radial * 0.095 - 0.35, -0.25, 4.6)
	var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * height)
	target.append(Transform3D(basis, Vector3(field.x, hill_y, field.y)))

func _build_courtyard_flora() -> void:
	flora_root = Node3D.new()
	flora_root.name = "CourtyardFlora"
	add_child(flora_root)
	_rng.seed = 31032
	var beds: Dictionary[String, Array] = {}
	for kind: String in HERB_SPECS.keys() + ["pebble", "rock"]:
		beds[kind] = []

	var garden_clusters: Array[Dictionary] = [
		{"pos": Vector3(26.0, 0.0, 19.0), "r_min": 3.4, "r_max": 5.2, "count": 28, "rich": true},
		{"pos": SUNLAMP_POS, "r_min": 1.65, "r_max": 2.45, "count": 22, "rich": true},
		{"pos": Vector3(-3.3, 0.0, 5.7), "r_min": 0.4, "r_max": 1.35, "count": 10, "rich": true},
		{"pos": Vector3(3.3, 0.0, 5.7), "r_min": 0.4, "r_max": 1.35, "count": 10, "rich": true},
		{"pos": Vector3(-3.3, 0.0, 12.3), "r_min": 0.4, "r_max": 1.35, "count": 10, "rich": true},
		{"pos": Vector3(3.3, 0.0, 12.3), "r_min": 0.4, "r_max": 1.35, "count": 10, "rich": true},
		{"pos": Vector3(-31.6, 0.0, 2.0), "r_min": 0.3, "r_max": 2.2, "count": 14, "rich": true},
		{"pos": Vector3(-31.6, 0.0, 22.0), "r_min": 0.3, "r_max": 2.2, "count": 14, "rich": true},
		{"pos": Vector3(31.6, 0.0, 5.0), "r_min": 0.3, "r_max": 2.2, "count": 14, "rich": true},
		{"pos": Vector3(-28.5, 0.0, -4.8), "r_min": 0.3, "r_max": 1.9, "count": 12, "rich": true},
		{"pos": Vector3(-20.2, 0.0, -4.8), "r_min": 0.3, "r_max": 1.9, "count": 12, "rich": true},
		{"pos": Vector3(16.6, 0.0, -4.8), "r_min": 0.3, "r_max": 1.9, "count": 12, "rich": true},
		{"pos": Vector3(-8.5, 0.0, 26.8), "r_min": 0.4, "r_max": 2.4, "count": 14, "rich": true},
		{"pos": Vector3(8.5, 0.0, 26.8), "r_min": 0.4, "r_max": 2.4, "count": 14, "rich": true},
		{"pos": Vector3(-20.5, 0.0, 26.9), "r_min": 0.3, "r_max": 2.0, "count": 12, "rich": true},
		{"pos": Vector3(20.5, 0.0, 26.9), "r_min": 0.3, "r_max": 2.0, "count": 12, "rich": true},
	]
	for statue_spot in ClayStatues.SPOTS:
		var pos: Vector3 = statue_spot["pos"]
		if pos.y >= -0.2:
			garden_clusters.append({"pos": pos, "r_min": 0.48, "r_max": 1.25, "count": 9, "rich": true})

	for cluster in garden_clusters:
		var center: Vector3 = cluster["pos"]
		var r_min: float = cluster["r_min"]
		var r_max: float = cluster["r_max"]
		var count: int = cluster["count"]
		for idx in count:
			var angle := _rng.randf_range(0.0, TAU)
			var radius := _rng.randf_range(r_min, r_max)
			var spot := Vector3(
				clampf(center.x + cos(angle) * radius, -32.4, 32.4),
				center.y,
				clampf(center.z + sin(angle) * radius, -27.2, 27.3)
			)
			if center.distance_to(BazaarLayout.BURROW_POS) < 1.0 and spot.x < 28.0 and spot.z > 16.5 and spot.z < 20.5:
				continue
			var roll := _rng.randf()
			var size := _rng.randf()
			if roll < 0.24:
				_add_flora(beds["fern"], spot, lerpf(0.38, 0.78, size))
			elif roll < 0.44:
				_add_flora(beds["moss"], spot, lerpf(0.75, 1.55, size))
			elif roll < 0.58:
				_add_flora(beds["flower"], spot, lerpf(0.75, 1.25, size))
			elif roll < 0.70:
				_add_flora(beds["sorrel"], spot, lerpf(0.85, 1.45, size))
			elif roll < 0.80:
				_add_flora(beds["hawkweed"], spot, lerpf(0.75, 1.3, size))
			elif roll < 0.88:
				_add_flora(beds["oats"], spot, lerpf(0.75, 1.2, size))
			elif roll < 0.94:
				_add_flora(beds["leaf"], spot, lerpf(0.65, 1.2, size))
			elif roll < 0.98:
				_add_flora(beds["pebble"], spot, lerpf(0.02, 0.06, size))
			else:
				_add_flora(beds["rock"], spot, lerpf(0.18, 0.36, size))

	for scatter_idx in 95:
		var spot := Vector3(_rng.randf_range(-28.0, 28.0), 0.0, _rng.randf_range(-4.5, 25.5))
		if absf(spot.x) < 4.0 and spot.z > 1.5 and spot.z < 13.0:
			continue
		if spot.x > 7.5 and spot.x < 14.5 and spot.z > 7.0 and spot.z < 11.0:
			continue
		if spot.x > -15.5 and spot.x < -9.5 and spot.z > 12.0 and spot.z < 16.0:
			continue
		if spot.x > 12.0 and spot.x < 20.5 and spot.z > 18.0 and spot.z < 20.8:
			continue
		if _rng.randf() < 0.65:
			_add_flora(beds["leaf"], spot, lerpf(0.55, 1.15, _rng.randf()))
		else:
			_add_flora(beds["pebble"], spot, lerpf(0.015, 0.048, _rng.randf()))

	for kind: String in HERB_SPECS:
		var places: Array = beds[kind]
		if places.is_empty():
			continue
		var spec: Dictionary = HERB_SPECS[kind]
		var mat := Flora.dyed(HERB_SHADER, ["noise"], {&"range": spec["range"], &"lift": 0.025 if kind == "leaf" else 0.0})
		_plant_variants(flora_root, Flora.strain(kind, spec["count"]), places, mat, kind == "fern")

	var gravel_mat := Flora.dyed(STONE_SHADER, ["noise"], {&"mossy": -0.65, &"range": 28.0})
	var boulder_mat := Flora.dyed(STONE_SHADER, ["noise"], {&"mossy": 0.18, &"range": 50.0})
	Stains.soak(gravel_mat)
	Stains.soak(boulder_mat)
	if not beds["pebble"].is_empty():
		_plant_variants(flora_root, Flora.strain("pebble", 4), beds["pebble"], gravel_mat, false)
	if not beds["rock"].is_empty():
		_plant_variants(flora_root, Flora.strain("rock", 5), beds["rock"], boulder_mat, true)

func _add_flora(target: Array, spot: Vector3, scale_val: float) -> void:
	var basis := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * scale_val)
	target.append(Transform3D(basis, spot))

func _plant_variants(parent: Node3D, shapes: Array[ArrayMesh], places: Array, material: ShaderMaterial, shadows: bool) -> void:
	var buckets: Array[Array] = []
	for idx in shapes.size():
		buckets.append([])
	for idx in places.size():
		buckets[idx % shapes.size()].append(places[idx])
	for idx in shapes.size():
		if buckets[idx].is_empty():
			continue
		var typed: Array[Transform3D] = []
		for xform in buckets[idx]:
			typed.append(xform)
		Flora.plant(parent, shapes[idx], typed, material, shadows)
