extends RefCounted

const Sculpt := preload("sculpt.gd")
const Portrait := preload("portrait.gd")
const CAPS := [Color("ae362bf7"), Color("396b97"), Color("407356"), Color("925631"), Color("714686")]
const COATS := [Color("426658"), Color("3c587d"), Color("3c5641"), Color("705139"), Color("49385e")]
const SCARVES := [Color("b76536"), Color("cd813e"), Color("cab892"), Color("ad8051"), Color("905069")]
const SLEEVES := [Color("4b7161"), Color("4a7096"), Color("ae9673"), Color("8d5237"), Color("5e416c")]
const BOOTS := [Color("7147337a"), Color("55312a7a"), Color("8351327a"), Color("6038287a"), Color("492c367a")]
const CREAM := Color("ffe6bb")
const LEATHER := Color("743d2b7a")
const BELT := Color("5129227a")
const BRASS := Color("cc904d55")
const HOLDERS := [Vector3(-13.8, 7.8, 10.6), Vector3(13.8, 7.8, 10.6)]
const SPOOL := Vector3(0, 5.8, 14.2)

var variant: int
var coat: ArrayMesh
var face: ArrayMesh
var features: ArrayMesh
var mantle: ArrayMesh
var brows: Array[ArrayMesh] = []
var braids: Array[ArrayMesh] = []
var sleeves: Array[ArrayMesh] = []
var cuffs: Array[ArrayMesh] = []
var fingers: Array[ArrayMesh] = []
var shins: Array[ArrayMesh] = []
var trouser: ArrayMesh
var shoe: ArrayMesh


func _init(index: int) -> void:
	variant = index
	var portrait := Portrait.new(variant)
	coat = _coat().bake()
	face = portrait.bake()
	features = _comb(portrait.features())
	if variant == 0 or variant == 4:
		mantle = _mantle().bake()
	for side in [-1, 1]:
		brows.append(portrait.brow(side).bake())
		if variant == 2:
			braids.append(portrait.braid(side).bake())
		_limbs(side)
	var pants := Sculpt.new()
	pants.oval(Vector3(0, -4, 0), Vector3(5.72, 8.1, 5.66), Color("3c3345"), Vector3.ZERO, 16, 0.76)
	trouser = pants.bake()
	var boot := Sculpt.new()
	boot.oval(Vector3(0, 0.32, 1.9), Vector3(5.75, 4.2, 7.74), BOOTS[variant], Vector3.ZERO, 20, 0.73)
	boot.oval(Vector3(0, -2.81, 1.9), Vector3(5.89, 1.23, 7.9), Color("36231d7a"), Vector3.ZERO, 20, 0.51)
	boot.rim(Vector3(0, -2.41, 1.9), 5.86, 7.9, 0.27, BOOTS[variant].darkened(0.13))
	shoe = boot.bake()


func _comb(hair: Sculpt) -> ArrayMesh:
	hair.fiber = 0.72
	for tuft in 9:
		var angle := (tuft - 4.0) * 0.218 + 0.052 * sin(1.38 * tuft + variant)
		var outward := Vector3(sin(angle), 0, -cos(angle))
		var sweep := Vector3(cos(angle), 0, sin(angle)) * signf(angle + 0.27)
		var drop := 4.6 + 1.81 * sin(tuft * 1.64 + variant) + (4.11 if variant == 4 else 0.0)
		hair.lock(
			outward * 13.79 - sweep * 1.46 + Vector3.UP * 9.38,
			outward * 18.59 + sweep * 2.81 + Vector3.UP * (0.71 + cos(tuft)),
			outward * 15.92 + sweep * 1.83 + Vector3.DOWN * drop,
			2.31, 1.23, Portrait.HAIR[variant].darkened(0.13 + 0.11 * sin(1.76 * tuft))
		)
	for index in hair.vertices.size():
		var point := hair.vertices[index]
		if point.z > -1.0 or hair.colors[index].a < 0.71 or hair.colors[index].a > 0.73:
			continue
		var angle := atan2(point.x, -point.z)
		var drape := smoothstep(-5.4, 10.1, -point.y) * smoothstep(1.0, 7.0, -point.z)
		var sweep := drape * (0.117 * sin(3.2 * angle + variant) - 0.053 * cos(0.27 * point.y))
		point.y += drape * (1.36 * sin(6.7 * angle) + 1.14 * cos(3.5 * angle + 1.1))
		hair.vertices[index] = point.rotated(Vector3.UP, sweep)
		hair.normals[index] = hair.normals[index].rotated(Vector3.UP, sweep)
	return hair.bake()


func _coat() -> Sculpt:
	var jacket := Sculpt.new()
	jacket.fiber = 0.15
	jacket.oval(Vector3(0, 29.42, 0), Vector3(6.39, 8.36, 6.72), Portrait.SKIN[variant].darkened(0.23), Vector3.ZERO, 16, 0.76)
	jacket.fiber = 1.0
	jacket.drape(
		[
			Vector4(0.1, -3.2, 0.1, 0),
			Vector4(13.9, -3, 10.6, 0),
			Vector4(14.55, -2.5, 11, 0),
			Vector4(14.55, -1.2, 11, 0),
			Vector4(13.67, 1.53, 10.15, 0),
			Vector4(12.04, 4.1, 8.53, 0),
			Vector4(11.98, 6.94, 8.41, 0),
			Vector4(12.56, 7.72, 9.79, 0),
			Vector4(13.21, 8.8, 10.12, 0),
			Vector4(12.8, 12, 10.2, 0),
			Vector4(12.3, 18, 9.3, 0),
			Vector4(10, 22, 8, 0),
			Vector4(0.1, 23, 0.1, 0)
		],
		COATS[variant],
		9,
		2.35 if variant == 0 else 1.68,
		CREAM if variant == 1 else COATS[variant].darkened(0.31),
		0.29
	)
	if variant == 0:
		for stitch in 54:
			var start := jacket.vertices[306 + stitch]
			var end := start.lerp(jacket.vertices[306 + (stitch + 1) % 54], 0.56)
			var lift := jacket.normals[306 + stitch] * 0.22
			jacket.cord([start + lift, (start + end) * 0.5 + lift * 2.2, end + lift], 0.13, Color("d6a466"), 5)
	jacket.lathe(Vector3.ZERO, [Vector4(12.45, 3.8, 9.3, 0), Vector4(13.5, 4, 10, 0), Vector4(13.5, 7.2, 10, 0), Vector4(12, 7.6, 9.4, 0)], BELT)
	jacket.oval(Vector3(0, 5.6, 10), Vector3(3.2, 2.4, 0.65), BRASS, Vector3.ZERO, 16, 0.3)
	jacket.oval(Vector3(0, 5.6, 10.55), Vector3(2.15, 1.43, 0.35), BELT, Vector3.ZERO, 12, 0.3)
	jacket.cord([Vector3(-3.1, 5.6, 10.96), Vector3(0.28, 5.6, 10.96)], 0.28, BRASS)
	for side in [-1, 1]:
		for rivet in [0.46, 0.73]:
			jacket.oval(Vector3(side * 13.55 * sin(rivet), 5.66, 10 * cos(rivet)), Vector3.ONE * 0.42, BRASS, Vector3.ZERO, 8)
		jacket.cord(
			[Vector3(side * 1.41, 7.36, 9.63), Vector3(side * 1.53, 12.6, 10.24), Vector3(side * 3.43, 18.18, 9.19)],
			0.37,
			COATS[variant].darkened(0.41)
		)
		if variant in [0, 2, 4]:
			for height in [9.44, 12.6, 15.7]:
				var start := Vector3(side * 1.77, height, 10.41 - 0.03 * pow(height - 11.81, 2))
				jacket.oval(start, Vector3.ONE * 0.43, BRASS, Vector3.ZERO, 8)
				jacket.cord(
					[start, start + Vector3(-side * 1.62, 0.83, 0.33), start + Vector3(-side * 3.31, 1.63, -0.15)], 0.23, Color("bb8b55"), 6
				)
	if variant == 1 or variant == 3:
		for height in [9.47, 13.13, 16.8]:
			var closure := Vector3(0, height, 10.23 - 0.033 * pow(height - 11.81, 2))
			jacket.oval(closure, Vector3(3.88, 0.44, 0.56), LEATHER, Vector3.ZERO, 12, 0.67)
			jacket.oval(closure + Vector3(0.16, 0, 0.34), Vector3(0.72, 1.57, 0.61), Color("bd884f7a"), Vector3(0, 0, 0.3), 12, 0.76)
	if variant == 2 or variant == 3:
		_shearling(jacket)
	else:
		jacket.fiber = 0.91
		for layer in 3:
			var slope := -0.13 if layer == 1 else 0.1
			var tuck := 1.0 if not layer else 0.0
			jacket.oval(
				Vector3(0, 20.86 + layer * 2.35 + 1.47 * tuck, -0.47 * tuck),
				Vector3(14.28 - layer * 0.41 - tuck, 3.8, 12.37 - layer * 0.29 - 1.21 * tuck),
				SCARVES[variant].darkened(0.14 - 0.058 * layer),
				Vector3(0.22, 0, slope),
				24,
				0.84
			)
		jacket.fiber = 1.0
	if variant == 0 or variant == 4:
		var cape: Color = Color("41695a") if variant == 0 else Color("513668")
		var collar := jacket.vertices.size()
		jacket.drape(
			[
				Vector4(9.8, 14.84, 8.52, 0),
				Vector4(18.26, 15.18, 11.49, 0),
				Vector4(18.81, 15.84, 11.98, 0),
				Vector4(18.43, 16.91, 11.47, 0),
				Vector4(16.7, 20.36, 10.86, 0),
				Vector4(11.9, 24.88, 9.96, 0)
			],
			cape,
			11,
			1.7,
			Color("967045")
		)
		for row in range(collar, jacket.vertices.size()):
			var z := jacket.vertices[row].z
			jacket.vertices[row].z += 1.65 * smoothstep(5.1, 10.4, -z)
		jacket._smooth(collar, 6, 66)
		var border := jacket.vertices.slice(collar + 174, collar + 198)
		border.append_array(jacket.vertices.slice(collar + 132, collar + 157))
		jacket.cord(border, 0.32, Color("bc844d"))
	if variant == 2:
		_pack(jacket)
	if variant == 1:
		jacket.oval(Vector3(0, 15.2, -9.6), Vector3(12.28, 7.36, 5.17), COATS[variant].darkened(0.18), Vector3(0.35, 0, 0), 20, 0.72)
		_scarf(jacket)
		jacket.oval(Vector3(0, 19.65, 10.73), Vector3(11.71, 3.35, 2.58), Color("ae683e"), Vector3(-0.15, 0, -0.21), 16)
		jacket.oval(Vector3(-7.2, 15.33, 8.99), Vector3(2.97, 7.31, 1.57), SCARVES[variant], Vector3(-0.15, -0.32, 0.16), 16, 0.54)
		for tassel in 4:
			jacket.oval(Vector3(-10.28 + 1.52 * tassel, 7.82, 9.71), Vector3(0.53, 1.86, 0.65), Color("bd7841"), Vector3(0, 0, -0.19), 8)
	if variant == 4:
		jacket.drape(
			[
				Vector4(0.1, -6, 0.1, 0),
				Vector4(16.82, -6, 12.41, 0),
				Vector4(17, -5.35, 12.86, 0),
				Vector4(16.8, -4.58, 12.68, 0),
				Vector4(16.27, -1.32, 12.28, 0),
				Vector4(13, 2.8, 9.3, 0),
				Vector4(11.9, 4.5, 9.1, 0)
			],
			COATS[variant],
			10,
			1.94,
			Color("b18754")
		)
		jacket.oval(Vector3(0, 18.3, 11.58), Vector3(2.6, 2.6, 1.3), BRASS)
		jacket.oval(Vector3(0, 18.3, 12.46), Vector3(1.82, 1.82, 1), Color("3aa7a655"))
	if variant == 3:
		var strap := Vector3(-2, 12, -10.07)
		jacket.oval(strap, Vector3(13.43, 1.94, 1.13), LEATHER, Vector3(0, 0, 0.7), 16, 0.55)
		jacket.oval(strap + Vector3(-4, -5, -1), Vector3(6.7, 6.43, 3.3), BELT, Vector3(0, 0.24, 0.17), 16, 0.43)
		var flap := strap + Vector3(-4.75, -3.15, -3.42)
		var tilt := Vector3(0, 0.24, 0.17)
		var fold := Basis.from_euler(tilt)
		jacket.oval(flap, Vector3(6.8, 3.04, 1.64), Color("93532e7a"), tilt, 16, 0.41)
		jacket.oval(flap + fold * Vector3(0, -1.02, -1.54), Vector3(1.48, 3.84, 0.41), BELT, tilt, 12, 0.46)
		jacket.oval(flap + fold * Vector3(0, -2.01, -2.01), Vector3.ONE * 0.95, BRASS)
		for side in [-1, 1]:
			for stitch in 3:
				var start := Vector3(side * (1.73 + 1.32 * stitch), -2.08, -1.53)
				jacket.cord([flap + fold * start, flap + fold * (start + Vector3(side * 0.83, 0, 0))], 0.15, Color("d9a25f"), 5)
	if variant == 0:
		for index in jacket.vertices.size():
			var point := jacket.vertices[index]
			var hump := exp(-pow((point.y - 19.5) / 6.2, 2)) * smoothstep(-1.0, -9.0, point.z)
			var stoop := smoothstep(16.0, 27.0, point.y)
			jacket.vertices[index] += Vector3(0, 1.1 * hump - 2.2 * stoop, 5.2 * stoop - 4.2 * hump)
	add_spool(jacket)
	var pouch := Vector3(-12.2, 4.7, -6.27) if variant == 0 else Vector3(12.2, 4, -5.7)
	var tilt := Vector3(0, -2.13 if variant == 0 else 2.16, 0.11)
	var outward := Basis.from_euler(tilt) * Vector3.BACK
	jacket.oval(pouch, Vector3(5.43, 4.95, 2.2), LEATHER, tilt, 16, 0.32)
	jacket.oval(pouch + outward * 1.92 + Vector3.UP * 1.7, Vector3(5.61, 2.1, 0.8), Color("9050337a"), tilt, 16, 0.36)
	jacket.oval(pouch + outward * 2.88 + Vector3.UP * 0.4, Vector3.ONE * 0.8, BRASS)
	return jacket


static func add_spool(jacket: Sculpt) -> void:
	jacket.oval(SPOOL + Vector3.FORWARD * 4.21, Vector3(3.21, 5.2, 1.94), BELT, Vector3.ZERO, 12, 0.41)
	jacket.lathe(
		SPOOL,
		[
			Vector4(0.1, -3.25, 0.1, 0), Vector4(5.1, -3.25, 5.1, 0), Vector4(5.3, -2.94, 5.3, 0),
			Vector4(5.3, 2.85, 5.3, 0), Vector4(4.93, 3.25, 4.93, 0), Vector4(4.39, 3.25, 4.39, 0),
			Vector4(4.03, 2.87, 4.03, 0), Vector4(0.1, 2.87, 0.1, 0)
		],
		Color("6634227a"),
		20,
		Vector3(PI / 2.0, 0, 0)
	)
	jacket.oval(SPOOL + Vector3.BACK * 2.99, Vector3(2.07, 2.07, 0.72), BRASS)
	jacket.oval(SPOOL + Vector3.BACK * 3.63, Vector3(0.82, 0.82, 0.34), BELT, Vector3.ZERO, 8)
	for index in 2:
		var side := 2 * index - 1
		var loop: Vector3 = HOLDERS[index] + Vector3.DOWN * 4.5
		var tab := loop + Vector3(-side * 2.71, 0.92, -3.49)
		jacket.oval(tab, Vector3(2.42, 3.38, 1.33), BELT, Vector3(0, 0.65 * side, 0), 12, 0.42)
		jacket.lathe(
			loop,
			[
				Vector4(2.6, 0, 2.6, 0), Vector4(2.6, -2.2, 2.6, 0), Vector4(3.43, -2.3, 3.43, 0),
				Vector4(3.66, -1.94, 3.66, 0), Vector4(3.64, -0.31, 3.64, 0), Vector4(3.36, 0, 3.36, 0), Vector4(2.6, 0, 2.6, 0)
			],
			LEATHER,
			16
		)
		jacket.oval(loop + Vector3(side * 2.6, -1.11, 2.46), Vector3.ONE * 0.51, BRASS, Vector3.ZERO, 8)


func _scarf(jacket: Sculpt) -> void:
	const SIDES := 16
	jacket.fiber = 0.91
	var first := jacket.vertices.size()
	var tail: Array[Vector4] = [
		Vector4(0.1, 5.73, 0.1, -4.92),
		Vector4(2.94, 5.92, 0.61, -4.92),
		Vector4(3.21, 6.34, 1.04, -4.89),
		Vector4(3.31, 7.42, 1.12, -4.69),
		Vector4(3.42, 8.19, 1.13, -4.48),
		Vector4(3.49, 9.18, 1.16, -4.07),
		Vector4(3.62, 10.23, 1.17, -3.56),
		Vector4(3.74, 11.33, 1.19, -2.93),
		Vector4(4.21, 14.11, 1.24, -0.89),
		Vector4(4.33, 16.83, 1.24, 1.47),
		Vector4(4.12, 19.06, 1.31, 3.54),
		Vector4(3.16, 21.82, 0.91, 4.84)
	]
	jacket.lathe(Vector3.ZERO, tail, SCARVES[variant], SIDES, Vector3.ZERO, 0.57)
	for index in range(first, jacket.vertices.size()):
		var point := jacket.vertices[index]
		var row := (index - first) / SIDES
		point.z -= 15.74 - 3.61 * smoothstep(0.0, 11.6, 15.0 - point.y) - 2.67 * smoothstep(18.5, 22.0, point.y)
		point.z += 0.35 * sin(point.x * 1.3 - point.y * 0.57)
		point.y -= (point.x - tail[row].w) * (0.25 + 0.22 * sin(point.y * 0.17))
		jacket.vertices[index] = point
		if row == 3 or row == 5:
			jacket.colors[index] = Color("f9d79fe8")
	jacket._smooth(first, tail.size(), SIDES)
	for knot in 6:
		var start := Vector3(-7.56 + 1.08 * knot, 6.11 - (knot - 2.5) * 0.45, -12.98)
		var end := start + Vector3(-0.71 + 0.42 * sin(knot), -2.15 - 0.36 * cos(knot), -0.76)
		jacket.cord([start, start.lerp(end, 0.6) + Vector3(0.1, 0, -0.33), end], 0.36, SCARVES[variant])
		jacket.oval(end, Vector3(0.48, 0.83, 0.46), Color("db8e4a"), Vector3(0, 0, -0.26), 8)
	jacket.oval(Vector3(0, 21.25, -11.6), Vector3(13.45, 3.79, 3.86), Color("d88b48"), Vector3(-0.15, 0, -0.16), 24, 0.77)
	jacket.fiber = 1.0


func _shearling(jacket: Sculpt) -> void:
	const SIDES := 96
	var trapper := variant == 3
	var width := 21.93 if trapper else 17.61
	var first := jacket.vertices.size()
	jacket.fiber = 0.82
	jacket.lathe(
		Vector3.ZERO,
		[
			Vector4(9.43, 16.93, 8.67, 0),
			Vector4(width - 4.12, 16.27, 11.42, 0),
			Vector4(width - 2.03, 16.42, 12.75, 0),
			Vector4(width - 0.61, 17.32, 13.57, 0),
			Vector4(width, 18.83, 13.87, 0),
			Vector4(width - 0.51, 20.75, 13.66, 0),
			Vector4(width - 2.12, 22.97, 13.05, 0),
			Vector4(14.26, 24.36, 12.17, 0),
			Vector4(12.81, 25.81, 11.23, 0),
			Vector4(9.27, 26.77, 9.48, 0),
			Vector4(6.51, 26.54, 6.12, 0)
		],
		SCARVES[variant],
		SIDES
	)
	for index in range(first, jacket.vertices.size()):
		var angle := TAU * ((index - first) % SIDES) / SIDES
		var horizontal := sin(angle)
		var rise := 1.0 - smoothstep(17.0, 26.0, jacket.vertices[index].y)
		var fall := (4.72 if trapper else 1.83) * absf(horizontal)
		var fold := sin(angle * 10 + 1.12 * rise) + 0.46 * cos(14 * angle)
		jacket.vertices[index].y += (1.67 * cos(2 * angle) - 0.72 * fold - fall) * rise
		jacket.vertices[index] += jacket.normals[index] * (fold * 0.59 * rise)
		jacket.colors[index] = jacket.colors[index].darkened(0.17 * rise - 0.09 * fold)
	jacket.fleece(first, SIDES, 1.44 if trapper else 0.92)
	jacket.fiber = 1.0


func _mantle() -> Sculpt:
	const SIDES := 96
	var cape := Sculpt.new()
	var witch := variant == 4
	var color := Color("623773f0") if witch else Color("416d5bfb")
	var drop := 27.1 if witch else 20.14
	cape.lathe(
		Vector3.ZERO,
		[
			Vector4(0.1, -drop, 0.1, 0),
			Vector4(15.91, -drop, 0.34, 0),
			Vector4(16.41, -drop + 0.61, 0.49, 0),
			Vector4(16.27, -drop + 1.28, 0.64, 0),
			Vector4(16.19, -drop + 2.21, 0.75, 0),
			Vector4(15.37, -drop * 0.66, 1.47, 0),
			Vector4(14.68, -drop * 0.46, 1.81, 0),
			Vector4(13.18, -4.41, 3.27, 0),
			Vector4(9.3, 0, 2.76, 0),
			Vector4(0.1, 1.69, 0.1, 0)
		],
		color,
		SIDES,
		Vector3.ZERO,
		0.83
	)
	for index in cape.vertices.size():
		var point := cape.vertices[index]
		var stretch := -point.y / drop
		var offset := point.x / (11.64 + 4.71 * stretch)
		var wave := offset * 16.48 + 0.74 * stretch + sin(3.11 * offset)
		var fold := sin(wave) + 0.32 * cos(2 * wave)
		var weight := smoothstep(-0.2, 0.9, stretch) * (0.32 + 0.81 * absf(offset))
		cape.vertices[index].z += (2.12 + stretch) * offset * offset + weight * fold * 1.41
		cape.vertices[index].y += weight * (2.12 * offset * offset - 0.67 * fold)
		cape.colors[index] = color.darkened(0.09 + 0.21 * weight * fold)
	cape._smooth(0, cape.vertices.size() / SIDES, SIDES)
	var trim := cape.vertices.slice(2 * SIDES, 3 * SIDES)
	trim.append(trim[0])
	cape.cord(trim, 0.31, Color("ba7d43"))
	var previous := trim[28]
	for stitch in range(29, 68):
		var base := 4 * SIDES + stitch
		var at := cape.vertices[base]
		if absf(previous.x - at.x) < 0.74:
			continue
		previous = at
		var next := cape.vertices[base + 1]
		var along := (next - at).normalized()
		var lift := cape.normals[base]
		var end := at + along * 0.55 + Vector3.DOWN * 0.77
		cape.cord([at, (at + end) * 0.5 + lift * 0.37, end], 0.15, Color("dfaa63"), 5)
	return cape


func _pack(jacket: Sculpt) -> void:
	jacket.oval(Vector3(0, 11, -11.8), Vector3(10.47, 10.16, 4.7), LEATHER, Vector3.ZERO, 16, 0.45)
	jacket.oval(Vector3(0, 13.2, -16), Vector3(10.69, 5.33, 1.52), Color("a358327a"), Vector3.ZERO, 16, 0.44)
	var blanket := Color("b7782f")
	jacket.oval(Vector3(0, 19.65, -14.37), Vector3(12.8, 4.6, 4.6), blanket, Vector3.ZERO, 20, 0.48)
	jacket.rim(Vector3(0, 1.3, -12), 9.2, 3.3, 0.42, BELT)
	for stitch in 12:
		var start := Vector3(stitch * 1.5 - 8.74, 9.12, -17.32)
		jacket.cord([start, start + Vector3(0.69, 0, 0)], 0.19, Color("d1975b"), 5)
	for side in [-1, 1]:
		var roll := PackedVector3Array()
		for turn in 28:
			var angle := turn * 0.41
			roll.append(Vector3(12.79 * side, 19.65 + 0.121 * turn * sin(angle), -14.37 + 0.121 * turn * cos(angle)))
		jacket.cord(roll, 0.31, blanket.darkened(0.36), 6)
		jacket.oval(Vector3(side * 6, 19.65, -14.37), Vector3(1.16, 4.92, 4.92), BELT, Vector3.ZERO, 16, 0.65)
		jacket.oval(Vector3(side * 6, 10.45, -17), Vector3(1.48, 4.65, 0.98), BELT, Vector3.ZERO, 12, 0.41)
		jacket.oval(Vector3(side * 6, 9.1, -18), Vector3(1.77, 1.61, 0.5), BRASS, Vector3.ZERO, 12, 0.47)
		jacket.oval(Vector3(side * 6, 9.1, -18.4), Vector3(1.06, 0.96, 0.22), LEATHER, Vector3.ZERO, 12, 0.47)
		jacket.cord([Vector3(side * 6, 7.82, -18.58), Vector3(side * 6, 9.21, -18.68)], 0.23, BRASS)
		jacket.cord(
			[Vector3(side * 6, 15, -13), Vector3(side * 9.38, 20, -7), Vector3(side * 9.18, 19.82, 6), Vector3(side * 6.37, 7, 8.52)], 1.26, LEATHER
		)


func _limbs(side: int) -> void:
	var sleeve := Sculpt.new()
	sleeve.oval(Vector3(0, -5.15, 0), Vector3(4.91, 9.38, 5.12), SLEEVES[variant], Vector3.ZERO, 16, 0.8)
	for fold in 3:
		var twist := -0.22 if fold == 1 else 0.17
		sleeve.oval(
			Vector3(0, -4.87 - 2.39 * fold, 0),
			Vector3(5.11, 1.78, 5.28),
			SLEEVES[variant].darkened(0.026 * fold),
			Vector3(-0.16, 0, side * twist),
			16,
			0.84
		)
	if variant == 1 or variant == 2:
		sleeve.oval(Vector3(side * 4.74, -4.43, 0.36), Vector3(0.66, 3.26, 3.21), LEATHER, Vector3(0, 0, -side * 0.14), 12, 0.54)
		for stitch in 13:
			var angle := TAU * stitch / 13
			var start := Vector3(side * (5.32 + 0.29 * sin(angle)), -4.43 + 2.55 * sin(angle), 0.36 + 2.45 * cos(angle))
			sleeve.cord([start, start + Vector3(0, 0.59 * cos(angle), -0.58 * sin(angle))], 0.13, Color("d4a671"), 5)
	sleeves.append(sleeve.bake())
	var cuff := Sculpt.new()
	cuff.oval(Vector3(0, -1.7, 0), Vector3(4.74, 6.1, 4.89), SLEEVES[variant], Vector3.ZERO, 16, 0.84)
	var trim := cuff.vertices.size()
	cuff.lathe(
		Vector3.ZERO,
		[
			Vector4(3.21, -6.31, 3.27, 0),
			Vector4(4.81, -6.51, 4.87, 0),
			Vector4(5.11, -5.91, 5.17, 0),
			Vector4(5.04, -5.27, 5.12, 0),
			Vector4(5.08, -2.36, 5.17, 0),
			Vector4(5.17, -1.95, 5.26, 0),
			Vector4(5.02, -1.67, 5.11, 0),
			Vector4(4.49, -1.52, 4.56, 0)
		],
		BOOTS[variant],
		20
	)
	for vertex in range(trim + 40, trim + 60):
		cuff.colors[vertex] = BOOTS[variant].lightened(0.25)
	for stitch in 20:
		var start := cuff.vertices[trim + 80 + stitch]
		var end := start.lerp(cuff.vertices[trim + 80 + (stitch + 1) % 20], 0.54)
		cuff.cord([start, (start + end) * 0.5 + 0.18 * cuff.normals[trim + 80 + stitch], end], 0.14, Color("c48b51"), 5)
	cuff.oval(Vector3(side * 4.1, -4, 2.83), Vector3.ONE * 0.66, BRASS)
	var hand: Color = Portrait.SKIN[variant] if variant != 3 else LEATHER
	var palm: Color = hand if variant == 0 or variant == 2 else LEATHER
	cuff.fiber = 0.15
	cuff.oval(Vector3(0, -8.65, 0.14), Vector3(2.57, 4.13, 4.26), palm, Vector3.ZERO, 16, 0.77)
	cuff.oval(Vector3(-side * 1.63, -8.73, 4.12), Vector3(1.45, 3.39, 1.51), hand, Vector3(-0.63, 0, -side * 0.36))
	cuffs.append(cuff.bake())
	var digits := Sculpt.new()
	digits.fiber = 0.15
	for finger in 4:
		var length := 3.38 - 0.54 * absf(finger - 1.0)
		var spread := 1.5 - finger
		digits.oval(
			Vector3(-side * 0.53, -1.29 + 0.39 * absf(spread), 2.31 * spread),
			Vector3(1.40, length, 1.08),
			hand,
			Vector3(-spread * 0.16, 0, -side * 0.12),
			10,
			0.71
		)
	fingers.append(digits.bake())
	var shin := Sculpt.new()
	shin.oval(Vector3(0, -4.8, 0), Vector3(5.32, 6.8, 5.24), BOOTS[variant], Vector3.ZERO, 16, 0.64)
	var turn := shin.vertices.size() + 64
	shin.oval(Vector3(0, -1.53, 0), Vector3(5.93, 1.74, 5.76), BOOTS[variant].lightened(0.12), Vector3.ZERO, 16, 0.51)
	for stitch in 16:
		var start := shin.vertices[turn + stitch]
		var end := start.lerp(shin.vertices[turn + (stitch + 1) % 16], 0.51)
		shin.cord([start, (start + end) * 0.5 + 0.26 * shin.normals[turn + stitch], end], 0.15, Color("c89362"), 5)
	shin.rim(Vector3(0, -4.89, 0), 5.48, 5.44, 0.67, BOOTS[variant].darkened(0.34))
	shin.oval(Vector3(side * 4.54, -4.86, 3.66), Vector3(0.84, 1.11, 0.66), BRASS)
	shins.append(shin.bake())
