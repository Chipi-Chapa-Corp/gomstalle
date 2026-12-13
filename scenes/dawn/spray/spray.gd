extends Control

const Clearing := preload("../clearing.gd")
const Current := preload("../mill/current.gd")
const BEADS := [
	Vector3(0.061, 0.43, 7.7), Vector3(0.079, 0.404, 3.4), Vector3(0.187, 0.77, 5.2),
	Vector3(0.749, 0.13, 4.5), Vector3(0.89, 0.66, 8.6), Vector3(0.957, 0.32, 6.4),
	Vector3(0.872, 0.684, 3.1)
]

var _quad := PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spray := ShaderMaterial.new()
	spray.shader = preload("spray.gdshader")
	material = spray
	hide()

func proximity(amount: float) -> void:
	visible = amount > 0.0
	if visible:
		self_modulate.a = smoothstep(0.0, 1.0, amount)
		queue_redraw()

func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	var impact := Clearing.point(Clearing.MILL, 0.24) + Current.IMPACT
	if not camera.is_position_behind(impact):
		var center := camera.unproject_position(impact)
		var width := center.distance_to(camera.unproject_position(impact + camera.global_basis.x))
		draw_set_transform(center, 0.0, Vector2(1.05, 0.45) * width)
		draw_colored_polygon(_quad, Color.GREEN, _quad)
	for index in BEADS.size():
		var bead: Vector3 = BEADS[index]
		draw_set_transform(Vector2(bead.x, bead.y) * size, 0.0, Vector2.ONE * bead.z * 1.45)
		draw_colored_polygon(_quad, Color(float(index) / BEADS.size(), 0, 0), _quad)
