extends "res://scripts/art/tracery_detail.gd"

const BASALT := Color("303448")
const LAPIS := Color("214765")
const INSET := Color("152736")
const JADE_LIGHT := Color("61fedb")
const ARCH_STONES := [Color("565a70"), Color("494d61"), Color("697186")]
const SPRING := 1.53
const FRONT := Basis(Vector3.RIGHT, PI / 2)

func _initialize() -> void:
	await process_frame
	var gate := Node3D.new()
	gate.name = "Meridian"
	for side in [-1, 1]:
		_pier(side)
		_arch(side)
		_wing(side)
	_medallion(Vector3(0, 3.405, 0.21), 0.325)
	finish(gate, "Equinox")
	for index in 48:
		var major := index % 6 == 0
		frame = Transform3D(Basis(Vector3.UP, index * TAU / 48.0), Vector3.ZERO)
		box(Vector3(0, 0.003, 1.81), Vector3(0.028, 0.014, 0.15 if major else 0.063), GOLD if major else BRASS)
		if major:
			star(Vector3(0, 0.015, 1.81), 0.11, 0.036, OPAL, 4, 1.6)
	frame = Transform3D.IDENTITY
	ring(Vector3.ZERO, 1.91, 0.034, GOLD, 96)
	ring(Vector3.ZERO, 1.718, 0.013, JADE_LIGHT, 96, 1.5)
	finish(gate, "Ecliptic")
	for child in gate.get_children():
		child.owner = gate
	var scene := PackedScene.new()
	var result := scene.pack(gate)
	if result == OK:
		result = ResourceSaver.save(scene, "res://scenes/portal/meridian.scn", ResourceSaver.FLAG_COMPRESS)
	gate.free()
	await root.get_node("CastleAudio").shutdown()
	quit(result)

func _pier(side: int) -> void:
	var axis := Vector3(side * 1.27, 0, 0)
	shaft(axis + Vector3.UP * 0.85, 0.231, 1.47, BASALT, 10)
	for step in 3:
		var width := 0.68 - step * 0.09
		box(axis + Vector3.UP * (0.068 + step * 0.104), Vector3(width, 0.126, width), BRASS if step == 1 else ARCH_STONES[1], 0.023)
	for height in [0.35, 0.46, 1.35, 1.49, 1.58]:
		shaft(axis + Vector3.UP * height, 0.297 if height == 1.49 else 0.257, 0.064, GOLD if height != 1.49 else LAPIS, 10)
	for fluting in 10:
		var angle := TAU * fluting / 10.0
		var stem := axis + Vector3(sin(angle) * 0.224, 0.9, cos(angle) * 0.224)
		shaft(stem, 0.031, 0.88, BRASS if fluting % 2 else IRON)
	shaft(axis + Vector3(-side * 0.236, 0.915, 0), 0.029, 1.24, JADE_LIGHT, 6, -1.0, 2.2)
	_medallion(axis + Vector3(0, 1.49, 0.286), 0.186)
	var spire := axis + Vector3(side * 0.28, 1.51, 0)
	shaft(spire, 0.099, 1.41, INSET)
	shaft(spire + Vector3.UP * 0.7, 0.12, 0.09, GOLD)
	shaft(spire + Vector3.UP * 0.89, 0.103, 0.32, BRASS, 6, 0.008)

func _medallion(center: Vector3, size: float) -> void:
	frame = Transform3D(FRONT, center)
	shaft(Vector3.ZERO, size, 0.09, GOLD, 12)
	shaft(Vector3.UP * 0.052, size * 0.88, 0.032, LAPIS, 12)
	star(Vector3.UP * 0.074, size * 1.36, size * 0.4, GOLD, 8, 0.5)
	shaft(Vector3.UP * 0.099, size * 0.47, 0.045, INSET, 8)
	shaft(Vector3.UP * 0.15, size * 0.34, 0.081, OPAL, 6, 0.036, 2.3)
	frame = Transform3D.IDENTITY

func _curve(side: int, radius: float, phase: float) -> Vector2:
	var angle := acos(0.75 / radius) * phase
	return Vector2(side * (cos(angle) * radius - 0.75), SPRING + sin(angle) * radius)

func _arch(side: int) -> void:
	for index in 13:
		var start := (index + 0.02) / 13.0
		var end := (index + 0.98) / 13.0
		var outline := PackedVector2Array([_curve(side, 1.8, start), _curve(side, 2.22, start), _curve(side, 2.22, end), _curve(side, 1.8, end)])
		if side < 0:
			outline.reverse()
		panel(outline, 0.19, 0.38, ARCH_STONES[index % 3], 0.014)
		var jewel := _curve(side, 2.016, (index + 0.5) / 13.0)
		var pivot := Vector3(jewel.x, jewel.y, 0.223)
		frame = Transform3D(FRONT, pivot)
		shaft(Vector3.ZERO, 0.078, 0.046, BRASS, 4)
		shaft(Vector3.UP * 0.028, 0.05, 0.028, JADE_LIGHT if index % 2 == 0 else INSET, 4, -1.0, 1.6 if index % 2 == 0 else 0.0)
		frame = Transform3D.IDENTITY
	for radius: float in [1.785, 1.865, 2.142, 2.216]:
		for segment in 18:
			var start := _curve(side, radius, segment / 18.0)
			var end := _curve(side, radius, (segment + 1) / 18.0)
			var lit := radius == 1.785
			rod(Vector3(start.x, start.y, 0.202), Vector3(end.x, end.y, 0.202), 0.029, JADE_LIGHT if lit else GOLD, 6, 2.2 if lit else 0.0)

func _wing(side: int) -> void:
	for index in 5:
		var anchor := _curve(side, 2.2, 0.38 + index * 0.109)
		var outer := anchor + Vector2(side * (0.55 - 0.074 * index), 0.52)
		var blade := PackedVector2Array([anchor - Vector2(0, 0.09), anchor + Vector2(0.19 * side, 0.02), outer, anchor + Vector2(0, 0.14)])
		if side < 0:
			blade.reverse()
		panel(blade, 0.052, 0.104, BRASS, 0.009)
		rod(Vector3(anchor.x, anchor.y, 0.06), Vector3(outer.x, outer.y, 0.06), 0.019, GOLD)
