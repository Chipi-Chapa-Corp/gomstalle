extends Control

const Clearing := preload("../clearing.gd")
const Current := preload("../mill/current.gd")
const IMPACT := Clearing.MILL + Vector2(Current.IMPACT.x, Current.IMPACT.z)
const BEADS: Array[Vector4] = [
	Vector4(0.086, 0.58, 14, 3.65), Vector4(0.102, 0.55, 5, 3.58),
	Vector4(0.721, 0.22, 10, 3.48), Vector4(0.902, 0.68, 8, 3.34),
	Vector4(0.259, 0.66, 18, 3.16), Vector4(0.278, 0.70, 7, 3.11),
	Vector4(0.814, 0.38, 31, 2.98), Vector4(0.843, 0.35, 9, 2.95),
	Vector4(0.837, 0.32, 4, 2.88), Vector4(0.405, 0.16, 11, 2.85),
	Vector4(0.184, 0.29, 29, 2.77), Vector4(0.152, 0.33, 12, 2.74),
	Vector4(0.202, 0.24, 6, 2.70), Vector4(0.654, 0.66, 22, 2.64),
	Vector4(0.639, 0.62, 5, 2.60), Vector4(0.353, 0.47, 12, 2.55),
	Vector4(0.931, 0.23, 16, 2.49), Vector4(0.457, 0.76, 14, 2.40),
	Vector4(0.476, 0.73, 4, 2.36), Vector4(0.610, 0.29, 12, 2.32),
	Vector4(0.057, 0.22, 8, 2.21), Vector4(0.745, 0.71, 6, 2.16)
]

var _quad := PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
var _ages := PackedFloat32Array()
var _landings := PackedVector2Array()
var _random := RandomNumberGenerator.new()
var _mist := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spray := ShaderMaterial.new()
	spray.shader = preload("spray.gdshader")
	material = spray
	_ages.resize(BEADS.size())
	_landings.resize(BEADS.size())
	clear()

func clear() -> void:
	_ages.fill(1.0)
	hide()

func approach(player: Vector2, delta: float) -> void:
	var distance := player.distance_to(IMPACT)
	_mist = 1.0 - smoothstep(1.5, 5.2, distance)
	if _mist == 0.0 and not visible:
		return
	var wet := false
	for index in BEADS.size():
		var bead := BEADS[index]
		if _ages[index] < 1.0:
			var lifetime := lerpf(1.6, 3.7 + 1.3 * sin(index * 2.2), _mist)
			_ages[index] += delta / lifetime
		elif distance < bead.w:
			_landings[index] = Vector2(bead.x, bead.y) + Vector2.from_angle(_random.randf() * TAU) * 0.007
			_ages[index] = 0.0
		wet = wet or _ages[index] < 1.0
	visible = wet or _mist > 0.0
	if visible:
		queue_redraw()

func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	var impact := Clearing.point(IMPACT, Current.IMPACT.y + 0.24)
	if _mist > 0.0 and not camera.is_position_behind(impact):
		var center := camera.unproject_position(impact)
		var width := center.distance_to(camera.unproject_position(impact + camera.global_basis.x))
		draw_set_transform(center, 0.0, Vector2(1.05, 0.45) * width)
		draw_colored_polygon(_quad, Color(0, 1, 0, smoothstep(0.0, 1.0, _mist)), _quad)
	for index in BEADS.size():
		var age := _ages[index]
		if age >= 1.0:
			continue
		var radius := BEADS[index].z
		var tilt := sin(index * 2.4 + 0.4)
		var slip := smoothstep(14, 32, radius) * smoothstep(0.20 - 0.14 * tilt, 0.94, age)
		var center := _landings[index] * size + Vector2(sin(slip * 7.0) * tilt * 7.0, slip * 215.0)
		var spread := 0.48 + 0.62 * smoothstep(0.0, 0.02, age) - 0.1 * smoothstep(0.02, 0.06, age)
		var fade := smoothstep(0.66, 1.0, age)
		var scale_factor := radius * spread * (1.0 - 0.42 * fade)
		var stretch := 1.0 + radius * 0.006 + 0.48 * sin(PI * slip)
		draw_set_transform(center, tilt * 0.16, Vector2(1.0 / sqrt(stretch), stretch) * 1.25 * scale_factor)
		draw_colored_polygon(_quad, Color(tilt * 0.5 + 0.5, 0, radius / 32.0, 1.0 - fade), _quad)
