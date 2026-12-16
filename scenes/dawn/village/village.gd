extends Node3D

const Joinery := preload("res://scenes/dawn/village/joinery.gd")
const OldOak := preload("res://scenes/dawn/village/old_oak.gd")
const Suspension := preload("res://scenes/dawn/village/suspension.gd")
const SCENE := "res://scenes/dawn/village/village.scn"
const OAK := Color("9c6c45")
const EDGE := Color("c28552")
const WALNUT := Color("664a36")
const BARK := Color("74553c")
const BRASS := Color("d69247")
const GILT := Color("efbf75")
const ENAMEL := Color("32837c")
const INK := Color("452633")
const IRON := Color("4a3641")
const MOSS := Color("8ba343")
const LODGE := Vector3(-9.02, 3.86, -11.9)
const ROOST := Vector3(-5.83, 5.71, -10.36)
const LOOKOUT := Vector3(-17.7, 2.67, -14.2)

var art := OldOak.new()
var bridge := Suspension.new(art)
var random := RandomNumberGenerator.new()

func setup() -> void:
	var scene := load(SCENE) as PackedScene if ResourceLoader.exists(SCENE) else null
	var signature := geometry_key()
	if scene and (signature.is_empty() or signature == scene.resource_name):
		var baked := scene.instantiate()
		for piece in baked.get_children():
			piece.owner = null
			piece.reparent(self, false)
			if piece is MeshInstance3D:
				Joinery.Stains.soak(piece.mesh.surface_get_material(0))
		baked.free()
	else:
		grow()

func geometry_key() -> String:
	var source: Script = get_script()
	if not source.has_source_code():
		return ""
	var scripts := source.source_code
	for dependency: Script in [Joinery, OldOak, Suspension]:
		scripts += dependency.source_code
	return scripts.sha256_text()

func grow() -> void:
	random.seed = 87406
	art.board_finish = Joinery.PLANK
	_trees()
	_batch("ElderOak")
	art.roots()
	_gate(Vector3(1.983, -3.04, 3.74), 0.084, 0.88, Color("7a4226"), 1)
	_planter(Vector3(1.02, -2.92, 4.11), -0.17)
	_threshold()
	_batch("RootCellar")
	_cellar_light()
	_gate(Vector3(0, 0, 0.128), -0.17, 0.9, Color("48736a"), -1, true)
	_gate(Vector3(0.61, 2.04, 0.072), -0.14, 0.67, Color("a64729"), -1)
	_gate(Vector3(3.53, 2.44, -0.62), 0.28, 0.76, Color("a73329"), 1)
	_walkway(Vector3(1, 2.04, -4), 4.65, -1.75, -0.19, 11, [1, 10])
	_walkway(Vector3(1.3, 2.44, -4), 4.98, 0.245, 1.41, 9)
	_steps()
	_batch("OakHall")
	_bridge(Vector3(-3.2, 2.04, -4.54), LODGE + Vector3(1, 0, 1.45))
	_bridge(LODGE + Vector3(-1.78, 0, -0.36), LOOKOUT + Vector3(1.32, 0, 0.38))
	_batch("SuspensionBridges")
	_cottage(LODGE, 1.0, Color("7c4864"), [2, 10, 11])
	_cottage(ROOST, 0.81, Color("497071"))
	_walkway(LOOKOUT, 1.47, 0, TAU, 10, [2, 3])
	_batch("TreetopLodges")
	_pennant(Vector3(2.19, 2.71, 0.496), 0.22, 1.02)
	_pennant(Vector3(-0.88, 2.37, -0.15), -0.31, 0.71)
	_planter(Vector3(4.63, 2.45, -0.25), 0.45)
	_planter(Vector3(-2.41, 2.05, -0.93), -0.36)
	_planter(Vector3(-1.06, 0.02, 0.24), 0.05)
	_vine(Vector3(1.84, 3.7, 0.08), 12, 0.19)
	_vine(Vector3(1.71, 3.55, 0.24), 7, 0.21)
	_vine(Vector3(0.08, 2.05, 0.66), 7, 0.145)
	_epiphytes()
	_batch("HangingGardens")
	_branches()
	_batch("Crown")
	_lodge_tree()
	_lookout()
	_batch("RavineOaks")

func _batch(title: String) -> void:
	var piece := MeshInstance3D.new()
	piece.name = title
	piece.mesh = art.bake()
	add_child(piece)
	art.vertices.clear()
	art.normals.clear()
	art.colors.clear()
	art.coordinates.clear()
	art.growth.clear()
	art.indices.clear()

func _epiphytes() -> void:
	art.burl(Vector3(1.62, 2.22, 0.34), Basis(Vector3.UP, -0.21), 0.26)
	art.burl(Vector3(-0.63, 3.41, -0.62), Basis(Vector3.UP, -0.16), 0.32)
	art.burl(Vector3(4.4, 3.79, -1.14), Basis(Vector3.UP, 0.28), 0.47)
	art.burl(Vector3(-3.43, 4.56, -4.81), Basis(Vector3.UP, 0.42), 0.29)
	art.beard(Vector3(-4.19, 4.68, -5.14), 0.49, 0.85)
	art.beard(Vector3(-2.97, 4.71, -4.62), 0.42, 1.04)
	art.beard(Vector3(-5.63, 5.33, -5.06), 0.41, 0.58)
	art.beard(Vector3(-1.46, 3.89, -0.98), 0.43, 0.72)
	art.beard(Vector3(1.47, 2.49, 0.22), 0.35, 0.86)
	art.beard(Vector3(4.56, 3.85, -1.13), 0.52, 0.92)
	art.beard(Vector3(1.32, 4.33, -0.04), 0.58, 0.88)
	art.beard(Vector3(-2.51, 1.86, -0.64), 0.33, 0.66)
	art.beard(Vector3(-6.02, 6.25, -5.22), 0.43, 0.89)
	art.beard(Vector3(-8.7, 3.78, -9.93), 0.37, 1.13)
	for center in [Vector3(1.42, 2.35, 0.38), Vector3(-1.24, 3.19, -0.5), Vector3(4.63, 1.64, -0.67), Vector3(4.57, 3.51, -0.92)]:
		for shelf in 4:
			art.fungus(center + Vector3(sin(shelf * 2.46) * 0.086, -0.097 * shelf, 0.024 * shelf), 0.95 - shelf * 0.136)

func _trees() -> void:
	art.limb([Vector4(1, -3.4, -4.1, 4.65), Vector4(1.05, 0, -4.1, 3.9), Vector4(1.42, 3.9, -4.1, 3.75), Vector4(1.3, 7.5, -4.45, 3.0), Vector4(-0.5, 11, -4.5, 2.45), Vector4(0.9, 16, -6.0, 1.9)], BARK, 80)
	art.limb([Vector4(0, 4.1, -4, 1.54), Vector4(-2, 4.16, -4.8, 0.74), Vector4(-4.12, 4.43, -5.31, 0.43), Vector4(-5.63, 5.36, -5.23, 0.31), Vector4(-6.19, 7.46, -5.63, 0.11)], BARK, 32)
	art.limb([Vector4(1, -0.7, -1.1, 1.05), Vector4(1.26, 1.23, -0.31, 0.59), Vector4(1.74, 2.51, -0.41, 0.8), Vector4(2.11, 4.62, -0.97, 0.92), Vector4(1.1, 7.79, -2.05, 0.67)], BARK, 32)
	art.limb([Vector4(-2.42, -3.4, -1.08, 1.11), Vector4(-1.64, -0.12, -0.97, 0.71), Vector4(-1.21, 2.22, -1.62, 0.93), Vector4(-0.92, 3.89, -1.68, 0.82), Vector4(1.08, 8.53, -3.51, 0.16)], BARK, 24)
	art.limb([Vector4(5.96, -3.41, -0.55, 1.24), Vector4(4.86, 0.45, -1.22, 0.85), Vector4(4.52, 2.53, -1.74, 0.68), Vector4(4.38, 4.6, -2.19, 0.62), Vector4(2.96, 7.78, -3.51, 0.16)], BARK, 24)
	art.limb([Vector4(0.16, 1.6, -5.3, 1.41), Vector4(-2.34, 3, -7.9, 0.86), Vector4(-5.56, 4.57, -10.41, 0.51), Vector4(ROOST.x, ROOST.y + 0.11, ROOST.z, 0.49)], BARK, 20)

func _lodge_tree() -> void:
	art.frame = Transform3D(Basis(Vector3.UP, 0.28), LODGE)
	art.limb([Vector4(-0.49, -30, -0.07, 2.71), Vector4(0.39, -15.86, -0.52, 1.84),
		Vector4(0.75, -7.26, 0.7, 1.44), Vector4(0.63, -4.96, 0.08, 1.13),
		Vector4(-0.13, -1.96, -0.12, 0.81), Vector4(0.04, 0.29, 0.01, 0.68)], BARK, 24)
	art.limb([Vector4(0.52, -6.7, 0.44, 0.86), Vector4(-0.19, -4.24, 0.45, 0.65),
		Vector4(-0.97, -3.61, 0.71, 0.41), Vector4(-1.34, -2.72, 0.31, 0.27),
		Vector4(-1.14, -1.26, -0.25, 0.21), Vector4(-1.68, -0.14, -0.12, 0.14)], BARK, 16)
	art.limb([Vector4(0.68, -6.48, 0.57, 0.55), Vector4(1.48, -5.2, 0.19, 0.38),
		Vector4(1.19, -4.23, 0.74, 0.42), Vector4(0.18, -3.57, 0.86, 0.34), Vector4(-0.48, -2.65, 0.34, 0.26),
		Vector4(-0.67, -1.22, 0.56, 0.23), Vector4(-0.2, -0.13, 1.32, 0.16)], BARK, 16)
	art.limb([Vector4(0.29, -3.61, 0.39, 0.68), Vector4(0.75, -2.47, 0.52, 0.44),
		Vector4(1.52, -1.56, 0.35, 0.31), Vector4(1.73, -0.1, 0.24, 0.17)], BARK, 16)
	art.burl(Vector3(-0.37, -2.81, 0.87), Basis(Vector3.UP, -0.24), 0.58)
	art.burl(Vector3(0.48, -1.22, 0.49), Basis(Vector3.UP, 0.47), 0.43)
	art.beard(Vector3(-1.24, -2.78, 0.49), 0.53, 1.39)
	art.beard(Vector3(0.93, -0.05, 1.79), 0.48, 1.12)
	art.beard(Vector3(0.14, -3.42, 1.01), 0.52, 0.82)
	for shelf in 4:
		art.fungus(Vector3(0.74 - shelf * 0.062, -1.76 - shelf * 0.17, 0.8), 1.24 - shelf * 0.14)
	art.frame = Transform3D.IDENTITY

func _lookout() -> void:
	art.frame = Transform3D(Basis(Vector3.UP, 0.66), LOOKOUT)
	art.limb([Vector4(-0.4, -29, -0.5, 2.32), Vector4(-1.3, -13, -0.68, 1.81),
		Vector4(-0.94, -6.19, 0.21, 1.19), Vector4(0.31, -3.8, 0.47, 0.76), Vector4(0.27, -2.13, -0.13, 0.92),
		Vector4(0, 0, 0, 0.63), Vector4(-0.08, 1.39, 0.01, 0.6), Vector4(-0.83, 2.49, -0.15, 0.54),
		Vector4(-0.56, 3.68, -0.48, 0.47), Vector4(-1.52, 4.77, -0.88, 0.41), Vector4(-1.46, 6.72, -1.54, 0.24)], BARK, 32)
	art.limb([Vector4(0.31, -3.74, 0.51, 0.54), Vector4(-0.44, -2.68, 0.13, 0.45), Vector4(-0.56, -1.35, -0.09, 0.27),
		Vector4(-0.18, 0.03, -0.14, 0.36), Vector4(0.42, 0.74, 0.08, 0.24), Vector4(0.2, 1.6, 0.19, 0.15),
		Vector4(-0.48, 1.94, 0.19, 0.14)], BARK, 14)
	art.limb([Vector4(-0.67, 2.44, -0.13, 0.45), Vector4(-1.64, 2.16, 0.29, 0.34), Vector4(-2.51, 2.61, 0.16, 0.25),
		Vector4(-3.22, 3.71, 0.48, 0.11)], BARK, 18)
	art.limb([Vector4(-2.43, 2.55, 0.21, 0.19), Vector4(-3.09, 2.74, -0.03, 0.13), Vector4(-4.23, 3.21, 0.13, 0.041)], BARK, 12)
	art.limb([Vector4(-0.59, 2.04, -0.14, 0.42), Vector4(0.16, 2.95, 0.16, 0.33), Vector4(0.93, 3.54, 0.02, 0.25),
		Vector4(0.72, 4.48, -0.19, 0.14)], BARK, 18)
	art.limb([Vector4(0.17, 2.97, 0.13, 0.19), Vector4(-0.02, 3.84, 0.37, 0.16), Vector4(0.52, 4.37, 0.76, 0.07)], BARK, 12)
	art.limb([Vector4(-1.13, 4.39, -0.69, 0.32), Vector4(-2.15, 4.67, -0.48, 0.29), Vector4(-2.62, 5.59, 0.24, 0.11)], BARK, 16)
	art.limb([Vector4(0.31, -2.35, 0.03, 0.53), Vector4(1.27, -1.71, 0.15, 0.41), Vector4(1.74, -1.56, -0.27, 0.26),
		Vector4(2.6, -1.02, -0.29, 0.09)], BARK, 16)
	_crown(Vector3(-3.34, 3.96, 0.56), 1.46, 159)
	_crown(Vector3(-4.22, 3.13, 0.15), 0.91, 87)
	_crown(Vector3(0.7, 4.51, -0.19), 0.85, 149)
	_crown(Vector3(0.21, 4.79, 0.74), 1.25, 132)
	_crown(Vector3(-2.58, 5.69, 0.24), 1.57, 158)
	_crown(Vector3(2.69, -0.91, -0.39), 0.84, 112)
	_crown(Vector3(-1.73, 6.99, -0.26), 1.63, 154)
	art.burl(Vector3(-0.37, 2.19, 0.32), Basis.IDENTITY, 0.36)
	art.burl(Vector3(0.62, -1.97, 0.62), Basis(Vector3.UP, 0.32), 0.48)
	art.beard(Vector3(-2.36, 2.72, 0.29), 0.37, 0.94)
	art.beard(Vector3(-1.05, 2.58, 0.34), 0.37, 1.07)
	art.beard(Vector3(0.52, 3.32, 0.21), 0.44, 0.83)
	art.beard(Vector3(-0.57, -0.01, 1.28), 0.52, 1.28)
	art.beard(Vector3(1.39, -1.65, 0.36), 0.53, 1.51)
	for shelf in 4:
		art.fungus(Vector3(-0.3 - shelf * 0.065, 3.45 - shelf * 0.19, 0.05), 1.07 - shelf * 0.13)
	var hook := Vector3(-1.67, 2.03, 0.39)
	art.rod(hook + Vector3.UP * 0.16, hook + Vector3.DOWN * 0.52, 0.022, IRON)
	bridge.lantern(hook + Vector3.DOWN * 0.92)
	_pool(hook + Vector3.DOWN * 0.72, 0.89, 2.42)
	art.frame = Transform3D.IDENTITY

func _branches() -> void:
	art.limb([Vector4(-4.43, 4.52, -5.31, 0.29), Vector4(-5.55, 5.54, -5.3, 0.22), Vector4(-6.93, 5.93, -5.85, 0.18), Vector4(-7.93, 6.62, -6.47, 0.08)], BARK, 16)
	art.limb([Vector4(-6.28, 5.71, -5.68, 0.17), Vector4(-6.68, 5.39, -5.32, 0.12), Vector4(-7.44, 5.57, -5.27, 0.051)], BARK, 12)
	_crown(Vector3(-7.67, 5.76, -5.31), 0.79, 112)
	_crown(Vector3(-6.98, 6.38, -5.74), 0.98, 103)
	_crown(Vector3(-8.1, 6.89, -6.69), 1.54, 112)
	_crown(Vector3(-6.09, 7.85, -5.41), 2.04, 135)
	_crown(Vector3(-19.83, 9.44, -14.35), 2.91, 150)
	_crown(Vector3(-18.06, 9.41, -14.3), 1.41, 116)
	_crown(Vector3(0.9, 16.37, -6.11), 5.83, 194)
	for bough in 8:
		var angle := bough * TAU / 8 + 0.31
		var radial := Vector3.BACK.rotated(Vector3.UP, angle)
		var base := Vector3(0, 7.9 + bough * 0.61, -4.35)
		var bend := base + radial * 3.93 + Vector3.UP * 0.88
		var reach := bend + radial.rotated(Vector3.UP, 0.27) * 2.65 + Vector3.UP * 1.15
		var tip := reach + radial.rotated(Vector3.UP, -0.39) * 2.4 + Vector3.UP * 2.28
		art.limb([Vector4(base.x, base.y, base.z, 1.55), Vector4(bend.x, bend.y, bend.z, 0.91), Vector4(reach.x, reach.y, reach.z, 0.61), Vector4(tip.x, tip.y, tip.z, 0.22)], BARK, 18)
		_crown(tip, random.randf_range(2.87, 4.76), 143)
		_crown(reach + Vector3.UP * 1.06, 2.97, 91)

func _crown(center: Vector3, radius: float, count: int) -> void:
	var color := Color("638040").lerp(Color("287056"), random.randf())
	var extent := Vector3(1.0, 0.64, 0.93) * radius
	for tuft in 8:
		var side := Vector3.BACK.rotated(Vector3.UP, TAU * tuft / 8.0)
		var position_on_branch := center + side * extent * 0.32 - Vector3.UP * (0.09 * radius)
		art.oval(position_on_branch, extent * random.randf_range(0.31, 0.4), color.darkened(random.randf_range(0.14, 0.36)), Basis.IDENTITY, 6)
	for index in count:
		var angle := index * 2.39996
		var height := random.randf_range(-1.0, 0.94)
		var normal := Vector3(0, height, sqrt(1.0 - height * height)).rotated(Vector3.UP, angle)
		var origin := center + normal * extent * (0.54 - absf(height) * 0.17)
		var size := radius * random.randf_range(0.16, 0.26)
		var tip := origin + normal * extent * random.randf_range(0.29, 0.51) + Vector3.DOWN * size * (0.86 - 0.5 * height)
		var tint := color.darkened(random.randf_range(-0.15, 0.39) - 0.24 * height)
		art.leaf(origin, tip, size * 0.47, tint, Vector3(0, 1, 0.54))

func _gate(origin: Vector3, yaw: float, size: float, color: Color, side: int, overgrown := false) -> void:
	art.frame = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), origin)
	var center := Vector3(0, 0.93, 0)
	art.rod(center + Vector3.FORWARD * 0.51, center, 0.87, WALNUT, 1, 28)
	art.block(Vector3(0, 0.46, -0.25), Vector3(1.74, 0.94, 0.5), WALNUT)
	for plank in range(-4, 5):
		var offset := plank * 0.126
		var height := 0.93 + sqrt(0.33 - offset * offset)
		art.block(Vector3(offset, height * 0.5, 0.016), Vector3(0.124, height, 0.08), color.darkened(random.randf_range(0, 0.14)))
	for direction in [-1, 1]:
		for row in 4:
			var stone := Vector3(0.718 * direction, 0.234 * row + 0.117, 0.021)
			var shade := Color("ac7354").darkened(random.randf_range(0, 0.18))
			art.ashlar(stone, Vector3(0.269, 0.233, 0.41), shade, Basis.IDENTITY, 1.0)
			if row == 3:
				art.block(stone + Vector3.UP * 0.099, Vector3(0.308, 0.064, 0.447), WALNUT)
				_jewel(stone + Vector3.BACK * 0.211, Basis.IDENTITY, 0.078, BRASS)
			elif row == 0:
				art.block(stone + Vector3.DOWN * 0.057, Vector3(0.337, 0.11, 0.473), WALNUT)
		art.block(Vector3(0.593 * direction, 0.467, 0.076), Vector3(0.066, 0.93, 0.12), EDGE)
		art.block(Vector3(0.601 * direction, 0.467, 0.156), Vector3(0.022, 0.93, 0.024), BRASS, Basis.IDENTITY, 1.0, Joinery.METAL)
	for section in 11:
		var angle := PI * (section - 5) / 11.0
		var axes := Basis(Vector3.BACK, angle)
		var stone := Color("ca9265").darkened(random.randf_range(0, 0.2))
		art.ashlar(center + axes.y * 0.719, Vector3(0.165, 0.285, 0.42), stone, axes, 1.45)
		art.block(center + axes.y * 0.591 + Vector3.BACK * 0.076, Vector3(0.159, 0.066, 0.12), EDGE, axes, 1.12)
		var arch := center + axes.y * 0.69 + axes.z * 0.215
		if section == 5:
			art.block(arch + axes.y * 0.022, Vector3(0.184, 0.291, 0.076), WALNUT, axes, 1.17)
			_jewel(arch + axes.z * 0.043, axes, 0.116, ENAMEL)
		else:
			for side_sign in [-1, 1]:
				_engrave(arch - axes.y * 0.036, arch + axes.x * (0.073 * side_sign) + axes.y * 0.042, axes.z, 0.013, WALNUT)
	var window := center + Vector3(0, 0.168, 0.054)
	art.rod(window, window + Vector3.BACK * 0.025, 0.249, BRASS, 1, 24, Joinery.METAL)
	art.rod(window, window + Vector3.BACK * 0.051, 0.229, WALNUT, 1, 24)
	_roundel(window + Vector3.BACK * 0.056)
	for ray in 8:
		var radial := Vector3.UP.rotated(Vector3.BACK, ray * TAU / 8.0)
		art.oval(window + radial * 0.207 + Vector3.BACK * 0.053, Vector3.ONE * 0.013, GILT, Basis.IDENTITY, 4, Joinery.METAL)
	var grate := Basis(Vector3.BACK, 0.7854 if side > 0 else 0.0)
	art.block(window + Vector3.BACK * 0.064, Vector3(0.03, 0.41, 0.044), OAK, grate)
	art.block(window + Vector3.BACK * 0.064, Vector3(0.41, 0.031, 0.044), OAK, grate)
	_jewel(window + Vector3.BACK * 0.088, grate, 0.041, GILT)
	for height in [0.24, 0.72]:
		var clasp := Vector3(-0.45, height, 0.083)
		art.block(clasp + Vector3.RIGHT * 0.035, Vector3(0.096, 0.312, 0.038), IRON, Basis(Vector3.BACK, -PI * 0.5), 0.55, Joinery.METAL)
		art.rod(clasp + Vector3(-0.102, -0.074, 0.015), clasp + Vector3(-0.102, 0.074, 0.015), 0.032, BRASS, 1.0, 7, Joinery.METAL)
		_jewel(clasp + Vector3(0.189, 0, 0.025), Basis.IDENTITY, 0.05, BRASS)
		for offset in [-0.49, -0.357]:
			art.oval(Vector3(offset, height, 0.103), Vector3.ONE * 0.018, BRASS, Basis.IDENTITY, 6, Joinery.METAL)
	var handle := Vector3(0.381, 0.673, 0.11)
	art.block(handle - Vector3.BACK * 0.019, Vector3(0.131, 0.131, 0.04), IRON, Basis(Vector3.BACK, PI * 0.25), 1.0, Joinery.METAL)
	art.oval(handle, Vector3.ONE * 0.059, BRASS, Basis.IDENTITY, 8, Joinery.METAL)
	var ring := handle + Vector3(0, -0.092, 0.033)
	_hoop(ring, 0.099, 0.021, BRASS)
	art.block(Vector3(0, 0.041, 0.197), Vector3(1.31, 0.118, 0.31), EDGE)
	_weave(Vector3(0, 0.042, 0.357), Basis.IDENTITY, 1.21, 0.038, 8)
	for tuft in 15:
		var radial := Vector3.UP.rotated(Vector3.BACK, (tuft - 7) * 0.165)
		var root := center + radial * 0.862 + Vector3.BACK * 0.076
		art.oval(root, Vector3(0.146, 0.135, 0.175), MOSS.darkened(random.randf_range(0.22,0.61)), Basis.IDENTITY, 6)
		for sprig in 4:
			var leaf := root + Vector3(random.randf_range(-0.12, 0.12), random.randf_range(-0.05, 0.04), 0.122)
			var tip := leaf + Vector3(random.randf_range(-0.1, 0.1), random.randf_range(-0.171, 0.088), 0.117)
			art.leaf(leaf, tip, 0.064, MOSS.darkened(random.randf_range(0.01, 0.4)), Vector3(0, 0.4, 1))
	if side == -1:
		_vine(center + Vector3(-0.83, 0.333, 0.192), 7, 0.125)
	if overgrown:
		art.archway()
		_hoop(window + Vector3.BACK * 0.043, 0.229, 0.013, GILT)
		_hoop(window + Vector3.BACK * 0.052, 0.181, 0.009, BRASS)
		_vine(Vector3(0.76, 1.333, 0.342), 11, 0.108)
		_vine(Vector3(0.981, 1.29, 0.307), 8, 0.094)
		_vine(Vector3(-0.39, 1.65, 0.239), 6, 0.081)
		for slot in 8:
			var axes := Basis(Vector3.BACK, TAU * slot / 8.0)
			var knob := window + axes.y * 0.244 + Vector3.BACK * 0.012
			_jewel(knob, axes, 0.029, ENAMEL)
		art.block(Vector3(0, 0.021, 0.349), Vector3(1.54, 0.062, 0.326), WALNUT)
		for edge: int in [-1, 1]:
			art.block(Vector3(edge * 0.49, 0.08, 0.219), Vector3(0.041, 0.047, 0.287), BRASS, Basis.IDENTITY, 1.0, Joinery.METAL)
	var cellar := origin.y < 0.0
	_lamp(Vector3(side * 1.085, 1.15, 0.88 if cellar else 0.38), size, cellar)
	if cellar:
		_pool(window + Vector3(-0.15, -0.18, 0.56), 0.31, 1.88)
	_seal(window)
	art.frame = Transform3D.IDENTITY

func _roundel(center: Vector3) -> void:
	for row in 4:
		var radius: float = [0.0, 0.081, 0.143, 0.18][row]
		var glow: Color = [Color("ffba42"), Color("ffa933"), Color("e17723"), Color("b7470d")][row]
		for segment in 25:
			var radial := Vector3.UP.rotated(Vector3.BACK, TAU * segment / 24)
			var tint := glow.darkened(0.046 * sin(segment * 3.42))
			art.vertex(center + radial * radius, Vector3.BACK, tint, Vector2.ZERO)
		if row > 0:
			art.strip(24, row == 1)

func _threshold() -> void:
	for row in 4:
		var step := Vector3(1.99 + sin(row * 2.4) * 0.137, -2.93 - row * 0.023, 4.08 + row * 0.485)
		var turn := Basis(Vector3.UP, 0.17 * cos(row * 1.83))
		for direction: int in [-1, 1]:
			var stone := step + turn.x * direction * 0.269
			var extent := Vector3(0.54 - 0.033 * row, 0.098, 0.423)
			var tint := Color("826f62").darkened(0.08 * sin(direction * row + row))
			art.ashlar(stone, extent, tint, turn, 0.94)

func _hoop(center: Vector3, radius: float, gauge: float, color: Color) -> void:
	for segment in 25:
		var angle := segment * TAU / 24
		var radial := Vector3.UP.rotated(Vector3.BACK, angle)
		for side in 9:
			var phase := side * TAU / 8
			var normal := radial * cos(phase) - Vector3.BACK * sin(phase)
			art.vertex(center + radial * radius + normal * gauge, normal, Color(color, Joinery.FINISH[Joinery.METAL]), Vector2(angle * radius, phase * gauge))
		if segment > 0:
			art.strip(8)

func _cellar_light() -> void:
	var light := SpotLight3D.new()
	light.position = Vector3(-0.49, -1.13, 7.52)
	light.rotation_degrees.x = -17.0
	light.light_color = Color("efd6bf")
	light.light_energy = 0.79
	light.light_specular = 0.0
	light.light_volumetric_fog_energy = 0.0
	light.spot_range = 7.42
	light.spot_attenuation = 0.53
	light.spot_angle = 77.0
	light.spot_angle_attenuation = 0.7
	add_child(light)

func _lamp(center: Vector3, size: float, cellar: bool) -> void:
	var mount := center + Vector3.UP * 0.415
	art.rod(mount + Vector3.FORWARD, mount, 0.035, IRON, 1.0, 8, Joinery.METAL)
	art.rod(mount + Vector3(0, -0.33, -0.65), mount + Vector3(0, 0, -0.16), 0.028, OAK, 0.65, 8)
	art.oval(mount, Vector3.ONE * 0.058, BRASS, Basis.IDENTITY, 8, Joinery.METAL)
	_hoop(mount + Vector3.DOWN * 0.071, 0.064, 0.013, BRASS)
	bridge.lantern(center + Vector3.DOWN * 0.218)
	var source := center + Vector3(0, -0.051, 0.092)
	if cellar:
		_pool(source, 0.57 * size, 2.73 * size, 1.04)
	else:
		_pool(source, 2.1 * size, 3.3 * size)

func _pool(center: Vector3, energy: float, radius: float, falloff := 1.45) -> void:
	var light := OmniLight3D.new()
	light.position = art.frame * center
	light.light_color = Color("ff943a")
	light.light_energy = energy
	light.light_specular = 0.0
	light.omni_range = radius
	light.omni_attenuation = falloff
	light.light_size = 0.18
	light.light_volumetric_fog_energy = 0.26
	add_child(light)

func _steps() -> void:
	var foot := Vector3(-2.49, 0, 0.698)
	var landing := Vector3(-0.65, 2.04, 0.28)
	art.block(Vector3(0.285, 1.948, 0.025), Vector3(1.85, 0.187, 1.19), OAK)
	for step in 13:
		var point := foot.lerp(landing, (step + 1) / 13.0)
		var axes := Basis(Vector3.UP, -1.33 + random.randf_range(-0.025, 0.025))
		art.block(point + Vector3.DOWN * 0.101, Vector3(0.96, 0.197, 0.215), OAK.darkened(random.randf_range(0.01, 0.22)), axes)
	for side in [-1, 1]:
		var offset := Vector3(0.21, -0.18, 0.28) * Vector3(side, 1, side)
		art.beam(foot + offset, landing + offset, 0.16, 0.18, WALNUT)

func _walkway(center: Vector3, radius: float, start: float, end: float, spans: int, openings: Array[int] = []) -> void:
	var previous := Vector3.ZERO
	for index in spans + 1:
		var angle := lerpf(start, end, float(index) / spans)
		var normal := Vector3.BACK.rotated(Vector3.UP, angle)
		var point := center + normal * radius
		var axes := Basis(Vector3.UP, angle)
		var entrance := index in openings and index + 1 in openings
		if not entrance and not (index == spans and end - start == TAU):
			art.block(point + Vector3.UP * 0.2, Vector3(0.124, 0.59, 0.124), OAK, axes)
			art.block(point + Vector3.UP * 0.48, Vector3(0.16, 0.076, 0.16), EDGE, axes)
			art.block(point + Vector3.UP * 0.429, Vector3(0.141, 0.048, 0.141), IRON, axes, 1.0, Joinery.METAL)
			art.rod(point + Vector3.UP * 0.509, point + Vector3.UP * 0.58, 0.088, WALNUT, 0.28, 4)
			art.oval(point + Vector3.UP * 0.58, Vector3.ONE * 0.033, BRASS, axes, 6, Joinery.METAL)
			_jewel(point + axes.z * 0.068 + axes.y * 0.283, axes, 0.058, GILT)
		if index % 2 == 0 and absf(point.x) > 1.1 and (point.x < 2.0 or point.x > 4.25):
			art.beam(point - Vector3.UP * 0.16, point - normal * minf(radius - 0.32, 2.05) - Vector3.UP * 1.51, 0.167, 0.164, WALNUT, Vector3.UP)
		if index > 0:
			art.beam(previous - Vector3.UP * 0.1, point - Vector3.UP * 0.1, 0.166, 0.22, OAK, Vector3.UP)
			var middle := (previous + point) * 0.5
			var facade := Basis(Vector3.UP, angle - (end - start) * 0.5 / spans)
			var fascia := middle - axes.y * 0.101 + facade.z * 0.087
			_weave(fascia, facade, previous.distance_to(point) * 0.88, 0.061, 4)
			_jewel(fascia + facade.z * 0.007, facade, 0.079, ENAMEL)
			if index not in openings:
				for direction: int in [-1, 1]:
					var hinge := middle + facade.x * (direction * 0.18)
					art.rod(hinge + facade.y * 0.117, middle + facade.y * 0.396, 0.033, WALNUT, 0.71, 5, Joinery.TIMBER)
				for offset in [0.117, 0.398]:
					art.beam(previous + Vector3.UP * offset, point + Vector3.UP * offset, 0.073, 0.085, OAK, Vector3.UP)
			var plank := middle - Vector3.UP * 0.069
			art.beam(plank, plank - normal * minf(radius, 2.38), previous.distance_to(point), 0.14, OAK, Vector3.UP)
		previous = point

func _engrave(start: Vector3, end: Vector3, normal: Vector3, width: float, color: Color) -> void:
	var side := normal.cross(end - start).normalized() * width * 0.5
	var tint := Color(color, Joinery.FINISH[Joinery.METAL])
	art.vertex(start - side, normal, tint, Vector2.ZERO)
	art.vertex(start + side, normal, tint, Vector2(0, width))
	art.vertex(end - side, normal, tint, Vector2(width, 0))
	art.vertex(end + side, normal, tint, Vector2.ONE * width)
	art.strip(1)

func _jewel(center: Vector3, axes: Basis, size: float, color: Color) -> void:
	var profile := PackedVector2Array([Vector2.RIGHT * 0.81, Vector2.UP, Vector2.LEFT * 0.81, Vector2.DOWN, Vector2.RIGHT * 0.81])
	for layer in 3:
		var radius: float = [1.0, 0.79, 0.59][layer] * size
		var shade: Color = [INK, GILT, color][layer]
		var middle := center + axes.z * (layer * size * 0.091)
		for index in 5:
			var point := profile[index] * radius
			art.vertex(middle + axes.x * point.x + axes.y * point.y, axes.z, Color(shade, 0), point)
		art.vertex(middle + axes.z * radius * 0.14, axes.z, Color(shade.lightened(0.19), 0), Vector2.ZERO)
		var tip := art.vertices.size() - 1
		for index in 4:
			art.indices.append(tip)
			art.indices.append(tip - 5 + index)
			art.indices.append(tip - 4 + index)

func _weave(center: Vector3, axes: Basis, span: float, radius: float, count: int) -> void:
	for index in count:
		var point := center + axes.x * span * (float(index) / count - 0.5)
		var end := point + axes.x * span / count
		for side: int in [-1, 1]:
			var knot := (point + end) * 0.5 + axes.y * (side * radius)
			_engrave(point, knot, axes.z, 0.013, GILT)
			_engrave(knot, end, axes.z, 0.013, BRASS)

func _pennant(origin: Vector3, yaw: float, size: float) -> void:
	art.frame = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), origin)
	var linen := Color("ebc387")
	var scarlet := Color("ab352c")
	var pole := Vector3(0, 0.944, 0.026)
	art.rod(pole - Vector3.RIGHT * 0.396, pole + Vector3.RIGHT * 0.396, 0.043, OAK)
	for side in [-1, 1]:
		var joint: Vector3 = pole + Vector3.RIGHT * (0.32 * side)
		art.rod(joint, joint - Vector3.BACK * 0.97, 0.024, IRON)
		art.oval(joint, Vector3(0.048, 0.059, 0.059), BRASS)
		art.block(pole + Vector3(0.201 * side, -0.036, 0.037), Vector3(0.056, 0.161, 0.041), linen, Basis.IDENTITY, 1.0, Joinery.LINEN)
	art.block(Vector3(0, 0.524, 0), Vector3(0.55, 0.761, 0.029), linen, Basis.IDENTITY, 1.0, Joinery.LINEN)
	art.block(Vector3(0, 0.535, 0.021), Vector3(0.484, 0.744, 0.016), scarlet, Basis.IDENTITY, 1.0, Joinery.LINEN)
	art.block(Vector3(0, 0.086, 0), Vector3(0.01, 0.175, 0.033), linen, Basis.IDENTITY, 55.0, Joinery.LINEN)
	art.block(Vector3(0, 0.113, 0.021), Vector3(0.01, 0.158, 0.014), scarlet, Basis.IDENTITY, 48.4, Joinery.LINEN)
	for tier in 2:
		art.block(Vector3(0, 0.48 + 0.15 * tier, 0.036), Vector3(0.29 - 0.079 * tier, 0.22, 0.013), linen, Basis.IDENTITY, 0.04, Joinery.LINEN)
	art.block(Vector3(0, 0.34, 0.036), Vector3(0.055, 0.12, 0.013), linen, Basis.IDENTITY, 1.0, Joinery.LINEN)
	art.frame = Transform3D.IDENTITY

func _vine(start: Vector3, leaves: int, length: float) -> void:
	var point := start
	for index in leaves:
		var side := -1.0 if index % 2 == 0 else 1.0
		var size := length * (1.0 - 0.51 * index / leaves)
		var next := point + Vector3(0.13 * sin(index * 0.92), -0.54, 0.08) * size
		art.rod(point, next, 0.012, MOSS.darkened(0.46), 1.0, 4)
		var tip := next + Vector3(side * random.randf_range(0.61, 0.97), -0.47, 0.41) * size
		art.leaf(point, tip, size * 0.43, MOSS.darkened(random.randf_range(0.0, 0.42)), Vector3(0, 0.37, 1))
		point = next

func _planter(origin: Vector3, yaw: float) -> void:
	art.frame = Transform3D(Basis(Vector3.UP, yaw), origin)
	art.block(Vector3(0, 0.14, 0), Vector3(0.818, 0.28, 0.311), Color("a95134"), Basis.IDENTITY, 1.12)
	art.block(Vector3(0, 0.255, 0), Vector3(0.931, 0.075, 0.385), EDGE)
	for offset in [-0.31, 0.29]:
		_vine(Vector3(offset, 0.309, 0.22), random.randi_range(7, 10), 0.122)
	for index in 23:
		var point := Vector3(random.randf_range(-0.42, 0.42), 0.271, random.randf_range(-0.16, 0.17))
		var end := point + Vector3(random.randf_range(-0.13, 0.13), random.randf_range(0.024, 0.172), 0.137)
		art.leaf(point, end, 0.078, MOSS.darkened(random.randf_range(0.02, 0.45)), Vector3(0, 1, 0.1))
		if index % 3 == 0:
			var flower := point + Vector3(0, random.randf_range(0.13, 0.276), 0.119)
			art.rod(point, flower, 0.009, MOSS, 0.88, 4)
			for petal in 5:
				var tip := flower + Vector3.UP.rotated(Vector3.BACK, TAU * petal / 5 + index) * 0.076
				art.leaf(flower, tip, 0.03, Color("ffedce"), Vector3(0, 0.23, 1))
			art.oval(flower + Vector3.BACK * 0.017, Vector3.ONE * 0.023, BRASS, Basis.IDENTITY, 6)
	art.frame = Transform3D.IDENTITY

func _bridge(start: Vector3, end: Vector3) -> void:
	for light in bridge.span(start, end, random):
		_pool(light, 0.52, 2.19)

func _casement(center: Vector3, axes: Basis, index: int) -> void:
	var flame := Color("ffc44c") if index % 3 == 0 else Color("f99628")
	var ember := Color("b7470c") if index % 2 == 0 else Color("cf5615")
	for row in 5:
		for column in 5:
			var uv := Vector2(column - 2, row - 2) * 0.5
			var falloff := uv.distance_to(Vector2(0.18 * cos(index), -0.22))
			var tint := flame.lerp(ember, smoothstep(0.22, 1.28, falloff))
			art.vertex(center + axes * Vector3(uv.x * 0.311, uv.y * 0.319, 0.025), axes.z, tint, uv)
		if row > 0:
			art.strip(4)
	for direction in [-1, 0, 1]:
		var offset: float = direction * 0.319
		var width := 0.033 if direction == 0 else 0.068
		art.block(center + axes.z * 0.051 + axes.x * offset, Vector3(width, 0.755, 0.07), OAK, axes)
		art.block(center + axes.z * 0.051 + axes.y * offset, Vector3(0.72, width, 0.07), OAK, axes)
		if direction != 0:
			var hinge := center + axes.x * offset + axes.z * 0.085
			var high := hinge + axes.y * 0.307
			var low := hinge - axes.y * 0.307
			var inset := axes.x * offset * 0.41
			_engrave(high - axes.y * 0.153, high - inset, axes.z, 0.019, BRASS)
			_engrave(low + axes.y * 0.153, low - inset, axes.z, 0.019, BRASS)
			art.beam(high + inset, center + axes.y * 0.496 + axes.z * 0.092, 0.065, 0.125, EDGE, axes.z)
			_jewel(low, axes, 0.045, BRASS)
	_jewel(center + axes.z * 0.087, axes, 0.071, ENAMEL)
	art.block(center + axes.x * 0.52 - axes.y * 0.17, Vector3(0.116, 1.85, 0.136), EDGE, axes)
	art.block(center + axes.z * 0.06 - axes.y * 0.384, Vector3(0.892, 0.079, 0.235), EDGE, axes)
	_weave(center + axes.z * 0.18 - axes.y * 0.384, axes, 0.836, 0.031, 5)

func _cottage(center: Vector3, size: float, roof: Color, openings: Array[int] = []) -> void:
	art.frame = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), center * (1.0 - size))
	_walkway(center, 2.1, 0, TAU, 14, openings)
	art.rod(center, center + Vector3.UP * 1.61, 1.36, WALNUT, 1.0, 8, Joinery.TIMBER)
	for index in 8:
		var angle := TAU * (index + 0.5) / 8.0
		var axes := Basis(Vector3.UP, angle)
		var position_on_wall := center + axes.z * 1.29 + Vector3.UP * 0.97
		_casement(position_on_wall, axes, index)
		if index % 4 == 3:
			_pool(position_on_wall + axes.z * 0.39, 0.57 * size, 1.76 * size)
		var post := center + Vector3.BACK.rotated(Vector3.UP, TAU * index / 8.0) * 1.91
		art.block(post + Vector3.UP * 0.84, Vector3(0.096, 1.7, 0.096), OAK, axes)
		art.beam(post + Vector3.UP * 1.17, post + Vector3.UP * 1.7 + axes.x * 0.54, 0.097, 0.106, EDGE)
		var fascia := center + Vector3.UP * 1.623 + axes.z * 1.976
		art.block(fascia, Vector3(1.654, 0.162, 0.145), OAK, axes)
		_weave(fascia + axes.z * 0.074, axes, 1.586, 0.061, 7)
		_jewel(fascia + axes.z * 0.084 - axes.y * 0.052, axes, 0.144, ENAMEL)
		art.rod(post + Vector3.UP * 1.08, post + Vector3.UP * 1.15, 0.083, BRASS, 1.0, 8, Joinery.METAL)
	art.rod(center + Vector3.UP * 1.67, center + Vector3.UP * 1.72, 2.16, WALNUT, 1.0, 16)
	var radius := 2.29
	for tier in 7:
		var bottom := center + Vector3.UP * (1.69 + tier * 0.31)
		var top := 0.18 + 2.11 * pow(1.0 - (tier + 1) / 7.0, 1.48)
		var slope := atan2(radius - top, 0.31)
		var count := 20 if tier < 3 else 12
		art.rod(bottom, bottom + Vector3.UP * 0.34, radius, WALNUT, top / radius, count)
		for tile in count:
			var angle := TAU * (tile + 0.5 * (tier % 2)) / count
			var axes := Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, -slope)
			var middle := bottom + Vector3.BACK.rotated(Vector3.UP, angle) * ((radius + top) * 0.5) + Vector3.UP * 0.156
			var shingle := Vector3(TAU * radius / count, 0.31 / cos(slope) + 0.042, 0.122)
			art.block(middle, shingle, roof.darkened(random.randf_range(0, 0.28)), axes, top / radius, Joinery.MATTE)
		radius = top
	var ridge := center + Vector3.UP * 3.86
	art.rod(ridge, ridge + Vector3.UP * 0.38, 0.27, BRASS, 0.29)
	art.oval(ridge + Vector3.UP * 0.39, Vector3.ONE * 0.138, BRASS)
	art.frame = Transform3D.IDENTITY

func _seal(window: Vector3) -> void:
	art.rod(window + Vector3.BACK * 0.085, window + Vector3.BACK * 0.09, 0.258, Color("c8611c"), 1.0, 28, Joinery.GLOW)
	art.rod(window + Vector3.BACK * 0.09, window + Vector3.BACK * 0.13, 0.236, OAK.darkened(0.25), 1.0, 28)
	for strap: int in [-1, 1]:
		art.block(window + Vector3(0, strap * 0.09, 0.14), Vector3(0.5, 0.045, 0.014), IRON, Basis.IDENTITY, 1.0, Joinery.METAL)
	for height: float in [0.3, 0.98]:
		art.block(Vector3(0, height, 0.1), Vector3(1.04, 0.06, 0.016), IRON, Basis.IDENTITY, 1.0, Joinery.METAL)
		for rivet in 7:
			art.oval(Vector3(-0.45 + rivet * 0.15, height, 0.11), Vector3.ONE * 0.016, IRON.lightened(0.2), Basis.IDENTITY, 6, Joinery.METAL)
	for side: int in [-1, 1]:
		var cradle := Vector3(side * 0.7, 0.6, 0.27)
		art.block(cradle + Vector3.DOWN * 0.085, Vector3(0.12, 0.03, 0.2), IRON, Basis.IDENTITY, 1.0, Joinery.METAL)
		art.block(cradle + Vector3.BACK * 0.085, Vector3(0.12, 0.2, 0.03), IRON, Basis.IDENTITY, 1.0, Joinery.METAL)
		for bolt: int in [-1, 1]:
			art.oval(cradle + Vector3(bolt * 0.035, -0.07, 0.1), Vector3.ONE * 0.018, IRON.lightened(0.15), Basis.IDENTITY, 6, Joinery.METAL)
	art.limb([Vector4(-0.86, 0.6, 0.27, 0.07), Vector4(-0.3, 0.61, 0.27, 0.075), Vector4(0.3, 0.6, 0.27, 0.074), Vector4(0.86, 0.6, 0.265, 0.068)], OAK.darkened(0.18), 9, Joinery.TIMBER)
	var lock := Vector3(0.7, 0.46, 0.36)
	art.block(lock, Vector3(0.1, 0.12, 0.05), IRON.lightened(0.05), Basis.IDENTITY, 1.0, Joinery.METAL)
	art.oval(lock + Vector3(0, -0.015, 0.027), Vector3(0.012, 0.02, 0.006), INK, Basis.IDENTITY, 6)
	for link in 3:
		art.oval(lock + Vector3(0, 0.08 + link * 0.035, -0.02 - link * 0.02), Vector3(0.016, 0.024, 0.008), IRON.lightened(0.2), Basis(Vector3.UP, link * 1.57), 6, Joinery.METAL)
	var shoe := Vector3(0, 1.7, 0.27)
	for segment in 13:
		var angle := lerpf(-2.35, 2.35, segment / 12.0)
		var arc := Vector3(sin(angle), -cos(angle), 0.0)
		var next := Vector3(sin(angle + 0.39), -cos(angle + 0.39), 0.0)
		if segment < 12:
			art.rod(shoe + arc * 0.15, shoe + next * 0.15, 0.026, IRON.lightened(0.1), 1.0, 6, Joinery.METAL)
	for nail: float in [-1.6, -0.8, 0.8, 1.6]:
		art.oval(shoe + Vector3(sin(nail), -cos(nail), 0.0) * 0.15 + Vector3.BACK * 0.024, Vector3.ONE * 0.015, IRON.lightened(0.3), Basis.IDENTITY, 4, Joinery.METAL)
