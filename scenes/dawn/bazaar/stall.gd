extends "res://scenes/dawn/market/workshop.gd"

enum Roof { TENT, WAGON, SWEEP, CAP }
enum Trade { PUMPKINS, POTIONS, CHEESE, LANTERNS, CLOTH, POTTERY, MUSHROOMS, HONEY, HATS }

const Gnome := preload("res://scenes/dawn/gnomes/gnome.gd")
const POTION := 0.7
const HALF := Vector2(1.86, 0.96)
const SPAN := Vector2(2.36, 1.46)
const COUNTER := 0.98
const EAVE := 2.24
const STRIPES := 9
const OAK := Color("8f5638")
const CEDAR := Color("ab6a44")
const WALNUT := Color("6b3d34")
const PINE := Color("c78d58")
const IRON := Color("4a3641")
const BRONZE := Color("b76b3d")
const GOLD := Color("dca04c")
const CREAM := Color("e2c394")
const STRAW := Color("e8b865")
const FLAME := Color("ffa352")
const CORAL := Color("c2483a")
const TEAL := Color("2f7f82")
const OCHRE := Color("dc9a35")
const PLUM := Color("6d4480")
const DYES := [CORAL, TEAL, OCHRE, PLUM, TEAL, OCHRE, CORAL, OCHRE, PLUM]
const ROOFS := [Roof.TENT, Roof.WAGON, Roof.SWEEP, Roof.TENT, Roof.WAGON, Roof.SWEEP, Roof.CAP, Roof.TENT, Roof.WAGON]
const BREWS := [Color("3fd6b0"), Color("a85cf0"), Color("ff7a3c"), Color("58b4ff"), Color("e8f05a"), Color("ff5c8a")]

var _trade: Trade
var _host: Node3D

func build(parent: Node3D, trade: Trade) -> void:
	_random.seed = 4117 + trade * 977
	_trade = trade
	_host = parent
	var dye: Color = DYES[trade]
	_frame()
	_skirt(dye)
	var crest := _roof(ROOFS[trade], dye)
	_item(crest, 3.0)
	_wares()
	_fringe()
	finish(parent, "Stall")
	_glow(parent, Vector3(0.0, 1.95, 0.3), 3.4, 5.6)

func _glow(parent: Node3D, at: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = FLAME
	light.light_energy = energy
	light.light_specular = 0.0
	light.light_size = 0.3
	light.omni_range = reach
	light.omni_attenuation = 1.15
	light.light_volumetric_fog_energy = 1.2
	light.distance_fade_enabled = true
	light.distance_fade_begin = 38.0
	light.distance_fade_length = 10.0
	parent.add_child(light)

func _tone(color: Color, spread := 0.09) -> Color:
	return color.lightened(_random.randf_range(0.0, spread)) if _random.randf() > 0.5 else color.darkened(_random.randf_range(0.0, spread * 1.6))

func _sheet(columns: int, rows: int, from: float, to: float, shape: Callable, tint: Color, finish_type := LINEN) -> void:
	const NUDGE := 0.004
	var first := _points.size()
	for row in rows + 1:
		for column in columns + 1:
			var across := lerpf(from, to, column / float(columns))
			var along := row / float(rows)
			var point: Vector3 = shape.call(across, along)
			var right: Vector3 = shape.call(across + NUDGE, along) - shape.call(across - NUDGE, along)
			var down: Vector3 = shape.call(across, minf(along + NUDGE, 1.0)) - shape.call(across, maxf(along - NUDGE, 0.0))
			_vertex(point, down.cross(right).normalized(), Color(tint, finish_type), Vector2(point.x, point.z + point.y))
	for row in rows:
		for column in columns:
			var corner := first + row * (columns + 1) + column
			_indices.append_array(PackedInt32Array([corner, corner + columns + 1, corner + 1, corner + 1, corner + columns + 1, corner + columns + 2]))

func _bow(from: Vector3, to: Vector3, belly: Vector3, thick: float, tint: Color) -> void:
	var path := PackedVector3Array()
	for step in 11:
		var share := step / 10.0
		path.append(from.lerp(to, share) + belly * sin(PI * share))
	cord(path, thick, tint, WOOD, 9)

func _frame() -> void:
	for side: float in [-1.0, 1.0]:
		for depth: float in [-1.0, 1.0]:
			var foot := Vector3(HALF.x * side, 0.0, HALF.y * depth)
			var top := foot + Vector3(side * _random.randf_range(0.02, 0.12), EAVE + (0.1 if depth < 0 else 0.04), depth * 0.05)
			_bow(foot, top, Vector3(side * _random.randf_range(0.02, 0.1), 0, 0), 0.085, _tone(OAK))
			oval(foot + Vector3.UP * 0.05, Vector3(0.16, 0.12, 0.16), _tone(WALNUT), Basis.IDENTITY, WOOD, 10)
			for band in 3:
				ring(foot.lerp(top, 0.49 + band * 0.017), 0.098, 0.02, STRAW, Basis.IDENTITY, LINEN, 12)
		_bow(Vector3(HALF.x * side, EAVE, -HALF.y - 0.2), Vector3(HALF.x * side, EAVE - 0.04, HALF.y + 0.2), Vector3.UP * 0.07, 0.055, _tone(CEDAR))
		_bow(Vector3(HALF.x * side, 1.52, HALF.y), Vector3(side * (HALF.x - 0.55), EAVE, HALF.y), Vector3(side * 0.08, 0.06, 0), 0.04, _tone(CEDAR))
	for depth: float in [-HALF.y, HALF.y]:
		_bow(Vector3(-HALF.x - 0.22, EAVE, depth), Vector3(HALF.x + 0.22, EAVE, depth), Vector3.DOWN * 0.06, 0.06, _tone(CEDAR))
	for plank in 5:
		var depth := lerpf(-HALF.y + 0.1, HALF.y + 0.06, plank / 4.0)
		board(Vector3(_random.randf_range(-0.05, 0.05), COUNTER, depth), Vector3(HALF.x * 2.0 + _random.randf_range(0.1, 0.24), 0.1, 0.415), _tone(CEDAR, 0.14), 0.035, Basis(Vector3.BACK, _random.randf_range(-0.006, 0.006)))
	var across := -HALF.x + 0.1
	while across < HALF.x - 0.1:
		var width := _random.randf_range(0.28, 0.42)
		board(Vector3(across + width * 0.5, 0.49, -HALF.y + 0.02), Vector3(width - 0.02, 0.88 + _random.randf_range(-0.07, 0.03), 0.07), _tone(OAK, 0.16), 0.024, Basis(Vector3.BACK, _random.randf_range(-0.02, 0.02)))
		across += width

func _skirt(dye: Color) -> void:
	var top := COUNTER - 0.03
	var hang := func(across: float, along: float) -> Vector3:
		var fold := sin(across * 15.0) * 0.5 + sin(across * 6.7 + 1.0) * 0.5
		var hem := 0.13 + 0.05 * sin(across * 3.1 + _trade)
		return Vector3(across, lerpf(top, hem, along), HALF.y - 0.02 + (0.03 + 0.06 * fold) * along + 0.05 * along)
	_sheet(120, 5, -HALF.x + 0.06, HALF.x - 0.06, hang, _tone(dye.darkened(0.14), 0.03))
	var swag := func(across: float, along: float) -> Vector3:
		var bay := absf(sin(across * PI / 1.2 + PI * 0.5))
		return Vector3(across, top + 0.03 - along * (0.15 + 0.17 * bay), HALF.y + 0.09 + 0.05 * along * bay)
	_sheet(72, 3, -HALF.x, HALF.x, swag, _tone(CREAM, 0.03))
	var hem := PackedVector3Array()
	for step in 73:
		hem.append(swag.call(lerpf(-HALF.x, HALF.x, step / 72.0), 1.0))
	cord(hem, 0.017, GOLD, LINEN, 6)

func _canopy(roof: Roof, across: float, along: float) -> Vector3:
	var side := across
	var depth := along * 2.0 - 1.0
	match roof:
		Roof.TENT:
			var reach := maxf((absf(side) - 0.12) / 0.88, 0.0)
			var rim := pow(pow(reach, 3.0) + pow(absf(depth), 3.0), 1.0 / 3.0)
			var lift := 1.62 * pow(maxf(0.0, 1.0 - minf(rim, 1.0)), 1.7)
			return Vector3(side * SPAN.x, EAVE + 0.1 + lift + 0.16 * absf(side * depth) + 0.02 * sin(side * 21.0), depth * SPAN.y)
		Roof.WAGON:
			var turn := depth * 1.62
			var pinch := 1.0 + 0.09 * cos(side * PI * 3.0) + 0.1 * absf(side)
			return Vector3(side * SPAN.x, EAVE - 0.16 + 1.14 * cos(turn) * pinch, sin(turn) * SPAN.y * (0.94 + 0.05 * pinch))
	var slope := lerpf(1.24, 0.0, pow(along, 0.62))
	var curl := 0.2 * pow(maxf(0.0, along - 0.8) / 0.2, 2.0)
	var wave := 0.12 * sin(side * PI * 0.5 + 0.6) + 0.24 * side * side
	return Vector3(side * SPAN.x, EAVE - 0.02 + slope + curl + wave * (1.0 - 0.4 * along) - 0.07 * sin(PI * along), lerpf(-SPAN.y * 0.86, SPAN.y * 1.12, along))

func _roof(roof: Roof, dye: Color) -> Vector3:
	if roof == Roof.CAP:
		return _cap()
	var shape := func(across: float, along: float) -> Vector3: return _canopy(roof, clampf(across, -1.0, 1.0), along)
	for stripe in STRIPES:
		var from := lerpf(-1.0, 1.0, stripe / float(STRIPES))
		var to := lerpf(-1.0, 1.0, (stripe + 1) / float(STRIPES))
		_sheet(5, 22, from, to, shape, _tone(dye if stripe % 2 == 0 else CREAM, 0.03))
	for edge: float in [0.0, 1.0]:
		_valance(shape, dye, edge)
	if roof == Roof.TENT:
		for side: float in [-1.0, 1.0]:
			_gable(shape, dye, side)
		rod(Vector3(0, EAVE + 1.55, 0), Vector3(0, EAVE + 1.96, 0), 0.05, GOLD, BRASS)
		return Vector3(0, EAVE + 1.9, 0)
	if roof == Roof.WAGON:
		for hoop in 4:
			var across := lerpf(-1.0, 1.0, hoop / 3.0)
			var path := PackedVector3Array()
			for step in 19:
				path.append(shape.call(across, step / 18.0) * Vector3(1.003, 1.0, 1.0) + Vector3.UP * 0.012)
			cord(path, 0.045, _tone(PINE), WOOD, 8)
		return shape.call(0.0, 0.5) + Vector3.UP * 0.02
	var ridge := PackedVector3Array()
	for step in 17:
		ridge.append(shape.call(lerpf(-1.0, 1.0, step / 16.0), 0.0) + Vector3.UP * 0.03)
	cord(ridge, 0.075, _tone(PINE), WOOD, 9)
	for side: float in [-1.0, 1.0]:
		oval(shape.call(side, 0.0) + Vector3(side * 0.07, 0.05, 0), Vector3(0.12, 0.12, 0.12), GOLD, Basis.IDENTITY, BRASS, 12)
	return shape.call(0.0, 0.16) + Vector3.UP * 0.02

func _valance(shape: Callable, dye: Color, edge: float) -> void:
	const SCALLOPS := 9
	var outward := Vector3(0, 0, 0.05 if edge else -0.05)
	for index in SCALLOPS:
		var left := lerpf(-1.0, 1.0, index / float(SCALLOPS))
		var right := lerpf(-1.0, 1.0, (index + 1) / float(SCALLOPS))
		var flap := func(across: float, along: float) -> Vector3:
			var share := clampf((across - left) / (right - left), 0.0, 1.0)
			return shape.call(clampf(across, -1.0, 1.0), edge) + Vector3.DOWN * along * (0.1 + 0.24 * sqrt(sin(PI * share))) + outward * along
		_sheet(8, 3, left, right, flap, _tone(CREAM if index % 2 == 0 else dye, 0.03))
		var hem := PackedVector3Array()
		for step in 9:
			hem.append(flap.call(lerpf(left, right, step / 8.0), 1.0))
		cord(hem, 0.018, GOLD, LINEN, 6)
		if edge:
			oval(hem[4] + Vector3.DOWN * 0.05, Vector3(0.04, 0.055, 0.04), GOLD, Basis.IDENTITY, LINEN, 8)

func _gable(shape: Callable, dye: Color, side: float) -> void:
	var flap := func(across: float, along: float) -> Vector3:
		var share := fposmod(across * 5.0, 1.0)
		return shape.call(side, clampf(across, 0.0, 1.0)) + Vector3.DOWN * along * (0.1 + 0.24 * sqrt(maxf(0.0, sin(PI * share)))) + Vector3.RIGHT * side * 0.05 * along
	_sheet(40, 2, 0.0, 1.0, flap, _tone(dye, 0.03))

func _cap() -> Vector3:
	var crown := Vector3(0, EAVE - 0.05, 0)
	var pose := Basis.IDENTITY.scaled(Vector3(1.0, 1.0, 0.68))
	lathe(crown, [Vector3(0.7, 0.05, 0), Vector3(2.2, -0.06, 0), Vector3(2.42, 0.02, 0), Vector3(2.46, 0.16, 0), Vector3(2.3, 0.46, 0), Vector3(1.9, 0.82, 0), Vector3(1.35, 1.1, 0), Vector3(0.7, 1.27, 0), Vector3(0, 1.33, 0)] as Array[Vector3], CORAL, pose, MATTE, 48)
	for spot in 16:
		var turn := spot * 2.399963
		var high := sqrt((spot + 0.6) / 16.0)
		var radius := 2.36 * high
		var height := 1.33 * sqrt(maxf(0.0, 1.0 - pow(high * 0.95, 2.4)))
		oval(crown + pose * Vector3(cos(turn) * radius, height, sin(turn) * radius), Vector3(0.24, 0.07, 0.2) * _random.randf_range(0.7, 1.3), CREAM, Basis(Vector3(-sin(turn), 0, cos(turn)), -high * 0.9), MATTE, 12)
	for gill in 40:
		var turn := TAU * gill / 40.0
		var outward := pose * Vector3(cos(turn), 0, sin(turn))
		panel(crown + outward * 0.7 + Vector3.UP * 0.04, crown + outward * 2.2 + Vector3.DOWN * 0.05, crown + outward * 0.7 + Vector3.DOWN * 0.06, crown + outward * 2.15 + Vector3.DOWN * 0.12, STRAW, MATTE)
	return crown + Vector3.UP * 1.24

func _item(foot: Vector3, size: float) -> void:
	match _trade:
		Trade.PUMPKINS:
			_gourd(foot, 0.145 * size, [Color("e0762a"), Color("d8912f"), Color("c95a24"), Color("8f9a4c")][_random.randi() % 4 if size < 2.5 else 0], _random.randf_range(0.66, 0.84))
		Trade.POTIONS:
			_bottle(foot, 1.05 * size, BREWS[_random.randi() % BREWS.size()], _random.randf() > 0.55 and size < 2.5)
		Trade.CHEESE:
			_wheel(foot, size)
		Trade.LANTERNS:
			_lamp(foot + Vector3.UP * 0.13 * size, size, 0.02)
		Trade.CLOTH:
			var bolts := [CORAL, TEAL, OCHRE, PLUM, CREAM]
			var radius := 0.105 * size
			spindle(foot + Vector3.UP * radius, radius, 0.5 * size, _tone(bolts[_random.randi() % bolts.size()]), Basis(Vector3.RIGHT, PI * 0.5) if size < 2.5 else Basis(Vector3.BACK, PI * 0.5), LINEN, 16)
			spindle(foot + Vector3.UP * radius, radius * 0.3, 0.57 * size, PINE, Basis(Vector3.RIGHT, PI * 0.5) if size < 2.5 else Basis(Vector3.BACK, PI * 0.5), WOOD, 8)
		Trade.POTTERY:
			_vase(foot, 0.85 * size)
		Trade.MUSHROOMS:
			if size < 2.5:
				_toadstool(foot, size, [Color("b23030"), Color("c9792f"), Color("caa15c")][_random.randi() % 3])
		Trade.HONEY:
			if size < 2.5:
				_jar(foot, 0.95 * size)
			else:
				_hive(foot, 0.42 * size)
		Trade.HATS:
			_hat(foot, size)

func _tray(center: Vector3, size: Vector2) -> void:
	var pose := Basis(Vector3.RIGHT, 0.42)
	board(center, Vector3(size.x, 0.04, size.y), _tone(PINE), 0.012, pose)
	for side: float in [-1.0, 1.0]:
		board(center + pose * Vector3(side * size.x * 0.5, 0.07, 0), Vector3(0.045, 0.17, size.y + 0.05), _tone(OAK), 0.016, pose)
		board(center + pose * Vector3(0, 0.07, side * size.y * 0.5), Vector3(size.x + 0.05, 0.17, 0.045), _tone(OAK), 0.016, pose)
	rod(center + pose * Vector3(-size.x * 0.4, -0.03, -size.y * 0.42), Vector3(center.x - size.x * 0.4, COUNTER, center.z - size.y * 0.36), 0.03, OAK, WOOD)
	rod(center + pose * Vector3(size.x * 0.4, -0.03, -size.y * 0.42), Vector3(center.x + size.x * 0.4, COUNTER, center.z - size.y * 0.36), 0.03, OAK, WOOD)
	for column in 3:
		for row in 3:
			var spot := Vector3((column - 1) * size.x * 0.29 + _random.randf_range(-0.03, 0.03), 0.02, (row - 1) * size.y * 0.29 + _random.randf_range(-0.03, 0.03))
			_item(center + pose * spot, _random.randf_range(0.72, 0.98))

func _heap(center: Vector3, size: float) -> void:
	for spot in 5:
		var around := Vector3(cos(spot * TAU / 5.0), 0, sin(spot * TAU / 5.0)) * 0.21 * size
		_item(center + around, size)
	_item(center + Vector3.UP * 0.17 * size, size * 1.05)

func _wares() -> void:
	var top := COUNTER + 0.05
	match _trade:
		Trade.PUMPKINS, Trade.CHEESE, Trade.MUSHROOMS:
			for index in 3:
				_tray(Vector3(-1.13 + index * 1.13, top + 0.26, 0.02), Vector2(0.98, 0.76))
			for index in 2:
				_heap(Vector3(-1.25 + 2.5 * index, top, 0.62), 1.05)
				_heap(Vector3(-0.72 + 1.4 * index, top, -0.68), 0.95)
			_item(Vector3(0.05, top, 0.6), 1.75)
		Trade.POTIONS, Trade.POTTERY, Trade.HONEY, Trade.HATS:
			for tier in 3:
				var shelf := Vector3(0, top + 0.12 + 0.36 * tier, -0.24 - 0.24 * tier)
				var sag := Vector3.DOWN * 0.04
				_bow(shelf + Vector3.LEFT * 1.7, shelf + Vector3.RIGHT * 1.7, sag, 0.04, _tone(PINE))
				board(shelf + Vector3.DOWN * 0.02, Vector3(3.35, 0.05, 0.27), _tone(PINE), 0.02)
				for brace: float in [-1.62, 0.02, 1.6]:
					board(Vector3(brace, (shelf.y + top) * 0.5, shelf.z), Vector3(0.08, shelf.y - top + 0.04, 0.2), _tone(OAK), 0.02)
				var across := -1.5
				while across < 1.55:
					var size := _random.randf_range(0.72, 1.12)
					_item(Vector3(across, shelf.y + 0.005, shelf.z + _random.randf_range(-0.03, 0.04)), size)
					across += (0.33 if _trade != Trade.HATS else 0.62) * size + _random.randf_range(0.0, 0.1)
			for index in 3:
				_item(Vector3(-1.3 + index * 1.3 + _random.randf_range(-0.15, 0.15), top, 0.52 + _random.randf_range(-0.06, 0.12)), _random.randf_range(1.35, 1.7))
		Trade.LANTERNS:
			for index in 11:
				var across := -1.6 + index * 0.32
				var drop := 0.16 + 0.5 * absf(sin(index * 1.9))
				_lamp(Vector3(across, EAVE - 0.16 - drop, 0.5 * sin(index * 2.6)), _random.randf_range(0.95, 1.5), drop)
			for index in 5:
				_item(Vector3(-1.4 + index * 0.7, top, 0.35 * cos(index * 2.3)), _random.randf_range(1.2, 1.8))
		Trade.CLOTH:
			for row in 3:
				for index in 6 - row:
					_item(Vector3(-0.35 + (index - (5 - row) * 0.5) * 0.23, top + row * 0.185, -0.1), 1.1)
			for hang in 4:
				var tint: Color = [CORAL, TEAL, OCHRE, CREAM][hang]
				var middle: float = [-1.5, 0.85, 1.25, 1.65][hang]
				var drape := func(across: float, along: float) -> Vector3:
					return Vector3(across, lerpf(EAVE - 0.02, COUNTER + 0.12 + 0.1 * hang, along), -0.55 + 0.22 * (hang % 2) + 0.05 * sin((across - middle) * 26.0) * (0.3 + along))
				_sheet(18, 5, middle - 0.24, middle + 0.24, drape, _tone(tint, 0.04))

func _fringe() -> void:
	_lamp(Vector3(0.0, 1.98, 0.3), 1.6, 0.3)
	for side: float in [-1.0, 1.0]:
		_lamp(Vector3(side * (HALF.x + 0.16), 1.66, HALF.y + 0.26), 1.25, 0.36)
	for index in 5:
		var across := -1.36 + index * 0.68
		if index == 2:
			continue
		var knot := Vector3(across, EAVE - 0.16, HALF.y)
		for bulb in 5:
			oval(knot + Vector3(0.055 * sin(bulb * 2.2), -0.1 - bulb * 0.062, 0.05 * cos(bulb * 2.2)), Vector3(0.05, 0.055, 0.05), _tone([CREAM, CORAL, OCHRE][(index + _trade) % 3]), Basis.IDENTITY, MATTE, 8)
		rod(knot, knot + Vector3.DOWN * 0.36, 0.012, STRAW, LINEN, 5)

func _lamp(center: Vector3, size: float, drop: float) -> void:
	rod(center + Vector3.UP * 0.18 * size, center + Vector3.UP * (0.18 * size + drop), 0.01, IRON, BRASS, 5)
	lathe(center, [Vector3(0.0, -0.1, 0), Vector3(0.075, -0.09, 0), Vector3(0.1, 0.0, 0), Vector3(0.085, 0.09, 0), Vector3(0.0, 0.1, 0)], STRAW, Basis.IDENTITY.scaled(Vector3.ONE * size), GLASS, 10)
	lathe(center + Vector3.UP * 0.1 * size, [Vector3(0.13, 0, 0), Vector3(0.12, 0.02, 0), Vector3(0.05, 0.075, 0), Vector3(0, 0.09, 0)], BRONZE, Basis.IDENTITY.scaled(Vector3.ONE * size), BRASS, 10)
	spindle(center + Vector3.DOWN * 0.11 * size, 0.09 * size, 0.035 * size, BRONZE, Basis.IDENTITY, BRASS, 10)
	for bar in 4:
		var radial := Vector3.RIGHT.rotated(Vector3.UP, bar * PI * 0.5 + 0.4) * 0.106 * size
		rod(center + radial + Vector3.DOWN * 0.1 * size, center + radial + Vector3.UP * 0.1 * size, 0.009 * size, IRON, BRASS, 5)

func _gourd(foot: Vector3, size: float, color: Color, squash := 0.74) -> void:
	const RIBS := 9
	var first := _points.size()
	var sides := RIBS * 4
	var turn := _random.randf_range(0, TAU)
	var tint := Color(_tone(color), MATTE)
	for section in 9:
		var angle := -PI * 0.5 + PI * section / 8.0
		for side in sides:
			var around := TAU * side / sides
			var rib := 0.86 + 0.14 * absf(cos(around * RIBS * 0.5))
			var radius := cos(angle) * size * lerpf(1.0, rib, cos(angle))
			var height := size * squash * (1.0 + sin(angle) * (1.0 - 0.16 * maxf(0.0, sin(angle)) * cos(angle)))
			var direction := Vector3(cos(around + turn), 0, sin(around + turn))
			_vertex(foot + direction * radius + Vector3.UP * height, (direction * cos(angle) + Vector3.UP * sin(angle)).normalized(), Color(tint.darkened((1.0 - rib) * 2.2), MATTE), Vector2(around, angle))
		if section > 0:
			_join_reverse(first + (section - 1) * sides, sides)
	var crown := foot + Vector3.UP * size * squash * 1.98
	cord([crown, crown + Vector3(0.02, 0.11, 0.0) * size * 2.4, crown + Vector3(0.1, 0.18, 0.03) * size * 2.4], size * 0.13, Color("6f7a36"), MATTE, 6)

func _join_reverse(first: int, count: int) -> void:
	for side in count:
		var current := first + side
		var next := first + (side + 1) % count
		_indices.append_array(PackedInt32Array([current, next, current + count, next, next + count, current + count]))

func _bottle(foot: Vector3, size: float, brew: Color, slender: bool) -> void:
	var girth := 0.075 if slender else 0.115
	var body := 0.22 if slender else 0.17
	lathe(foot, [Vector3(0, 0, 0), Vector3(girth * 0.9, 0.0, 0), Vector3(girth, 0.03, 0), Vector3(girth, body * 0.62, 0), Vector3(girth * 0.42, body, 0), Vector3(0.028, body + 0.07, 0), Vector3(0.036, body + 0.085, 0)] as Array[Vector3], brew, Basis.IDENTITY.scaled(Vector3.ONE * size), POTION, 12)
	spindle(foot + Vector3.UP * (body + 0.105) * size, 0.029 * size, 0.05 * size, PINE, Basis.IDENTITY, MATTE, 8)
	ring(foot + Vector3.UP * (body + 0.045) * size, 0.033 * size, 0.008 * size, STRAW, Basis.IDENTITY, LINEN, 8)

func _toadstool(foot: Vector3, size: float, cap: Color) -> void:
	var tilt := Basis(Vector3.BACK, _random.randf_range(-0.2, 0.2)).scaled(Vector3.ONE * size)
	lathe(foot, [Vector3(0.05, 0, 0), Vector3(0.042, 0.08, 0), Vector3(0.036, 0.16, 0), Vector3(0.12, 0.165, 0)] as Array[Vector3], CREAM, tilt)
	lathe(foot, [Vector3(0.11, 0.16, 0), Vector3(0.15, 0.17, 0), Vector3(0.14, 0.215, 0), Vector3(0.08, 0.27, 0), Vector3(0, 0.29, 0)] as Array[Vector3], cap, tilt, MATTE, 14)
	for spot in 5:
		var around := Basis(Vector3.UP, spot * TAU / 5.0)
		oval(foot + tilt * (around * Vector3(0.1, 0.24, 0)), Vector3(0.018, 0.009, 0.018) * size, CREAM, Basis.IDENTITY, MATTE, 6)

func _wheel(foot: Vector3, size: float) -> void:
	var rinds := [Color("e0a63a"), Color("eec56c"), Color("b4442e"), Color("d8b98a")]
	var radius := 0.15 * size
	var height := foot.y
	for layer in _random.randi_range(1, 2) if size < 2.5 else 2:
		var thick := radius * _random.randf_range(0.5, 0.75)
		spindle(Vector3(foot.x, height + thick * 0.5, foot.z), radius, thick, _tone(rinds[_random.randi() % rinds.size()]), Basis.IDENTITY, MATTE, 22)
		height += thick
		radius *= 0.72

func _vase(foot: Vector3, size: float) -> void:
	var glazes := [Color("b8623c"), TEAL, Color("d7b98c"), OCHRE]
	var belly := _random.randf_range(0.11, 0.16)
	lathe(foot, [Vector3(0, 0, 0), Vector3(0.07, 0, 0), Vector3(belly, 0.1, 0), Vector3(belly * 0.94, 0.18, 0), Vector3(0.06, 0.27, 0), Vector3(0.085, 0.31, 0), Vector3(0.07, 0.31, 0), Vector3(0.045, 0.26, 0)] as Array[Vector3], _tone(glazes[_random.randi() % glazes.size()]), Basis.IDENTITY.scaled(Vector3.ONE * size), MATTE, 20)
	ring(foot + Vector3.UP * 0.16 * size, belly * size, 0.011 * size, CREAM, Basis.IDENTITY, MATTE, 18)

func _jar(foot: Vector3, size: float) -> void:
	lathe(foot, [Vector3(0, 0, 0), Vector3(0.1, 0, 0), Vector3(0.115, 0.04, 0), Vector3(0.115, 0.16, 0), Vector3(0.085, 0.2, 0), Vector3(0, 0.2, 0)] as Array[Vector3], Color("f0982a"), Basis.IDENTITY.scaled(Vector3.ONE * size), POTION, 16)
	lathe(foot + Vector3.UP * 0.19 * size, [Vector3(0.125, -0.02, 0), Vector3(0.1, 0.02, 0), Vector3(0, 0.035, 0)] as Array[Vector3], CREAM, Basis.IDENTITY.scaled(Vector3.ONE * size), LINEN, 14)

func _hive(foot: Vector3, size: float) -> void:
	for coil in 8:
		var share := coil / 8.0
		ring(foot + Vector3.UP * (0.05 + share * 0.72) * size, 0.42 * sqrt(1.0 - share * share * 0.98) * size, 0.065 * size, _tone(STRAW), Basis.IDENTITY, LINEN, 20)
	lathe(foot, [Vector3(0.4, 0, 0), Vector3(0.36, 0.4, 0), Vector3(0.2, 0.68, 0), Vector3(0, 0.78, 0)] as Array[Vector3], STRAW, Basis.IDENTITY.scaled(Vector3.ONE * size), LINEN, 18)
	oval(foot + Vector3(0, 0.2, 0.42) * size, Vector3(0.1, 0.12, 0.05) * size, IRON, Basis.IDENTITY, MATTE, 12)

func _hat(foot: Vector3, size: float) -> void:
	if size < 2.5:
		rod(foot, foot + Vector3.UP * 0.16 * size, 0.035 * size, PINE, WOOD)
		oval(foot + Vector3.UP * 0.2 * size, Vector3(0.13, 0.12, 0.13) * size, PINE)
	var hat := Gnome.make_hat(_random.randi() % Gnome.FOLK.size() if size < 2.5 else 0)
	hat.position = foot + Vector3.UP * (0.22 * size if size < 2.5 else 0.1)
	hat.scale *= size
	_host.add_child(hat)
