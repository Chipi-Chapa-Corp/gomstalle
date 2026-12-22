extends "res://scenes/dawn/market/workshop.gd"

enum Trade { PUMPKINS, POTIONS, CHEESE, LANTERNS, CLOTH, POTTERY, MUSHROOMS, HONEY, HATS }

const Gnome := preload("res://scenes/dawn/gnomes/gnome.gd")
const POTION := 0.7
const HALF := Vector2(1.98, 1.0)
const COUNTER := 0.96
const FRONT := 2.28
const REAR := 2.72
const FOLDS := 12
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
const DYES := [
	[Color("a83232"), CREAM], [Color("2c7a78"), CREAM], [Color("d08a2c"), Color("8a3a3a")], [Color("5f7d38"), CREAM], [Color("5b3f86"), Color("e0a84e")],
	[Color("c0603a"), CREAM], [Color("8a2f55"), Color("e6b98a")], [Color("d9a036"), CREAM], [Color("2f5b93"), Color("e3bf8e")],
]
const BREWS := [Color("3fd6b0"), Color("a85cf0"), Color("ff7a3c"), Color("58b4ff"), Color("e8f05a"), Color("ff5c8a")]

var _sag := PackedFloat32Array()

func build(parent: Node3D, trade: Trade) -> void:
	_random.seed = 4117 + trade * 977
	_frame()
	_awning(DYES[trade][0], DYES[trade][1])
	_skirt(DYES[trade][0], DYES[trade][1])
	_dress()
	match trade:
		Trade.PUMPKINS:
			_pumpkins()
		Trade.POTIONS:
			_potions()
		Trade.CHEESE:
			_cheese()
		Trade.LANTERNS:
			_lanterns()
		Trade.CLOTH:
			_cloth()
		Trade.POTTERY:
			_pottery()
		Trade.MUSHROOMS:
			_mushrooms()
		Trade.HONEY:
			_honey()
		Trade.HATS:
			_hats(parent)
	finish(parent, "Stall")
	_glow(parent, Vector3(0.0, 1.95, 0.35), 3.2, 5.2)

func _glow(parent: Node3D, at: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = FLAME
	light.light_energy = energy
	light.light_specular = 0.35
	light.light_size = 0.2
	light.omni_range = reach
	light.omni_attenuation = 1.25
	light.light_volumetric_fog_energy = 1.2
	light.distance_fade_enabled = true
	light.distance_fade_begin = 38.0
	light.distance_fade_length = 10.0
	parent.add_child(light)

func _tone(color: Color, spread := 0.09) -> Color:
	return color.lightened(_random.randf_range(0.0, spread)) if _random.randf() > 0.5 else color.darkened(_random.randf_range(0.0, spread * 1.6))

func _frame() -> void:
	for side: float in [-1.0, 1.0]:
		var horizontal := HALF.x * side
		for depth: float in [-HALF.y, HALF.y]:
			var height := REAR if depth < 0.0 else FRONT
			var lean := Basis(Vector3.BACK, side * _random.randf_range(-0.012, 0.022))
			board(Vector3(horizontal, height * 0.5, depth), Vector3(0.13, height, 0.13), _tone(OAK), 0.02, lean)
			spindle(Vector3(horizontal, 0.07, depth), 0.12, 0.14, _tone(WALNUT), Basis.IDENTITY, WOOD, 8)
			ring(Vector3(horizontal, COUNTER + 0.16, depth), 0.092, 0.017, STRAW, Basis.IDENTITY, LINEN, 10)
			ring(Vector3(horizontal, COUNTER + 0.13, depth), 0.09, 0.017, STRAW, Basis.IDENTITY, LINEN, 10)
		rod(Vector3(horizontal, REAR - 0.06, -HALF.y - 0.12), Vector3(horizontal, FRONT - 0.02, HALF.y + 0.2), 0.045, _tone(CEDAR), WOOD)
		rod(Vector3(horizontal, 1.5, HALF.y), Vector3(horizontal - side * 0.42, FRONT - 0.08, HALF.y), 0.032, _tone(CEDAR), WOOD)
	for height: float in [REAR, FRONT]:
		var depth := -HALF.y if height == REAR else HALF.y
		rod(Vector3(-HALF.x - 0.16, height, depth), Vector3(HALF.x + 0.16, height, depth), 0.05, _tone(CEDAR), WOOD)
	for plank in 7:
		var depth := lerpf(-HALF.y + 0.06, HALF.y - 0.02, plank / 6.0)
		board(Vector3(_random.randf_range(-0.03, 0.03), COUNTER + _random.randf_range(-0.006, 0.006), depth), Vector3(HALF.x * 2.0 + 0.1, 0.07, 0.31), _tone(CEDAR, 0.14), 0.016)
	for step in 2:
		var depth := -0.42 - 0.3 * step
		var height := COUNTER + 0.2 + 0.24 * step
		board(Vector3(0, height, depth), Vector3(HALF.x * 2.0 - 0.26, 0.05, 0.3), _tone(PINE), 0.012)
		for brace: float in [-1.6, 0.0, 1.6]:
			board(Vector3(brace, (height + COUNTER) * 0.5, depth), Vector3(0.06, height - COUNTER, 0.22), _tone(OAK), 0.01)
	var across := -HALF.x + 0.1
	while across < HALF.x - 0.05:
		var width := _random.randf_range(0.2, 0.3)
		board(Vector3(across + width * 0.5, 0.5, -HALF.y + 0.02), Vector3(width - 0.012, 0.88 + _random.randf_range(-0.05, 0.03), 0.055), _tone(OAK, 0.16), 0.013)
		across += width
	board(Vector3(0, 0.3, -HALF.y - 0.03), Vector3(HALF.x * 2.0, 0.09, 0.04), _tone(WALNUT), 0.01)

func _drape(across: float, along: float) -> Vector3:
	var depth := lerpf(-HALF.y - 0.2, HALF.y + 0.42, along)
	var height := lerpf(REAR + 0.1, FRONT + 0.02, along)
	var belly := 0.13 * sin(PI * along) * (0.72 + 0.28 * cos(across * TAU / HALF.x))
	var ripple := 0.013 * sin(across * 11.0 + along * 3.0)
	return Vector3(across, height - belly + ripple, depth)

func _awning(dye: Color, trim: Color) -> void:
	const STRIPES := 9
	const COLUMNS := 3
	var span := HALF.x + 0.24
	for stripe in STRIPES:
		var tint := _tone(dye if stripe % 2 == 0 else trim, 0.04)
		for column in COLUMNS:
			var left := lerpf(-span, span, (stripe + column / float(COLUMNS)) / STRIPES)
			var right := lerpf(-span, span, (stripe + (column + 1) / float(COLUMNS)) / STRIPES)
			for step in FOLDS:
				panel(_drape(right, step / float(FOLDS)), _drape(left, step / float(FOLDS)), _drape(right, (step + 1) / float(FOLDS)), _drape(left, (step + 1) / float(FOLDS)), tint)
			for edge: float in [0.0, 1.0]:
				var first := _drape(left, edge)
				var last := _drape(right, edge)
				var outward := Vector3(0, 0, 0.03 if edge else -0.03)
				var drop := func(share: float) -> Vector3: return Vector3.DOWN * (0.17 + 0.1 * sin(PI * share)) + outward
				panel(last, first, last + drop.call((column + 1) / float(COLUMNS)), first + drop.call(column / float(COLUMNS)), tint)
				cord([first + drop.call(column / float(COLUMNS)), last + drop.call((column + 1) / float(COLUMNS))], 0.011, GOLD, LINEN, 5)
	for stripe in STRIPES + 1:
		var tip := _drape(lerpf(-span, span, stripe / float(STRIPES)), 1.0) + Vector3(0, -0.2, 0.03)
		oval(tip, Vector3(0.026, 0.034, 0.026), GOLD, Basis.IDENTITY, BRASS, 8)

func _skirt(dye: Color, trim: Color) -> void:
	const PLEATS := 34
	var top := COUNTER - 0.05
	for pleat in PLEATS:
		var left := lerpf(-HALF.x + 0.09, HALF.x - 0.09, pleat / float(PLEATS))
		var right := lerpf(-HALF.x + 0.09, HALF.x - 0.09, (pleat + 1) / float(PLEATS))
		var near := HALF.y + 0.035 * sin(pleat * 1.9)
		var next := HALF.y + 0.035 * sin((pleat + 1) * 1.9)
		var hem := 0.12 + 0.05 * absf(sin(pleat * 0.42))
		var after := 0.12 + 0.05 * absf(sin((pleat + 1) * 0.42))
		var tint := _tone(dye.darkened(0.12) if pleat % 8 < 6 else trim, 0.05)
		panel(Vector3(left, top, HALF.y - 0.03), Vector3(right, top, HALF.y - 0.03), Vector3(left, hem, near + 0.03), Vector3(right, after, next + 0.03), tint)
		cord([Vector3(left, hem, near + 0.03), Vector3(right, after, next + 0.03)], 0.012, GOLD, LINEN, 5)
	board(Vector3(0, top + 0.02, HALF.y + 0.02), Vector3(HALF.x * 2.0 + 0.12, 0.1, 0.045), _tone(WALNUT), 0.014)

func _dress() -> void:
	_lamp(Vector3(0.0, 1.98, 0.35), 1.35, 0.42)
	_lamp(Vector3(-HALF.x + 0.02, 1.74, HALF.y + 0.24), 0.95, 0.3)
	_lamp(Vector3(HALF.x - 0.02, 1.74, HALF.y + 0.24), 0.95, 0.3)

func _lamp(center: Vector3, size: float, drop: float) -> void:
	rod(center + Vector3.UP * 0.18 * size, center + Vector3.UP * (0.18 * size + drop), 0.01, IRON, BRASS, 5)
	lathe(center, [Vector3(0.0, -0.1, 0), Vector3(0.075, -0.09, 0), Vector3(0.1, 0.0, 0), Vector3(0.085, 0.09, 0), Vector3(0.0, 0.1, 0)], STRAW, Basis.IDENTITY.scaled(Vector3.ONE * size), GLASS, 8)
	lathe(center + Vector3.UP * 0.1 * size, [Vector3(0.13, 0, 0), Vector3(0.12, 0.02, 0), Vector3(0.05, 0.075, 0), Vector3(0, 0.09, 0)], BRONZE, Basis.IDENTITY.scaled(Vector3.ONE * size), BRASS, 8)
	spindle(center + Vector3.DOWN * 0.11 * size, 0.09 * size, 0.035 * size, BRONZE, Basis.IDENTITY, BRASS, 8)
	for bar in 4:
		var radial := Vector3.RIGHT.rotated(Vector3.UP, bar * PI * 0.5 + 0.4) * 0.106 * size
		rod(center + radial + Vector3.DOWN * 0.1 * size, center + radial + Vector3.UP * 0.1 * size, 0.008 * size, IRON, BRASS, 5)

func _shelf(tier: int) -> Vector2:
	return Vector2(COUNTER + 0.035, 0.5) if tier == 0 else Vector2(COUNTER + 0.225 + 0.24 * (tier - 1), -0.42 - 0.3 * (tier - 1))

func _spots(tier: int, count: int, wobble := 0.03) -> Array[Vector3]:
	var level := _shelf(tier)
	var marks: Array[Vector3] = []
	for index in count:
		marks.append(Vector3(lerpf(-1.62, 1.62, (index + 0.5) / count) + _random.randf_range(-wobble, wobble), level.x, level.y + _random.randf_range(-wobble, wobble)))
	return marks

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

func _pumpkins() -> void:
	var skins := [Color("e0762a"), Color("d8912f"), Color("c95a24"), Color("8f9a4c"), Color("e6b45a")]
	for tier in 3:
		for foot in _spots(tier, 5 - (tier & 1) if tier == 0 else 8):
			_gourd(foot, _random.randf_range(0.21, 0.27) if tier == 0 else _random.randf_range(0.115, 0.15), skins[_random.randi() % skins.size()], _random.randf_range(0.62, 0.86))

func _bottle(foot: Vector3, size: float, brew: Color, slender: bool) -> void:
	var girth := 0.075 if slender else 0.115
	var body := 0.22 if slender else 0.17
	lathe(foot, [Vector3(0, 0, 0), Vector3(girth * 0.9, 0.0, 0), Vector3(girth, 0.03, 0), Vector3(girth, body * 0.62, 0), Vector3(girth * 0.42, body, 0), Vector3(0.028, body + 0.07, 0), Vector3(0.036, body + 0.085, 0)] as Array[Vector3], brew, Basis.IDENTITY.scaled(Vector3.ONE * size), POTION, 12)
	spindle(foot + Vector3.UP * (body + 0.105) * size, 0.029 * size, 0.05 * size, PINE, Basis.IDENTITY, MATTE, 8)
	ring(foot + Vector3.UP * (body + 0.045) * size, 0.033 * size, 0.008 * size, STRAW, Basis.IDENTITY, LINEN, 8)

func _potions() -> void:
	for tier in 3:
		for foot in _spots(tier, 8 if tier == 0 else 12):
			_bottle(foot, _random.randf_range(1.15, 1.5) if tier == 0 else _random.randf_range(0.85, 1.1), BREWS[_random.randi() % BREWS.size()], _random.randf() > 0.55)

func _cheese() -> void:
	var rinds := [Color("e0a63a"), Color("eec56c"), Color("b4442e"), Color("d8b98a")]
	for tier in 3:
		for foot in _spots(tier, 5 if tier == 0 else 8):
			if tier == 1 and _random.randf() > 0.45:
				oval(foot + Vector3.UP * 0.075, Vector3(0.18, 0.09, 0.1), _tone(Color("b9743a")), Basis(Vector3.UP, _random.randf_range(-0.5, 0.5)))
				continue
			var radius := _random.randf_range(0.2, 0.25) if tier == 0 else _random.randf_range(0.11, 0.15)
			var height := foot.y
			for layer in _random.randi_range(1, 2):
				var thick := radius * _random.randf_range(0.46, 0.7)
				spindle(Vector3(foot.x, height + thick * 0.5, foot.z), radius, thick, _tone(rinds[_random.randi() % rinds.size()]), Basis.IDENTITY, MATTE, 20)
				height += thick
				radius *= 0.8

func _lanterns() -> void:
	for tier in 3:
		for foot in _spots(tier, 4 if tier == 0 else 6):
			_lamp(foot + Vector3.UP * (0.19 if tier == 0 else 0.14), 1.35 if tier == 0 else 1.0, 0.03)
	for hook in 5:
		if hook != 2:
			_lamp(Vector3(-1.45 + hook * 0.72, 1.88 - 0.1 * (hook % 2), -0.35), 1.1, 0.5 + 0.1 * (hook % 2))

func _cloth() -> void:
	var bolts := [Color("7d2f3e"), Color("b98a3e"), Color("2f6b70"), Color("56407c"), Color("a4552f"), Color("4f6e3c"), Color("d0ad74")]
	for tier in 3:
		var level := _shelf(tier)
		for index in 9 if tier == 0 else 12:
			var horizontal := lerpf(-1.66, 1.66, (index + 0.5) / (9 if tier == 0 else 12))
			var radius := 0.13 if tier == 0 else 0.105
			var length := 0.62 if tier == 0 else 0.26
			spindle(Vector3(horizontal, level.x + radius, level.y), radius, length, _tone(bolts[(index * 3 + tier) % bolts.size()]), Basis(Vector3.RIGHT, PI * 0.5), LINEN, 14)
			spindle(Vector3(horizontal, level.x + radius, level.y), radius * 0.3, length + 0.05, PINE, Basis(Vector3.RIGHT, PI * 0.5), WOOD, 8)
	for hang in 4:
		var horizontal := -1.35 + hang * 0.9
		var tint: Color = bolts[hang + 1]
		for fold in 6:
			var left := horizontal - 0.26 + fold * 0.087
			panel(Vector3(left, 2.42, -HALF.y + 0.2), Vector3(left + 0.087, 2.42, -HALF.y + 0.2), Vector3(left, 1.55, -HALF.y + 0.2 + 0.04 * sin(fold * 2.1)), Vector3(left + 0.087, 1.55, -HALF.y + 0.2 + 0.04 * sin(fold * 2.1 + 2.1)), tint)

func _pottery() -> void:
	var glazes := [Color("b8623c"), Color("3f7f86"), Color("d7b98c"), Color("7f4a86"), Color("d39a3a")]
	for tier in 3:
		for foot in _spots(tier, 6 if tier == 0 else 9):
			var size := _random.randf_range(1.1, 1.4) if tier == 0 else _random.randf_range(0.7, 0.9)
			var glaze: Color = _tone(glazes[_random.randi() % glazes.size()])
			var belly := _random.randf_range(0.11, 0.15)
			lathe(foot, [Vector3(0, 0, 0), Vector3(0.07, 0, 0), Vector3(belly, 0.1, 0), Vector3(belly * 0.94, 0.18, 0), Vector3(0.06, 0.27, 0), Vector3(0.085, 0.31, 0), Vector3(0.07, 0.31, 0), Vector3(0.045, 0.26, 0)] as Array[Vector3], glaze, Basis.IDENTITY.scaled(Vector3.ONE * size), BRASS if _random.randf() > 0.5 else MATTE, 18)
			ring(foot + Vector3.UP * 0.16 * size, belly * size, 0.009, CREAM, Basis.IDENTITY, MATTE, 18)

func _toadstool(foot: Vector3, size: float, cap: Color) -> void:
	var tilt := Basis(Vector3.BACK, _random.randf_range(-0.2, 0.2)).scaled(Vector3.ONE * size)
	lathe(foot, [Vector3(0.05, 0, 0), Vector3(0.042, 0.08, 0), Vector3(0.036, 0.16, 0), Vector3(0.12, 0.165, 0)] as Array[Vector3], CREAM, tilt)
	lathe(foot, [Vector3(0.11, 0.16, 0), Vector3(0.15, 0.17, 0), Vector3(0.14, 0.215, 0), Vector3(0.08, 0.27, 0), Vector3(0, 0.29, 0)] as Array[Vector3], cap, tilt, MATTE, 14)
	for spot in 5:
		var around := Basis(Vector3.UP, spot * TAU / 5.0)
		oval(foot + tilt * (around * Vector3(0.1, 0.24, 0)), Vector3(0.018, 0.009, 0.018) * size, CREAM, Basis.IDENTITY, MATTE, 6)

func _mushrooms() -> void:
	var caps := [Color("b23030"), Color("c9792f"), Color("7c4d92"), Color("caa15c")]
	for tier in 3:
		for foot in _spots(tier, 7 if tier == 0 else 11, 0.05):
			if tier == 0:
				lathe(foot, [Vector3(0, 0.01, 0), Vector3(0.15, 0, 0), Vector3(0.2, 0.12, 0), Vector3(0.19, 0.13, 0), Vector3(0.12, 0.05, 0)] as Array[Vector3], PINE, Basis.IDENTITY, WOOD, 16)
				for sprout in 4:
					_toadstool(foot + Vector3(_random.randf_range(-0.09, 0.09), 0.04, _random.randf_range(-0.09, 0.09)), _random.randf_range(0.7, 1.0), caps[_random.randi() % caps.size()])
			else:
				_toadstool(foot, _random.randf_range(0.8, 1.15), caps[_random.randi() % caps.size()])

func _honey() -> void:
	for tier in 3:
		for foot in _spots(tier, 7 if tier == 0 else 10):
			if tier == 1:
				spindle(foot + Vector3.UP * 0.1, 0.035, 0.2, CREAM, Basis.IDENTITY, MATTE, 10)
				oval(foot + Vector3.UP * 0.235, Vector3(0.017, 0.04, 0.017), Color("ffd27a"), Basis.IDENTITY, GLASS, 8)
				continue
			var size := 1.25 if tier == 0 else 0.85
			lathe(foot, [Vector3(0, 0, 0), Vector3(0.1, 0, 0), Vector3(0.115, 0.04, 0), Vector3(0.115, 0.16, 0), Vector3(0.085, 0.2, 0), Vector3(0, 0.2, 0)] as Array[Vector3], Color("f0982a"), Basis.IDENTITY.scaled(Vector3.ONE * size), POTION, 14)
			lathe(foot + Vector3.UP * 0.19 * size, [Vector3(0.115, -0.015, 0), Vector3(0.1, 0.02, 0), Vector3(0, 0.03, 0)] as Array[Vector3], CREAM, Basis.IDENTITY.scaled(Vector3.ONE * size), LINEN, 14)

func _hats(parent: Node3D) -> void:
	for tier in 3:
		var marks := _spots(tier, 4 if tier == 0 else 5, 0.0)
		for index in marks.size():
			var foot := marks[index]
			spindle(foot + Vector3.UP * 0.02, 0.12, 0.04, PINE, Basis.IDENTITY, WOOD)
			rod(foot, foot + Vector3.UP * 0.16, 0.035, PINE, WOOD)
			oval(foot + Vector3.UP * 0.2, Vector3(0.13, 0.12, 0.13), PINE)
			var hat := Gnome.make_hat((index + tier * 2) % Gnome.FOLK.size())
			hat.position = foot + Vector3.UP * 0.22
			hat.scale *= 0.92
			parent.add_child(hat)
